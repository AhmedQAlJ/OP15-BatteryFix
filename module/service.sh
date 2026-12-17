#!/system/bin/sh
MODDIR=${0%/*}
CFGDIR=/data/adb/op15_battery_fix
LOG=/data/local/tmp/op15_battery_fix.log
: > $LOG

until [ "$(getprop sys.boot_completed)" = "1" ]; do sleep 5; done
sleep 60

REAPPLY_EVERY=1800
. $CFGDIR/config.conf

sh $MODDIR/apply.sh full

# Loop: watchdog every 5 minutes, re-apply app limits every REAPPLY_EVERY seconds
n=0
every=$(( ${REAPPLY_EVERY:-1800} / 300 ))
[ "$every" -lt 1 ] && every=1
while true; do
  sleep 300
  sh $MODDIR/apply.sh watchdog
  n=$((n + 1))
  if [ "$n" -ge "$every" ]; then
    n=0
    sh $MODDIR/apply.sh limits
  fi
done
