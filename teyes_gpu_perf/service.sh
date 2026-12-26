#!/system/bin/sh
# Keep Mali-G52 responsive on Teyes UIS7862A (ums512)
# Thermal throttling (thermal-devfreq-0) remains active.

GPU=/sys/class/devfreq/60000000.gpu

# Wait for sysfs and boot completion (max ~60s)
i=0
while [ "$i" -lt 30 ]; do
    [ "$(getprop sys.boot_completed)" = "1" ] && [ -w "$GPU/min_freq" ] && break
    sleep 2
    i=$((i + 1))
done

# Give vendor init scripts a moment to finish
sleep 5

if [ -w "$GPU/polling_interval" ]; then
    echo 30 > "$GPU/polling_interval"
fi

if [ -w "$GPU/min_freq" ]; then
    echo 614400000 > "$GPU/min_freq"
fi
