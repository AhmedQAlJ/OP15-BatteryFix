#!/system/bin/sh
# Usage: apply.sh [full|limits|watchdog]
MODDIR=${0%/*}
CFGDIR=/data/adb/op15_battery_fix
LOG=/data/local/tmp/op15_battery_fix.log
MODE=${1:-full}
log() { echo "[$(date +%H:%M:%S)] $*" >> $LOG; }
. $MODDIR/lib.sh

PROFILE=2; AUTO_LIMIT_APPS=1; GMS_CLEANUP=1; OPLUS_TELEMETRY=1; FREEZER=0; KERNEL_QUIET=1
WATCHDOG=1; WATCHDOG_MIN=15; FORCE_DOZE=0; FORCE_DOZE_DELAY=10; HISTORY=1; ALERT=1; ALERT_MAH=20
NIGHT_MODE=0; NIGHT_START=0; NIGHT_END=6; AUTO_PROTECT=1; REFRESH_CAP=0
. $CFGDIR/config.conf
# temporary overrides: context rules, then auto-tune (written by smart.sh, digits only)
for f in /data/local/tmp/op15_ctx.conf /data/local/tmp/op15_tune.conf; do [ -f $f ] && . $f; done

clean() { grep -v '^[[:space:]]*#' "$1" 2>/dev/null | grep -v '^[[:space:]]*$' | tr -d '\r'; }
PROT=/data/local/tmp/op15_protected.txt
NIGHTF=/data/local/tmp/op15_night_active
LEARNED=$CFGDIR/learned.txt

# profile in effect right now (night mode forces 3)
eff_profile() { [ -f $NIGHTF ] && echo 3 || echo "$PROFILE"; }

set_doze() {
  case $1 in
    1) sdel global device_idle_constants ;;
    2) sput global device_idle_constants "inactive_to=120000,sensing_to=0,locating_to=0,motion_inactive_to=120000,idle_after_inactive_to=0,light_after_inactive_to=60000" ;;
    3) sput global device_idle_constants "inactive_to=30000,sensing_to=0,locating_to=0,motion_inactive_to=30000,idle_after_inactive_to=0,light_after_inactive_to=15000,idle_pending_to=30000,max_idle_pending_to=60000" ;;
  esac
}

build_protected() {
  {
    clean $CFGDIR/whitelist.txt
    clean $MODDIR/defaults/protected.txt
    clean $LEARNED
    for r in SMS DIALER HOME ASSISTANT; do
      cmd role get-role-holders --user 0 android.app.role.$r 2>/dev/null
    done
    sget secure default_input_method 2>/dev/null | cut -d/ -f1
  } | tr -d '\r' | sort -u > $PROT
}

full_setup() {
  if [ "$KERNEL_QUIET" = "1" ]; then
    echo "0 0 0 0" > /proc/sys/kernel/printk 2>/dev/null
    for t in /sys/kernel/tracing/tracing_on /sys/kernel/debug/tracing/tracing_on; do
      [ -w $t ] && echo 0 > $t
    done
    for f in /sys/module/*/parameters/debug_mask; do [ -w "$f" ] && echo 0 > "$f" 2>/dev/null; done
    log "kernel quiet"
  fi

  sput global wifi_scan_always_enabled 0
  sput global ble_scan_always_enabled 0
  sput global app_standby_enabled 1
  sput global adaptive_battery_management_enabled 1
  sput global network_recommendations_enabled 0
  sput global wifi_networks_available_notification_on 0

  cmd deviceidle enable deep >> $LOG 2>&1
  cmd deviceidle enable light >> $LOG 2>&1
  set_doze "$(eff_profile)"
  if [ "${REFRESH_CAP:-0}" -gt 0 ] 2>/dev/null; then
    sput system peak_refresh_rate "$REFRESH_CAP"
    sput system min_refresh_rate 60
    log "refresh rate capped at ${REFRESH_CAP}Hz (may be ignored by ColorOS)"
  fi

  if [ "$FREEZER" = "1" ]; then
    sput global cached_apps_freezer enabled
    device_config put activity_manager_native_boot use_freezer true 2>/dev/null
  else
    # undo an earlier "on" so that turning the option off really switches it off
    sdel global cached_apps_freezer
    device_config delete activity_manager_native_boot use_freezer >/dev/null 2>&1
  fi
  # repair: an older version could restrict Play Store / Google services
  for sp in com.android.vending com.google.android.gms com.google.android.gsf; do
    cmd appops set "$sp" RUN_ANY_IN_BACKGROUND default >/dev/null 2>&1
  done

  if [ "$GMS_CLEANUP" = "1" ]; then
    G=com.google.android.gms
    for c in analytics.AnalyticsReceiver analytics.AnalyticsService analytics.AnalyticsJobService \
      analytics.CampaignTrackingReceiver analytics.CampaignTrackingService \
      measurement.PackageMeasurementReceiver measurement.PackageMeasurementTaskService \
      ads.identifier.service.AdvertisingIdService ads.AdRequestBrokerService \
      ads.social.GcmSchedulerWakeupService common.stats.StatsUploadService \
      common.stats.net.contest.PollingService feedback.FeedbackAsyncService \
      feedback.LegacyBugReportService clearcut.uploader.UploadTaskService \
      mdm.receivers.MdmDeviceAdminReceiver
    do pm disable "$G/com.google.android.gms.$c" >/dev/null 2>&1; done
    log "gms probe: $(pm disable "$G/com.google.android.gms.analytics.AnalyticsService" 2>&1 | head -c 90)"
  fi

  if [ "$OPLUS_TELEMETRY" = "1" ]; then
    for p in com.oplus.statistics.rom com.coloros.activation com.oplus.logkit com.oplus.dmp com.oplus.crashbox; do
      pm path "$p" >/dev/null 2>&1 || continue
      out=$(pm disable-user --user 0 "$p" 2>&1)
      if pm list packages -d 2>/dev/null | grep -qx "package:$p"; then log "disabled $p"
      else log "could NOT disable $p: $(echo "$out" | head -c 80)"; fi
    done
  fi
}

