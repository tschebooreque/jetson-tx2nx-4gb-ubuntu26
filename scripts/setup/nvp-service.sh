#!/bin/bash
# TX2 NX, root: boot service for nvpmodel. Waits (up to 120 s) for the GPU devfreq node, which nvgpu
# creates late; without it nvpmodel fails ("Error opening .../17000000.gpu/available_frequencies").
set -e
cat > /etc/systemd/system/nvpmodel.service <<'X'
[Unit]
Description=nvpmodel service (TX2 NX power model)
After=systemd-modules-load.service
Before=jtop.service

[Service]
Type=oneshot
ExecStartPre=/bin/sh -c 'for i in $(seq 120); do [ -e /sys/class/devfreq/17000000.gpu/available_frequencies ] && exit 0; sleep 1; done; echo "GPU devfreq not found"; exit 1'
ExecStart=/usr/sbin/nvpmodel -f /etc/nvpmodel.conf
TimeoutStartSec=180

[Install]
WantedBy=multi-user.target
X
systemctl daemon-reload
systemctl enable nvpmodel.service
