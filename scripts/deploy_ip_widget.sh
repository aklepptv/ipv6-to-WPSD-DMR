#!/usr/bin/env bash
set -euo pipefail

WEBROOT="/var/www/dashboard"
PKG_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
INCLUDE_DIR="${WEBROOT}/include"
SRC="${PKG_DIR}/src/ip_addresses.php"
INDEX="${WEBROOT}/index.php"

# Parse args
while [[ $# -gt 0 ]]; do
  case "$1" in
    --webroot) WEBROOT="$2"; shift 2;;
    -h|--help)
      cat <<EOF
Usage: deploy_ip_widget.sh [--webroot /var/www/dashboard]

Copies ip_addresses.php into the dashboard include directory and ensures the dashboard
loads and renders the IPv6 widget.

EOF
      exit 0;;
    *) echo "Unknown arg: $1" >&2; exit 1;;
  esac
done

INCLUDE_DIR="${WEBROOT}/include"
INDEX="${WEBROOT}/index.php"

if [[ ! -f "${SRC}" ]]; then
  echo "Source widget not found: ${SRC}" >&2
  exit 1
fi
if [[ ! -f "${INDEX}" ]]; then
  echo "Dashboard index not found: ${INDEX}" >&2
  exit 2
fi

sudo mkdir -p "${INCLUDE_DIR}"
sudo cp -f "${SRC}" "${INCLUDE_DIR}/ip_addresses.php"
sudo chown -R www-data:www-data "${INCLUDE_DIR}" || true

# Ensure require_once is present at top of index.php (non-destructive)
if ! sudo grep -q "include/ip_addresses.php" "${INDEX}"; then
  sudo cp "${INDEX}" "${INDEX}.bak.$(date +%s)"
  # Insert after the first '<?php'
  sudo awk 'BEGIN{done=0} {if (!done && $0 ~ /<\?php/){print; print "require_once __DIR__ . '\''/include/ip_addresses.php'\'';"; done=1; next} print}' "${INDEX}" | sudo tee "${INDEX}.tmp" >/dev/null
  sudo mv "${INDEX}.tmp" "${INDEX}"
fi

# Ensure the render call exists somewhere; append near end if missing
if ! sudo grep -q "wpsd_render_ip_widget" "${INDEX}"; then
  cat <<'EOF' | sudo tee -a "${INDEX}" >/dev/null

<?php if (function_exists('wpsd_render_ip_widget')) { wpsd_render_ip_widget(); } ?>
EOF
fi

echo "Widget deployed to ${INCLUDE_DIR}/ip_addresses.php and hooked into index.php"
