#!/system/bin/sh
# Writes a diagnostic report to /sdcard/Download/op15_report.txt that you can share for troubleshooting.
OUT=/sdcard/Download/op15_report.txt
MODDIR=${0%/*}
CFGDIR=/data/adb/op15_battery_fix
{
  echo "=== OP15 Battery Fix report $(date) ==="
  echo "module: $(grep '^version=' $MODDIR/module.prop)"
  echo
  echo "=== config ==="; cat $CFGDIR/config.conf 2>/dev/null
  echo
  echo "=== doctor ==="; sh $MODDIR/doctor.sh
  echo
  echo "=== top drainers (mAh|pkg) ==="; sh $MODDIR/drain.sh
  echo
  echo "=== partial wakelocks ==="; dumpsys power 2>/dev/null | grep PARTIAL_WAKE_LOCK | cut -c1-220 | head -30
  echo
  echo "=== battery history (last 40) ==="; tail -n 40 $CFGDIR/history.csv 2>/dev/null
  echo
  echo "=== module log ==="; cat /data/local/tmp/op15_battery_fix.log 2>/dev/null
} > $OUT 2>&1
echo "Saved: $OUT"
