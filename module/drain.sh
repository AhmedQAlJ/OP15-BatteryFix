#!/system/bin/sh
# Prints "mAh|package" for the top 15 apps by estimated power use since last reset.
dumpsys batterystats --checkin 2>/dev/null | grep -E '^9,[0-9]+,l,pwi,uid' | \
  awk -F, '{print $8, $2}' | sort -rn | head -15 | while read -r mah uid; do
    pkg=$(pm list packages --uid "$uid" 2>/dev/null | head -1 | sed 's/package://;s/ .*//')
    [ -z "$pkg" ] && pkg="uid:$uid"
    echo "$mah|$pkg"
  done
