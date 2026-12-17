#!/system/bin/sh
# KernelSU "Action" button: shows what is draining the battery.
echo "=== Battery: $(dumpsys battery | grep -m1 level)"
echo
echo "=== Top apps by estimated power use (mAh) ==="
dumpsys batterystats --checkin 2>/dev/null | grep -E '^9,[0-9]+,l,pwi,uid' | \
  awk -F, '{print $8, $2}' | sort -rn | head -10 | while read -r mah uid; do
    pkg=$(pm list packages --uid "$uid" 2>/dev/null | head -1 | sed 's/package://;s/ .*//')
    echo "$mah mAh  $uid  ${pkg:-system}"
  done
echo
echo "=== Active wakelocks (by uid) ==="
dumpsys power 2>/dev/null | grep -E "PARTIAL_WAKE_LOCK" | sed -E "s/ACQ=.*//" | sort | uniq -c | sort -rn | head -10
echo
echo "=== Module log ==="
tail -n 15 /data/local/tmp/op15_battery_fix.log
