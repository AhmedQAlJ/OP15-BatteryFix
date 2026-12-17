# Contributing

This module is built for a OnePlus 15, but most of it works on any Android 12+ device with KernelSU / APatch
(the shell parts also run on Magisk). Everybody benefits from the shared lists, so contributions are welcome.

## Community lists (easiest way to help)
- `module/defaults/protected.txt` - apps that must **never** be limited (messengers, calls, mail, authenticators, alarms, banking).
- `module/defaults/suggest_restrict.txt` - apps known to drain battery in the background. They are only *suggested*
  (tagged in the settings page); nobody's apps are restricted automatically.

Add one lowercase package name per line (find it in the Play Store URL or the module's settings page), then open a pull request.
Please only add apps you have used and can vouch for. CI checks the format.

User choices live in `/data/adb/op15_battery_fix/` and are never overwritten by updates, so the community lists can keep growing.

## Bugs / battery issues
Open an issue and attach the report file created by the settings page ("Create report file").
Please read it before posting; it lists installed package names.

## Translations
UI strings are in the `T` object at the top of the script in `module/webroot/index.html` (English and Arabic today).
Copy the `en` block, translate it, and add it as a new language key.

## Code
Shell scripts must stay POSIX `sh` compatible with Android's toybox. Run `sh -n` and ShellCheck before opening a PR.
