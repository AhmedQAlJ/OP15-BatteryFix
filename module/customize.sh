#!/system/bin/sh
CFGDIR=/data/adb/op15_battery_fix
OLD=/data/adb/modules/op15_battery_fix
ui_print "- OP15 Battery Drain Fix"
mkdir -p $CFGDIR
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
ui_print "- Settings: open the module's settings page in KernelSU"
ui_print "- Files: $CFGDIR (survive updates)"
ui_print "- Reboot to apply"