apply_limits() {
  build_protected
  EP=$(eff_profile)
  if [ "$AUTO_LIMIT_APPS" = "1" ] && [ "$EP" != "1" ]; then
    BUCKET=rare; [ "$EP" = "3" ] && BUCKET=restricted
    for pkg in $(pm list packages -3 | cut -d: -f2 | tr -d '\r'); do
      grep -qx "$pkg" $PROT && continue
      am set-standby-bucket "$pkg" $BUCKET >/dev/null 2>&1
    done
    LL=/data/local/tmp/op15_limitlog; now=$(date +%s)
    if [ ! -f $LL ] || [ $(( now - $(cat $LL 2>/dev/null || echo 0) )) -ge 3600 ]; then
      echo $now > $LL
      smp=$(pm list packages -3 | cut -d: -f2 | tr -d '\r' | grep -vxFf $PROT | head -1)
      log "auto-limited 3rd-party apps -> $BUCKET (sample $smp: bucket $(am get-standby-bucket "$smp" 2>&1 | head -c 40))"
    fi
  fi
  for pkg in $(clean $CFGDIR/apps.txt); do
    pm path "$pkg" >/dev/null 2>&1 || continue
    cmd appops set "$pkg" RUN_IN_BACKGROUND ignore
    cmd appops set "$pkg" RUN_ANY_IN_BACKGROUND ignore
    cmd appops set "$pkg" WAKE_LOCK ignore
    am set-standby-bucket "$pkg" restricted
  done
}

# Learn apps that post high-importance notifications (messengers, calls, alarms) and never limit them.
learn_protected() {
  [ "$AUTO_PROTECT" = "1" ] || return 0
  touch $LEARNED
  dumpsys notification --noredact 2>/dev/null | grep 'NotificationRecord' | grep -E 'importance=[45]' | \
    sed -n 's#.*pkg=\([A-Za-z0-9_.]*\).*#\1#p' | sort -u | while read -r pkg; do
      [ -n "$pkg" ] && [ "$pkg" != "android" ] && ! grep -qx "$pkg" $LEARNED && { echo "$pkg" >> $LEARNED; log "learned protected app: $pkg"; }
    done
}

