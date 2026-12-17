# Changelog

## v2.8
- Settings page: app icons and names (ksu://icon) in a new Apps manager with search; Keep / Restrict toggles per app; auto-protected apps are tagged
- Top drainers list now shows icons and names too
- Text lists remain available under Advanced

## v2.7
- Fix: wakelock watchdog could not identify apps using WorkManager-style tags and misread millisecond durations (e.g. 404ms) as minutes. Now reads the app uid from the WorkSource chain and ignores the ms part
- Drain report shows held time per app correctly

## v2.6
- Night mode: profile 3 behaviour between configurable hours (default 0-6)
- Auto-protect: learns apps that post high-priority notifications and never limits them
- Optional screen refresh-rate cap
- Backup / restore settings (/sdcard/Download/op15_settings.tar.gz), auto-restore on fresh install
- Health check now also lists display modes and CPU governors (read-only) to help tune the next release

## v2.5
- Battery history chart + screen-off drain rate in the settings page
- Top drainers list with Restrict / Keep buttons
- Optional forced deep Doze after the screen has been off for N minutes
- Health check (doctor.sh) and one-tap diagnostic report (/sdcard/Download/op15_report.txt)
- CI (syntax + shellcheck), Arabic README, issue template, MIT license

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
