#!/system/bin/sh
# Prints "mAh|package" for the top 15 apps by estimated power use since last reset.
MODDIR=${0%/*}
M=${OP15_TMP:-/data/local/tmp}/op15_uidmap.cur
sh $MODDIR/uidmap.sh > $M
dumpsys batterystats --checkin 2>/dev/null | grep -E '^9,[0-9]+,l,pwi,uid' | awk -F, '{print $8, $2}' | sort -rn | head -15 | \
  awk 'NR==FNR { if (!($1 in p)) p[$1]=$2; next } { print $1 "|" (($2 in p) ? p[$2] : "uid:" $2) }' $M -
