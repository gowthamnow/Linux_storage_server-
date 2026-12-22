#!/bin/bash
set -e
mkdir -p /mnt/d/ruggedboard-os/images
cp -f /root/rb-build/out/images/zImage /mnt/d/ruggedboard-os/images/
cp -f /root/rb-build/out/images/ruggedboard-imx6ul.dtb /mnt/d/ruggedboard-os/images/
cp -f /root/rb-build/out/images/rootfs.ubifs /mnt/d/ruggedboard-os/images/
cp -f /root/rb-build/out/images/rootfs.tar /mnt/d/ruggedboard-os/images/
cp -fL /root/rb-build/out/images/rootfs.ext4 /mnt/d/ruggedboard-os/images/rootfs.ext4

cd /mnt/d/ruggedboard-os/images
sha256sum zImage ruggedboard-imx6ul.dtb rootfs.ubifs rootfs.ext4 rootfs.tar > SHA256SUMS.txt

echo "=== IMAGES ON D DRIVE ==="
ls -lh /mnt/d/ruggedboard-os/images/
echo "=== SHA256SUMS ==="
cat SHA256SUMS.txt
echo "=== VERIFY CUSTOM OVERLAY IN rootfs.tar ==="
tar -tvf rootfs.tar | grep -E "rb-automount|rb-led-status|storage-webui|S60storage|S65ledstatus|99-storage-automount|storage-motd"
echo "=== VERIFY KEY BINARIES ==="
tar -tf rootfs.tar | grep -E 'usr/(bin|sbin)/(python3|rsync|sshd|ssh|mkfs\.exfat|ntfs-3g|ip|nanddump|ubiformat|ubiupdatevol)$' | sort -u
echo "VERIFY_OK"
