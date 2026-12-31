#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"
main="$(dirname "$(git rev-parse --path-format=absolute --git-common-dir)")"
clips="${RAKTA_RECORDINGS_DIR:-$main/recordings}"
synthetic="$root/build/speech-synthetic"
tool="$root/build/speech-test"
part="${1:-}"

if ! command -v blood >/dev/null 2>&1; then
    PATH="$HOME/.blood/bin:$PATH"
fi

case "$part" in
    record | score | synthetic) shift ;;
    *)
        echo "usage: scripts/speech-test.sh record [ID...]   read the sentences aloud, or redo some of them" >&2
        echo "       scripts/speech-test.sh score            score the recordings" >&2
        echo "       scripts/speech-test.sh synthetic        check the scorer with the Mac's own voices" >&2
        exit 1
        ;;
esac

if [[ "$part" == record && ! -t 0 ]]; then
    echo "error: recording needs a terminal window" >&2
    exit 1
fi

private_folder() {
    mkdir -p "$1"
    echo '*' > "$1/.gitignore"
}

scripts/build-tinyasr.sh
if [[ "$part" != record ]]; then
    scripts/get-models.sh hi-mr-ur.tzf
fi
mkdir -p build
blood build rakta.speechtest.main -o "$tool"

read_aloud() {
    local id="$1" voice="$2" text="$3"
    [[ -s "$synthetic/$id.wav" ]] && return
    say -v "$voice" --data-format=LEI16@16000 -o "$synthetic/$id.part.wav" "[[slnc 500]] $text [[slnc 500]]"
    mv "$synthetic/$id.part.wav" "$synthetic/$id.wav"
}

case "$part" in
    record)
        private_folder "$clips"
        before="$(stty -g)"
        trap 'stty "$before"' EXIT
        stty -icanon -echo min 0 time 1
        "$tool" record "$clips" "$@"
        ;;
    score)
        "$tool" score "$clips"
        ;;
    synthetic)
        private_folder "$synthetic"
        busy=0
        "$tool" list > "$synthetic/list.txt"
        while IFS=$'\t' read -r id language text; do
            voice="Lekha"
            [[ "$language" == *English ]] && voice="Rishi"
            read_aloud "$id" "$voice" "$text" &
            busy=$((busy + 1))
            if ((busy % 4 == 0)); then wait; fi
        done < "$synthetic/list.txt"
        wait
        "$tool" synthetic "$synthetic"
        ;;
esac
