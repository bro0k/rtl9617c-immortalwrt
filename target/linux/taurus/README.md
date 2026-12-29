# Realtek Taurus (RTL9617C / RTL9615C / RTL9607DM) Target

Native Linux 6.18 OpenWrt / ImmortalWrt target support for the Realtek Taurus (RTL9617C / RTL9615C / RTL9607DM) dual/quad-core ARM64 Cortex-A55 GPON / EPON / 10G PON SoC family.

## Supported Devices

| Profile | Board | LAN / Optical | Wireless | FXS / FTTR |
| --- | --- | --- | --- | --- |
| `youhua_pt1500_h10_2p5g` | Youhua PT1500-H10 2.5G | 1× 2.5G + 3× GE, 10G PON | — | Native ARM64 FXS (Le964x) |
| `youhua_pt1500_h01_2p5g` | Youhua PT1500-H01 2.5G | 1× 2.5G + 3× GE, 10G PON | — | — |
| `youhua_pt1570_h10_cu_2p5g` | Youhua PT1570-H10-CU 2.5G | 1× 2.5G + 3× GE, 10G PON | RTL8852CE + RTL8192XBE (WFO) | Native ARM64 FXS (Le964x) |
| `youhua_pt1570_h10_ct_2p5g` | Youhua PT1570-H10-CT 2.5G | 1× 2.5G + 3× GE, 10G PON | RTL8852CE + RTL8192XBE (WFO) | Native ARM64 FXS (Le964x) |
| `youhua_pt1570_r10_4ge` | Youhua PT1570-R10 4GE | 4× GE, 10G PON | RTL8852CE + RTL8192XBE (WFO) | — |
| `tianyi_tyfza1_2p5g` | Tianyi TYFZA1 2.5G | 1× 2.5G + 3× GE, 10G PON | RTL8852CE + RTL8192XBE (WFO) | PEF31001 FXS + Pango 2.5G FTTR FPGA |
| `tianyi_tyfza1_2p5g_asic` | Tianyi TYFZA1 2.5G ASIC | 1× 2.5G + 3× GE, 10G PON | RTL8852CE + RTL8192XBE (WFO) | PEF31001 FXS + UMM1001M FTTR ASIC |
| `tianyi_tyfza1_4ge` | Tianyi TYFZA1 4GE | 4× GE, 10G PON | RTL8852CE + RTL8192XBE (WFO) | PEF31001 FXS + Pango 2.5G FTTR FPGA |
| `tianyi_tyfza1_4ge_asic` | Tianyi TYFZA1 4GE ASIC | 4× GE, 10G PON | RTL8852CE + RTL8192XBE (WFO) | PEF31001 FXS + UMM1001M FTTR ASIC |
| `tianyi_tyfca1_2p5g` | Tianyi TYFCA1 2.5G (RTL9607DM) | 1× 2.5G + 1× GE, GPON/EPON | RTL8852CE + RTL8192XBE (WFO) | — |

## Architecture Overview

- **Clean-room SoC / Network / PON Drivers (`files-6.18/`)**:
  - `rtl9617c-ni` / `fe` / `te` (`phylink`, `page_pool`, hardware flowtable offload, 8-VoQ ETS + HW TBF + WRED + POL1/POL2).
  - `rtl9617c-pon` + `rtl9617c-bosa` (native GPON / EPON / 10G EPON / XG-PON MAC, PUC/PDC, OAM/OMCI transport, I2C BOSA DDMI & NVMEM calibration).
  - Shared `0xf4320000` global control registers serialized via `realtek,taurus-soc` `syscon` + IRQ-safe `regmap_update_bits()`.
  - On-die thermal monitoring (`cpu-thermal` with `120 °C` critical protection; passive CPU frequency throttling intentionally omitted because the SoC core rail is fixed at 0.92 V), and `no-map;` isolation on `tz@ffc0000` TrustZone memory.
