#!/system/bin/sh
# Runs before late_start services (vendor.gnss_service_sprd).
# Keeps optimal A-GPS (supl.google.com:7275 TLS v2.0.0 IPV4) and protects SLEEP-ENABLE=TRUE.

SUPL_RT="/data/vendor/gnss/supl/supl.xml"
CFG_RT="/data/vendor/gnss/config/config.xml"

if [ -f "$SUPL_RT" ]; then
    sed -i 's/NAME="SERVER-ADDRESS" VALUE="[^"]*"/NAME="SERVER-ADDRESS" VALUE="supl.google.com"/g' "$SUPL_RT"
    sed -i 's/NAME="SERVER-PORT" VALUE="[^"]*"/NAME="SERVER-PORT" VALUE="7275"/g' "$SUPL_RT"
    sed -i 's/NAME="TLS-ENABLE" VALUE="[^"]*"/NAME="TLS-ENABLE" VALUE="TRUE"/g' "$SUPL_RT"
    sed -i 's/NAME="CER-VERIFY" VALUE="[^"]*"/NAME="CER-VERIFY" VALUE="FALSE"/g' "$SUPL_RT"
    sed -i 's/NAME="SUPL-MODE" VALUE="[^"]*"/NAME="SUPL-MODE" VALUE="msb"/g' "$SUPL_RT"
    sed -i 's/NAME="SUPL-VERSION" VALUE="[^"]*"/NAME="SUPL-VERSION" VALUE="v2.0.0"/g' "$SUPL_RT"
    sed -i 's/NAME="SETID" VALUE="[^"]*"/NAME="SETID" VALUE="IPV4"/g' "$SUPL_RT"
    sed -i 's|NAME="SUPL-CER" VALUE="[^"]*"|NAME="SUPL-CER" VALUE="/data/vendor/gnss/supl/spirentroot.cer"|g' "$SUPL_RT"
    chown system:system "$SUPL_RT"
    chmod 0660 "$SUPL_RT"
    chcon u:object_r:gnss_file:s0 "$SUPL_RT" 2>/dev/null
fi

if [ -f "$CFG_RT" ]; then
    # Marlin3Lite WCN SLP_MGR requires SLEEP-ENABLE=TRUE (FALSE triggers getversion-trigger + CMD53 -110)
    sed -i 's/NAME="SLEEP-ENABLE" VALUE="[^"]*"/NAME="SLEEP-ENABLE" VALUE="TRUE"/g' "$CFG_RT"
    chown system:system "$CFG_RT"
    chmod 0666 "$CFG_RT"
    chcon u:object_r:gnss_file:s0 "$CFG_RT" 2>/dev/null
fi
