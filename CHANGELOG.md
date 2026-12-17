# Changelog

## v2.4
- Settings page inside KernelSU (profile, toggles, whitelist, restricted apps, drain report, log)
- Wakelock watchdog: stops and restricts apps holding a job wakelock for 15+ minutes (checks every 5 min)
- Refactor into apply.sh; app limits re-applied every 30 min
- Releases now publish automatically when module/ changes on main

## v2.3
- First GitHub release: in-app update button via updateJson

## v2.2
- Settings now live in /data/adb/op15_battery_fix and survive updates
- Fixed Action button drainer report (correct uid parsing)
- Default restriction list includes com.talabatey (stuck wakelocks)

## v2.0
- Profiles (mild / balanced / aggressive), auto-limit of third-party apps
- GMS and ColorOS telemetry cleanup, Doze tuning, app freezer
