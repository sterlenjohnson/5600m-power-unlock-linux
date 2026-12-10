#!/bin/bash
# t2-zonepower fix installer (run with sudo): sudo ~/t2-zone-fix/install.sh
# Diagnosis (2026-12-10): upstream macsmc-* drivers in the 7.2.15+ .t2 kernels claim
# APP0001:00 at boot; the DKMS t2smc (same ACPI match, same source as installed - no
# rebuild needed) is orphaned and never registers the "t2smc" hwmon / smc_plimit_raw.
# Fix: blacklist the upstream macsmc modules, autoload t2smc, patched daemon + drop-in.
set -euo pipefail
KIT="$(cd "$(dirname "$0")" && pwd)"

systemctl stop t2-zonepower || true
install -m 0644 "$KIT/99-blacklist-macsmc-upstream.conf" /etc/modprobe.d/99-blacklist-macsmc-upstream.conf
install -m 0644 "$KIT/modules-load-t2smc.conf" /etc/modules-load.d/t2smc.conf
install -m 0755 "$KIT/t2-zone-power.patched" /usr/local/sbin/t2-zone-power
install -D -m 0644 "$KIT/10-boot-order.conf" /etc/systemd/system/t2-zonepower.service.d/10-boot-order.conf
systemctl daemon-reload

echo "Installed. Now reboot:  sudo reboot"
echo "After reboot verify:"
echo "  journalctl -b 0 | grep 't2smc APP0001'        # expect 'initialized: keys=... PLimit data version 3'"
echo "  cat /sys/class/hwmon/hwmon*/name              # expect a 't2smc' hwmon"
echo "  cat /sys/class/hwmon/hwmon*/smc_plimit_raw    # expect PLimit words"
echo "  systemctl status t2-zonepower                 # expect active (fixed-40 mode via 10-mode.conf)"
echo "  cat /sys/class/drm/card2/device/hwmon/hwmon*/power1_cap   # expect 40000000"
echo "  lact cli -g 0 power-limit get                 # expect range back / 40W held"
