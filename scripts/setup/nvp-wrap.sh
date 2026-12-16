#!/bin/bash
# TX2 NX, root: /usr/sbin/nvpmodel becomes a wrapper. The R32.7 nvpmodel binary accepts the CLOCK
# arguments (MIN_FREQ/MAX_FREQ) only when /proc/version says 4.9; the wrapper shows it a 4.9 line in
# a private mount namespace. The real binary is /usr/lib/tx2nx-nvpmodel/nvpmodel.
set -e
D=/usr/lib/tx2nx-nvpmodel
install -d $D
if ! head -c4 /usr/sbin/nvpmodel | grep -q ELF; then echo "already wrapped"; else mv /usr/sbin/nvpmodel $D/nvpmodel; fi
echo "Linux version 4.9.337-tegra (tx2nx-u26 nvpmodel compatibility line; real kernel: see uname -r)" > $D/version
cat > /usr/sbin/nvpmodel <<'X'
#!/bin/sh
# R32.7 nvpmodel parses CPU/GPU clock limits only on a 4.9 kernel: show it a 4.9 /proc/version
# in a private mount namespace (root only, like the stock tool). Real binary: /usr/lib/tx2nx-nvpmodel.
D=/usr/lib/tx2nx-nvpmodel
if [ "$(id -u)" != 0 ]; then echo "nvpmodel: run with sudo" >&2; exit 1; fi
exec unshare -m sh -c 'mount --bind "$0" /proc/version && exec "$@"' "$D/version" "$D/nvpmodel" "$@"
X
chmod 755 /usr/sbin/nvpmodel
nvpmodel -p -f /etc/nvpmodel.conf | tail -1
