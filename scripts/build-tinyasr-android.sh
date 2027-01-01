#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
target="aarch64-linux-android"
src="$root/build/tinyasr-src"
made="$root/native/asr/build/commit"
out="$root/native/asr/build/android"
cargo="${RAKTA_CARGO:-$HOME/.cargo/bin/cargo}"
rustup="$(dirname "$cargo")/rustup"

if [[ -f "$made" && ! -d "$src/.git" ]]; then rm -f "$made"; fi
"$root/scripts/build-tinyasr.sh"

if [[ ! -f "$out/libtinyasr.a" ]] || ! cmp -s "$made" "$out/commit"; then
    if [[ ! -x "$rustup" ]] || ! "$rustup" target list --installed | grep -qx "$target"; then
        echo "error: Rust cannot build for Android yet. Run: rustup target add $target" >&2
        exit 1
    fi
    (cd "$src" && PATH="$(dirname "$cargo"):$PATH" "$cargo" build --release --features c-api --target "$target")
    mkdir -p "$out"
    rm -f "$out/commit"
    cp "$src/target/$target/release/libtinyasr.a" "$out/"
    cp "$made" "$out/commit"
fi
for part in probe native; do
    mkdir -p "$root/android/$part/build"
    cp "$out/libtinyasr.a" "$root/android/$part/build/"
done
echo "TinyASR for Android is ready"
