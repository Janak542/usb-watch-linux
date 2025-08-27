#!/usr/bin/env python3
import os
import time
import datetime

DEVICE_PATH = "/dev/usb_events"
LOG_DIR = os.path.join(os.path.dirname(__file__), "logs")
LOG_FILE = os.path.join(LOG_DIR, "usb.log")

def ensure_log_dir():
    if not os.path.exists(LOG_DIR):
        os.makedirs(LOG_DIR)

def log_event(event: str):
    """Write event with timestamp to log file"""
    timestamp = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    line = f"[{timestamp}] {event.strip()}"
    print(line)  # show in console
    with open(LOG_FILE, "a") as f:
        f.write(line + "\n")

def main():
    ensure_log_dir()

    if not os.path.exists(DEVICE_PATH):
        print(f"Error: {DEVICE_PATH} does not exist. Is the kernel module loaded?")
        return

    print("usb_daemon: Listening for USB events... (Ctrl+C to stop)")

    try:
        with open(DEVICE_PATH, "r") as dev:
            while True:
                event = dev.readline()
                if event:
                    log_event(event)
                else:
                    # Sleep a bit to avoid busy loop if no data
                    time.sleep(0.1)
    except KeyboardInterrupt:
        print("\nusb_daemon: Stopped by user")

if __name__ == "__main__":
    main()
