#!/usr/bin/env bash
set -euo pipefail
kernels=(build_dir/target-*/linux-taurus_generic/linux-6.18*/.config)
for key in BPF BPF_SYSCALL BPF_JIT CGROUP_BPF DEBUG_INFO_BTF NET_NS NET_SCHED NET_CLS_ACT NET_XGRESS FUNCTION_TRACER DYNAMIC_FTRACE PERF_EVENTS FTRACE_SYSCALLS HIST_TRIGGERS; do
  grep -Fxq "CONFIG_${key}=y" "${kernels[0]}" || { echo "Missing kernel $key"; exit 1; }
done
cd bin/targets/taurus/generic
images=(*pt1500*h01*sysupgrade.itb)
test -s "${images[0]}"
manifests=(*pt1500*h01*.manifest)
test -s "${manifests[0]}"
list=$(mktemp)
awk '{print $1}' "${manifests[0]}" > "$list"
for pkg in perf ethtool kmod-sched-core kmod-nft-queue honk luci-app-honk kmod-sched-bpf kmod-veth v2ray-geoip v2ray-geosite dnsmasq-full luci-compat luci-lua-runtime ucode-mod-lua lua coreutils-stat rtl9617c-pon-control rtl9617c-pe-offload; do
  grep -Fxq "$pkg" "$list" || { echo "Missing $pkg"; exit 1; }
done
if grep -E '^(luci-app-passwall2|luci-i18n-passwall2-zh-cn|xray-core|v2ray-plugin|geoview|haproxy|chinadns-ng|shadowsocks-rust-sslocal|shadowsocksr-libev-ssr-local|shadowsocksr-libev-ssr-redir|simple-obfs-client|tcping|dnsmasq|omcproxy|rtp2httpd)$|rtl9617c-(qos|iptv|fxs)|zerotier|frpc' "$list"; then
  echo "Unexpected package above"
  exit 1
fi
