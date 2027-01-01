#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

if ! command -v blood >/dev/null 2>&1; then
    PATH="$HOME/.blood/bin:$PATH"
fi

tmp="$(mktemp -d)"
disk="$tmp/disk"
servers=()
cleanup() {
    for pid in "${servers[@]}"; do kill "$pid" 2>/dev/null || true; done
    hdiutil detach "$disk" -force -quiet 2>/dev/null || true
    rm -rf "$tmp"
}
trap cleanup EXIT

blood build rakta.loader.main -o "$tmp/loader"

serve() { # folder, port
    mkdir -p "$1"
    rm -f "$1/port"
    python3 tests/loader/server.py "$1" "${2:-0}" &
    served=$!
    disown "$served"
    for ((i = 0; i < 200; i++)); do
        [[ -f "$1/port" ]] && break
        sleep 0.05
    done
    port="$(cat "$1/port")"
}

serve "$tmp/server"
servers+=("$served")
base="http://127.0.0.1:$port"
read -r -a facts < "$tmp/server/facts"
sum="${facts[3]}"

load() { # kind of server, name, wish
    "$tmp/loader" "$tmp/$2" "$base/$1-$2" "${facts[@]}" "$3" >> "$tmp/$2.out"
}

fail() {
    echo "error: $1" >&2
    return 1
}

shows() { grep -q "$2" "$tmp/$1.out" || fail "$1 never showed: $2"; }

whole() {
    [[ "$(shasum -a 256 "$1/models/hi-mr-ur.tzf" | cut -d ' ' -f 1)" == "$sum" ]] || fail "$1 does not hold the whole pack"
    [[ "$(find "$1/models" -type f | wc -l)" -eq 1 ]] || fail "$1 holds more than the pack"
}

empty() { [[ -z "$(find "$1/models" -type f)" ]] || fail "$1 still holds a file"; }

test_plain() {
    load plain plain fetch
    shows plain "^Kept$"
    whole "$tmp/plain"
    load plain plain delete
    empty "$tmp/plain"
}

test_moved() {
    load moved moved choose
    shows moved "^switch to Hindi$"
    whole "$tmp/moved"
}

test_cut() {
    load cut cut fetch
    shows cut "^Retrying"
    whole "$tmp/cut"
    [[ "$(grep -c whole "$tmp/server/cut-cut.log")" -eq 1 ]] || fail "a cut connection started the download again"
    [[ "$(wc -l < "$tmp/server/cut-cut.log")" -eq 3 ]] || fail "a cut connection took an unexpected number of requests"
    grep -q "bytes=700000-" "$tmp/server/cut-cut.log" || fail "the download did not go on from where it was cut"
}

test_forgetful() {
    load forgetful forgetful fetch
    whole "$tmp/forgetful"
}

test_busy() {
    load busy busy fetch
    shows busy "^Kept$"
    whole "$tmp/busy"
}

test_gone() {
    load gone gone fetch
    shows gone "^Absent This pack cannot be downloaded"
    empty "$tmp/gone"
}

test_damaged() {
    mkdir -p "$tmp/damaged/models"
    echo "the pack before" > "$tmp/damaged/models/hi-mr-ur.tzf"
    load damaged damaged fetch
    shows damaged "The download arrived damaged"
    [[ "$(cat "$tmp/damaged/models/hi-mr-ur.tzf")" == "the pack before" ]] || fail "a damaged download replaced a pack"
    [[ "$(find "$tmp/damaged/models" -type f | wc -l)" -eq 1 ]] || fail "a damaged download was left behind"
}

test_paused() {
    load slow paused pause
    shows paused "^Paused"
    local part="$tmp/paused/models/.hi-mr-ur.tzf.gz.part" size
    size="$(stat -f %z "$part")"
    [[ "$size" -gt 500000 && "$size" -lt "${facts[0]}" ]] || fail "a paused download kept $size bytes"
    load slow paused fetch
    whole "$tmp/paused"
    grep -q "bytes=$size-" "$tmp/server/slow-paused.log" || fail "a paused download did not go on from where it was"
}

test_cancelled() {
    load slow cancelled cancel
    shows cancelled "^Absent"
    empty "$tmp/cancelled"
}

test_killed() {
    "$tmp/loader" "$tmp/killed" "$base/slow-killed" "${facts[@]}" fetch > /dev/null &
    local pid=$! part="$tmp/killed/models/.hi-mr-ur.tzf.gz.part"
    for ((i = 0; i < 400; i++)); do
        [[ "$(stat -f %z "$part" 2>/dev/null || echo 0)" -gt 300000 ]] && break
        sleep 0.02
    done
    kill -9 "$pid"
    wait "$pid" 2>/dev/null || true
    load slow killed fetch
    shows killed "^Paused"
    whole "$tmp/killed"
    [[ "$(grep -c whole "$tmp/server/slow-killed.log")" -eq 1 ]] || fail "a forced quit started the download again"
}

test_offline() {
    local here="$tmp/second" port served pid
    serve "$here"
    "$tmp/loader" "$tmp/offline" "http://127.0.0.1:$port/slow-offline" "${facts[@]}" fetch > "$tmp/offline.out" &
    pid=$!
    for ((i = 0; i < 400; i++)); do
        [[ "$(stat -f %z "$tmp/offline/models/.hi-mr-ur.tzf.gz.part" 2>/dev/null || echo 0)" -gt 300000 ]] && break
        sleep 0.02
    done
    kill -9 "$served"
    for ((i = 0; i < 200; i++)); do
        grep -q "^Retrying" "$tmp/offline.out" && break
        sleep 0.05
    done
    serve "$here" "$port"
    wait "$pid" || fail "the download did not come back after the server did"
    kill "$served"
    shows offline "^Retrying"
    whole "$tmp/offline"
    [[ "$(grep -c whole "$here/slow-offline.log")" -eq 1 ]] || fail "a lost server started the download again"
}

test_full() {
    hdiutil create -quiet -size 4m -fs HFS+ -volname RaktaPacks "$tmp/full.dmg"
    mkdir "$disk"
    hdiutil attach -quiet -nobrowse -mountpoint "$disk" "$tmp/full.dmg"
    "$tmp/loader" "$disk/Rakta" "$base/plain-full" "${facts[@]}" fetch > "$tmp/full.out"
    shows full "There is not enough free space"
    [[ ! -f "$tmp/server/plain-full.log" ]] || fail "a download began without enough space"
}

(sleep 45; pkill -f "^$tmp/loader") &
servers+=($!)
disown "$!"

names=(plain moved cut forgetful busy gone damaged paused cancelled killed offline full)
running=()
for name in "${names[@]}"; do
    "test_$name" &
    running+=($!)
done
failed=0
for i in "${!running[@]}"; do
    wait "${running[$i]}" || { echo "error: ${names[$i]} failed" >&2; failed=1; }
done
if [[ "$failed" -ne 0 ]]; then
    tail -n 20 "$tmp"/*.out >&2
    exit 1
fi
echo "ok: downloads survive cut connections, lost servers, forced quits and pauses, and damaged ones are refused"
