#!/system/bin/sh
# Smart features: morning report, wake-up translator, update watch, auto-tune,
# per-app freeze timers, context rules, community known-drainers.
# Usage: smart.sh [tick|boot|causes [N]|detect|known|nights|share <pkg>]
MODDIR=${0%/*}
CFGDIR=${OP15_CFG:-/data/adb/op15_battery_fix}
TMP=${OP15_TMP:-/data/local/tmp}
LOG=$TMP/op15_battery_fix.log
MODE=${1:-tick}
SYS=${OP15_SYS:-/sys/class}
log() { echo "[$(date +%H:%M:%S)] $*" >> $LOG; }
MORNING_REPORT=1; UPDATE_WATCH=1; AUTOTUNE=0
. $CFGDIR/config.conf 2>/dev/null
DICT=$MODDIR/data/wakeups.txt
S=$TMP/op15_sess
TC=$TMP/op15_tune.conf; TL=$CFGDIR/tune.csv; TD=$CFGDIR/tune.done
KNOBS="FORCE_DOZE NIGHT_MODE"
AR=0; case "$(getprop persist.sys.locale)$(getprop ro.product.locale)" in ar*) AR=1;; esac
VALIDPKG='^[A-Za-z0-9_.]+$'

notify() {
  cmd notification post -t "$1" "$2" "$3" >/dev/null 2>&1 || \
    su -lp 2000 -c "cmd notification post -t '$1' '$2' '$3'" >/dev/null 2>&1
}
screen_on() { dumpsys power 2>/dev/null | grep -q 'mWakefulness=Awake'; }
# plugged in = anything but "Discharging" ("Not charging" is a plugged-in phone held at a charge limit)
charging() { [ "$(cat $SYS/power_supply/battery/status 2>/dev/null)" = "Discharging" ] && return 1; return 0; }
level() { cat $SYS/power_supply/battery/capacity 2>/dev/null; }
pkg_of() { if [ "$1" -ge 10000 ] 2>/dev/null; then awk -v u="$1" '$1==u {print $2; exit}' $TMP/op15_uidmap.sm; else echo "system($1)"; fi; }

# "count name" for every kernel wake-up source
wake_snap() { for d in $SYS/wakeup/wakeup*; do n=$(cat $d/name 2>/dev/null); [ -n "$n" ] && echo "$(cat $d/wakeup_count 2>/dev/null || echo 0) $n"; done; }
app_snap() { dumpsys batterystats --checkin 2>/dev/null | grep -E '^9,[0-9]+,l,pwi,uid' | awk -F, '{print $2, $8}'; }
# stdin "count name" -> "count|name|english|arabic"
explain() {
  awk -v D="$DICT" 'BEGIN { while ((getline l < D) > 0) { if (l ~ /^#/ || l == "") continue; split(l, a, "|"); n++; re[n] = a[1]; en[n] = a[2]; ar[n] = a[3] } }
  { c = $1; nm = substr($0, length(c) + 2); e = "Unknown source - please report it"; r = "مصدر غير معروف - بلّغ عنه"; ln = tolower(nm)
    for (i = 1; i <= n; i++) if (ln ~ re[i]) { e = en[i]; r = ar[i]; break }
    gsub(/\|/, "/", nm); print c "|" nm "|" e "|" r }'
}

# bytes since boot: "wifi cellular" (rx+tx)
net_bytes() {
  w=0; c=0
  for d in $SYS/net/*; do
    n=${d##*/}; k=""
    case $n in wlan*) k=w;; rmnet_data*|ccmni*|v4-rmnet*) k=c;; esac
    [ -n "$k" ] || continue
    b=$(( $(cat $d/statistics/rx_bytes 2>/dev/null || echo 0) + $(cat $d/statistics/tx_bytes 2>/dev/null || echo 0) ))
    if [ $k = w ]; then w=$((w + b)); else c=$((c + b)); fi
  done
  echo "$w $c"
}
# "3h 49m 59s 596ms" -> seconds
dur() { echo "$1" | awk '{ s=0; for (i=1;i<=NF;i++) { if ($i ~ /^[0-9]+d$/) s+=$i*86400; else if ($i ~ /^[0-9]+h$/) s+=$i*3600; else if ($i ~ /^[0-9]+m$/) s+=$i*60; else if ($i ~ /^[0-9]+s$/) s+=$i } print s+0 }'; }
# "screen-off realtime seconds, screen-off uptime (CPU awake) seconds" since unplug
bs_off() {
  l=$(dumpsys batterystats 2>/dev/null | grep -m1 'Time on battery screen off')
  [ -n "$l" ] || { echo "0 0"; return; }
  r=$(echo "$l" | sed -n 's/.*off: \(.*\) ([0-9.]*%) realtime.*/\1/p'); u=$(echo "$l" | sed -n 's/.*realtime, \(.*\) ([0-9.]*%) uptime.*/\1/p')
  echo "$(dur "$r") $(dur "$u")"
}

