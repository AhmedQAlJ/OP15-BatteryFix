#!/system/bin/sh
# Saves settings to /sdcard/Download/op15_settings.tar.gz
OUT=/sdcard/Download/op15_settings.tar.gz
cd /data/adb || exit 1
tar czf "$OUT" op15_battery_fix/config.conf op15_battery_fix/whitelist.txt op15_battery_fix/apps.txt op15_battery_fix/learned.txt 2>/dev/null \
  && echo "Saved: $OUT" || echo "Backup failed"
