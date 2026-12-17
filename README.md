# OP15 Battery Drain Fix

KernelSU module for OnePlus 15 (ColorOS 17) that reduces background battery drain.

## Install
Download the zip from Releases, then KernelSU > Modules > Install. Reboot.
Updates: the module checks `update.json` automatically, so use the update button in KernelSU.

## Config
`/data/adb/op15_battery_fix/` (kept across updates)
- `config.conf` - profile 1/2/3 and feature toggles
- `whitelist.txt` - apps never limited (messengers etc.)
- `apps.txt` - apps hard-restricted

## Find the drainers
Tap the Action button on the module in KernelSU: shows top apps and wakelocks.

## Release
```
git tag v2.3 && git push origin v2.3
```
GitHub Actions builds the zip, creates the release and updates `update.json`.

## Disclaimer
Untested on every device. Use at your own risk; removing the module restores settings.