# ---------- auto-tune: try each knob off/on on alternate nights, keep the better one ----------
tune_start() {
  knob=""
  for k in $KNOBS; do grep -qx "$k" $TD 2>/dev/null || { knob=$k; break; }; done
  [ -n "$knob" ] || return 0
  n=$(grep -c "^$knob," $TL 2>/dev/null); n=${n:-0}
  echo "$knob=$((n % 2))" > $TC; echo "$knob $((n % 2))" > $S.tune
  log "auto-tune: tonight $knob=$((n % 2))"
}
tune_end() {
  [ -f $S.tune ] || return 0
  read -r k v < $S.tune
  echo "$k,$v,$1" >> $TL
  set -- $(awk -F, -v k="$k" '$1==k { c[$2]++; s[$2]+=$3 } END { if (c[0]>=2 && c[1]>=2) printf "%.2f %.2f", s[0]/c[0], s[1]/c[1] }' $TL)
  [ -n "$2" ] || return 0
  best=0; awk -v a="$1" -v b="$2" 'BEGIN{exit !(b < a*0.9)}' && best=1
  if grep -q "^$k=" $CFGDIR/config.conf; then sed -i "s/^$k=.*/$k=$best/" $CFGDIR/config.conf; else echo "$k=$best" >> $CFGDIR/config.conf; fi
  echo "$k" >> $TD
  log "auto-tune: $k off=$1 %/h on=$2 %/h -> kept $k=$best"
  if [ $AR = 1 ]; then notify "الضبط التلقائي" op15_tune "$k: مطفي $1%/س، شغال $2%/س. خليته $( [ $best = 1 ] && echo شغال || echo مطفي )."
  else notify "Auto-tune" op15_tune "$k: off $1 %/h, on $2 %/h. Kept it $( [ $best = 1 ] && echo on || echo off )."; fi
}

