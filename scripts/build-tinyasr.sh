#!/usr/bin/env bash
set -euo pipefail

commit="c2e03f26442ab2e4b9e14c3919a85eede2f86d84"
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
src="$root/build/tinyasr-src"
out="$root/native/asr/build"
patch="$root/native/asr/phrases.patch"
made="$commit $(shasum -a 256 "$patch" | cut -d ' ' -f 1)"

if [[ -f "$out/libtinyasr.a" && "$(cat "$out/commit" 2>/dev/null)" == "$made" ]]; then
    echo "TinyASR is ready"
    exit 0
fi
if ! command -v cargo >/dev/null 2>&1; then
    echo "error: Rust is not installed. See https://rustup.rs" >&2
    exit 1
fi

mkdir -p "$src" "$out"
if [[ ! -d "$src/.git" ]]; then
    git -C "$src" init -q
    git -C "$src" remote add origin https://github.com/dkaraush/tinyasr.git
fi
if ! git -C "$src" cat-file -e "$commit:Cargo.toml" 2>/dev/null; then
    git -C "$src" sparse-checkout set --no-cone /Cargo.toml /src/ /include/
    git -C "$src" fetch -q --depth 1 --filter=blob:none origin "$commit"
fi
git -C "$src" checkout -q --force --detach "$commit"
git -C "$src" apply "$patch"
(cd "$src" && cargo build --release --features c-api)

rm -f "$out/commit"
cp "$src/target/release/libtinyasr.a" "$src/include/tinyasr.h" "$out/"
echo "$made" > "$out/commit"
echo "TinyASR is ready"
