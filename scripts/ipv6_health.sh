#!/usr/bin/env bash
set -euo pipefail

# Detect wifi iface
IF="$(nmcli -t -f DEVICE,TYPE device status 2>/dev/null | awk -F: '$2=="wifi"{print $1;exit}')"
[[ -z "$IF" ]] && IF="$(iw dev 2>/dev/null | awk '$1=="Interface"{print $2;exit}')"
[[ -z "$IF" ]] && IF="$(ip -o link show | awk -F': ' '$2 ~ /^wl/{print $2;exit}')"

echo "== IPv6 Health =="
echo "Interface     : ${IF:-<unknown>}"
echo
echo "-- NetworkManager --"
if nmcli -v >/dev/null 2>&1; then
  CONN="$(nmcli -t -f NAME,DEVICE con show --active | awk -F: -v IF="$IF" '$2==IF{print $1;exit}')"
  echo "Active Conn   : ${CONN:-<none>}"
  if [[ -n "${CONN:-}" ]]; then
    nmcli con show "$CONN" | egrep 'ipv6.addr-gen-mode|ipv6.ip6-privacy|ipv6.token' || true
  fi
else
  echo "nmcli not present."
fi
echo
echo "-- Addresses --"
ip -6 addr show dev "${IF:-lo}" | sed 's/^/  /' || true
echo
echo "-- Routes --"
ip -6 route show | sed 's/^/  /' || true
echo
echo "-- Reachability --"
ping -6 -c2 2606:4700:4700::1111 || true
echo
echo "-- AAAA DNS --"
if command -v dig >/dev/null; then
  dig +short AAAA google.com || true
else
  getent ahosts google.com | awk '/STREAM/ && $1 ~ /:/' || true
fi
