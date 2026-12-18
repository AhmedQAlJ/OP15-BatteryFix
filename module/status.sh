#!/system/bin/sh
# key=value status lines for the settings page home tab
MODDIR=${0%/*}
B=/sys/class/power_supply/battery
echo "cap=$(cat $B/capacity 2>/dev/null)"
echo "st=$(cat $B/status 2>/dev/null)"
echo "temp=$(cat $B/temp 2>/dev/null)"
pgrep -f 'op15_battery_fix/service.sh' >/dev/null 2>&1 && echo "svc=1" || echo "svc=0"
echo "applied=$(grep 'full apply done' /data/local/tmp/op15_battery_fix.log 2>/dev/null | tail -1 | cut -c2-9)"
echo "ver=$(grep '^version=' $MODDIR/module.prop | cut -d= -f2)"
