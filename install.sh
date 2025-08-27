#!/bin/bash
set -e

PROJECT_DIR="$(pwd)"
KERNEL_DIR="$PROJECT_DIR/kernel"
DAEMON_DIR="$PROJECT_DIR/daemon"
SERVICE_FILE="/etc/systemd/system/usb-daemon.service"

echo "=== USB Watch Installer ==="

# Step 0: Stop daemon if already running
if systemctl is-active --quiet usb-daemon.service; then
    echo "[0/5] Stopping existing usb-daemon.service..."
    sudo systemctl stop usb-daemon.service
fi

# Step 1: Build and install kernel module
echo "[1/5] Building kernel module..."
cd "$KERNEL_DIR"
make clean
make
# Remove old module if loaded
sudo rmmod usb_events || true
# Load new module
sudo insmod usb_events.ko

# Step 2: Ensure logs directory exists
echo "[2/5] Creating logs directory..."
mkdir -p "$DAEMON_DIR/logs"
chmod 777 "$DAEMON_DIR/logs"

# Step 3: Create systemd service file
echo "[3/5] Installing systemd service..."
sudo bash -c "cat > $SERVICE_FILE" <<EOF
[Unit]
Description=USB Watch Daemon
After=network.target

[Service]
ExecStart=/usr/bin/python3 $DAEMON_DIR/usb_daemon.py
WorkingDirectory=$DAEMON_DIR
StandardOutput=append:$DAEMON_DIR/logs/service.log
StandardError=append:$DAEMON_DIR/logs/service_error.log
Restart=always
User=$USER
Group=$USER

[Install]
WantedBy=multi-user.target
EOF

# Step 4: Enable and start daemon
echo "[4/5] Enabling and starting usb-daemon.service..."
sudo systemctl daemon-reload
sudo systemctl enable usb-daemon.service
sudo systemctl restart usb-daemon.service

echo "[5/5] Installation complete!"
echo "Check events: sudo cat /dev/usb_events or tail -f $DAEMON_DIR/logs/service.log"
