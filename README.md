# OP15 Battery Drain Fix

[العربية](README.ar.md) | MIT licensed

KernelSU module for OnePlus 15 (ColorOS 17) that reduces background battery drain.

## Install
Download the zip from Releases, then KernelSU > Modules > Install. Reboot.
Updates: the module checks `update.json` automatically, so use the update button in KernelSU.

## Config
`/data/adb/op15_battery_fix/` (kept across updates)
- `config.conf` - profile 1/2/3 and feature toggles
- `whitelist.txt` - apps never limited (messengers etc.)
- `apps.txt` - apps hard-restricted

## Settings page
In KernelSU open the module and tap the settings (WebUI) button: change profile, toggles, whitelist and restricted apps, run a drain report, view the log.

## More features
- **Battery history chart** with screen-off drain rate (%/h)
- **Top drainers** list: Restrict / Keep with one tap
- **Force deep Doze** after the screen has been off N minutes (optional)
- **Health check** and **report file** (`/sdcard/Download/op15_report.txt`) for troubleshooting

- **Night mode**, **auto-protect** for chat/call apps, optional **refresh-rate cap**
- **Backup / restore** of settings (restored automatically after a fresh install)

## Wakelock watchdog
Every 5 minutes the module checks for apps that hold a job wakelock longer than `WATCHDOG_MIN` minutes (default 15). Such apps are force-stopped and background-restricted (whitelisted apps are skipped).

## Find the drainers
Tap the Action button on the module in KernelSU: shows top apps and wakelocks.

## Release
Edit files under `module/`, bump `version=` in `module/module.prop`, add a section to `CHANGELOG.md`, push to `main`.
GitHub Actions builds the zip, creates the release and updates `update.json` automatically.

## Disclaimer
Untested on every device. Use at your own risk; removing the module restores settings.
