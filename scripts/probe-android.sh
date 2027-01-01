#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
source scripts/android-env.sh

scripts/build-tinyasr-android.sh
scripts/get-models.sh
blood build rakta.probe.main --target android-arm64 -o android/probe/build/probe

folder="/data/local/tmp/rakta"
adb shell mkdir -p "$folder"
adb push android/probe/build/probe models/en-ru-uk.tzf models/silero_vad.onnx tests/fixtures/jfk.wav "$folder/"
adb shell chmod 755 "$folder/probe"
echo "Phone: $(adb shell getprop ro.product.manufacturer) $(adb shell getprop ro.product.model), Android $(adb shell getprop ro.build.version.release)"
adb shell "$folder/probe" "$folder"