# ---------- screen-off sessions: morning report, per-night app drain ----------
sess_start() {
  echo "$(date +%s) $(level)" > $S
  wake_snap > $S.wk; app_snap > $S.app; net_bytes > $S.net; bs_off > $S.bs
  [ "$AUTOTUNE" = "1" ] && tune_start
}
sess_end() {
  read -r st sl < $S
  now=$(date +%s); dur=$((now - st)); el=$(level)
  if [ "$1" != "charging" ] && [ "$dur" -ge 10800 ] && [ -n "$sl" ] && [ -n "$el" ]; then
    wake_snap > $S.wk2; app_snap > $S.app2; net_bytes > $S.net2; bs_off > $S.bs2
    read -r w0 c0 < $S.net; read -r w1 c1 < $S.net2
    wmb=$(( (w1 - w0) / 1048576 )); cmb=$(( (c1 - c0) / 1048576 )); [ "$wmb" -ge 0 ] || wmb=0; [ "$cmb" -ge 0 ] || cmb=0
    read -r r0 u0 < $S.bs; read -r r1 u1 < $S.bs2
    awake=$(awk -v dr=$((r1 - r0)) -v du=$((u1 - u0)) 'BEGIN { if (dr > 600 && du >= 0) printf "%.0f", du * 100 / dr; else print -1 }')
    rate=$(awk -v a="$sl" -v b="$el" -v d="$dur" 'BEGIN{printf "%.2f", (a-b)*3600/d}')
    awk 'NR==FNR { c=$1; sub(/^[^ ]+ /, ""); o[$0]=c; next } { c=$1; sub(/^[^ ]+ /, ""); d=c-o[$0]; if (d>0) print d, $0 }' $S.wk $S.wk2 | sort -rn > $S.wd
    wakes=$(awk '{s+=$1} END{print s+0}' $S.wd)
    top=$(head -1 $S.wd | explain)
    tname=$(echo "$top" | cut -d'|' -f2 | tr ',' ' '); ten=$(echo "$top" | cut -d'|' -f3); tar=$(echo "$top" | cut -d'|' -f4)
    awk 'NR==FNR{o[$1]=$2; next} {d=$2-o[$1]; if (d>0.1) printf "%s %.2f\n", $1, d}' $S.app $S.app2 | sort -k2 -rn | head -15 > $S.ad
    tapp=""; tmah=0; sh $MODDIR/uidmap.sh > $TMP/op15_uidmap.sm
    while read -r uid d; do
      p=$(pkg_of "$uid"); [ -n "$p" ] || continue
      echo "$now,$p,$d" >> $CFGDIR/nightapp.csv
      [ -z "$tapp" ] && { tapp=$p; tmah=$d; }
    done < $S.ad
    tag=""; [ -f $S.tune ] && tag=$(tr ' ' '=' < $S.tune)
    echo "$st,$now,$sl,$el,$rate,$wakes,$tname,$tapp,$tmah,$tag,$awake,$wmb,$cmb" >> $CFGDIR/nights.csv
    log "night: $((dur / 60))m $sl%->$el% ($rate %/h), $wakes wake-ups, awake $awake%, wifi ${wmb}MB, mobile ${cmb}MB, top source $tname, top app $tapp"
    if [ "$MORNING_REPORT" = "1" ]; then
      h=$(awk -v d="$dur" 'BEGIN{printf "%.1f", d/3600}')
      if [ $AR = 1 ]; then
        notify "تقرير الليلة: $rate% بالساعة" op15_morning "خلال $h ساعة نزلت من $sl% الى $el%، والجهاز صحى $wakes مرة (صاحي $awake% من الوقت، بيانات موبايل $cmb MB). السبب الأكبر: $tar ($tname). أكثر تطبيق: ${tapp:-ماكو} (${tmah} mAh)."
      else
        notify "Last night: $rate %/h" op15_morning "In $h h: $sl% -> $el%, $wakes wake-ups (CPU awake $awake%, mobile data $cmb MB). Main cause: $ten ($tname). Top app: ${tapp:-none} (${tmah} mAh)."
      fi
    fi
    tune_end "$rate"
    [ "$UPDATE_WATCH" = "1" ] && update_check
    for f in nights.csv nightapp.csv tune.csv; do
      [ "$(wc -l < $CFGDIR/$f 2>/dev/null || echo 0)" -gt 3000 ] && tail -n 2000 $CFGDIR/$f > $CFGDIR/$f.tmp && mv $CFGDIR/$f.tmp $CFGDIR/$f
    done
  fi
  rm -f $S $S.wk $S.wk2 $S.app $S.app2 $S.wd $S.ad $S.tune $S.net $S.net2 $S.bs $S.bs2 $TC
}

