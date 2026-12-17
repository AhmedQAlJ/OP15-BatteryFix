#!/system/bin/sh
# Health check: shows whether the module's changes are actually in effect.
CFGDIR=/data/adb/op15_battery_fix
ok() { echo "[ OK ] $*"; }
bad() { echo "[FAIL] $*"; }

echo "Device : $(getprop ro.product.model) | Android $(getprop ro.build.version.release) | $(getprop ro.build.display.id)"
echo "Kernel : $(uname -r)"
echo

[ -f $CFGDIR/config.conf ] && ok "config found ($(grep '^PROFILE=' $CFGDIR/config.conf))" || bad "config missing"
pgrep -f op15_battery_fix/service.sh >/dev/null 2>&1 || pgrep -f 'modules/op15_battery_fix/service.sh' >/dev/null 2>&1 \
  && ok "service loop running" || bad "service loop not running (reboot needed?)"
[ "$(settings get global wifi_scan_always_enabled)" = "0" ] && ok "wifi always-scan off" || bad "wifi always-scan on"
[ "$(settings get global ble_scan_always_enabled)" = "0" ] && ok "ble always-scan off" || bad "ble always-scan on"
[ "$(settings get global app_standby_enabled)" = "1" ] && ok "app standby on" || bad "app standby off"
[ "$(settings get global cached_apps_freezer)" = "enabled" ] && ok "app freezer enabled" || echo "[ -- ] app freezer not set"
echo "[ -- ] doze constants: $(settings get global device_idle_constants)"
dumpsys deviceidle 2>/dev/null | grep -m1 -E 'mDeepEnabled|mLightEnabled' | sed 's/^ */[ -- ] /'
echo
for p in com.oplus.statistics.rom com.coloros.activation com.oplus.logkit com.oplus.dmp; do
  if pm path $p >/dev/null 2>&1; then
    pm list packages -d | grep -q "package:$p" && ok "$p disabled" || echo "[ -- ] $p present and enabled"
  fi
done
echo
echo "Standby buckets (3rd-party apps): $(dumpsys usagestats 2>/dev/null | grep -c 'bucket=RARE') rare, $(dumpsys usagestats 2>/dev/null | grep -c 'bucket=RESTRICTED') restricted"
echo
echo "--- display / cpu info (read-only) ---"
dumpsys display 2>/dev/null | grep -m3 -iE 'refreshRate|supportedModes' | cut -c1-200
echo "peak_refresh_rate=$(settings get system peak_refresh_rate) min_refresh_rate=$(settings get system min_refresh_rate)"
for c in /sys/devices/system/cpu/cpu[0-9]*/cpufreq; do
  [ -r $c/scaling_governor ] && echo "$(basename $(dirname $c)): $(cat $c/scaling_governor) [$(cat $c/scaling_available_governors 2>/dev/null)]"
done | head -12
echo "learned protected apps: $(wc -l < /data/adb/op15_battery_fix/learned.txt 2>/dev/null)"
echo
echo "--- last log lines ---"
tail -n 8 /data/local/tmp/op15_battery_fix.log 2>/dev/null