- **Thin Patch Queue (`patches-6.18/`)**: Minimal integration hooks (DT/Kconfig wiring, flowtable L2TP/PPTP offload, crypto/SPI-NAND glue) keeping kernel rebases lightweight.
- **Modular Package Feed (`rtl9617c-packages`)**: Companion userspace daemons, out-of-tree kmods (`rtl9617c-pe`, `rtl9617c-wfo`, `rtl9617c-fxs`, `rtl9617c-dpi`, `openwrt-fttr`), and LuCI apps live in [crysister/rtl9617c-packages](https://github.com/crysister/rtl9617c-packages).
- **Optional Community Add-ons Feed (`rtl9617c_toys`)**: Lightweight, opt-in LuCI widgets and overview enhancements (e.g. `luci-app-rtl9617c-status-temp`, zero `feeds/luci` patches) live in [crysister/rtl9617c-toys](https://github.com/crysister/rtl9617c-toys).

## Build Prerequisites

In addition to standard OpenWrt / ImmortalWrt build dependencies:

- **LLVM/Clang MIPS toolchain** (`clang`, `ld.lld`, `llvm-objcopy`, `llvm-objdump`, `python3`, e.g., `clang-18 lld-18 llvm-18`): required to compile the bare-metal Taroko MIPS Packet Engine firmwares (`pe-offload.bin` and `pe-radio.bin`) strictly from source.
- **Rust toolchain**: OpenWrt `rust/host` (or host `cargo` with `aarch64-unknown-linux-musl`) for `rtl9617c-pon-control` (OMCI) and `openwrt-fttr`.

## Quick Build

```sh
./scripts/feeds update -a
./scripts/feeds install -a

make menuconfig
# Target System: Realtek Taurus
# Target Profile: select your exact board variant
# Select desired LuCI apps (luci-app-rtl9617c-pon, -pe, -qos-v2, -iptv-v2, -fxs, luci-app-fttr, etc.)
# Optional toys (unselected by default): LuCI -> Applications -> luci-app-rtl9617c-status-temp, etc.

make -j$(nproc)
```

## Experimental CPU frequencies (opt-in)

In the manual builder, enable **cpu_oc** for a single profile or `all`.
Leave the PON LuCI app selected for the trial controls. For a local build,
after initializing the rtl9617c feed submodules and before building packages:

```sh
git -C feeds/rtl9617c/luci-app-rtl9617c-pon apply "$PWD/.github/patches/taurus-cpu-trial.patch"
make TAURUS_CPU_OC=1 -j"$(nproc)"
```

The build flag adds 1250 through 1600 MHz in 50 MHz steps to the
CPU frequency table. TYFCA1 keeps its own 1050 MHz ceiling because higher
rates have caused hard lockups on RTL9607DM. Default builds retain the
original OPP tables. Neither mode changes voltage, boot straps or the
first-boot policy.

Under **System → CPU Frequency**, choose a fixed frequency above the board
recommendation and try it before saving. A trial lasts until you restore
the saved policy, reapply settings or reboot. **Save & Apply** makes the
selection persistent after confirmation. There is no automatic rollback.
A fixed clock that survives a short trial may still fail under load.

These are experimental clock settings on a fixed rail. Dynamic governors
can reach the configured maximum without a manual trial, and performance mode
can select it immediately. LuCI warns before saving either policy above
the board recommendation. This warning does not enforce a trial.
Instability can cause crashes, data loss or a boot loop after saving. Keep a recovery image and a way to reset the
configuration before testing.

## Flashing & Recovery

Each device builds two FIT images under `bin/targets/taurus/generic/`:

- `*-initramfs-recovery.itb`: RAM-bootable recovery image (load via U-Boot TFTP `bootm`).
- `*-squashfs-sysupgrade.itb`: Production FIT sysupgrade image with `fitblk` metadata verification (`sysupgrade -T <image.itb>` before flashing).

> **Board-ID safety**: Every profile enforces its own `SUPPORTED_DEVICES` identifier (PT1500-H10 and PT1500-H01 are kept distinct). Always verify `cat /tmp/sysinfo/board_name` matches the image profile before running `sysupgrade`.
