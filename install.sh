#!/bin/bash
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
    echo "Run as root: sudo bash install.sh" >&2
    exit 1
fi

echo "==> Checking dependencies..."
if ! command -v nvidia-smi &>/dev/null; then
    echo "Warning: nvidia-smi not found. GPU temperature monitoring disabled."
fi
if ! ls /sys/class/hwmon/hwmon*/name 2>/dev/null | xargs grep -l dell_smm &>/dev/null; then
    echo "Error: dell_smm_hwmon driver not loaded. Try: modprobe dell_smm_hwmon" >&2
    exit 1
fi

echo "==> Installing fan control script..."
install -m 755 src/dell-fan-control /usr/local/bin/dell-fan-control

echo "==> Installing systemd service..."
install -m 644 systemd/dell-fan-control.service /etc/systemd/system/

echo "==> Applying journald log limits..."
if ! grep -q "SystemMaxUse" /etc/systemd/journald.conf; then
    cat >> /etc/systemd/journald.conf << 'EOF'

# Added by dell-fan-control
SystemMaxUse=200M
SystemMaxFileSize=20M
SystemMaxFiles=10
MaxRetentionSec=2month
MaxFileSec=1week
Compress=yes
EOF
    systemctl restart systemd-journald
fi

echo "==> Enabling and starting service..."
systemctl daemon-reload
systemctl enable --now dell-fan-control.service

echo ""
echo "Done. Service running:"
systemctl is-active dell-fan-control.service && echo "  dell-fan-control: active"
echo ""
echo "View logs:   journalctl -t dell-fan-control -f"
echo "Check temps: sensors"
