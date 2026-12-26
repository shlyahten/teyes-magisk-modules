#!/system/bin/sh
# Stop WireGuard watchdog on module removal (do not kill active adbd session).
PIDFILE=/dev/wg_watchdog.pid
if [ -f "$PIDFILE" ]; then
    PID=$(cat "$PIDFILE" 2>/dev/null)
    if [ -n "$PID" ] && kill -0 "$PID" 2>/dev/null; then
        kill "$PID" 2>/dev/null
    fi
    rm -f "$PIDFILE"
fi
