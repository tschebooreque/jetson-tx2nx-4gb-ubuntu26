#!/bin/bash
# TX2 NX, root: nvpmodel (binary from the stock L4T R32.7 install on this eMMC, /usr/sbin/nvpmodel)
# with NVIDIA's p3636 power models, paths adapted to kernel 5.10: GPU devfreq node 17000000.gpu;
# no EMC cap (no nvpmodel_emc_cap in 5.10; EMC stays at its own scaling). Default mode MAXN (0).
set -e
S=/tmp/nvp
install -m 755 $S/nvpmodel /usr/sbin/nvpmodel
install -d /etc/nvpmodel /var/lib/nvpmodel
sed -e 's#/sys/devices/17000000.gp10b/devfreq/17000000.gp10b/#/sys/class/devfreq/17000000.gpu/#g' \
    -e '/^< PARAM TYPE=CLOCK NAME=EMC >/,/^$/d' -e '/^EMC MAX_FREQ/d' \
    -e 's/^< PM_CONFIG DEFAULT=3 >/< PM_CONFIG DEFAULT=0 >/' \
    $S/nvpmodel_t186_p3636.conf > /etc/nvpmodel/nvpmodel_t186_p3636.conf
sed -i '1i # TX2 NX on Ubuntu 26.04 / kernel 5.10: NVIDIA p3636 models; GPU path 17000000.gpu, no EMC cap, default MAXN.' /etc/nvpmodel/nvpmodel_t186_p3636.conf
ln -sf /etc/nvpmodel/nvpmodel_t186_p3636.conf /etc/nvpmodel.conf
cat > /etc/systemd/system/nvpmodel.service <<'X'
[Unit]
Description=nvpmodel service (TX2 NX power model)
Before=graphical.target lightdm.service jtop.service

[Service]
Type=oneshot
ExecStart=/usr/sbin/nvpmodel -f /etc/nvpmodel.conf

[Install]
WantedBy=multi-user.target
X
systemctl daemon-reload
nvpmodel -p --verbose -f /etc/nvpmodel.conf 2>&1 | tail -3
