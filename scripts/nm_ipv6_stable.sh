#!/usr/bin/env bash
set -euo pipefail

TOKEN=""
WEB_IF=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --token) TOKEN="${2:-}"; shift 2;;
    --iface) WEB_IF="${2:-}"; shift 2;;
    -h|--help)
      cat <<'EOF'
Usage: nm_ipv6_stable.sh [--token ::XX] [--iface wlan0]

Configures NetworkManager to:
  - accept Router Advertisements (SLAAC)
  - generate a stable IPv6 address per prefix (RFC7217)
  - disable temporary privacy addresses (one stable GUA)
Optionally pins the IID token (last 64 bits), e.g. --token ::25

EOF
      exit 0;;
    *) echo "Unknown arg: $1" >&2; exit 1;;
  esac
done

# Detect Wi-Fi interface if not provided
IF="${WEB_IF}"
if [[ -z "${IF}" ]]; then
  IF="$(nmcli -t -f DEVICE,TYPE device status 2>/dev/null | awk -F: '$2=="wifi"{print $1;exit}')"
fi
if [[ -z "${IF}" ]]; then
  IF="$(iw dev 2>/dev/null | awk '$1=="Interface"{print $2;exit}')"
fi
if [[ -z "${IF}" ]]; then
  IF="$(ip -o link show | awk -F': ' '$2 ~ /^wl/{print $2;exit}')"
fi
if [[ -z "${IF}" ]]; then
  echo "Could not determine Wi-Fi interface. Use --iface <ifname>." >&2
  exit 2
fi

# Find the active connection attached to IF
CONN="$(nmcli -t -f NAME,DEVICE con show --active | awk -F: -v IF="$IF" '$2==IF{print $1;exit}')"
if [[ -z "${CONN}" ]]; then
  # try any profile bound to IF
  CONN="$(nmcli -t -f NAME,DEVICE con show | awk -F: -v IF="$IF" '$2==IF{print $1;exit}')"
fi
if [[ -z "${CONN}" ]]; then
  echo "No NetworkManager connection profile found for ${IF}." >&2
  echo "Connect to a Wi‑Fi network first via: nmcli dev wifi connect \"SSID\" password \"PASS\" ifname ${IF}" >&2
  exit 3
fi

echo "Interface: ${IF}"
echo "Connection: ${CONN}"

# Apply NM settings for stable SLAAC
sudo nmcli con modify "${CONN}" \
  ipv6.method auto \
  ipv6.addr-gen-mode stable-privacy \
  ipv6.ip6-privacy 0

if [[ -n "${TOKEN}" ]]; then
  sudo nmcli con modify "${CONN}" ipv6.token "${TOKEN}"
fi

# Bounce the connection to re-generate address
sudo nmcli con down "${CONN}" || true
sleep 1
sudo nmcli con up "${CONN}"

echo "IPv6 addresses on ${IF}:"
ip -6 addr show dev "${IF}" | sed 's/^/  /'

echo "Routes:"
ip -6 route show | sed 's/^/  /'
