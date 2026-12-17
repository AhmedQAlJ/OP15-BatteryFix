#!/system/bin/sh
# Restores settings from /sdcard/Download/op15_settings.tar.gz
IN=/sdcard/Download/op15_settings.tar.gz
[ -f "$IN" ] || { echo "Not found: $IN"; exit 1; }
cd /data/adb || exit 1
tar xzf "$IN" && echo "Restored from $IN (reboot to apply)" || echo "Restore failed"
