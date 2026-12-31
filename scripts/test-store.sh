#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if ! command -v blood >/dev/null 2>&1; then
    PATH="$HOME/.blood/bin:$PATH"
fi

rounds=40
tmp="$(mktemp -d)"
disk="$tmp/disk"
cleanup() {
    hdiutil detach "$disk" -force -quiet 2>/dev/null || true
    rm -rf "$tmp"
}
trap cleanup EXIT

saver="$tmp/saver"
(cd "$root" && blood build rakta.saver.main -o "$saver")

expect_saved() {
    sort "$1" > "$tmp/want"
    if ! "$saver" read "$2" > "$tmp/read"; then
        echo "error: a saved transcript is unreadable" >&2
        exit 1
    fi
    sort "$tmp/read" > "$tmp/got"
    if [[ -n "$(comm -23 "$tmp/want" "$tmp/got")" ]]; then
        echo "error: a saved transcript was lost" >&2
        exit 1
    fi
    if [[ -n "$(find "$2" -name '*.tmp')" ]]; then
        echo "error: an unfinished file was left behind" >&2
        exit 1
    fi
}

touch "$tmp/said"
cut_off=0
for ((round = 0; round < rounds; round++)); do
    "$saver" save "$tmp/history" >> "$tmp/said" &
    pid=$!
    sleep "0.0$((RANDOM % 90 + 10))"
    kill -9 "$pid"
    wait "$pid" 2>/dev/null || true
    if [[ -n "$(find "$tmp/history" -name '*.tmp' 2>/dev/null)" ]]; then
        cut_off=$((cut_off + 1))
    fi
    expect_saved "$tmp/said" "$tmp/history"
done
saved=$(wc -l < "$tmp/said" | tr -d ' ')
if [[ "$cut_off" -eq 0 || "$saved" -eq 0 ]]; then
    echo "error: no quit landed inside a save, so nothing was proved" >&2
    exit 1
fi
echo "ok: $rounds forced quits, $cut_off inside a save, and all $saved saved transcripts read back"

hdiutil create -quiet -size 4m -fs HFS+ -volname RaktaFull "$tmp/full.dmg"
mkdir "$disk"
hdiutil attach -quiet -nobrowse -mountpoint "$disk" "$tmp/full.dmg"
"$saver" fill "$disk/Rakta" > "$tmp/filled"
if [[ ! -s "$tmp/filled" ]]; then
    echo "error: nothing was saved before the disk filled up" >&2
    exit 1
fi
expect_saved "$tmp/filled" "$disk/Rakta"
echo "ok: a full disk is reported and the $(wc -l < "$tmp/filled" | tr -d ' ') earlier transcripts read back"