# Night mode: between NIGHT_START and NIGHT_END (hours) behave like profile 3.
night() {
  [ "$NIGHT_MODE" = "1" ] || { [ -f $NIGHTF ] && { rm -f $NIGHTF; set_doze "$PROFILE"; apply_limits; log "night mode off"; }; return 0; }
  h=$(date +%H); h=${h#0}; h=${h:-0}
  s=${NIGHT_START:-0}; e=${NIGHT_END:-6}
  if [ "$s" -le "$e" ]; then
    { [ "$h" -ge "$s" ] && [ "$h" -lt "$e" ]; } && in=1 || in=0
  else
    { [ "$h" -ge "$s" ] || [ "$h" -lt "$e" ]; } && in=1 || in=0
  fi
  if [ "$in" = "1" ] && [ ! -f $NIGHTF ]; then
    touch $NIGHTF; set_doze 3; apply_limits; log "night mode on"
  elif [ "$in" = "0" ] && [ -f $NIGHTF ]; then
    rm -f $NIGHTF; set_doze "$PROFILE"; apply_limits; log "night mode off"
  fi
}

# Finds apps whose job wakelocks have been held longer than WATCHDOG_MIN minutes.
watchdog() {
  [ "$WATCHDOG" = "1" ] || return 0
  [ -f $PROT ] || build_protected
  sh $MODDIR/uidmap.sh > /data/local/tmp/op15_uidmap.ap
  sh $MODDIR/wakelocks.sh | while IFS='|' read -r mins uid tok; do
    [ "$uid" -ge 10000 ] 2>/dev/null || continue
    [ "$mins" -ge "${WATCHDOG_MIN:-15}" ] 2>/dev/null || continue
    awk -v u="$uid" '$1==u {print $2}' /data/local/tmp/op15_uidmap.ap
  done | sort -u | while read -r pkg; do
    [ -n "$pkg" ] || continue
    pm list packages -3 2>/dev/null | grep -qx "package:$pkg" || continue   # never touch system / Play Store / Google services
    grep -qx "$pkg" $PROT && { log "watchdog: $pkg holds wakelock but is protected"; continue; }
    cmd appops set "$pkg" RUN_ANY_IN_BACKGROUND ignore
    am set-standby-bucket "$pkg" restricted
    am force-stop "$pkg"
    log "watchdog: stopped+restricted $pkg (job wakelock > ${WATCHDOG_MIN:-15}m)"
  done
}

# Force deep Doze after the screen has been off for FORCE_DOZE_DELAY minutes (not while charging).
# Called every 5 minutes.
force_doze() {
  [ "$FORCE_DOZE" = "1" ] || return 0
  ST=/data/local/tmp/op15_screenoff_ticks
  if dumpsys power 2>/dev/null | grep -q 'mWakefulness=Awake'; then
    [ -f $ST ] && { cmd deviceidle unforce >/dev/null 2>&1; rm -f $ST; }
    return 0
  fi
  case "$(cat /sys/class/power_supply/battery/status 2>/dev/null)" in Charging|Full|Not*) return 0;; esac
  n=$(cat $ST 2>/dev/null || echo 0); n=$((n + 1)); echo $n > $ST
  if [ $((n * 5)) -ge "${FORCE_DOZE_DELAY:-10}" ]; then
    cmd deviceidle force-idle >/dev/null 2>&1 && log "forced deep doze (screen off ${FORCE_DOZE_DELAY:-10}+ min)"
  fi
}

