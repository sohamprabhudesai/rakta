#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
list="$root/scripts/models.txt"
dest="${RAKTA_MODELS_DIR:-$root/models}"
revision="0b8ad96c026b90e3d47e20fa2b3d7b0c87a68239"
base="${RAKTA_MODELS_URL:-https://huggingface.co/TelegramMessenger/TinyASR/resolve/$revision/models}"

sha256() { shasum -a 256 "$1" | cut -d ' ' -f 1; }

verify() { # file, expected SHA-256, name to show
    local actual
    actual="$(sha256 "$1")"
    if [[ "$actual" != "$2" ]]; then
        echo "error: $3 is corrupted or has changed, so it was not installed." >&2
        echo "  expected SHA-256 $2" >&2
        echo "  got              $actual" >&2
        return 1
    fi
}

mkdir -p "$dest"
tmp="$(mktemp -d "$dest/.download.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT

asked=" $* "
for name in "$@"; do
    if ! grep -q "^$name " "$list"; then
        echo "error: $name is not in scripts/models.txt" >&2
        exit 1
    fi
done

while read -r name packed unpacked when; do
    [[ -z "$name" || "$name" == \#* ]] && continue
    [[ "$when" == "extra" && "$asked" != *" $name "* ]] && continue
    if [[ -f "$dest/$name" ]]; then
        if [[ "$(sha256 "$dest/$name")" == "$unpacked" ]]; then
            echo "$name is ready"
            continue
        fi
        echo "$name is corrupted. Downloading it again."
    else
        echo "Downloading $name"
    fi
    curl -fsSL --retry 3 --connect-timeout 30 -o "$tmp/$name.gz" "$base/$name.gz"
    verify "$tmp/$name.gz" "$packed" "$name.gz"
    gunzip "$tmp/$name.gz"
    verify "$tmp/$name" "$unpacked" "$name"
    mv -f "$tmp/$name" "$dest/$name"
    echo "$name is ready"
done < "$list"
