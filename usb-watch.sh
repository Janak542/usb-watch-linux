#!/bin/bash
set -e

PROJECT_DIR="$(pwd)"
KERNEL_DIR="$PROJECT_DIR/kernel"
DAEMON_DIR="$PROJECT_DIR/daemon"
SERVICE_FILE="/etc/systemd/system/usb-daemon.service"

usage() {
    echo "Usage: $0 {install|uninstall|start|stop|status}"
}

# Check argument
if [ $# -lt 1 ]; then
    usage
    exit 1
fi

ACTION=$1

case "$ACTION" in

install)
    echo "=== Installing USB Watch ==="

    # Stop daemon if running
    if systemctl is-active --quiet usb-daemon.service; then
        echo "[0/5] Stopping existing daemon..."
        sudo systemctl stop usb-daemon.service
    fi

    # Build kernel module
    echo "[1/5] Building kernel module..."
    cd "$KERNEL_DIR"
    make clean
    make
    sudo rmmod usb_events || true
    sudo insmod usb_events.ko

    # Setup logs
    echo "[2/5] Creating logs directory..."
    mkdir -p "$DAEMON_DIR/logs"
    chmod 777 "$DAEMON_DIR/logs"

    # Create systemd service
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

    # Enable and start
    echo "[4/5] Enabling and starting daemon..."
    sudo systemctl daemon-reload
    sudo systemctl enable usb-daemon.service
    sudo systemctl restart usb-daemon.service

    echo "[5/5] Installation complete!"
    ;;

uninstall)
    echo "=== Uninstalling USB Watch ==="
    if systemctl is-active --quiet usb-daemon.service; then
        echo "[1/4] Stopping daemon..."
        sudo systemctl stop usb-daemon.service
    fi
    sudo systemctl disable usb-daemon.service || true
    echo "[2/4] Removing systemd service..."
    sudo rm -f "$SERVICE_FILE"
    sudo systemctl daemon-reload
    echo "[3/4] Unloading kernel module..."
    sudo rmmod usb_events || true
    echo "[4/4] Cleaning logs..."
    rm -rf "$DAEMON_DIR/logs"
    echo "✅ USB Watch uninstalled successfully!"
    ;;

start)
    echo "Starting USB Watch daemon..."
    sudo systemctl start usb-daemon.service
    ;;

stop)
    echo "Stopping USB Watch daemon..."
    sudo systemctl stop usb-daemon.service
    ;;

status)
    echo "USB Watch daemon status:"
    systemctl status usb-daemon.service
    ;;

*)
    usage
    exit 1
    ;;
esac