# ---------- update watch: app updated and now drains much more at night ----------
versions() {
  V=$CFGDIR/versions.txt; stamp=$TMP/op15_ver.ts; now=$(date +%s)
  [ -f $stamp ] && [ $((now - $(cat $stamp))) -lt 21600 ] && return 0
  pm list packages -3 --show-versioncode 2>/dev/null | sed -n 's/^package:\([^ ]*\) versionCode:\([0-9]*\).*/\1 \2/p' > $V.new
  if [ -s $V ] && [ -s $V.new ]; then
    awk 'NR==FNR{o[$1]=$2; next} ($1 in o) && o[$1]!=$2 {print $1, o[$1], $2}' $V $V.new | while read -r p a b; do
      echo "$now|$p|$a|$b|0" >> $CFGDIR/updates.log; log "update seen: $p $a -> $b"
    done
  fi
  [ -s $V.new ] && mv $V.new $V
  echo $now > $stamp
}
update_check() {
  U=$CFGDIR/updates.log; [ -f $U ] && [ -f $CFGDIR/nightapp.csv ] || return 0
  now=$(date +%s)
  awk -F'|' -v now="$now" '$5=="0" && now-$1 < 14*86400' $U > $TMP/op15_upd
  while IFS='|' read -r ut p a b f; do
    res=$(awk -F, -v p="$p" -v u="$ut" '
      FILENAME ~ /nights\.csv$/ { h=($2-$1)/3600; if ($2<u && $2>=u-7*86400) {bh+=h; bn++} else if ($2>u) {ah+=h; an++}; next }
      $2==p { if ($1<u && $1>=u-7*86400) bm+=$3; else if ($1>u) am+=$3 }
      END { if (bn>=2 && an>=2 && bh>0 && ah>0) { br=bm/bh; ar=am/ah; if (ar>=1.5 && ar>=2*br+0.3) printf "%.1f %.1f", br, ar } }' $CFGDIR/nights.csv $CFGDIR/nightapp.csv)
    [ -n "$res" ] || continue
    set -- $res
    sed -i "s/^$ut|$p|\(.*\)|0\$/$ut|$p|\1|1/" $U
    log "update watch: $p since update $a->$b: $1 -> $2 mAh/h screen off"
    if [ $AR = 1 ]; then notify "تحديث زاد الاستنزاف: $p" op15_update "بعد التحديث صار يستهلك $2 mAh بالساعة والشاشة مطفية (قبل كان $1). تقدر تقيّده من صفحة الموديول."
    else notify "Update increased drain: $p" op15_update "Since its update it uses $2 mAh/h with the screen off (was $1). You can restrict it in the module page."; fi
  done < $TMP/op15_upd
}

# ---------- per-app freeze timers (timeouts.txt: "package minutes") ----------
timers() {
  T=$CFGDIR/timeouts.txt; FZ=$TMP/op15_frozen; OFF=$TMP/op15_offsince
  if screen_on; then
    rm -f $OFF
    if [ -s $FZ ]; then
      while read -r p; do grep -qx "$p" $CFGDIR/apps.txt 2>/dev/null || cmd appops set "$p" RUN_ANY_IN_BACKGROUND default; done < $FZ
      log "freeze timers: released $(wc -l < $FZ) app(s)"; rm -f $FZ
    fi
    return 0
  fi
  [ -s $T ] || return 0
  now=$(date +%s)
  [ -f $OFF ] || { echo $now > $OFF; return 0; }
  el=$(( (now - $(cat $OFF)) / 60 + 5 ))
  grep -v '^#' $T | while read -r p m; do
    echo "$p" | grep -qE "$VALIDPKG" || continue
    [ "$m" -gt 0 ] 2>/dev/null && [ "$el" -ge "$m" ] || continue
    grep -qx "$p" $FZ 2>/dev/null && continue
    am force-stop "$p"; cmd appops set "$p" RUN_ANY_IN_BACKGROUND ignore
    echo "$p" >> $FZ; log "freeze timer: stopped $p after ~${el}m screen off"
  done
}

# ---------- context rules (rules.txt: "condition => KEY=value ...") ----------
cur_ssid() { dumpsys wifi 2>/dev/null | grep -m1 'mWifiInfo' | sed -n 's/.*SSID: "\([^"]*\)".*/\1/p'; }
cur_bt() { dumpsys bluetooth_manager 2>/dev/null | grep -i 'connected' | grep -viE 'disconnected|not connected|connected: *false|=false' | sed 's/^ *//' | cut -c1-120 | head -20; }
rules() {
  R=$CFGDIR/rules.txt; C=$TMP/op15_ctx.conf; DS=$TMP/op15_dataoff
  match=""; acts=""
  if [ -s $R ] && grep -q '=>' $R; then
    ssid=$(cur_ssid); btd=$(cur_bt); chg=0; charging && chg=1
    while IFS= read -r line; do
      case "$line" in \#*|"") continue;; esac
      case "$line" in *"=>"*) ;; *) continue;; esac
      cond=$(echo "${line%%=>*}" | sed 's/^ *//;s/ *$//'); act=${line#*=>}
      ok=0
      case "$cond" in
        wifi:*) [ -n "$ssid" ] && [ "$ssid" = "${cond#wifi:}" ] && ok=1;;
        bt:*) [ -n "$btd" ] && echo "$btd" | grep -qiF "${cond#bt:}" && ok=1;;
        charging) [ $chg = 1 ] && ok=1;;
        night) [ -f $TMP/op15_night_active ] && ok=1;;
        always) ok=1;;
      esac
      [ $ok = 1 ] && { match=$cond; acts=$act; break; }
    done < $R
  fi
  data=""
  { [ -n "$match" ] && echo "# rule: $match"
    for kv in $acts; do
      k=${kv%%=*}; v=${kv#*=}
      case "$k" in
        PROFILE|FORCE_DOZE|NIGHT_MODE|AUTO_LIMIT_APPS|WATCHDOG) case "$v" in [0-9]) echo "$k=$v";; esac;;
        DATA) data=$v;;
      esac
    done; } > $C.new
  for kv in $acts; do case "$kv" in DATA=*) data=${kv#DATA=};; esac; done
  if [ ! -f $C ]; then mv $C.new $C; [ -s $C ] && { log "rules: '$match' active"; sh $MODDIR/apply.sh full; }
  elif ! cmp -s $C.new $C; then mv $C.new $C; log "rules: ${match:-no rule} active"; sh $MODDIR/apply.sh full
  else rm -f $C.new; fi
  if [ "$data" = "off" ]; then
    [ -f $DS ] || { svc data disable && touch $DS && log "rules: mobile data off ($match)"; }
  elif [ -f $DS ]; then svc data enable; rm -f $DS; log "rules: mobile data back on"; fi
}