# Append "epoch,level,tempC10,status,screen" to history.csv (kept to 2000 lines)
history() {
  [ "$HISTORY" = "0" ] && return 0
  B=/sys/class/power_supply/battery
  lvl=$(cat $B/capacity 2>/dev/null); tmp=$(cat $B/temp 2>/dev/null); st=$(cat $B/status 2>/dev/null)
  scr=0; dumpsys power 2>/dev/null | grep -q 'mWakefulness=Awake' && scr=1
  [ -n "$lvl" ] || return 0
  H=$CFGDIR/history.csv
  echo "$(date +%s),$lvl,$tmp,$st,$scr" >> $H
  [ "$(wc -l < $H)" -gt 2000 ] && tail -n 1500 $H > $H.tmp && mv $H.tmp $H
}

# Every 5 min while the screen is off: per-app drain since the last snapshot (>=30 min apart).
# Apps above ALERT_MAH mAh/hour are logged to alerts.log and a notification is posted.
snap() { dumpsys batterystats --checkin 2>/dev/null | grep -E '^9,[0-9]+,l,pwi,uid' | awk -F, '{print $2, $8}'; }
notify() {
  cmd notification post -t "$1" op15_alert "$2" >/dev/null 2>&1 || \
    su -lp 2000 -c "cmd notification post -t '$1' op15_alert '$2'" >/dev/null 2>&1
}
alert_check() {
  [ "$ALERT" = "1" ] || return 0
  SN=/data/local/tmp/op15_snap; TS=$SN.ts; SEEN=/data/local/tmp/op15_alerted
  if dumpsys power 2>/dev/null | grep -q 'mWakefulness=Awake'; then rm -f $SN $SN.new $TS; return 0; fi
  now=$(date +%s)
  if [ ! -f $TS ]; then snap > $SN; echo $now > $TS; return 0; fi
  el=$(( now - $(cat $TS) ))
  [ "$el" -ge 1800 ] || return 0
  snap > $SN.new
  sh $MODDIR/uidmap.sh > /data/local/tmp/op15_uidmap.ap
  awk -v el="$el" -v thr="${ALERT_MAH:-20}" 'NR==FNR{o[$1]=$2;next} {d=$2-o[$1]; if (d>0.2) printf "%s %.1f %.1f\n",$1,d,d*3600/el}' $SN $SN.new | \
    sort -k2 -rn | head -5 | while read -r uid d r; do
      [ "$uid" -ge 10000 ] 2>/dev/null || continue
      pkg=$(awk -v u="$uid" '$1==u {print $2; exit}' /data/local/tmp/op15_uidmap.ap)
      [ -n "$pkg" ] || continue
      echo "$now,$pkg,$d" >> $CFGDIR/appdrain.csv
      if awk -v r="$r" -v t="${ALERT_MAH:-20}" 'BEGIN{exit !(r>=t)}'; then
        echo "$now|$pkg|$d|$r" >> $CFGDIR/alerts.log
        last=$(grep "^$pkg " $SEEN 2>/dev/null | tail -1 | cut -d' ' -f2)
        if [ -z "$last" ] || [ $(( now - last )) -ge 21600 ]; then
          echo "$pkg $now" >> $SEEN
          notify "Battery drain: $pkg" "Used $d mAh in $((el / 60)) min with the screen off ($r mAh/h). Open the module settings to restrict it."
          log "alert: $pkg $d mAh / $((el / 60))m screen-off"
        fi
      fi
    done
  mv $SN.new $SN; echo $now > $TS
  for f in appdrain.csv alerts.log; do
    [ "$(wc -l < $CFGDIR/$f 2>/dev/null || echo 0)" -gt 1500 ] && tail -n 1000 $CFGDIR/$f > $CFGDIR/$f.tmp && mv $CFGDIR/$f.tmp $CFGDIR/$f
  done
}

case $MODE in
  full)     full_setup; apply_limits; log "full apply done (profile=$PROFILE)";;
  limits)   apply_limits;;
  watchdog) watchdog;;
  doze)     force_doze;;
  history)  history;;
  night)    night;;
  alert)    alert_check;;
  learn)    learn_protected;;
esac
