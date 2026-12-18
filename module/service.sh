#!/system/bin/sh
MODDIR=${0%/*}
CFGDIR=/data/adb/op15_battery_fix
LOG=/data/local/tmp/op15_battery_fix.log
: > $LOG
# Only one loop may run: stop loops left over from an earlier install/update.
PIDF=/data/local/tmp/op15_service.pid
for p in $(pgrep -f 'op15_battery_fix/service.sh' 2>/dev/null); do
  [ "$p" != "$$" ] && kill "$p" 2>/dev/null && echo "[$(date +%H:%M:%S)] stopped old service loop $p" >> $LOG
done
echo $$ > $PIDF
rm -f /data/local/tmp/op15_screenoff_ticks

until [ "$(getprop sys.boot_completed)" = "1" ]; do sleep 5; done
# the guard may have disabled the module during this boot
[ -f $MODDIR/disable ] && exit 0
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
  echo 0 > $CFGDIR/bootcount   # this boot is stable: reset the boot-loop guard
  # a newer loop took over, or this copy is not the installed module: stop
  [ "$(cat $PIDF 2>/dev/null)" = "$$" ] || exit 0
  [ "$MODDIR" = /data/adb/modules/op15_battery_fix ] || exit 0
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
