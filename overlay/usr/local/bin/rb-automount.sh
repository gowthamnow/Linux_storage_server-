#!/bin/sh
# Auto-mount script for RuggedBoard i.MX6UL Storage Server
# Mounts microSD (/dev/mmcblk0p*) to /mnt/sd* and USB (/dev/sd[a-z]*) to /mnt/usb*

ACTION="$1"
DEVNAME="$2"
[ -z "$DEVNAME" ] && exit 0
DEV="/dev/$DEVNAME"

case "$DEVNAME" in
    mmcblk0p*)
        NUM="${DEVNAME#mmcblk0p}"
        if [ "$NUM" = "1" ]; then
            MNT="/mnt/sd"
        else
            MNT="/mnt/sd${NUM}"
        fi
        ;;
    sd[a-z][0-9]*)
        if [ "$DEVNAME" = "sda1" ]; then
            MNT="/mnt/usb"
        else
            MNT="/mnt/usb_${DEVNAME}"
        fi
        ;;
    *)
        exit 0
        ;;
esac

mkdir -p /mnt/sd /mnt/usb /srv/storage
[ -e /srv/storage/sd ] || ln -s /mnt/sd /srv/storage/sd
[ -e /srv/storage/usb ] || ln -s /mnt/usb /srv/storage/usb

if [ "$ACTION" = "remove" ]; then
    if mountpoint -q "$MNT"; then
        umount -l "$MNT" 2>/dev/null || true
    fi
    exit 0
fi

if [ "$ACTION" = "add" ] || [ -z "$ACTION" ]; then
    [ -b "$DEV" ] || exit 0
    if mountpoint -q "$MNT"; then
        exit 0
    fi
    mkdir -p "$MNT"
    FSTYPE="$(blkid -o value -s TYPE "$DEV" 2>/dev/null)"
    case "$FSTYPE" in
        vfat|fat|msdos)
            mount -t vfat -o rw,umask=0000,noatime "$DEV" "$MNT" 2>/dev/null && logger -t rb-storage "Mounted $DEV ($FSTYPE) at $MNT"
            ;;
        exfat)
            mount -t exfat -o rw,umask=0000,noatime "$DEV" "$MNT" 2>/dev/null && logger -t rb-storage "Mounted $DEV ($FSTYPE) at $MNT"
            ;;
        ntfs)
            if command -v ntfs-3g >/dev/null 2>&1; then
                ntfs-3g -o rw,umask=0000 "$DEV" "$MNT" 2>/dev/null && logger -t rb-storage "Mounted $DEV (ntfs-3g) at $MNT"
            fi
            ;;
        ext2|ext3|ext4)
            mount -t "$FSTYPE" -o rw,noatime "$DEV" "$MNT" 2>/dev/null && logger -t rb-storage "Mounted $DEV ($FSTYPE) at $MNT"
            ;;
        *)
            mount -o rw,noatime "$DEV" "$MNT" 2>/dev/null && logger -t rb-storage "Mounted $DEV (auto) at $MNT"
            ;;
    esac
fi