known() {
  K=$MODDIR/data/known_drainers.txt
  pm list packages -3 2>/dev/null | sed 's/package://' | tr -d '\r' > $TMP/op15_pk
  grep -v '^#' $K 2>/dev/null | while IFS='|' read -r p en ar; do
    [ -n "$p" ] && grep -qx "$p" $TMP/op15_pk && echo "$p|$en|$ar"
  done
}
share() {
  p=$1; echo "$p" | grep -qE "$VALIDPKG" || exit 1
  stats=$(awk -F, -v p="$p" -v now="$(date +%s)" '
    FILENAME ~ /nights\.csv$/ { if (now-$2 < 7*86400) { h+=($2-$1)/3600; n++ } next }
    $2==p && now-$1 < 7*86400 { m+=$3 }
    END { if (h>0) printf "%.2f %d", m/h, n; else print "- 0" }' $CFGDIR/nights.csv $CFGDIR/nightapp.csv 2>/dev/null)
  set -- $stats
  echo "package: $p"
  echo "version: $(dumpsys package "$p" 2>/dev/null | grep -m1 versionName | sed 's/.*versionName=//')"
  echo "screen-off drain (mAh/h, last 7 days): ${1:--}"
  echo "nights measured: ${2:-0}"
  echo "device: $(getprop ro.product.model)"
  echo "android: $(getprop ro.build.version.release)"
  echo "rom: $(getprop ro.build.display.id)"
  echo "module: $(grep '^version=' $MODDIR/module.prop | cut -d= -f2)"
}

case $MODE in
  tick)
    if screen_on || charging; then
      [ -f $S ] && { if charging; then sess_end charging; else sess_end; fi; }
    else
      [ -f $S ] || sess_start
    fi
    timers; rules
    [ "$UPDATE_WATCH" = "1" ] && versions
    [ "$AUTOTUNE" = "1" ] || rm -f $TC
    ;;
  boot)
    rm -f $S $S.* $TC $TMP/op15_ctx.conf $TMP/op15_offsince
    [ -f $TMP/op15_dataoff ] && { svc data enable; rm -f $TMP/op15_dataoff; }
    if [ -s $TMP/op15_frozen ]; then
      while read -r p; do grep -qx "$p" $CFGDIR/apps.txt 2>/dev/null || cmd appops set "$p" RUN_ANY_IN_BACKGROUND default; done < $TMP/op15_frozen
      rm -f $TMP/op15_frozen
    fi
    ;;
  causes) wake_snap | sort -rn | head -"${2:-10}" | explain;;
  detect)
    echo "wifi=$(cur_ssid)"; charging && echo "charging=1" || echo "charging=0"
    [ -f $TMP/op15_night_active ] && echo "night=1" || echo "night=0"
    echo "rule=$(sed -n 's/^# rule: //p' $TMP/op15_ctx.conf 2>/dev/null)"
    [ -f $TMP/op15_dataoff ] && echo "dataoff=1"
    [ "$2" = "quick" ] || cur_bt | sed 's/^/bt=/'
    ;;
  known) known;;
  net) net_bytes;;
  nights) tail -n "${2:-14}" $CFGDIR/nights.csv 2>/dev/null;;
  tune) echo "knobs=$KNOBS"; echo "done=$(cat $TD 2>/dev/null | tr '\n' ' ')"; tail -n 12 $TL 2>/dev/null;;
  share) share "$2";;
esac
