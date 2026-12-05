#!/usr/bin/env bash
# Runs inside the Android emulator job: grants permissions as soon as the app
# is installed (the 1.5 s loading screen leaves time), puts the phone about
# 200 m from the demo parking spot, then drives the app and saves screenshots.
set -euo pipefail
trap 'kill $(jobs -p) 2>/dev/null || true' EXIT
PKG=com.gacharya.wheredidipark

adb emu geo fix 144.96690 -37.81640 || true
adb shell settings put system screen_off_timeout 600000 || true

(
  for _ in $(seq 1 600); do
    if adb shell pm list packages | grep -q "$PKG"; then
      adb shell pm grant "$PKG" android.permission.ACCESS_FINE_LOCATION || true
      adb shell pm grant "$PKG" android.permission.ACCESS_COARSE_LOCATION || true
      adb shell pm grant "$PKG" android.permission.POST_NOTIFICATIONS || true
      break
    fi
    sleep 0.3
  done
) &

# Keep feeding the emulator a position so the stream has fixes.
( for _ in $(seq 1 400); do adb emu geo fix 144.96690 -37.81640 >/dev/null 2>&1 || true; sleep 1; done ) &

status=0
touch pubspec.yaml
flutter drive \
  --driver=test_driver/integration_test.dart \
  --target=integration_test/screenshots_test.dart \
  --use-application-binary=build/app/outputs/flutter-apk/app-debug.apk || status=$?
echo "flutter drive exit code: $status"

ls -la docs/screenshots
# Succeed only if every screenshot was written in this run.
fresh=$(find docs/screenshots -name '*.png' -newer pubspec.yaml | wc -l)
echo "fresh screenshots: $fresh"
[ "$fresh" -ge 8 ]
