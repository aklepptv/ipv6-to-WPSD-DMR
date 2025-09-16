#!/usr/bin/env bash
set -euo pipefail

# Optional env var STABLE_SECRET can be provided as 128-bit coloned hex (no 0x)
SECRET="${STABLE_SECRET:-}"

colonize() {
  # turn 32 hex chars into coloned form aabb:ccdd:...
  local hex="$1"
  echo "$hex" | sed -E 's/(..)(..)(..)(..)(..)(..)(..)(..)(..)(..)(..)(..)(..)(..)(..)(..)/\1\2:\3\4:\5\6:\7\8:\9\10:\11\12:\13\14:\15\16/'
}

if [[ -z "${SECRET}" ]]; then
  SECRET="$(openssl rand -hex 16)"
fi
SECRET_COLONED="$(colonize "${SECRET}")"

# Ensure kernel supports knobs
if [[ ! -e /proc/sys/net/ipv6/conf/all/addr_gen_mode ]]; then
  echo "Kernel does not expose addr_gen_mode. Use NetworkManager method instead." >&2
  exit 1
fi

# Apply now (all & default to catch future ifaces)
echo 2         | sudo tee /proc/sys/net/ipv6/conf/all/addr_gen_mode >/dev/null
echo 2         | sudo tee /proc/sys/net/ipv6/conf/default/addr_gen_mode >/dev/null
echo "${SECRET_COLONED}" | sudo tee /proc/sys/net/ipv6/conf/all/stable_secret >/dev/null
echo 0         | sudo tee /proc/sys/net/ipv6/conf/all/use_tempaddr >/dev/null

# Persist
sudo tee /etc/sysctl.d/99-ipv6-stable.conf >/dev/null <<EOF
net.ipv6.conf.all.addr_gen_mode = 2
net.ipv6.conf.default.addr_gen_mode = 2
net.ipv6.conf.all.stable_secret = ${SECRET_COLONED}
net.ipv6.conf.all.use_tempaddr = 0
EOF

sudo sysctl --system

echo "Configured RFC7217 with stable_secret=${SECRET_COLONED}"
