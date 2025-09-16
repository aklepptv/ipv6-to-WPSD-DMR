# WPSD IPv6 Shareable Kit (v1)

Turn-key scripts and a dashboard widget to enable, stabilize, and display IPv6 on WPSD/Pi-Star systems
(Raspberry Pi OS Bookworm; kernel 6.1.x; NetworkManager; lighttpd + PHP-FPM).

## What’s inside
- **scripts/nm_ipv6_stable.sh** — Use NetworkManager to accept RAs (SLAAC) and generate a *stable* IPv6 (RFC7217).
- **scripts/sysctl_ipv6_stable.sh** — Kernel-level RFC7217 knobs + stable secret (optional alternative).
- **scripts/lighttpd_minimal_reset.sh** — Minimal, conflict-free lighttpd + PHP-FPM config.
- **scripts/deploy_ip_widget.sh** — Installs the IPv6 dashboard widget (IPv4 + IPv6 + default v6 route).
- **scripts/ipv6_health.sh** — One-command IPv6 health check.
- **src/ip_addresses.php** — Drop-in widget for `/var/www/dashboard/include/`.
- **examples/revert_lighttpd.sh** — Restore backup of lighttpd conf if needed.

## Quick start (recommended path)
```bash
# 0) copy this folder to the device; cd into it
cd wpsd-ipv6-shareable-kit-v1

# 1) make IPv6 stable via NetworkManager (keeps RA/SLAAC; stable address per prefix)
sudo ./scripts/nm_ipv6_stable.sh

# (optional) pin a specific IID host token (address suffix), e.g. ::25
sudo ./scripts/nm_ipv6_stable.sh --token ::25

# 2) fix lighttpd to a minimal, stable config (only if your lighttpd is failing)
sudo ./scripts/lighttpd_minimal_reset.sh

# 3) deploy the IPv6 widget to the WPSD dashboard at /var/www/dashboard
sudo ./scripts/deploy_ip_widget.sh

# 4) verify
./scripts/ipv6_health.sh
```

### Notes
- The NM method (script **nm_ipv6_stable.sh**) is recommended over raw sysctl.
- The **sysctl_ipv6_stable.sh** script is provided for environments without NetworkManager.
- Tested on Raspberry Pi OS Bookworm with kernel `6.1.0-rpi7-rpi-v8` and NetworkManager.
- If your dashboard lives somewhere else, pass `--webroot /path` to `deploy_ip_widget.sh`.

## License
MIT
