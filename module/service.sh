#!/system/bin/sh
MODDIR=${0%/*}
CFGDIR=/data/adb/op15_battery_fix
LOG=/data/local/tmp/op15_battery_fix.log
: > $LOG
log() { echo "[$(date +%H:%M:%S)] $*" >> $LOG; }

PROFILE=2; AUTO_LIMIT_APPS=1; GMS_CLEANUP=1; OPLUS_TELEMETRY=1; FREEZER=1; KERNEL_QUIET=1; REAPPLY_EVERY=1800
. $CFGDIR/config.conf

until [ "$(getprop sys.boot_completed)" = "1" ]; do sleep 5; done
sleep 60
log "profile=$PROFILE"

clean() { grep -v '^[[:space:]]*#' "$1" 2>/dev/null | grep -v '^[[:space:]]*$' | tr -d '\r'; }

# ---- 1. kernel noise ----
if [ "$KERNEL_QUIET" = "1" ]; then
  echo "0 0 0 0" > /proc/sys/kernel/printk 2>/dev/null
  for t in /sys/kernel/tracing/tracing_on /sys/kernel/debug/tracing/tracing_on; do
    [ -w $t ] && echo 0 > $t
  done
  for f in /sys/module/*/parameters/debug_mask; do [ -w "$f" ] && echo 0 > "$f" 2>/dev/null; done
  log "kernel quiet"
fi

# ---- 2. radios / system settings ----
settings put global wifi_scan_always_enabled 0
settings put global ble_scan_always_enabled 0
settings put global app_standby_enabled 1
settings put global adaptive_battery_management_enabled 1
settings put global network_recommendations_enabled 0
settings put global wifi_networks_available_notification_on 0
log "settings applied"

# ---- 3. Doze ----
cmd deviceidle enable deep >> $LOG 2>&1
cmd deviceidle enable light >> $LOG 2>&1
case $PROFILE in
  1) : ;;
  2) settings put global device_idle_constants "inactive_to=120000,sensing_to=0,locating_to=0,motion_inactive_to=120000,idle_after_inactive_to=0,light_after_inactive_to=60000" ;;
  3) settings put global device_idle_constants "inactive_to=30000,sensing_to=0,locating_to=0,motion_inactive_to=30000,idle_after_inactive_to=0,light_after_inactive_to=15000,idle_pending_to=30000,max_idle_pending_to=60000" ;;
esac

# ---- 4. app freezer ----
if [ "$FREEZER" = "1" ]; then
  settings put global cached_apps_freezer enabled
  device_config put activity_manager_native_boot use_freezer true 2>/dev/null
fi

# ---- 5. GMS telemetry components ----
if [ "$GMS_CLEANUP" = "1" ]; then
  G=com.google.android.gms
  for c in \
    com.google.android.gms.analytics.AnalyticsReceiver \
    com.google.android.gms.analytics.AnalyticsService \
    com.google.android.gms.analytics.AnalyticsJobService \
    com.google.android.gms.analytics.CampaignTrackingReceiver \
    com.google.android.gms.analytics.CampaignTrackingService \
    com.google.android.gms.measurement.PackageMeasurementReceiver \
    com.google.android.gms.measurement.PackageMeasurementTaskService \
    com.google.android.gms.ads.identifier.service.AdvertisingIdService \
    com.google.android.gms.ads.AdRequestBrokerService \
    com.google.android.gms.ads.social.GcmSchedulerWakeupService \
    com.google.android.gms.common.stats.StatsUploadService \
    com.google.android.gms.common.stats.net.contest.PollingService \
    com.google.android.gms.feedback.FeedbackAsyncService \
    com.google.android.gms.feedback.LegacyBugReportService \
    com.google.android.gms.clearcut.uploader.UploadTaskService \
    com.google.android.gms.mdm.receivers.MdmDeviceAdminReceiver
  do
    pm disable "$G/$c" >/dev/null 2>&1
  done
  log "gms components disabled"
fi

# ---- 6. OPlus telemetry ----
if [ "$OPLUS_TELEMETRY" = "1" ]; then
  for p in com.oplus.statistics.rom com.coloros.activation com.oplus.logkit com.oplus.dmp com.oplus.crashbox; do
    if pm path "$p" >/dev/null 2>&1; then
      pm disable-user --user 0 "$p" >/dev/null 2>&1 && log "disabled $p"
    fi
  done
fi

# ---- 7. build protected list ----
PROT=/data/local/tmp/op15_protected.txt
{
  clean $CFGDIR/whitelist.txt
  cmd role get-role-holders --user 0 android.app.role.SMS 2>/dev/null
  cmd role get-role-holders --user 0 android.app.role.DIALER 2>/dev/null
  cmd role get-role-holders --user 0 android.app.role.HOME 2>/dev/null
  cmd role get-role-holders --user 0 android.app.role.ASSISTANT 2>/dev/null
  settings get secure default_input_method 2>/dev/null | cut -d/ -f1
  dumpsys deviceidle whitelist 2>/dev/null | grep -o 'system-excidle,[^,]*\|user,[^,]*' | cut -d, -f2
} | tr -d '\r' | sort -u > $PROT

apply_limits() {
  [ "$AUTO_LIMIT_APPS" = "1" ] && [ "$PROFILE" != "1" ] && {
    BUCKET=rare; [ "$PROFILE" = "3" ] && BUCKET=restricted
    for pkg in $(pm list packages -3 | cut -d: -f2 | tr -d '\r'); do
      grep -qx "$pkg" $PROT && continue
      am set-standby-bucket "$pkg" $BUCKET >/dev/null 2>&1
    done
    log "auto-limited 3rd-party apps -> $BUCKET"
  }
  for pkg in $(clean $CFGDIR/apps.txt); do
    pm path "$pkg" >/dev/null 2>&1 || continue
    cmd appops set "$pkg" RUN_IN_BACKGROUND ignore
    cmd appops set "$pkg" RUN_ANY_IN_BACKGROUND ignore
    cmd appops set "$pkg" WAKE_LOCK ignore
    am set-standby-bucket "$pkg" restricted
  done
}

apply_limits
dumpsys batterystats --reset >/dev/null 2>&1
log "done"

while true; do
  sleep ${REAPPLY_EVERY:-1800}
  apply_limits
done
