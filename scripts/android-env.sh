#!/usr/bin/env bash
export ANDROID_HOME="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
export ANDROID_NDK_HOME="${ANDROID_NDK_HOME:-$ANDROID_HOME/ndk/28.2.13676358}"
if [[ ! -d "$ANDROID_NDK_HOME/toolchains/llvm/prebuilt" ]]; then
    echo "error: the Android NDK is not in $ANDROID_NDK_HOME. See docs/ANDROID.md" >&2
    exit 1
fi
if ! command -v blood >/dev/null 2>&1; then
    PATH="$HOME/.blood/bin:$PATH"
fi
