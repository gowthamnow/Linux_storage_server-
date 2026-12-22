#!/bin/bash
set -e
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
export FORCE_UNSAFE_CONFIGURE=1

mkdir -p /root/rb-build/buildroot/dl/libzlib /tmp/zlib-src
if [ ! -s /root/rb-build/buildroot/dl/libzlib/zlib-1.3.1.tar.xz ] || ! file /root/rb-build/buildroot/dl/libzlib/zlib-1.3.1.tar.xz | grep -q "XZ compressed"; then
    rm -rf /tmp/zlib-src/*
    echo "Downloading zlib v1.3.1 from codeload.github.com..."
    curl -sSL --max-time 60 -o /tmp/zlib-src/zlib.tar.gz "https://codeload.github.com/madler/zlib/tar.gz/refs/tags/v1.3.1"
    tar -xzf /tmp/zlib-src/zlib.tar.gz -C /tmp/zlib-src
    tar -cJf /root/rb-build/buildroot/dl/libzlib/zlib-1.3.1.tar.xz -C /tmp/zlib-src zlib-1.3.1
    rm -rf /tmp/zlib-src
    HASH=$(sha256sum /root/rb-build/buildroot/dl/libzlib/zlib-1.3.1.tar.xz | awk '{print $1}')
    echo "sha256  $HASH  zlib-1.3.1.tar.xz" > /root/rb-build/buildroot/package/libzlib/libzlib.hash
    echo "ZLIB_READY sha256=$HASH"
fi

# Ensure latest 8-LED status script is in active overlay
cp -f /mnt/d/ruggedboard-os/overlay/usr/local/bin/rb-led-status.sh /root/rb-build/overlay/usr/local/bin/rb-led-status.sh
cp -f /mnt/d/ruggedboard-os/overlay/etc/init.d/S65ledstatus /root/rb-build/overlay/etc/init.d/S65ledstatus
sed -i 's/\r$//' /root/rb-build/overlay/usr/local/bin/rb-led-status.sh /root/rb-build/overlay/etc/init.d/S65ledstatus
chmod +x /root/rb-build/overlay/usr/local/bin/rb-led-status.sh /root/rb-build/overlay/etc/init.d/S65ledstatus

cd /root/rb-build/out
echo "=== RESUMING BUILD at $(date -u +%H:%M:%S) UTC ==="
make HOSTCC=/usr/local/bin/gcc17 HOSTCXX=/usr/local/bin/gpp17 2>&1 | tee -a /root/rb-build/build.log
echo "=== BUILD FINISHED at $(date -u +%H:%M:%S) UTC ==="
ls -lh /root/rb-build/out/images/
