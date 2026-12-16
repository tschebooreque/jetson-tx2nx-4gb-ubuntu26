#!/bin/bash
# TX2 NX, root: re-enable screen blanking/DPMS (16.12: owner saw HDMI come back after xset dpms force off/on
# twice on u26p1). Undo: restore the .before-dpms files listed below.
set -e
L=/etc/lightdm/lightdm.conf.d/60-tx2nx-gpu.conf
N=/etc/X11/tx2nx-xorg.conf.d/10-no-dpms.conf
cp -a $L $L.before-dpms
[ -f $N ] && mv $N /etc/X11/10-no-dpms.conf.before-dpms
cat > /usr/local/sbin/tx2nx-x-dpms <<'X'
#!/bin/sh
# TX2 NX: blank and power the monitor down after 10 minutes idle (HDMI wakes correctly since kernel #11 / DT p1).
xset s 600 600 +dpms dpms 0 0 600
exit 0
X
chmod 755 /usr/local/sbin/tx2nx-x-dpms
sed -i 's|/usr/local/sbin/tx2nx-x-noblank|/usr/local/sbin/tx2nx-x-dpms|g' $L
grep -n "setup-script" $L
# apply now to the running greeter/session
env DISPLAY=:0 XAUTHORITY=/var/run/lightdm/root/:0 /usr/local/sbin/tx2nx-x-dpms
env DISPLAY=:0 XAUTHORITY=/var/run/lightdm/root/:0 xset q | grep -A3 -E "Screen Saver|DPMS"
