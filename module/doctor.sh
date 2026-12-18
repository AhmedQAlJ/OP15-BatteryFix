#!/system/bin/sh
# Health check: shows whether the module's changes are actually in effect.
MODDIR=${0%/*}
CFGDIR=/data/adb/op15_battery_fix
. $MODDIR/lib.sh
ok() { echo "[ OK ] $*"; }
bad() { echo "[FAIL] $*"; }
info() { echo "[ -- ] $*"; }

echo "Device : $(getprop ro.product.model) | Android $(getprop ro.build.version.release) | $(getprop ro.build.display.id)"
echo "Kernel : $(uname -r)"
echo "Module : $(grep '^version=' $MODDIR/module.prop)"
echo

# which route can read settings in this context?
if _bad "$(settings get global app_standby_enabled 2>&1)"; then
  info "plain 'settings' FAILS here (binder error); using fallbacks"
  _bad "$(su 2000 -c 'settings get global app_standby_enabled' 2>&1)" && info "su 2000 route: fails" || info "su 2000 route: works"
  [ -n "$(content query --uri content://settings/global --where "name='app_standby_enabled'" 2>/dev/null)" ] && info "content route: works" || info "content route: fails"
else
  ok "plain 'settings' works"
fi

[ -f $CFGDIR/config.conf ] && ok "config found ($(grep '^PROFILE=' $CFGDIR/config.conf))" || bad "config missing"
NL=$(pgrep -f 'op15_battery_fix/service.sh' 2>/dev/null | wc -l)
if [ "$NL" = "1" ]; then ok "service loop running"; elif [ "$NL" = "0" ]; then bad "service loop not running (reboot needed?)"; else bad "$NL service loops running (old copies) - reboot once"; fi

chk() { v=$(sget "$1" "$2"); if [ "$v" = "$3" ]; then ok "$2 = $v"; elif [ "$v" = "unavailable" ]; then info "$2: cannot read"; else bad "$2 = $v (wanted $3)"; fi; }
chk global wifi_scan_always_enabled 0
chk global ble_scan_always_enabled 0
chk global app_standby_enabled 1
info "device_idle_constants: $(sget global device_idle_constants)"
info "cached_apps_freezer: $(sget global cached_apps_freezer)"
dumpsys deviceidle 2>/dev/null | grep -m2 -E 'mDeepEnabled|mLightEnabled' | tr -d '\n' | sed 's/^ */[ -- ] /'; echo
echo

ALLP=$(pm list packages 2>/dev/null); DISP=$(pm list packages -d 2>/dev/null)
for p in com.oplus.statistics.rom com.coloros.activation com.oplus.logkit com.oplus.dmp com.oplus.crashbox; do
  if echo "$ALLP" | grep -qx "package:$p"; then
    echo "$DISP" | grep -qx "package:$p" && ok "$p disabled" || bad "$p still enabled (ROM may protect it)"
  fi
done
echo
echo "Standby bucket of top apps (10 active, 20 working, 30 frequent, 40 rare, 45 restricted):"
sh $MODDIR/drain.sh | head -6 | while IFS='|' read -r mah pkg; do
  case "$pkg" in uid:*) continue;; esac
  echo "  $pkg: $(am get-standby-bucket "$pkg" 2>&1 | head -c 30)"
done
echo
echo "--- display / cpu info (read-only) ---"
dumpsys display 2>/dev/null | grep -m1 -oE 'mSupportedRefreshRates=\[[^]]*\]'
for c in /sys/devices/system/cpu/cpu0/cpufreq; do
  [ -r $c/scaling_governor ] && echo "cpu0 governor: $(cat $c/scaling_governor)"
done
echo "learned protected apps: $(wc -l < $CFGDIR/learned.txt 2>/dev/null)"
echo
echo "--- last log lines ---"
tail -n 10 /data/local/tmp/op15_battery_fix.log 2>/dev/null
