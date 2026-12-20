#!/usr/bin/env bash
set -euo pipefail
cd bin/targets/rtl9617c/generic
images=(*pt1500*h01*sysupgrade.itb)
test -s "${images[0]}"
manifests=(*pt1500*h01*.manifest)
test -s "${manifests[0]}"
list=$(mktemp)
awk '{print $1}' "${manifests[0]}" > "$list"
for pkg in dnsmasq-full luci-app-passwall2 xray-core rtl9617c-pon-control rtl9617c-pe-offload; do
  grep -Fxq "$pkg" "$list" || { echo "Missing $pkg"; exit 1; }
done
if grep -E '^(dnsmasq|omcproxy|rtp2httpd)$|rtl9617c-(qos|iptv|fxs)|zerotier|frpc' "$list"; then
  echo "Unexpected package above"
  exit 1
fi
