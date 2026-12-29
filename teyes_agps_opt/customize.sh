ui_print "- Installing Teyes UIS7862A A-GPS & NTP Optimizer"
ui_print "- SUPL: supl.google.com:7275 (TLS, v2.0.0, MSB, SETID=IPV4)"
ui_print "- NTP: ru.pool.ntp.org | assisted_gps_enabled=1"
ui_print "- Guard: SLEEP-ENABLE=TRUE (prevents Marlin3Lite CMD53/WCN resets)"

set_perm "$MODPATH/post-fs-data.sh" 0 0 0755
set_perm "$MODPATH/service.sh" 0 0 0755
set_perm "$MODPATH/uninstall.sh" 0 0 0755
set_perm "$MODPATH/system/vendor/etc/supl.xml" 0 0 0644 u:object_r:vendor_configs_file:s0
set_perm "$MODPATH/system/etc/gps_debug.conf" 0 0 0644 u:object_r:system_file:s0
