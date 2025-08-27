savedcmd_/home/janak/usb-watch/kernel/usb_events.mod := printf '%s\n'   usb_events.o | awk '!x[$$0]++ { print("/home/janak/usb-watch/kernel/"$$0) }' > /home/janak/usb-watch/kernel/usb_events.mod
