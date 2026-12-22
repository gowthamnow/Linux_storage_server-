#!/bin/sh
# RuggedBoard i.MX6UL Storage Server - Full LED Status Dashboard
# Drives phycore-green (SOM) + D7/D8 (ULED1/2) + D28-D32 (USER_LED1..5)
# Carrier board LEDs are active-LOW (0 = ON, 1 = OFF).

SOM_LED="/sys/class/leds/phycore-green"

# GPIO mappings from schematic (pages 3, 4, 13) & /sys/kernel/debug/gpio bases
GPIO_ULED1=43   # D7  - GPIO2_IO11 - Ethernet link (eth0)
GPIO_ULED2=44   # D8  - GPIO2_IO12 - IP address assigned
GPIO_LED1=67    # D32 - GPIO3_IO03 - microSD (J4) mounted
GPIO_LED2=68    # D31 - GPIO3_IO04 - USB drive (P10) mounted
GPIO_LED3=66    # D30 - GPIO3_IO02 - Web UI (:8080) running
GPIO_LED4=116   # D29 - GPIO4_IO20 - SSH/SFTP (sshd) running
GPIO_LED5=137   # D28 - GPIO5_IO09 - Overall Ready (Eth + IP + Storage)

ALL_GPIOS="$GPIO_ULED1 $GPIO_ULED2 $GPIO_LED1 $GPIO_LED2 $GPIO_LED3 $GPIO_LED4 $GPIO_LED5"

# Export all LED GPIOs safely as outputs (initially OFF = 1 for active-LOW)
for g in $ALL_GPIOS; do
    if [ ! -d "/sys/class/gpio/gpio$g" ]; then
        echo "$g" > /sys/class/gpio/export 2>/dev/null || continue
    fi
    if [ -w "/sys/class/gpio/gpio$g/direction" ]; then
        echo out > "/sys/class/gpio/gpio$g/direction" 2>/dev/null || true
    fi
    if [ -w "/sys/class/gpio/gpio$g/value" ]; then
        echo 1 > "/sys/class/gpio/gpio$g/value" 2>/dev/null || true
    fi
done

# Active-LOW helper: set_led <gpio> <1=ON|0=OFF>
set_led() {
    g="$1"; on="$2"
    v="/sys/class/gpio/gpio$g/value"
    [ -w "$v" ] || return 0
    if [ "$on" = "1" ]; then
        echo 0 > "$v" 2>/dev/null || true
    else
        echo 1 > "$v" 2>/dev/null || true
    fi
}

som_led() {
    [ -w "$SOM_LED/brightness" ] && echo "$1" > "$SOM_LED/brightness" 2>/dev/null || true
}

if [ -w "$SOM_LED/trigger" ]; then
    echo none > "$SOM_LED/trigger" 2>/dev/null || true
fi

# Brief boot chase to visually verify all LEDs
for g in $ALL_GPIOS; do
    set_led "$g" 1; sleep 0.1
    set_led "$g" 0
done

TICK=0
while true; do
    # 1. Ethernet link
    ETH_UP=0
    if [ -r /sys/class/net/eth1/operstate ] && [ "$(cat /sys/class/net/eth1/operstate)" = "up" ]; then
        ETH_UP=1
    fi

    # 2. IPv4 address assigned
    HAS_IP=0
    if ip -4 addr show eth1 2>/dev/null | grep -q 'inet '; then
        HAS_IP=1
    fi

    # 3. microSD (J4) & USB (P10) mounts
    SD_OK=0;  mountpoint -q /mnt/sd  2>/dev/null && SD_OK=1
    USB_OK=0; mountpoint -q /mnt/usb 2>/dev/null && USB_OK=1

    # 4. Services running
    WEB_OK=0; [ -f /var/run/storage-webui.pid ] && kill -0 "$(cat /var/run/storage-webui.pid)" 2>/dev/null && WEB_OK=1
    SSH_OK=0; pidof sshd >/dev/null 2>&1 && SSH_OK=1

    # Update individual LEDs
    set_led "$GPIO_ULED1" "$ETH_UP"
    set_led "$GPIO_ULED2" "$HAS_IP"
    set_led "$GPIO_LED1"  "$SD_OK"
    set_led "$GPIO_LED2"  "$USB_OK"
    set_led "$GPIO_LED3"  "$WEB_OK"
    set_led "$GPIO_LED4"  "$SSH_OK"

    # Overall Ready (LED5) + SOM Heartbeat (phycore-green)
    if [ "$ETH_UP" = "1" ] && [ "$HAS_IP" = "1" ] && { [ "$SD_OK" = "1" ] || [ "$USB_OK" = "1" ]; }; then
        set_led "$GPIO_LED5" 1
    else
        set_led "$GPIO_LED5" $((TICK % 2))
    fi

    som_led $((TICK % 2))
    TICK=$((TICK + 1))
    sleep 1
done
