#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
source scripts/android-env.sh
if [[ -z "${JAVA_HOME:-}" && -d /opt/homebrew/opt/openjdk@21 ]]; then
    export JAVA_HOME="/opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home"
fi

commit="c3b7430d145ebedb7248e0b92a86780d14c8c211"
ui="build/blood-ui/pkg/ui"
host="android/native/build/host"
staged="android/app/build/staged"

if ! grep -q "commit: \"$commit\"" package.lock; then
    echo "error: package.lock uses another version of Blood than scripts/build-android.sh" >&2
    exit 1
fi

scripts/build-tinyasr-android.sh
scripts/get-models.sh

if [[ "$(git -C build/blood-ui rev-parse HEAD 2>/dev/null)" != "$commit" || ! -d "$ui" ]]; then
    mkdir -p build/blood-ui
    if [[ ! -d build/blood-ui/.git ]]; then
        git -C build/blood-ui init -q
        git -C build/blood-ui remote add origin https://github.com/anomalyco/blood.git
    fi
    git -C build/blood-ui sparse-checkout set --no-cone /pkg/ui/
    git -C build/blood-ui fetch -q --depth 1 --filter=blob:none origin "$commit"
    git -C build/blood-ui checkout -q --detach "$commit"
fi

rm -rf "$host" "$staged"
mkdir -p "$host/android" "$host/mac" "$staged/java" "$staged/jniLibs/arm64-v8a" "$staged/assets/fonts"
cp "$ui"/{ui_host_abi.h,ui_host_abi_gen.h,ui_clips.h,ui_icons.h,ui_ime.h} "$host/"
cp "$ui/mac/ui_types.h" "$host/mac/"
cp "$ui/android/AndroidApp.h" "$host/android/"
cp -R "$ui/android/host" "$host/android/host"
cp -R "$ui/android/java/" "$staged/java/"
cp models/en-ru-uk.tzf models/silero_vad.onnx tests/fixtures/jfk.wav "$staged/assets/"
cp kit/fonts/*.ttf kit/fonts/OFL.txt "$staged/assets/fonts/"

blood build rakta.phone --emit cdylib --target android-arm64 -o "$staged/jniLibs/arm64-v8a/librakta.so"
(cd android && ./gradlew --quiet assembleDebug)
cp android/app/build/outputs/apk/debug/app-debug.apk build/Rakta.apk
echo "build/Rakta.apk is ready"
