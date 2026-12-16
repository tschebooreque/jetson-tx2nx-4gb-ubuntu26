#!/bin/bash
# TX2 NX, root: retry eth0 when stmmac's first open fails ("Failed to reset the dma"), seen once on 15.12.
set -e
cat > /usr/local/sbin/tx2nx-eth0-retry <<'X'
#!/bin/sh
# stmmac on TX2 NX: the first open can fail with "Failed to reset the dma"; eth0 then stays down.
sleep 25
for i in 1 2 3; do
    ip link show eth0 | grep -q "<.*,UP" && exit 0
    logger -t tx2nx-eth0-retry "eth0 is down, bringing it up (try $i)"
    ip link set eth0 down; sleep 1; ip link set eth0 up || true
    sleep 10
done
X
chmod 755 /usr/local/sbin/tx2nx-eth0-retry
cat > /etc/systemd/system/tx2nx-eth0-retry.service <<'X'
[Unit]
Description=TX2 NX: retry eth0 if its first open failed
After=systemd-networkd.service
Wants=systemd-networkd.service

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/tx2nx-eth0-retry

[Install]
WantedBy=multi-user.target
X
systemctl daemon-reload; systemctl enable tx2nx-eth0-retry.service
