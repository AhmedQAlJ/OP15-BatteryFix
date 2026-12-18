#!/system/bin/sh
CFGDIR=/data/adb/op15_battery_fix
OLD=/data/adb/modules/op15_battery_fix
ui_print "- OP15 Battery Drain Fix"
mkdir -p $CFGDIR
# After a fresh flash: restore settings from backup if present
if [ ! -f $CFGDIR/config.conf ] && [ -f /sdcard/Download/op15_settings.tar.gz ]; then
  (cd /data/adb && tar xzf /sdcard/Download/op15_settings.tar.gz) && ui_print "- Restored settings from /sdcard/Download/op15_settings.tar.gz"
fi
for f in config.conf whitelist.txt apps.txt; do
  if [ -f "$CFGDIR/$f" ]; then
    ui_print "- Keeping your existing $f"
  elif [ -f "$OLD/$f" ]; then
    cp "$OLD/$f" "$CFGDIR/$f"; ui_print "- Migrated $f from previous version"
  else
    cp "$MODPATH/$f" "$CFGDIR/$f"; ui_print "- Created default $f"
  fi
done
# make sure new options exist in an older config
grep -q '^WATCHDOG=' $CFGDIR/config.conf || printf 'WATCHDOG=1\nWATCHDOG_MIN=15\n' >> $CFGDIR/config.conf
grep -q '^FORCE_DOZE=' $CFGDIR/config.conf || printf 'FORCE_DOZE=0\nFORCE_DOZE_DELAY=10\n' >> $CFGDIR/config.conf
grep -q '^HISTORY=' $CFGDIR/config.conf || echo 'HISTORY=1' >> $CFGDIR/config.conf
grep -q '^NIGHT_MODE=' $CFGDIR/config.conf || printf 'NIGHT_MODE=0\nNIGHT_START=0\nNIGHT_END=6\nAUTO_PROTECT=1\nREFRESH_CAP=0\n' >> $CFGDIR/config.conf
grep -q '^ALERT=' $CFGDIR/config.conf || printf 'ALERT=1\nALERT_MAH=20\n' >> $CFGDIR/config.conf
grep -q '^MORNING_REPORT=' $CFGDIR/config.conf || printf 'MORNING_REPORT=1\nUPDATE_WATCH=1\nAUTOTUNE=0\n' >> $CFGDIR/config.conf
for f in timeouts.txt rules.txt; do [ -f $CFGDIR/$f ] || cp "$MODPATH/$f" $CFGDIR/$f; done
# v3.1: AOSP cached-app freezer off by default (ColorOS has its own; avoids binder problems)
[ -f $CFGDIR/.v31 ] || { sed -i "s/^FREEZER=1/FREEZER=0/" $CFGDIR/config.conf; touch $CFGDIR/.v31; ui_print "- Freezer option set to off (can be re-enabled in settings)"; }
ui_print "- Settings: open the module's settings page in KernelSU"
ui_print "- Files: $CFGDIR (survive updates)"
ui_print "- Reboot to apply"
