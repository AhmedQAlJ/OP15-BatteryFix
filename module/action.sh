#!/system/bin/sh
# KernelSU "Action" button: quick drain report.
MODDIR=${0%/*}
echo "=== Battery: $(cat /sys/class/power_supply/battery/capacity)% $(cat /sys/class/power_supply/battery/status)"
echo
echo "=== Top apps by estimated power use (mAh | package) ==="
sh $MODDIR/drain.sh | head -10 | tr '|' ' '
echo
echo "=== Active job wakelocks (minutes | package | held) ==="
sh $MODDIR/wakelocks.sh | head -8 | while IFS='|' read -r mins uid tok; do
  pkg=$(pm list packages --uid "$uid" 2>/dev/null | head -1 | sed 's/package://;s/ .*//')
  echo "$mins min | ${pkg:-uid:$uid} | $tok"
done
echo
echo "=== Module log ==="
tail -n 10 /data/local/tmp/op15_battery_fix.log
