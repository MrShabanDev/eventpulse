#!/usr/bin/env bash
# Invoked by the Android emulator CI job after the emulator has booted.
# No hosted backend, private keys or real user data are used.
set -euo pipefail

mkdir -p build/emulator-evidence
adb wait-for-device
adb shell input keyevent 82
adb shell wm size | tee build/emulator-evidence/device-info.txt
adb shell wm density | tee -a build/emulator-evidence/device-info.txt
adb shell getprop ro.build.version.release | tee -a build/emulator-evidence/device-info.txt
adb install -r build/app/outputs/flutter-apk/app-debug.apk
adb shell am start -W -n com.eventpulse.app/.MainActivity

# Check the installed production entrypoint, not just the instrumented test
# app. UIAutomator exposes Flutter's Android semantics to the accessibility
# tree; allow time for the first Flutter frame on a cold emulator.
python3 - <<'PY'
import subprocess
import time

deadline = time.monotonic() + 75
last_xml = ''
while time.monotonic() < deadline:
    try:
        subprocess.run(
            ['adb', 'shell', 'uiautomator', 'dump', '/sdcard/eventpulse-window.xml'],
            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
            timeout=15, check=True,
        )
        last_xml = subprocess.check_output(
            ['adb', 'shell', 'cat', '/sdcard/eventpulse-window.xml'],
            timeout=5, text=True,
        )
        if 'Backend not configured' in last_xml:
            print('Installed app displayed the expected backend setup screen.')
            break
    except (subprocess.SubprocessError, OSError):
        pass
    time.sleep(2)
else:
    print('::error::Installed Android app did not show the expected setup screen.')
    print('Last Android accessibility dump:', last_xml[:2500])
    raise SystemExit(1)
PY
adb exec-out screencap -p > build/emulator-evidence/android-setup.png
adb shell am force-stop com.eventpulse.app

# This test target uses synthetic data and a fixture router for screens 06–10.
# It also invokes the production main() and the real connectivity plugin.
set +e
flutter test --no-pub -d emulator-5554 --reporter expanded \
  integration_test/android_device_smoke_test.dart 2>&1 | tee /tmp/android-device-test.log
status=${PIPESTATUS[0]}
set -e
if [ "$status" -ne 0 ]; then
  python3 - <<'PY'
from pathlib import Path
import re
text = Path('/tmp/android-device-test.log').read_text(errors='replace')
positions = [m.start() for m in re.finditer(r'EXCEPTION CAUGHT|Expected:|\[E\]|Error:', text)]
for position in positions[:8] or [max(0, len(text) - 3500)]:
    excerpt = text[max(0, position - 300):position + 2400]
    print('::error::' + excerpt.replace('%', '%25').replace('\r', '%0D').replace('\n', '%0A'))
PY
fi
exit "$status"
