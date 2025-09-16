#!/usr/bin/env bash
set -euo pipefail
# Revert lighttpd from the newest backup
LATEST="$(ls -1d /etc/lighttpd/backup-* 2>/dev/null | tail -n1 || true)"
if [[ -z "$LATEST" ]]; then
  echo "No backup folder found in /etc/lighttpd/." >&2
  exit 1
fi
echo "Restoring from: $LATEST"
sudo rsync -a "$LATEST/" /etc/lighttpd/
sudo systemctl restart lighttpd
sudo systemctl status lighttpd --no-pager
