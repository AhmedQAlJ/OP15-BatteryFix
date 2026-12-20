#!/system/bin/sh
# Writes a diagnostic report to /sdcard/Download/op15_report.txt that you can share for troubleshooting.
OUT=/sdcard/Download/op15_report.txt
MODDIR=${0%/*}
CFGDIR=/data/adb/op15_battery_fix
{
  echo "=== Battery Guardian report $(date) ==="
  echo "module: $(grep '^version=' $MODDIR/module.prop)"
  echo
  echo "=== config ==="; cat $CFGDIR/config.conf 2>/dev/null
  echo
  echo "=== doctor ==="; sh $MODDIR/doctor.sh
  echo
  echo "=== boot guard ==="; echo "count=$(cat $CFGDIR/bootcount 2>/dev/null)"; tail -n 5 $CFGDIR/bootguard.log 2>/dev/null
  echo
  echo "=== service loops (pid, running time, path) ==="; ps -A -o PID,ETIME,ARGS 2>/dev/null | grep 'op15_battery_fix/service.sh' | grep -v grep
  echo
  echo "=== top drainers (mAh|pkg) ==="; sh $MODDIR/drain.sh
  echo
  echo "=== drain per app, last 24h while screen off (mAh|pkg) ==="
  now=$(date +%s)
  awk -F, -v n="$now" 'n-$1<86400 {s[$2]+=$3} END{for(p in s) printf "%.1f|%s\n", s[p], p}' $CFGDIR/appdrain.csv 2>/dev/null | sort -rn | head -10
  echo
  echo "=== alerts ==="; tail -n 15 $CFGDIR/alerts.log 2>/dev/null
  echo
  echo "=== kernel wakeup sources (active_ms events wakeups name), top 15 by events ==="
  for d in /sys/class/wakeup/wakeup*; do
    [ -r $d/name ] || continue
    echo "$(cat $d/active_time_ms 2>/dev/null) $(cat $d/active_count 2>/dev/null) $(cat $d/wakeup_count 2>/dev/null) $(cat $d/name 2>/dev/null)"
  done | sort -k2,2nr | head -15
  echo "last resume reason: $(cat /sys/kernel/wakeup_reasons/last_resume_reason 2>/dev/null | head -3 | tr '\n' ' ')"
  echo
  echo "=== wake-up sources explained (since boot) ==="; sh $MODDIR/smart.sh causes 10
  echo
  echo "=== nights (start,end,from%,to%,%/h,wakeups,top source,top app,mAh,tune) ==="; tail -n 10 $CFGDIR/nights.csv 2>/dev/null
  echo
  echo "=== rules / context ==="; sh $MODDIR/smart.sh detect quick
  echo
  echo "=== auto-tune ==="; sh $MODDIR/smart.sh tune
  echo
  echo "=== app updates seen ==="; tail -n 10 $CFGDIR/updates.log 2>/dev/null
  echo
  echo "=== batterystats summary ==="
  dumpsys batterystats 2>/dev/null | grep -m 14 -E 'Discharge amount|Screen off discharge|Screen on discharge|Mobile radio active time|Wifi on|Bluetooth on|Signal scanning time|Total run time|Time on battery'
  echo
  echo "=== KernelSU modules (name | version | state | boot scripts | running processes) ==="
  for m in /data/adb/modules/*/; do
    [ -f "$m/module.prop" ] || continue
    id=${m%/}; id=${id##*/}
    nm=$(sed -n 's/^name=//p' "$m/module.prop" | head -1); vr=$(sed -n 's/^version=//p' "$m/module.prop" | head -1)
    st=on; [ -f "$m/disable" ] && st=DISABLED; [ -f "$m/remove" ] && st=REMOVING
    sc=""; for f in post-fs-data.sh service.sh boot-completed.sh; do [ -f "$m/$f" ] && sc="$sc $f"; done
    pr=$(ps -A -o PID,ARGS 2>/dev/null | grep "modules/$id/" | grep -v grep | wc -l)
    echo "$id | $nm | $vr | $st |${sc:- none} | procs=$pr"
  done
  echo
  echo "=== processes started from /data/adb (name, cpu time) ==="
  ps -A -o PID,TIME,ARGS 2>/dev/null | grep -e '/data/adb/' -e '/data/local/tmp/' | grep -v -e grep -e 'ps -A' | cut -c1-140 | head -25
  echo
  echo "=== batterystats: kernel + partial wake locks (since unplug) ==="
  dumpsys batterystats 2>/dev/null | awk '/All kernel wake locks:/ || /All partial wake locks:/ {f=1} f {print; n++} /^$/ {f=0} n>70 {exit}' | cut -c1-160
  echo
  echo "=== network bytes since boot (wifi, mobile) ==="; sh $MODDIR/smart.sh net 2>/dev/null
  echo
  echo "=== partial wakelocks ==="; dumpsys power 2>/dev/null | grep PARTIAL_WAKE_LOCK | cut -c1-220 | head -30
  echo
  echo "=== battery history (last 40) ==="; tail -n 40 $CFGDIR/history.csv 2>/dev/null
  echo
  echo "=== module log (last 80) ==="; tail -n 80 /data/local/tmp/op15_battery_fix.log 2>/dev/null
} > $OUT 2>&1
echo "Saved: $OUT"
