#!/system/bin/sh
# Boot-loop guard. Runs very early at every boot, before the system starts.
# Counts boots that never reached a stable state (service.sh resets the counter
# 5 minutes after boot). On the 3rd unstable boot in a row the module disables itself.
MODDIR=${0%/*}
CFGDIR=/data/adb/op15_battery_fix
mkdir -p $CFGDIR 2>/dev/null
F=$CFGDIR/bootcount
n=$(cat $F 2>/dev/null); case "$n" in ''|*[!0-9]*) n=0;; esac
n=$((n + 1))
echo $n > $F
if [ "$n" -ge 3 ]; then
  touch $MODDIR/disable
  echo 0 > $F
  echo "$(date '+%F %T') boot-loop guard: $n unstable boots in a row, module disabled. Re-enable it in KernelSU after checking the report." >> $CFGDIR/bootguard.log
fi
