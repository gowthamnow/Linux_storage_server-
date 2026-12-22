#!/bin/sh
echo ""
echo "=== RuggedBoard i.MX6UL Storage Server ==="
IP=$(ip -4 addr show eth1 2>/dev/null | awk '/inet / {print $2}' | cut -d/ -f1)
echo "  Ethernet (eth1): ${IP:-no link / waiting for DHCP}"
echo "  Web UI:          http://${IP:-<board-ip>}:8080/"
echo "  microSD (J4):    $(mountpoint -q /mnt/sd && df -h /mnt/sd | awk 'NR==2{print $4" free of "$2" (/mnt/sd)"}' || echo 'not mounted')"
echo "  USB Drive (P10): $(mountpoint -q /mnt/usb && df -h /mnt/usb | awk 'NR==2{print $4" free of "$2" (/mnt/usb)"}' || echo 'not mounted')"
echo "=========================================="
echo ""
