#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
scripts/build-android.sh
adb install -r build/Rakta.apk
adb shell am start -n io.github.sohamprabhudesai.rakta/.ClipActivity
