# Installing on the eMMC

This is how the tested system was built. It is a sequence of scripts, not a one-step installer yet.
Read [SAFETY.md](../SAFETY.md) first. All steps change files only; the stock bootloader stays.

## 0. What you need

- A TX2 NX on a carrier with Ethernet and a serial console on UARTC (40-pin header pins 8/10, 115200 8N1).
- The module with NVIDIA's stock L4T R32.7 (Ubuntu 18.04) on its eMMC, as flashed by SDK Manager.
- An x86_64 Ubuntu build host with `aarch64-linux-gnu-gcc-13`, `dtc`, `dpkg-deb`, and NVIDIA's
  JetPack 5.1.x packages (for the library packages).
- For building the 26.04 root: an NVMe SSD in the module's M.2 slot with a copy of the 18.04 root
  (the root is built there, then copied to the eMMC).

## 1. Kernel (build host)

```sh
git clone https://github.com/OE4T/linux-tegra-5.10 && cd linux-tegra-5.10
git checkout -b tx2nx-u26 050b88cc9d0ffc4ace5f54ea0bc3f2b46f163486
git am /path/to/this-repo/patches/kernel/*.patch
mkdir ../kbuild && cp /path/to/this-repo/kernel/config-5.10.216-tx2nx-t4 ../kbuild/.config
# CONFIG_EXTRA_FIRMWARE_DIR="firmware": put the L4T R32.7.6 gp10b firmware there, or adjust it
make O=../kbuild ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- olddefconfig Image modules dtbs
make O=../kbuild ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- INSTALL_MOD_PATH=../mods modules_install
tar -C ../mods -czf modules-5.10.216-tx2nx-t4.tar.gz lib && sha256sum modules-*.tar.gz > modules-5.10.216-tx2nx-t4.tar.gz.sha256
```

## 2. Device tree

Use `dts/tx2nx-u26-emmc-p1.dts` (`dtc -I dts -O dtb -o tx2nx-u26-emmc-hdr40-p1.dtb dts/tx2nx-u26-emmc-p1.dts`),
or rebuild it as described in [dts/README.md](../dts/README.md).

## 3. Ubuntu 26.04 root (on the board, 5.10 kernel, root on NVMe)

Boot the new kernel once with the root on NVMe (kexec or a temporary extlinux entry), then:

```sh
sudo bash scripts/build/build-tx2nx-u26-root.sh INPUTS_DIR   # ubuntu-base tarball + modules tarball
```

It builds `/u26` with systemd, SSH, networking and the 5.10 modules, and copies the existing
`nvidia` account (password hash, SSH keys, sudo rule) from the running system.

## 4. Onto the eMMC (on the board, stock 18.04 running)

```sh
sudo bash scripts/emmc/emmc-stage-a.sh INPUTS_DIR   # Image, initrd, DTB, SHA256SUMS
```

copies `/u26` into the eMMC APP partition and adds an extlinux label `u26` without changing DEFAULT.
Boot it from the U-Boot menu on the serial console; when it works, make it DEFAULT. The later
`install-*.sh` scripts show how each new kernel/DTB was added as a new label (after a kexec test).

The current kernel and device tree are added with a one-shot test boot (build the DTB with
`dtc -I dts -O dtb -o tx2nx-u26-emmc-hdr40-p1-serr-sram.dtb dts/tx2nx-u26-emmc-k13.dts`):

```sh
sudo bash scripts/emmc/install-k13.sh oneshot Image-5.10-tx2nx-k13 tx2nx-u26-emmc-hdr40-p1-serr-sram.dtb
sudo reboot        # boots u26k13 once; a service puts DEFAULT u26k12 back early in that boot
sudo bash scripts/emmc/install-k13.sh confirm      # after checking it: DEFAULT u26k13 for good
```

A crash during the test boot lands in the previous kernel on the next boot. `install-k12.sh` is the step before it.

## 5. Desktop and tools (on the board, in 26.04)

See the order in `scripts/setup/`:

1. Build `tx2nx-l4t-cuda`, `tx2nx-l4t-gl`, `tx2nx-l4t-x11` on the build host (`scripts/build/`) and
   install them with XFCE, LightDM and `lightdm-gtk-greeter`.
2. `desktop-cfg.sh` (LightDM on X 1.20 + NVIDIA driver), `dpms-on.sh` (monitor sleep after 10 min).
3. `usbdev/install-usbdev.sh` (USB device mode 192.168.55.1).
4. `nvp-setup.sh`, `nvp-wrap.sh`, `nvp-service.sh`, `jetson_clocks-adapt.py` (power modes; need the
   stock R32.7 `nvpmodel`, `jetson_clocks` and `nvpmodel_t186_p3636.conf` from the 18.04 root).
5. `jtop-setup.sh`, `xfce-keys.sh`, `eth-retry.sh`, `overlay/etc/asound.conf` (HDMI audio default),
   `echo spidev > /etc/modules-load.d/spidev.conf`.

## 6. Removing the stock 18.04 (optional)

Copy the eMMC's 18.04 files elsewhere first, then `stash1804.sh` (move aside), reboot and check, then
`rm1804.sh` (delete and trim extlinux). About 6 GB of the eMMC becomes free.
