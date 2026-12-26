#!/system/bin/sh
# Launcher9: ADB over TCP after boot
LOG=/cache/adbd_tcp.log
[ -f "$LOG" ] && mv -f "$LOG" "$LOG.bak"
exec > "$LOG" 2>&1
echo "=== $(date) start ==="

until [ "$(getprop sys.boot_completed)" = "1" ]; do sleep 2; done
sleep 20

setprop persist.adb.tcp.port 5555
setprop service.adb.tcp.port 5555

stop adbd
i=0
while [ "$(getprop init.svc.adbd)" != "stopped" ] && [ "$i" -lt 10 ]; do
    sleep 1
    i=$((i + 1))
done
sleep 1
start adbd
sleep 1

echo "=== $(date) done: service=$(getprop service.adb.tcp.port) persist=$(getprop persist.adb.tcp.port) svc=$(getprop init.svc.adbd) ==="
