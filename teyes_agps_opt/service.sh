#!/system/bin/sh
# Ensures Android global A-GPS and regional NTP settings stay active after boot.

i=0
while [ "$i" -lt 30 ]; do
    [ "$(getprop sys.boot_completed)" = "1" ] && break
    sleep 2
    i=$((i + 1))
done

settings put global assisted_gps_enabled 1
settings put global ntp_server ru.pool.ntp.org
