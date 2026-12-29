#!/bin/bash
# Photographs the banner and the icons for the TV's home screen (android-tv/*.png). Run it after changing
# how the golfers look, then build the app again. It needs a screen, and opens a window for a few seconds.
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
godot=${GODOT:-$HOME/.local/opt/godot/Godot_v4.7.2-stable_linux.x86_64}
timeout 100 "$godot" --path "$here" --audio-driver Dummy res://bake/badge.tscn
