#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

if ! command -v blood >/dev/null 2>&1; then
    PATH="$HOME/.blood/bin:$PATH"
fi

identity="${RAKTA_SIGN_IDENTITY:-Rakta}"
app="build/Rakta.app"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
new="$tmp/Rakta.app"
resources="$new/Contents/Resources"

draw_icon() {
    local source="$1" pixels="$2" name="$3"
    sips -s format png -z "$pixels" "$pixels" "$tmp/$source.svg" --out "$tmp/Rakta.iconset/icon_$name.png" >/dev/null
}

add_margin() {
    awk '{
        if (!done && match($0, /viewBox="[^"]*"/)) {
            split(substr($0, RSTART + 9, RLENGTH - 10), box, " ")
            edge = box[3] * 100 / 824
            size = box[3] + 2 * edge
            $0 = substr($0, 1, RSTART - 1) sprintf("viewBox=\"%.2f %.2f %.2f %.2f\"", box[1] - edge, box[2] - edge, size, size) substr($0, RSTART + RLENGTH)
            done = 1
        }
        print
    }' "design/logo/$1.svg" > "$tmp/$1.svg"
}

scripts/build-tinyasr.sh
scripts/get-models.sh

mkdir -p build "$new/Contents/MacOS" "$resources/models" "$tmp/Rakta.iconset"
blood build rakta.main -o "$new/Contents/MacOS/Rakta"

while read -r name _; do
    [[ -z "$name" || "$name" == \#* || ! -f "models/$name" ]] && continue
    cp "models/$name" "$resources/models/"
done < scripts/models.txt

for source in app-icon app-icon-small app-icon-tiny; do add_margin "$source"; done
draw_icon app-icon-tiny 16 16x16
draw_icon app-icon-small 32 16x16@2x
draw_icon app-icon-small 32 32x32
draw_icon app-icon 64 32x32@2x
draw_icon app-icon 128 128x128
draw_icon app-icon 256 128x128@2x
draw_icon app-icon 256 256x256
draw_icon app-icon 512 256x256@2x
draw_icon app-icon 512 512x512
draw_icon app-icon 1024 512x512@2x
iconutil -c icns "$tmp/Rakta.iconset" -o "$resources/Rakta.icns"
cp design/logo/menubar-ra.svg "$resources/menubar.svg"

version="$(sed -n 's/^ *"\([0-9][0-9.]*\)"$/\1/p' core/version.blood)"
if [[ -z "$version" ]]; then
    echo "error: no version was found in core/version.blood" >&2
    exit 1
fi
sed "s/VERSION/$version/" app/mac/Info.plist > "$new/Contents/Info.plist"
plutil -lint -s "$new/Contents/Info.plist"

if security find-identity -p codesigning | grep -Fq "\"$identity\""; then
    codesign --force --timestamp=none --sign "$identity" "$new"
    signed="Signed with \"$identity\", so macOS keeps its permissions when you update it."
else
    codesign --force --sign - "$new"
    signed="No \"$identity\" certificate was found, so macOS will ask for the permissions again after each build. See docs/MAC-APP.md."
fi
codesign --verify --strict "$new"

rm -rf "$app"
mv "$new" "$app"
echo "$app is ready."
echo "$signed"
echo "To install it, quit Rakta and run:"
echo "  rm -rf /Applications/Rakta.app && ditto $app /Applications/Rakta.app && open /Applications/Rakta.app"
