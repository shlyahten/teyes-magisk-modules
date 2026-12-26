ui_print "- Installing Teyes Remote Access"
ui_print "- ADB over TCP (port 5555) after boot"
ui_print "- WireGuard tunnel (Teyes) watchdog"

set_perm "$MODPATH/service.sh" 0 0 0755
set_perm "$MODPATH/uninstall.sh" 0 0 0755
set_perm "$MODPATH/adbd_tcp.sh" 0 0 0755
set_perm "$MODPATH/wg_watchdog.sh" 0 0 0755
