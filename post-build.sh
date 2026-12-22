#!/bin/sh
# Post-build hook for RuggedBoard i.MX6UL Storage Server
TARGET_DIR="$1"
echo "Running post-build hook on $TARGET_DIR..."

# Ensure executable permissions on overlay scripts
chmod +x "$TARGET_DIR/usr/local/bin/rb-automount.sh" 2>/dev/null || true
chmod +x "$TARGET_DIR/usr/local/bin/storage-webui.py" 2>/dev/null || true
chmod +x "$TARGET_DIR/etc/init.d/S60storage" 2>/dev/null || true
chmod +x "$TARGET_DIR/etc/profile.d/storage-motd.sh" 2>/dev/null || true

# Ensure mountpoints & storage symlinks exist
mkdir -p "$TARGET_DIR/mnt/sd" "$TARGET_DIR/mnt/usb" "$TARGET_DIR/srv/storage"
ln -sfn /mnt/sd "$TARGET_DIR/srv/storage/sd"
ln -sfn /mnt/usb "$TARGET_DIR/srv/storage/usb"

# Allow root SSH login with empty password (user should change password after first login!)
if [ -f "$TARGET_DIR/etc/ssh/sshd_config" ]; then
    sed -i 's/^#*PermitRootLogin.*/PermitRootLogin yes/' "$TARGET_DIR/etc/ssh/sshd_config"
    sed -i 's/^#*PermitEmptyPasswords.*/PermitEmptyPasswords yes/' "$TARGET_DIR/etc/ssh/sshd_config"
fi

# Enable serial getty on ttymxc0 (COM4)
if [ -f "$TARGET_DIR/etc/inittab" ]; then
    grep -q 'ttymxc0' "$TARGET_DIR/etc/inittab" || \
        echo 'ttymxc0::respawn:/sbin/getty -L ttymxc0 115200 vt100 # GENERIC_SERIAL' >> "$TARGET_DIR/etc/inittab"
fi

# Copy factory DTB into images directory for convenience
if [ -n "$BINARIES_DIR" ] && [ -f /root/rb-build/board-info/ruggedboard-imx6ul.dtb ]; then
    cp -f /root/rb-build/board-info/ruggedboard-imx6ul.dtb "$BINARIES_DIR/ruggedboard-imx6ul.dtb"
fi

exit 0
