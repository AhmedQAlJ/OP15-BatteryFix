#!/system/bin/sh
# Prints "uid package" for every installed package with ONE pm call (cached 10 min).
# Calling "pm list packages --uid" per app costs ~0.5 s each and made reports slow.
C=${OP15_TMP:-/data/local/tmp}/op15_uidmap
now=$(date +%s)
if [ ! -s $C ] || [ $(( now - $(stat -c %Y $C 2>/dev/null || echo 0) )) -ge 600 ]; then
  pm list packages -U 2>/dev/null | sed -n 's/^package:\([^ ]*\) uid:\([0-9]*\).*/\2 \1/p' | sort -n -k1,1 -u > $C.new && [ -s $C.new ] && mv $C.new $C
fi
cat $C 2>/dev/null
