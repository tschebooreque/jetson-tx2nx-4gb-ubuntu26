#!/bin/bash
# TX2 NX, root: Whisker menu instead of the Applications menu; Super opens it (type to search),
# Super+Space opens the application finder. System defaults (new users) and the nvidia user's session.
set -e
P=/etc/xdg/xfce4/panel/default.xml
K=/etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfce4-keyboard-shortcuts.xml
[ -f $P.orig ] || cp -a $P $P.orig
[ -f $K.orig ] || cp -a $K $K.orig
sed -i 's/value="applicationsmenu"/value="whiskermenu"/' $P
python3 - "$K" <<'PY'
import sys, xml.etree.ElementTree as ET
p=sys.argv[1]; t=ET.parse(p); r=t.getroot()
for sect in ("default","custom"):
    cmds=r.find("property[@name='commands']")
    s=cmds.find("property[@name='%s']"%sect)
    if s is None: continue
    for k,v in (("Super_L","xfce4-popup-whiskermenu"),("<Super>space","xfce4-appfinder")):
        e=s.find("property[@name='%s']"%k)
        if e is None: e=ET.SubElement(s,"property",{"name":k,"type":"string"})
        e.set("type","string"); e.set("value",v)
t.write(p,encoding="UTF-8",xml_declaration=True)
PY
grep -n "whiskermenu\|appfinder\"" $P $K | head
# The running session of nvidia, if any.
B=unix:path=/run/user/1000/bus
if [ -S /run/user/1000/bus ]; then
  q() { sudo -u nvidia DBUS_SESSION_BUS_ADDRESS=$B DISPLAY=:0 xfconf-query "$@"; }
  for id in $(q -c xfce4-panel -p /plugins -l -v | awk '$2=="applicationsmenu"{print $1}'); do q -c xfce4-panel -p $id -s whiskermenu; done
  q -c xfce4-keyboard-shortcuts -p "/commands/custom/Super_L" -n -t string -s xfce4-popup-whiskermenu 2>/dev/null || q -c xfce4-keyboard-shortcuts -p "/commands/custom/Super_L" -s xfce4-popup-whiskermenu
  q -c xfce4-keyboard-shortcuts -p "/commands/custom/<Super>space" -n -t string -s xfce4-appfinder 2>/dev/null || q -c xfce4-keyboard-shortcuts -p "/commands/custom/<Super>space" -s xfce4-appfinder
  sudo -u nvidia DBUS_SESSION_BUS_ADDRESS=$B DISPLAY=:0 XAUTHORITY=/home/nvidia/.Xauthority xfce4-panel -r
  sleep 5
  q -c xfce4-panel -p /plugins -l -v | grep -E "plugin-1 "
  q -c xfce4-keyboard-shortcuts -l -v | grep -E "Super_L|<Super>space"
fi
