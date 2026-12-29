#!/bin/sh
# Paints the launcher's banner and icon (bake/icon.gd) at a large size, and scales them down into android-tv/.
# tv_banner is supplied at two sizes: 320x180 for a 1080p launcher and 640x360 for a sharper one.
set -e
here=$(cd "$(dirname "$0")/.." && pwd)
godot=${GODOT:-$HOME/.local/opt/godot/Godot_v4.7.2-stable_linux.x86_64}
out=$(mktemp -d "$HOME/.cache/pt-icon-XXXXXX")
trap 'rm -rf "$out"' EXIT
if [ -n "$1" ]; then cp "$1/banner.png" "$1/icon.png" "$out/"
else "$godot" --path "$here" --audio-driver Dummy res://bake/icon.tscn -- "$out"; fi
put() { ffmpeg -v error -y -i "$out/$1.png" -vf "scale=$3:-1:flags=area,unsharp=3:3:0.35" "$here/android-tv/$2.png"; }
put banner banner 320
put banner banner_large 640
put icon icon_wide 432
# the plain icon is the middle two thirds, which is what's seen of the other one
ffmpeg -v error -y -i "$out/icon.png" -vf "crop=iw*2/3:ih*2/3,scale=192:-1:flags=area,unsharp=3:3:0.35" "$here/android-tv/icon.png"
