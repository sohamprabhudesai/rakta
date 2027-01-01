#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
scripts/build-android.sh
adb install --user 0 -r build/Rakta.apk
adb shell am start --user 0 -n io.github.sohamprabhudesai.rakta/.ClipActivity
