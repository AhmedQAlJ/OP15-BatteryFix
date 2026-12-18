#!/system/bin/sh
MODDIR=${0%/*}
CFGDIR=/data/adb/op15_battery_fix
LOG=/data/local/tmp/op15_battery_fix.log
: > $LOG
rm -f /data/local/tmp/op15_screenoff_ticks

until [ "$(getprop sys.boot_completed)" = "1" ]; do sleep 5; done
sleep 60

REAPPLY_EVERY=1800
. $CFGDIR/config.conf

sh $MODDIR/smart.sh boot
sh $MODDIR/apply.sh full
sh $MODDIR/apply.sh learn
sh $MODDIR/apply.sh night
sh $MODDIR/apply.sh history

# One tick = 5 minutes
n=0
every=$(( ${REAPPLY_EVERY:-1800} / 300 ))
[ "$every" -lt 1 ] && every=1
while true; do
  sleep 300
  n=$((n + 1))
  sh $MODDIR/smart.sh tick
  sh $MODDIR/apply.sh watchdog
  sh $MODDIR/apply.sh night
  sh $MODDIR/apply.sh doze
  sh $MODDIR/apply.sh alert
  [ $((n % 2)) -eq 0 ] && sh $MODDIR/apply.sh learn
  [ $((n % 3)) -eq 0 ] && sh $MODDIR/apply.sh history
  [ $((n % every)) -eq 0 ] && sh $MODDIR/apply.sh limits
done
