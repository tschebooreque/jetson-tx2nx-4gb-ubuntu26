#!/bin/bash
# TX2 NX, root: install USB device mode from this folder; removes the scratch gadget first.
set -e
cd "$(dirname "$0")"
G=/sys/kernel/config/usb_gadget/l4t
if [ -d $G ]; then
  for i in rndis0 usb0; do ip link set $i nomaster 2>/dev/null || true; done
  ip link del l4tbr0 2>/dev/null || true
  sh ./tx2nx-usb-gadget.sh stop
fi
install -m 755 tx2nx-usb-gadget.sh /usr/local/sbin/
install -m 644 tx2nx-usb-gadget.service /etc/systemd/system/
install -m 644 25-l4tbr0.netdev 25-l4tbr0.network 25-l4t-usb.network /etc/systemd/network/
systemctl daemon-reload
systemctl enable --now tx2nx-usb-gadget.service
systemctl restart systemd-networkd
sleep 5
cat /sys/class/udc/*/state; networkctl list --no-legend | grep -E "l4tbr0|rndis0|usb0"; ip -br addr show l4tbr0
