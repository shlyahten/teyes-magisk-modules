#!/system/bin/sh
MODDIR=${0%/*}

# Run both scripts in background so Magisk late_start is never blocked.
sh "$MODDIR/adbd_tcp.sh" &
sh "$MODDIR/wg_watchdog.sh" &
