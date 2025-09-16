#!/usr/bin/env bash
set -euo pipefail

WEBROOT="${1:-/var/www/dashboard}"

echo "Using webroot: ${WEBROOT}"

# Ensure logs dir
sudo mkdir -p /var/log/lighttpd
sudo chown www-data:www-data /var/log/lighttpd || true

# Backup configs
STAMP=$(date +%F-%H%M%S)
sudo mkdir -p "/etc/lighttpd/backup-${STAMP}"
sudo cp -a /etc/lighttpd/* "/etc/lighttpd/backup-${STAMP}/" || true

# Install PHP-FPM if missing
if ! systemctl list-unit-files | grep -q 'php[0-9]\+\.[0-9]\+-fpm\.service'; then
  sudo apt-get update
  sudo apt-get install -y php-fpm
fi

CONF="$(ls /etc/php/*/fpm/pool.d/www.conf | head -n1)"
PHPVER="$(basename "$(dirname "$(dirname "$CONF")")")"
UNIT="php${PHPVER}-fpm"

# Force TCP listener 127.0.0.1:9000
sudo sed -i 's|^;*\s*listen\s*=.*|listen = 127.0.0.1:9000|' "$CONF"
sudo sed -i 's|^;*\s*user\s*=.*|user = www-data|' "$CONF"
sudo sed -i 's|^;*\s*group\s*=.*|group = www-data|' "$CONF"
sudo systemctl enable --now "$UNIT"
sudo systemctl restart "$UNIT"

# Ensure fastcgi module is available (package name varies)
if [ ! -f /usr/lib/lighttpd/mod_fastcgi.so ] && [ ! -f /usr/lib/aarch64-linux-gnu/lighttpd/mod_fastcgi.so ]; then
  sudo apt-get install -y lighttpd-modules-fastcgi || sudo apt-get install -y lighttpd-mod-fastcgi || true
fi

# Disable snippet includes to avoid duplicates
if [ -d /etc/lighttpd/conf-enabled ]; then
  sudo mv /etc/lighttpd/conf-enabled "/etc/lighttpd/conf-enabled.disabled-${STAMP}"
fi

# Minimal, conflict-free config
sudo tee /etc/lighttpd/lighttpd.conf >/dev/null <<EOF
server.modules = (
  "mod_indexfile",
  "mod_access",
  "mod_alias",
  "mod_redirect",
  "mod_fastcgi",
  "mod_accesslog"
)

server.document-root = "${WEBROOT}"
server.errorlog      = "/var/log/lighttpd/error.log"
accesslog.filename   = "/var/log/lighttpd/access.log"

server.port          = 80
server.bind          = "0.0.0.0"
\$SERVER["socket"] == "[::]:80" { }

index-file.names     = ("index.php", "index.html", "index.htm")
url.access-deny      = ("~", ".inc")
static-file.exclude-extensions = (".php", ".pl", ".fcgi")

fastcgi.server = ( ".php" => ((
  "host" => "127.0.0.1",
  "port" => "9000",
  "broken-scriptfilename" => "enable"
)) )
EOF

sudo chown -R www-data:www-data "${WEBROOT}" || true
sudo find "${WEBROOT}" -type d -exec chmod 755 {} \; || true
sudo find "${WEBROOT}" -type f -exec chmod 644 {} \; || true

sudo lighttpd -tt -f /etc/lighttpd/lighttpd.conf
sudo systemctl reset-failed lighttpd || true
sudo systemctl restart lighttpd
sudo systemctl status lighttpd --no-pager
