#!/system/bin/sh
# Shared helpers. On some ROMs (seen on Android 17) plain `settings` fails with
# "Failure calling service settings: Failed transaction" when run from a module context,
# so every settings call tries several routes and failures are written to the log.
_LOGF=${LOG:-/data/local/tmp/op15_battery_fix.log}
_OUT=${OP15_TMP:-/data/local/tmp}/op15_try.out
_lg() { echo "[$(date +%H:%M:%S)] $*" >> $_LOGF; }
_try() { "$@" > $_OUT 2>&1; rc=$?; [ $rc -eq 0 ] && ! grep -qE 'Failure calling|Exception|Error:|not found' $_OUT; }
_bad() { case "$1" in *"Failure calling"*|*Exception*|*"Error:"*|*"not found"*) return 0;; esac; return 1; }

# sput <ns> <key> <value>
sput() {
  _try settings put "$1" "$2" "$3" && return 0
  _try su 2000 -c "settings put $1 $2 '$3'" && return 0
  _try content insert --uri "content://settings/$1" --bind "name:s:$2" --bind "value:s:$3" && return 0
  _lg "settings put $1 $2 FAILED: $(head -c 100 $_OUT | tr '\n' ' ')"
  return 1
}
# sdel <ns> <key>
sdel() {
  _try settings delete "$1" "$2" && return 0
  _try su 2000 -c "settings delete $1 $2" && return 0
  _try content delete --uri "content://settings/$1" --where "name='$2'" && return 0
  return 1
}
# sget <ns> <key>   (prints value, or "unavailable")
sget() {
  v=$(settings get "$1" "$2" 2>&1)
  if _bad "$v"; then v=$(su 2000 -c "settings get $1 $2" 2>&1); fi
  if _bad "$v"; then v=$(content query --uri "content://settings/$1" --where "name='$2'" 2>/dev/null | sed -n 's/.*value=\(.*\)$/\1/p'); [ -z "$v" ] && v=unavailable; fi
  echo "$v"
}
