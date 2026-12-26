ui_print "- Installing Teyes UIS7862A GPU Performance Profile"
ui_print "- Mali-G52: polling_interval=30ms, min_freq=614.4MHz"
ui_print "- Thermal throttling (thermal-devfreq-0) remains active"

set_perm "$MODPATH/service.sh" 0 0 0755
set_perm "$MODPATH/uninstall.sh" 0 0 0755
