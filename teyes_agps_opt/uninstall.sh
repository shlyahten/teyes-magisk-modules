#!/system/bin/sh
# Restore stock runtime SUPL and Android NTP defaults on module removal.

SUPL_RT="/data/vendor/gnss/supl/supl.xml"

if [ -f "$SUPL_RT" ]; then
    sed -i 's/NAME="SERVER-ADDRESS" VALUE="[^"]*"/NAME="SERVER-ADDRESS" VALUE="supl.qxwz.com"/g' "$SUPL_RT"
    sed -i 's/NAME="SERVER-PORT" VALUE="[^"]*"/NAME="SERVER-PORT" VALUE="7275"/g' "$SUPL_RT"
    sed -i 's/NAME="TLS-ENABLE" VALUE="[^"]*"/NAME="TLS-ENABLE" VALUE="TRUE"/g' "$SUPL_RT"
    sed -i 's/NAME="SETID" VALUE="[^"]*"/NAME="SETID" VALUE="IMSI"/g' "$SUPL_RT"
    chown system:system "$SUPL_RT"
    chmod 0660 "$SUPL_RT"
    chcon u:object_r:gnss_file:s0 "$SUPL_RT" 2>/dev/null
fi

settings delete global ntp_server
