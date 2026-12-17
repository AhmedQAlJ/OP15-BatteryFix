#!/bin/sh
# Usage: REPO=user/OP15-BatteryFix ./build.sh [version] [versionCode]
# Builds dist/OP15_BatteryFix_<version>.zip with updateJson injected.
set -e
cd "$(dirname "$0")"
VERSION=${1:-$(grep '^version=' module/module.prop | cut -d= -f2)}
CODE=${2:-$(grep '^versionCode=' module/module.prop | cut -d= -f2)}
rm -rf build dist && mkdir -p build dist
cp -r module/. build/
sed -i "s/^version=.*/version=$VERSION/; s/^versionCode=.*/versionCode=$CODE/" build/module.prop
if [ -n "$REPO" ]; then
  sed -i '/^updateJson=/d' build/module.prop
  echo "updateJson=https://raw.githubusercontent.com/$REPO/main/update.json" >> build/module.prop
fi
chmod 755 build/*.sh
for f in build/*.sh; do sh -n "$f"; done
(cd build && zip -r "../dist/OP15_BatteryFix_$VERSION.zip" . >/dev/null)
echo "Built dist/OP15_BatteryFix_$VERSION.zip (code $CODE)"
