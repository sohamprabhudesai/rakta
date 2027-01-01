#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

if ! command -v blood >/dev/null 2>&1; then
    PATH="$HOME/.blood/bin:$PATH"
fi

folder="$PWD/build/names-test"
tool="$folder/tool"
parts=6
set="${1:-all}"

case "$set" in
    all | design | new | hinglish | unrelated | several) ;;
    *)
        echo "usage: scripts/names-test.sh [design | new | hinglish | unrelated | several]" >&2
        exit 1
        ;;
esac

scripts/build-tinyasr.sh
scripts/get-models.sh hi-mr-ur.tzf
mkdir -p "$folder"
blood build rakta.namestest.main -o "$tool"

read_aloud() {
    local path="$1" voice="$2" text="$3"
    [[ -s "$path" ]] && return
    say -v "$voice" --data-format=LEI16@16000 -o "${path%.wav}.part.wav" "[[slnc 300]] $text [[slnc 300]]"
    mv "${path%.wav}.part.wav" "$path"
}

in_parts() {
    local waiting=() part failed=0
    for ((part = 0; part < parts; part++)); do
        caffeinate -i nice -n 10 "$tool" "$1" "$folder" "$part" "$parts" "$set" &
        waiting+=($!)
    done
    for part in "${waiting[@]}"; do wait "$part" || failed=1; done
    return "$failed"
}

busy=0
"$tool" clips "$folder" > "$folder/clips.tsv"
while IFS=$'\t' read -r path voice text; do
    read_aloud "$path" "$voice" "$text" &
    busy=$((busy + 1))
    if ((busy % parts == 0)); then wait; fi
done < "$folder/clips.tsv"
wait

made_from="$(cat native/asr/build/* scripts/models.txt tools/names-test/sentences.txt tools/names-test/cases.blood core/letters*.blood | shasum -a 256 | cut -d' ' -f1)"
if [[ "$(cat "$folder/plain.txt" 2>/dev/null)" != "$made_from" ]]; then
    rm -f "$folder"/plain-*.tsv "$folder/plain.txt"
    in_parts plain
    echo "$made_from" > "$folder/plain.txt"
fi
rm -f "$folder"/favoured-*.tsv "$folder"/full-*.tsv "$folder"/offers-*.tsv "$folder"/timed-*.tsv
in_parts saved
caffeinate -i "$tool" timed "$folder"
"$tool" report "$folder"
