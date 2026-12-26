#!/system/bin/sh
# Restore stock Mali-G52 devfreq defaults on module removal.

GPU=/sys/class/devfreq/60000000.gpu

if [ -w "$GPU/min_freq" ]; then
    echo 0 > "$GPU/min_freq"
fi

if [ -w "$GPU/polling_interval" ]; then
    echo 100 > "$GPU/polling_interval"
fi
