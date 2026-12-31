#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

if ! command -v blood >/dev/null 2>&1; then
    PATH="$HOME/.blood/bin:$PATH"
fi

lanes=4
rounds=10
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

blood build rakta.quitter.main -o "$tmp/quitter"
blood build rakta.saver.main -o "$tmp/saver"

quit_often() {
    local lane="$tmp/$1" pid asked=0 kept cut_off=0 moment
    mkdir "$lane"
    for ((round = 0; round < rounds; round++)); do
        "$tmp/quitter" "$lane/Rakta" > "$lane/out" 2>> "$lane/times" &
        pid=$!
        moment=ready
        if ((round % 2)); then moment=inserting; fi
        for ((i = 0; i < 1000; i++)); do
            grep -q "$moment" "$lane/out" && break
            sleep 0.02
        done
        sleep "0.$((RANDOM % 900 + 100))"
        kill -9 "$pid"
        wait "$pid" 2>/dev/null || true
        asked=$((asked + $(grep -c inserting "$lane/out" || true)))
        "$tmp/saver" read "$lane/Rakta" > "$lane/read" || {
            echo "error: the saved transcripts could not be read after a forced quit" >&2
            return 1
        }
        kept=$(grep -c . "$lane/read" || true)
        if [[ "$kept" -lt "$asked" ]]; then
            echo "error: $asked transcripts reached insertion but only $kept are on disk" >&2
            return 1
        fi
    done
    cut_off=$( (grep -l '"fate":"waiting"' "$lane/Rakta/history/"*.json || true) | wc -l)
    echo "$asked $cut_off" > "$lane/result"
}

lane_pids=()
for ((lane = 0; lane < lanes; lane++)); do
    quit_often "$lane" &
    lane_pids+=($!)
done
lost=0
for pid in "${lane_pids[@]}"; do wait "$pid" || lost=1; done
if [[ "$lost" -ne 0 ]]; then exit 1; fi

read -r asked cut_off < <(cat "$tmp"/*/result | awk '{ a += $1; c += $2 } END { print a, c }')
if [[ "$asked" -eq 0 || "$cut_off" -eq 0 ]]; then
    echo "error: no quit landed between saving and the end of insertion, so nothing was proved" >&2
    exit 1
fi
echo "ok: $((lanes * rounds)) forced quits, $cut_off before insertion was recorded, and all $asked transcripts are on disk"
