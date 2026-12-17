#!/system/bin/sh
# Usage: appinfo.sh <package>   -> key=value lines for the app details panel
CFGDIR=/data/adb/op15_battery_fix
pkg=$1
case "$pkg" in ''|*[!A-Za-z0-9_.]*) echo "error=bad package"; exit 1;; esac
echo "bucket=$(am get-standby-bucket "$pkg" 2>/dev/null | tr -d '\r')"
echo "bg=$(cmd appops get "$pkg" RUN_ANY_IN_BACKGROUND 2>/dev/null | head -1 | sed 's/.*: *//')"
echo "wakelock=$(cmd appops get "$pkg" WAKE_LOCK 2>/dev/null | head -1 | sed 's/.*: *//')"
now=$(date +%s)
awk -F, -v p="$pkg" -v n="$now" '$2==p && n-$1<86400 {s+=$3} END{printf "drain24=%.1f\n", s}' $CFGDIR/appdrain.csv 2>/dev/null
echo "alerts=$(grep -c "|$pkg|" $CFGDIR/alerts.log 2>/dev/null)"
echo "events=$(grep -F "$pkg" /data/local/tmp/op15_battery_fix.log 2>/dev/null | tail -3 | tr '\n' ';')"
