#!/system/bin/sh
MODDIR=${0%/*}
CFGDIR=/data/adb/op15_battery_fix
. $MODDIR/lib.sh
cmd deviceidle unforce >/dev/null 2>&1
[ -f /data/local/tmp/op15_dataoff ] && svc data enable
rm -f /data/local/tmp/op15_dataoff /data/local/tmp/op15_ctx.conf /data/local/tmp/op15_tune.conf /data/local/tmp/op15_frozen /data/local/tmp/op15_sess*
rm -f /data/local/tmp/op15_screenoff_ticks /data/local/tmp/op15_night_active
sdel system peak_refresh_rate
sdel system min_refresh_rate
sdel global wifi_scan_always_enabled
sdel global ble_scan_always_enabled
sdel global device_idle_constants
sdel global network_recommendations_enabled
sdel global wifi_networks_available_notification_on
for pkg in $(pm list packages -3 | cut -d: -f2 | tr -d '\r'); do
  am set-standby-bucket "$pkg" active >/dev/null 2>&1
  cmd appops set "$pkg" RUN_IN_BACKGROUND default >/dev/null 2>&1
  cmd appops set "$pkg" RUN_ANY_IN_BACKGROUND default >/dev/null 2>&1
  cmd appops set "$pkg" WAKE_LOCK default >/dev/null 2>&1
done
for p in com.oplus.statistics.rom com.coloros.activation com.oplus.logkit com.oplus.dmp com.oplus.crashbox; do
  pm enable --user 0 "$p" >/dev/null 2>&1
done
# re-enable GMS components
G=com.google.android.gms
for c in analytics.AnalyticsReceiver analytics.AnalyticsService analytics.AnalyticsJobService analytics.CampaignTrackingReceiver analytics.CampaignTrackingService measurement.PackageMeasurementReceiver measurement.PackageMeasurementTaskService ads.identifier.service.AdvertisingIdService ads.AdRequestBrokerService ads.social.GcmSchedulerWakeupService common.stats.StatsUploadService common.stats.net.contest.PollingService feedback.FeedbackAsyncService feedback.LegacyBugReportService clearcut.uploader.UploadTaskService mdm.receivers.MdmDeviceAdminReceiver; do
  pm enable "$G/com.google.android.gms.$c" >/dev/null 2>&1
done
rm -rf /data/adb/op15_battery_fix
rm -f /data/local/tmp/op15_battery_fix.log /data/local/tmp/op15_protected.txt
