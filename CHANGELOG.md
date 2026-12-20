# Changelog

## v4.9
- Report: lists every installed KernelSU module with state, boot scripts and running processes, plus processes started from /data/adb

## v4.8
- Wake-up dictionary: `qcom_rx_wakelock` is described as network packets (usually Wi-Fi driver), not the modem

## v4.7
- Each night now also records how much of the screen-off time the CPU was awake, and the Wi-Fi and mobile-data bytes moved while the screen was off. Shown on the Home "Last night" card, in the morning notification and in the report. Purpose: tell whether the drain is the network, and which one
- Report: aggregated kernel and partial wake locks (since unplug) and network byte counters
- Wake-up dictionary: `qcom_rx_wakelock` text no longer claims it is the modem (not verified)

## v4.6
- Fix: a phone plugged in but held at a charge limit ("Not charging") was measured as a night on battery and produced a false 0.00 %/h morning report. Now only "Discharging" counts as battery use (morning report, history estimate, force Doze)
- Fix: the wakelock watchdog could stop and restrict system apps such as Google Play Store. It now only acts on third-party apps; Play Store and Google services are on the protected list, and an earlier restriction on them is undone at the next apply
- Fix: turning the cached-app freezer option off now really switches it off again
- Wake-up dictionary: mgmt_txrx, gauge

## v4.5
- Fix: selecting text no longer selects the whole page; only the output boxes, text areas and search field are selectable. Copy buttons added to the report and detect outputs
- Beta notice in the README and module description (tested on OnePlus 15 only)

## v4.4
- Bugfix

## v4.3
- Boot-loop guard (`post-fs-data.sh`): counts boots that did not stay stable for 5 minutes; on the 3rd in a row the module disables itself and writes `bootguard.log`. The report shows the counter and log. Re-enable the module in KernelSU afterwards
- Renamed to "Battery Guardian" (display name only; module id, update channel and repository are unchanged)

## v4.2
- Fix: several copies of the background loop could run at the same time (a user report showed old-format log lines and history points every 2-5 min instead of 15). The loop now stops older copies at start and exits if a newer copy takes over; the health check warns when more than one runs; the report lists them
- Fix: battery-stats summary in the report was empty in v4.1
- Fix: harmless "can't open tune.done" error in the report
- Wake-up dictionary: qcom_rx_wakelock, userspace-abort, fastrpc, sscrpcd, rpmb, scan_wake_lock, hal_bluetooth, pmic_pwrkey

## v4.1
- Much faster report, health check, drain list and watchdog: package names are looked up with one `pm list packages -U` call (cached 10 min) instead of one `pm` call per app (each took ~0.5 s; a report made 30+ of them)
- Report: battery-stats summary reads only the top of the dump; Bluetooth scan skipped
- Settings page: your commands (Save, Report, Apply...) no longer wait behind the page's background loading; loading runs 2 at a time, config first
- Busy bar at the top while anything runs; the pressed button shows "Running…" and is disabled; the Activity log shows running commands and duration in seconds

## v4.0 - smart features
- Wake-up translator: kernel wake-up sources (IPA_WS, qrtr, timerfd...) explained in plain English/Arabic from a community dictionary (`module/data/wakeups.txt`); new Home card "Why it wakes up"
- Morning report: after every night with the screen off 3 h+ (not charging), a notification with %/h, wake-up count, main cause and top app; Home card "Last night" with the last 7 nights
- Update watch: detects app updates and warns when an app drains at least twice as much at night after updating
- Auto-tune (opt-in): tries force Doze and night mode on alternate nights, 2 nights each, and keeps the setting that saves more
- Freeze timers: per app, stop it N minutes after the screen turns off; released when the screen is on (app sheet)
- Rules: change profile / Doze / night mode / limits or turn mobile data off by Wi-Fi network, Bluetooth device, charging or night (Tools tab). Mobile data is turned back on when the rule ends, at boot and on uninstall
- Community: "Share drain report" opens a pre-filled GitHub issue (you see the text first, nothing is sent automatically); known drainers list (`module/data/known_drainers.txt`) shows matches on Home
- Report file includes explained wake-ups, nights, rules and auto-tune results

## v3.5
- Clear on/off look for Keep and Restrict: an inactive button is grey and outlined; an active one is solid green (Kept) or red (Restricted) with a check mark, and the whole app row gets a green or red side bar
- New bottom bar: icons, active tab highlighted with a pill, safe-area padding, no focus box

## v3.4
- Keep / Restrict now apply instantly and save automatically (no Save button needed): the list file is written and the app's limits are set right away, with the exact command shown in the Activity log
- Keep and Restrict exclude each other; turning Restrict off restores the app's background permissions
- Fix: tapping Restrict no longer freezes the page (the whole app list was being rebuilt and re-read on every tap; now only the buttons change)

## v3.3
- Fix: applying settings (and every boot) no longer resets battery statistics, so per-app drain and the report keep their data (found from a user report where all drain figures were empty right after Apply)
- Report: kernel wakeup sources are now sorted by event count, so the real top sources show first
- Script default for the cached-app freezer is off, matching config.conf

## v3.2
- Transparent commands: every button that runs something now shows the exact command first (a confirm dialog for risky ones: force stop, apply, restore) and the result afterwards (exit code, output, duration) in a new Activity log
- Every setting has a `</>` button showing the exact commands it causes; the app sheet lists what Keep / Restrict / Force stop run
- New UI: bottom tabs (Home / Apps / Settings / Tools), status card, profile cards, toggle switches, filter chips, "unsaved changes" save bar
- New `status.sh` for the Home status card
- Setting: "Ask before running risky commands" (on by default)

## v3.1
- Fix (found via a user report on Android 17): plain `settings` calls can fail from a module context with "Failed transaction". All settings reads/writes now try several routes (settings, su 2000, content provider) and failures are logged instead of silently ignored
- Telemetry apps and GMS components: result is verified and logged ("could NOT disable ..." if the ROM protects them)
- Doctor: reports which settings route works, per-app standby bucket of the top apps, real disabled state of telemetry apps
- Report file now also includes kernel wakeup sources, battery-stats summary, per-app screen-off drain and alerts, to find the cause of idle drain
- AOSP cached-app freezer is now off by default (ColorOS has its own); existing configs are switched off once
- Less log spam: app-limit line logged at most once an hour

## v3.0.1
- Default config now lists the alert options explicitly (ALERT, ALERT_MAH)

## v3.0
- Community lists shipped in `module/defaults/` (protected apps, suggested heavy apps) that update with the module; user lists (Keep / Restrict buttons) stay personal and are never overwritten
- Drain alerts: per-app screen-off drain measured every 30 min, alerts shown in the settings page and posted as a notification (best effort)
- App details sheet: standby bucket, background permission, 24 h drain, alerts, recent actions, force stop
- Settings page rewritten: English and Arabic (RTL), auto language, language toggle
- CONTRIBUTING guide, app-suggestion issue template, CI validation of community lists
- Shipped default lists no longer contain personal entries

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
