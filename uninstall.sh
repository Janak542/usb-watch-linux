#!/bin/bash
set -e

PROJECT_DIR="$(pwd)"
KERNEL_DIR="$PROJECT_DIR/kernel"
DAEMON_DIR="$PROJECT_DIR/daemon"
SERVICE_FILE="/etc/systemd/system/usb-daemon.service"

echo "=== USB Watch Uninstaller ==="

# Step 1: Stop and disable daemon
if systemctl is-active --quiet usb-daemon.service; then
    echo "[1/4] Stopping usb-daemon.service..."
    sudo systemctl stop usb-daemon.service
fi
sudo systemctl disable usb-daemon.service || true

# Step 2: Remove systemd service file
echo "[2/4] Removing systemd service file..."
sudo rm -f "$SERVICE_FILE"
sudo systemctl daemon-reload

# Step 3: Unload kernel module
echo "[3/4] Unloading kernel module..."
sudo rmmod usb_events || true

# Step 4: Clean logs and temporary files
echo "[4/4] Cleaning logs..."
rm -rf "$DAEMON_DIR/logs"

echo "✅ USB Watch uninstalled successfully!"
