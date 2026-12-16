#!/bin/bash
# On the TX2 NX as root: LightDM starts X 1.20 (tx2nx-l4t-x11) with NVIDIA's driver; Xfce session.
set -euo pipefail
install -d -m 0755 /etc/lightdm/lightdm.conf.d /etc/X11/tx2nx-xorg.conf.d
install -d -m 0755 -o lightdm -g lightdm /var/lib/lightdm/data
cat > /etc/lightdm/lightdm.conf.d/60-tx2nx-gpu.conf <<'X'
# TX2 NX GPU desktop: X server 1.20 with NVIDIA's X driver (tx2nx-l4t-x11).
# Remove this file to disable the NVIDIA X server.
[LightDM]
logind-check-graphical=false
[Seat:*]
allow-guest=false
xserver-command=/usr/lib/tx2nx-xorg/Xorg -nolisten tcp -modulepath /usr/lib/tx2nx-xorg/modules -config /etc/X11/tx2nx-xorg.conf -configdir /etc/X11/tx2nx-xorg.conf.d
greeter-session=lightdm-gtk-greeter
user-session=xfce
greeter-hide-users=false
X
printf '[greeter]\ntheme-name=Yaru-dark\nicon-theme-name=Yaru\nfont-name=Ubuntu 11\nclock-format=%%a %%d %%b, %%H:%%M\n' > /etc/lightdm/lightdm-gtk-greeter.conf
X=/etc/xdg/xfce4/xfconf/xfce-perchannel-xml; install -d -m 0755 $X
cat > $X/xfwm4.xml <<'X'
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfwm4" version="1.0">
  <property name="general" type="empty">
    <property name="use_compositing" type="bool" value="false"/>
    <property name="theme" type="string" value="Yaru"/>
  </property>
</channel>
X
ls -la /usr/lib/xorg/Xorg 2>&1 | head -1 || true
ldconfig -p | grep -E "libGLX_nvidia|libEGL_nvidia|libcuda.so.1 " | head
for l in /usr/lib/tx2nx-xorg/modules/drivers/nvidia_drv.so /usr/lib/tx2nx-xorg/modules/extensions/libglxserver_nvidia.so /usr/lib/tx2nx-xorg/modules/input/libinput_drv.so /usr/lib/aarch64-linux-gnu/tegra/libGLX_nvidia.so.0; do ldd $l | grep "not found" && echo "MISSING in $l" || true; done
id nvidia
systemctl set-default graphical.target
systemctl restart lightdm; sleep 15
systemctl is-active lightdm; pgrep -a Xorg | cut -c1-100
grep -E "\(EE\)|NVIDIA\(0\): Setting mode|connected" /var/log/lightdm/x-0.log | head
