#!/bin/sh
# MediaTek MT7663 SDIO Wi-Fi TCPMSS Clamping Utility (IPv4 & IPv6)
# Prevents MTU Black Hole stalls when wlan0 operates at MTU 1408 behind 1500-MTU routers.

get_mt7663_interfaces() {
    ifaces=""
    for dev in /sys/class/net/*; do
        [ -e "$dev" ] || continue
        iface=$(basename "$dev")
        if [ -d "$dev/wireless" ] || [ -d "$dev/phy80211" ]; then
            drv=$(readlink -f "$dev/device/driver" 2>/dev/null || true)
            case "$drv" in
                *mt7663*)
                    ifaces="$ifaces $iface"
                    ;;
            esac
        fi
    done
    if [ -z "$ifaces" ] && [ -d "/sys/module/wlan_mt7663_sdio" ] && [ -d "/sys/class/net/wlan0" ]; then
        ifaces="wlan0"
    fi
    echo "$ifaces"
}

apply_tcpmss_rules() {
    cmd="$1"
    action="$2"
    iface="$3"

    command -v "$cmd" >/dev/null 2>&1 || return 0

    if [ "$action" = "add" ]; then
        "$cmd" -t mangle -C POSTROUTING -p tcp --tcp-flags SYN,RST SYN -o "$iface" -j TCPMSS --clamp-mss-to-pmtu 2>/dev/null || \
        "$cmd" -t mangle -A POSTROUTING -p tcp --tcp-flags SYN,RST SYN -o "$iface" -j TCPMSS --clamp-mss-to-pmtu 2>/dev/null || true

        "$cmd" -t mangle -C OUTPUT -p tcp --tcp-flags SYN,RST SYN -o "$iface" -j TCPMSS --clamp-mss-to-pmtu 2>/dev/null || \
        "$cmd" -t mangle -A OUTPUT -p tcp --tcp-flags SYN,RST SYN -o "$iface" -j TCPMSS --clamp-mss-to-pmtu 2>/dev/null || true

        "$cmd" -t mangle -C FORWARD -p tcp --tcp-flags SYN,RST SYN -o "$iface" -j TCPMSS --clamp-mss-to-pmtu 2>/dev/null || \
        "$cmd" -t mangle -A FORWARD -p tcp --tcp-flags SYN,RST SYN -o "$iface" -j TCPMSS --clamp-mss-to-pmtu 2>/dev/null || true

        "$cmd" -t mangle -C FORWARD -p tcp --tcp-flags SYN,RST SYN -i "$iface" -j TCPMSS --clamp-mss-to-pmtu 2>/dev/null || \
        "$cmd" -t mangle -A FORWARD -p tcp --tcp-flags SYN,RST SYN -i "$iface" -j TCPMSS --clamp-mss-to-pmtu 2>/dev/null || true
    elif [ "$action" = "del" ]; then
        while "$cmd" -t mangle -D POSTROUTING -p tcp --tcp-flags SYN,RST SYN -o "$iface" -j TCPMSS --clamp-mss-to-pmtu 2>/dev/null; do :; done
        while "$cmd" -t mangle -D OUTPUT -p tcp --tcp-flags SYN,RST SYN -o "$iface" -j TCPMSS --clamp-mss-to-pmtu 2>/dev/null; do :; done
        while "$cmd" -t mangle -D FORWARD -p tcp --tcp-flags SYN,RST SYN -o "$iface" -j TCPMSS --clamp-mss-to-pmtu 2>/dev/null; do :; done
        while "$cmd" -t mangle -D FORWARD -p tcp --tcp-flags SYN,RST SYN -i "$iface" -j TCPMSS --clamp-mss-to-pmtu 2>/dev/null; do :; done
    fi
}

case "$1" in
    start)
        for iface in $(get_mt7663_interfaces); do
            # iptables tidak butuh interface sudah ada; hindari race saat boot
            apply_tcpmss_rules iptables add "$iface"
            apply_tcpmss_rules ip6tables add "$iface"
        done
        ;;
    stop)
        for iface in $(get_mt7663_interfaces); do
            apply_tcpmss_rules iptables del "$iface"
            apply_tcpmss_rules ip6tables del "$iface"
        done
        ;;
    *)
        echo "Usage: $0 {start|stop}"
        exit 1
        ;;
esac
exit 0
