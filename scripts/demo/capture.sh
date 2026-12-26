#!/usr/bin/env bash
# App Store captures from the real app with the drawn sample pictures: iPhone 6.9-inch (1320x2868).
# Runs on a macOS runner; output: fastlane/raw/<language>/*.png
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
BUNDLE=com.iletai.purgeswipe.dev
cd "$ROOT"
xcodegen generate
PHONE=$(xcrun simctl list devices available -j | python3 -I -c "
import json,re,sys
found=[x for r in json.load(sys.stdin)['devices'].values() for x in r if re.search('iPhone.*Pro Max',x['name'])]
print(sorted(found,key=lambda x:x['name'])[-1]['udid'])")
xcodebuild build -project PurgeSwipe.xcodeproj -scheme PurgeSwipe-Dev -configuration Debug-Dev \
  -destination "id=$PHONE" -derivedDataPath "$ROOT/build" CODE_SIGNING_ALLOWED=NO -quiet
xcrun simctl boot "$PHONE" || true
xcrun simctl bootstatus "$PHONE" -b
xcrun simctl status_bar "$PHONE" override --time "9:41" --dataNetwork wifi --wifiMode active --wifiBars 3 \
  --cellularMode active --cellularBars 4 --batteryState discharging --batteryLevel 100
xcrun simctl install "$PHONE" "$ROOT/build/Build/Products/Debug-Dev-iphonesimulator/PurgeSwipe.app"
sleep 90   # a freshly booted simulator shows system banners during its first minute
for lang in ${LANGS:-vi en es de ja fr pt-BR}; do
  out="$ROOT/fastlane/raw/$lang"; mkdir -p "$out"
  for name in home deck groups review videos; do
    xcrun simctl terminate "$PHONE" "$BUNDLE" 2>/dev/null || true
    xcrun simctl launch "$PHONE" "$BUNDLE" -AppleLanguages "($lang)" -AppleLocale "${lang/-/_}" \
      -hasCompletedOnboarding YES -demoLibrary "$ROOT/scripts/demo/library" -demoScreen "$name" >/dev/null
    sleep 7
    xcrun simctl io "$PHONE" screenshot "$out/$name.png" >/dev/null
  done
done
