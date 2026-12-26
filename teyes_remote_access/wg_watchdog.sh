#!/system/bin/sh
# Launcher9: Watchdog for WireGuard tunnel Teyes
PIDFILE=/dev/wg_watchdog.pid
if [ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE" 2>/dev/null)" 2>/dev/null; then
    exit 0
fi
echo $$ > "$PIDFILE"

LOG=/cache/wg_watchdog.log
[ -f "$LOG" ] && mv -f "$LOG" "$LOG.bak"

log_msg() {
    if [ -f "$LOG" ] && [ "$(wc -c < "$LOG" 2>/dev/null || echo 0)" -gt 65536 ]; then
        mv -f "$LOG" "$LOG.bak"
    fi
    echo "$(date '+%Y-%m-%d %H:%M:%S') $1" >> "$LOG"
}

has_upstream() {
    ip -4 addr show 2>/dev/null | grep "inet " | grep -qvE "127\.0\.0\.1| 10\.8\.0\."
}

bounce_wg() {
    if ip link show tun0 >/dev/null 2>&1; then
        am broadcast -a com.wireguard.android.action.SET_TUNNEL_DOWN \
            -n 'com.wireguard.android/.model.TunnelManager$IntentReceiver' \
            --es tunnel Teyes >/dev/null 2>&1
        sleep 2
    fi
    am broadcast -a com.wireguard.android.action.SET_TUNNEL_UP \
        -n 'com.wireguard.android/.model.TunnelManager$IntentReceiver' \
        --es tunnel Teyes >/dev/null 2>&1
}

log_msg "watchdog started (pid=$$)"
until [ "$(getprop sys.boot_completed)" = "1" ]; do sleep 2; done
sleep 15

while true; do
    if ! has_upstream; then
        sleep 15
        continue
    fi

    if ping -c 1 -W 3 10.8.0.1 >/dev/null 2>&1; then
        sleep 30
        continue
    fi

    sleep 10
    if ! has_upstream; then
        sleep 15
        continue
    fi

    if ping -c 1 -W 3 10.8.0.1 >/dev/null 2>&1; then
        sleep 30
        continue
    fi

    log_msg "10.8.0.1 unreachable over active upstream; bouncing WireGuard Teyes"
    bounce_wg
    sleep 20
    if ping -c 1 -W 3 10.8.0.1 >/dev/null 2>&1; then
        log_msg "WireGuard Teyes recovered"
    else
        log_msg "WireGuard Teyes still unreachable after bounce"
    fi
    sleep 40
done
