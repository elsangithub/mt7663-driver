#!/bin/sh
# Dynamic IRQ/RPS affinity for MT7663 SDIO Wi-Fi.
IFACE="${INTERFACE:-$(ls /sys/class/net 2>/dev/null | grep -m1 '^wlan')}"
[ -n "$IFACE" ] || exit 0
DRV=$(readlink -f "/sys/class/net/$IFACE/device/driver" 2>/dev/null || true)
case "$DRV" in
    *mt7663*) ;;
    *) exit 0 ;;
esac
DEV=$(readlink -f "/sys/class/net/$IFACE/device" 2>/dev/null)
HOST=$(echo "$DEV" | tr '/' '\n' | grep -m1 -E '^[0-9a-f]+\.(mmc|sd)$')
HOST=${HOST:-ffe03000}
IRQ=$(awk -v h="$HOST" -F: '$0 ~ h {gsub(/ /,"",$1); print $1; exit}' /proc/interrupts 2>/dev/null)
N=$(nproc 2>/dev/null || echo 1)
if [ "$N" -gt 2 ]; then
    IRQ_CPU=2
    RPS_MASK=$(( 1 << (N - 1) ))
    RFS_FLOW_CNT=0
elif [ "$N" -eq 2 ]; then
    IRQ_CPU=1
    RPS_MASK=1
    RFS_FLOW_CNT=4096
else
    IRQ_CPU=0
    RPS_MASK=0
    RFS_FLOW_CNT=0
fi
if [ -n "$IRQ" ] && [ -d "/proc/irq/$IRQ" ]; then
    echo "$IRQ_CPU" > "/proc/irq/$IRQ/smp_affinity_list" 2>/dev/null || true
fi
if [ -d "/sys/class/net/$IFACE/queues/rx-0" ] && [ "$N" -gt 1 ]; then
    printf '%x' "$RPS_MASK" > "/sys/class/net/$IFACE/queues/rx-0/rps_cpus" 2>/dev/null || true
    echo "$RFS_FLOW_CNT" > "/sys/class/net/$IFACE/queues/rx-0/rps_flow_cnt" 2>/dev/null || true
fi
i=0
for q in "/sys/class/net/$IFACE/queues"/tx-*; do
    [ -d "$q" ] || continue
    if [ "$N" -gt 2 ]; then
        printf '%x' $(( 1 << (2 + (i % (N - 2))) )) > "$q/xps_cpus" 2>/dev/null || true
    else
        printf '%x' $(( 1 << (i % N) )) > "$q/xps_cpus" 2>/dev/null || true
    fi
    i=$((i + 1))
done
exit 0
