#!/bin/bash
# TX2 NX, root: jetson-stats (jtop) from a venv in /opt/jetson-stats, service + commands in /usr/local/bin.
set -e
V=/opt/jetson-stats
for c in jtop jetson_config jetson_release jetson_swap; do ln -sf $V/bin/$c /usr/local/bin/$c; done
sed "s#^ExecStart=.*#ExecStart=$V/bin/jtop --force#" $V/share/jetson_stats/jtop.service > /etc/systemd/system/jtop.service
getent group jtop >/dev/null || groupadd --system jtop
usermod -aG jtop nvidia
systemctl daemon-reload
systemctl enable --now jtop.service
sleep 8
systemctl is-active jtop.service
journalctl -u jtop -b --no-pager | tail -5
