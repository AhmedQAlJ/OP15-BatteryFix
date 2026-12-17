#!/system/bin/sh
# KernelSU "Action" button: quick drain report.
MODDIR=${0%/*}
echo "=== Battery: $(cat /sys/class/power_supply/battery/capacity)% $(cat /sys/class/power_supply/battery/status)"
echo
echo "=== Top apps by estimated power use (mAh | package) ==="
sh $MODDIR/drain.sh | head -10 | tr '|' ' '
echo
echo "=== Active job wakelocks ==="
dumpsys power 2>/dev/null | grep PARTIAL_WAKE_LOCK | grep '\*job\*' | sed -E "s/.*\*job\*[^/]*\/([A-Za-z0-9_.]+)\/.*ACQ=(-?[0-9hm]*[0-9]*s?).*/\1  \2/" | sort | uniq -c | sort -rn | head -8
echo
echo "=== Module log ==="
tail -n 10 /data/local/tmp/op15_battery_fix.log
