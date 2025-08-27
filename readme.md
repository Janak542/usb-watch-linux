# USB Watch

![License](https://img.shields.io/badge/license-GPL--3.0-blue)
![Linux](https://img.shields.io/badge/Platform-Linux-green)

**USB Watch** is a Linux-based tool to monitor USB device events in real-time. It captures every USB device plug/unplug event and prints **full device information** including:

- Vendor ID (VID)  
- Product ID (PID)  
- Bus number  
- Device number  
- Device speed  
- Manufacturer  
- Product name  
- Serial number  

It uses a **custom Linux kernel module** to capture USB events and a **Python daemon** to stream events via `/dev/usb_events`.

---

## Features

- Real-time monitoring of all USB add/remove events
- Captures full USB device details
- Runs automatically at system startup using `systemd`
- Easy installation and uninstallation with a single command
- Logs events to `/daemon/logs/service.log`

---

## Folder Structure

```
usb-watch/
│
├─ kernel/              # Kernel module source
│   └─ usb_events.c
├─ daemon/              # Python daemon to read events
│   └─ usb_daemon.py
├─ logs/                # Logs directory (created by installer)
├─ usb-watch.sh         # Unified installer/uninstaller script
├─ README.md
└─ db/                  # Optional: SQLite database folder for future enhancements
```

---

## Installation

1. Clone the repository:

```bash
git clone https://github.com/<yourusername>/usb-watch.git
cd usb-watch
```

2. Make the script executable:

```bash
chmod +x usb-watch.sh
```

3. Install USB Watch:

```bash
./usb-watch.sh install
```

- What this does:
  - Builds and loads the kernel module
  - Creates `/dev/usb_events`
  - Starts the Python daemon
  - Enables auto-start at boot

---

## Usage

### Monitor events

- Real-time event monitoring:

```bash
sudo cat /dev/usb_events
```

- Or check logs:

```bash
tail -f daemon/logs/service.log
```

### Manage the daemon

| Command                      | Description                             |
|-------------------------------|-----------------------------------------|
| `./usb-watch.sh start`        | Start the daemon manually               |
| `./usb-watch.sh stop`         | Stop the daemon                         |
| `./usb-watch.sh status`       | Check daemon status                      |
| `./usb-watch.sh uninstall`    | Stop daemon, remove module & logs       |

---

## Uninstallation

```bash
./usb-watch.sh uninstall
```

- Stops the daemon
- Removes systemd service
- Unloads the kernel module
- Deletes logs

---

## Notes

- Kernel module must match your system kernel headers.  
- Requires **root privileges** for kernel module loading and systemd service management.  
- Tested on Ubuntu 22.04 / Linux kernel 6.x.  
- Future enhancements may include:
  - SQLite database logging
  - Web dashboard for USB event history  

---

## License

This project is licensed under the **GPL-3.0 License**.

---

## Author

**Janak Vaghela**

