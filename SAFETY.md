# Safety rules

These are the rules this port was developed under. They keep a module recoverable.

1. **Never write the QSPI boot flash or eFuses.** Nothing in this repository does. The bootloader
   chain stays NVIDIA's stock R32.7 one (MB1/MB2, CBoot, U-Boot), which reads `extlinux.conf` from the eMMC.
2. **Files, not raw writes.** The eMMC installation copies files into the APP partition
   (`mmcblk0p1`): a `/u26` root directory, a kernel, an initrd and DTBs in `/boot`, and new
   `extlinux.conf` entries. Other partitions are not written; `emmc-stage-a.sh` checksums them before and after.
3. **Test new kernels and device trees with kexec first** (`scripts/build/kexec-test.sh`). A
   panic ends in a watchdog reboot into the eMMC default entry, which is unchanged.
4. **One change per boot entry.** Each install script adds a new `extlinux.conf` label and backs up
   the previous file (`extlinux.conf.before-*`). Keep the older labels as fallbacks.
5. **Keep a serial console.** UARTC (`ttyS2`, 40-pin header pins 8/10) shows U-Boot's menu, where a
   fallback entry can be picked if a new one does not boot.
6. **Recovery is always possible** with Force Recovery (FR) mode and NVIDIA's flashing tools, as for
   any Jetson; that does not depend on anything installed here.
7. **Back up before deleting.** Removing the stock Ubuntu 18.04 from the eMMC (`rm1804.sh`) is done in
   two steps (move aside, boot-test, then delete) after a full copy elsewhere.
8. **No secrets in files.** Scripts never contain passwords or keys; `build-tx2nx-u26-root.sh` copies the
   existing user's account on the board it runs on.
