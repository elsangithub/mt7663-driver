#!/bin/sh
# Dynamic IRQ/RPS affinity for MT7663 SDIO Wi-Fi.
IFACE="${INTERFACE:-$(ls /sys/class/net 2>/dev/null | grep -m1 '^wlan')}"
[ -n "$IFACE" ] || exit 0
DEV=$(readlink -f "/sys/class/net/$IFACE/device" 2>/dev/null)
HOST=$(echo "$DEV" | tr '/' '\n' | grep -m1 -E '^[0-9a-f]+\.(mmc|sd)$')
HOST=${HOST:-ffe03000}
IRQ=$(awk -v h="$HOST" -F: '$0 ~ h {gsub(/ /,"",$1); print $1; exit}' /proc/interrupts 2>/dev/null)
N=$(nproc 2>/dev/null || echo 1)
if [ "$N" -gt 2 ]; then CPUS="2-$((N-1))"; else CPUS="0-$((N-1))"; fi
if [ -n "$IRQ" ] && [ -d "/proc/irq/$IRQ" ]; then
    echo "$CPUS" > "/proc/irq/$IRQ/smp_affinity_list" 2>/dev/null || true
fi
if [ -d "/sys/class/net/$IFACE/queues/rx-0" ] && [ "$N" -gt 1 ]; then
    printf '%x' $(( ((1<<N)-1) & ~1 )) > "/sys/class/net/$IFACE/queues/rx-0/rps_cpus" 2>/dev/null || true
    echo 4096 > "/sys/class/net/$IFACE/queues/rx-0/rps_flow_cnt" 2>/dev/null || true
fi
exit 0
