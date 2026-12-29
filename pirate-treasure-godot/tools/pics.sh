#!/bin/sh
# Photographs the 3D models for the tray and the shop into art/pics/. Needs a screen. Run it after changing how the
# treasure or the ship's parts look, and then tools/bake.sh.
here=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "$here/art/pics"
exec "${GODOT:-$HOME/.local/opt/godot/Godot_v4.7.2-stable_linux.x86_64}" --path "$here" --audio-driver Dummy res://bake/pics.tscn
