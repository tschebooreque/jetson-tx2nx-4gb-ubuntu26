#!/bin/sh
# Jetson TX2 NX USB device mode (as NVIDIA's l4t-usb-device-mode): RNDIS + ECM network and an ACM
# serial console on the OTG port, 0955:7020. systemd-networkd bridges rndis0/usb0 into l4tbr0
# (192.168.55.1/24) and hands the host 192.168.55.100 by DHCP.
set -e
G=/sys/kernel/config/usb_gadget/l4t
case "${1:-start}" in
stop)
    [ -d $G ] || exit 0
    echo "" > $G/UDC 2>/dev/null || true
    rm -f $G/os_desc/c.1 $G/configs/c.1/rndis.usb0 $G/configs/c.1/ecm.usb0 $G/configs/c.1/acm.GS0
    rmdir $G/configs/c.1/strings/0x409 $G/configs/c.1 $G/functions/rndis.usb0 $G/functions/ecm.usb0 \
        $G/functions/acm.GS0 $G/strings/0x409 $G
    exit 0 ;;
esac
[ -d $G ] && exit 0
mountpoint -q /sys/kernel/config || mount -t configfs none /sys/kernel/config
mkdir $G; cd $G
echo 0x0955 > idVendor; echo 0x7020 > idProduct; echo 0x0001 > bcdDevice; echo 0x0200 > bcdUSB
echo 0xEF > bDeviceClass; echo 0x02 > bDeviceSubClass; echo 0x01 > bDeviceProtocol
mkdir strings/0x409
tr -d '\0' < /proc/device-tree/serial-number > strings/0x409/serialnumber 2>/dev/null || echo 0 > strings/0x409/serialnumber
echo NVIDIA > strings/0x409/manufacturer; echo "Linux for Tegra" > strings/0x409/product
mkdir -p configs/c.1/strings/0x409; echo "RNDIS+ECM+ACM" > configs/c.1/strings/0x409/configuration
echo 500 > configs/c.1/MaxPower
mkdir functions/rndis.usb0 functions/ecm.usb0 functions/acm.GS0
# Fixed MACs from the module serial: the host keeps one interface name and one DHCP lease.
h=$(sha256sum strings/0x409/serialnumber | cut -c1-8 | sed 's/../&:/g; s/:$//')
echo "02:$h:01" > functions/rndis.usb0/dev_addr; echo "06:$h:01" > functions/rndis.usb0/host_addr
echo "02:$h:02" > functions/ecm.usb0/dev_addr;   echo "06:$h:02" > functions/ecm.usb0/host_addr
echo 1 > os_desc/use; echo 0xcd > os_desc/b_vendor_code; echo MSFT100 > os_desc/qw_sign
echo RNDIS > functions/rndis.usb0/os_desc/interface.rndis/compatible_id
echo 5162001 > functions/rndis.usb0/os_desc/interface.rndis/sub_compatible_id
ln -s configs/c.1 os_desc/
ln -s functions/rndis.usb0 configs/c.1/; ln -s functions/ecm.usb0 configs/c.1/; ln -s functions/acm.GS0 configs/c.1/
ls /sys/class/udc | head -n 1 > UDC
