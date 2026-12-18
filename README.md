# Battery Guardian

> **Beta.** Tested on one device (OnePlus 15, ColorOS 17 / Android 17) with KernelSU. Other devices are untested: use the Backup button first, keep the default settings, and avoid "soft reboot" from the root manager (do a normal reboot after installing or updating). The module disables itself after 3 unstable boots in a row. Please report your device and results through the "Drain report" issue template.

> Formerly "OP15 Battery Drain Fix". Module id and repository name are unchanged so updates keep working.

[العربية](README.ar.md) | MIT licensed

KernelSU module that reduces background battery drain. Built and tuned on a OnePlus 15 (ColorOS 17), but most features work on any Android 12+ device with KernelSU or APatch (shell parts also run on Magisk; the settings page needs KernelSU/APatch).

## Install
Download the zip from Releases, then KernelSU > Modules > Install. Reboot.
Updates: the module checks `update.json` automatically, so use the update button in KernelSU.

## Config
`/data/adb/op15_battery_fix/` (kept across updates)
- `config.conf` - profile 1/2/3 and feature toggles
- `whitelist.txt` - apps never limited (messengers etc.)
- `apps.txt` - apps hard-restricted

## For everyone: community lists + your own lists
- **Community lists** (`module/defaults/`) ship with the module and update with every release: messengers etc. are never limited, and known heavy apps are *suggested* (never restricted automatically). Contribute via pull request, see [CONTRIBUTING](CONTRIBUTING.md).
- **My lists:** pressing **Keep** or **Restrict** in the settings page writes to *your* personal lists (`whitelist.txt` / `apps.txt` in `/data/adb/op15_battery_fix/`). Updates never overwrite them.
- **Drain alerts:** every 30 min while the screen is off the module measures per-app usage; apps above the threshold (default 20 mAh/h) are listed in the settings page and a notification is posted (best effort).
- **App details:** tap an app for its standby bucket, background permission, 24 h drain, alert count and recent module actions. English and Arabic UI.

## Settings page
In KernelSU open the module and tap the settings (WebUI) button: change profile, toggles, whitelist and restricted apps, run a drain report, view the log.

## More features
- **Battery history chart** with screen-off drain rate (%/h)
- **Top drainers** list: Restrict / Keep with one tap
- **Force deep Doze** after the screen has been off N minutes (optional)
- **Health check** and **report file** (`/sdcard/Download/op15_report.txt`) for troubleshooting

- **Night mode**, **auto-protect** for chat/call apps, optional **refresh-rate cap**
- **Backup / restore** of settings (restored automatically after a fresh install)

## Smart features (v4.0)
- **Why it wakes up**: kernel wake-up sources explained in plain words. Help grow the dictionary in `module/data/wakeups.txt`.
- **Morning report**: a notification after each night: %/h, wake-ups, main cause, top app.
- **Update watch**: warns when an app drains much more after an update.
- **Auto-tune** (opt-in): tests force Doze and night mode on alternate nights and keeps what saves more.
- **Freeze timers**: stop chosen apps N minutes after the screen turns off.
- **Rules** (`rules.txt`): e.g. `wifi:MyHome => PROFILE=1 DATA=off`, `bt:My Car => PROFILE=1`.
- **Share drain report**: opens a pre-filled GitHub issue; matching reports go into `module/data/known_drainers.txt`.

## Wakelock watchdog
Every 5 minutes the module checks for apps that hold a job wakelock longer than `WATCHDOG_MIN` minutes (default 15). Such apps are force-stopped and background-restricted (whitelisted apps are skipped).

## Find the drainers
Tap the Action button on the module in KernelSU: shows top apps and wakelocks.

## Release
Edit files under `module/`, bump `version=` in `module/module.prop`, add a section to `CHANGELOG.md`, push to `main`.
GitHub Actions builds the zip, creates the release and updates `update.json` automatically.

## Disclaimer
Untested on every device. Use at your own risk; removing the module restores settings.
