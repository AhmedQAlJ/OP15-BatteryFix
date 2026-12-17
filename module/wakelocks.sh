#!/system/bin/sh
# Prints "minutes|uid|raw" for every job wakelock currently held (longest first).
# Works with both tag styles: *job*r/com.pkg/... and *job*r/#Worker#@androidx.work...@com.pkg/...
# The app uid is taken from the WorkSource chain, so the tag format does not matter.
dumpsys power 2>/dev/null | grep PARTIAL_WAKE_LOCK | grep '\*job\*' | while read -r line; do
  uid=$(echo "$line" | sed -n 's/.*WorkChain{(\([0-9]*\)).*/\1/p')
  [ -n "$uid" ] || uid=$(echo "$line" | sed -n 's/.*ws=WorkSource{ *\([0-9]*\).*/\1/p')
  [ -n "$uid" ] || continue
  tok=$(echo "$line" | sed -n 's/.*ACQ=-\{0,1\}\([0-9a-z]*\).*/\1/p')
  t2=$(echo "$tok" | sed 's/[0-9]*ms$//')   # drop the milliseconds part ("404ms" -> "")
  h=0; m=0; s=$t2
  case $s in *h*) h=${s%%h*}; s=${s#*h};; esac
  case $s in *m*) m=${s%%m*};; esac
  echo "$((h * 60 + m))|$uid|$tok"
done | sort -t'|' -k1 -rn | head -50
