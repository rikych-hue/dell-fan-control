#!/bin/bash
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
    echo "Run as root: sudo bash uninstall.sh" >&2
    exit 1
fi

echo "==> Stopping and disabling service..."
systemctl disable --now dell-fan-control.service 2>/dev/null || true

echo "==> Removing files..."
rm -f /usr/local/bin/dell-fan-control
rm -f /etc/systemd/system/dell-fan-control.service
systemctl daemon-reload

echo "==> Restoring fans to BIOS default..."
for h in /sys/class/hwmon/hwmon*; do
    [ "$(cat "$h/name" 2>/dev/null)" = "dell_smm" ] && \
        echo 128 > "$h/pwm1" && echo 128 > "$h/pwm2" && break
done

echo "Done. Fan control returned to BIOS."
