#!/bin/bash
# Takes the picture of each call (art/photos/*.png) in its 3D place. Run it after adding a call, or changing how its place looks,
# and then tools/bake.sh. It needs a screen, and opens a window for a few seconds.
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
godot=${GODOT:-$HOME/.local/opt/godot/Godot_v4.7.2-stable_linux.x86_64}
timeout 100 "$godot" --path "$here" --audio-driver Dummy res://bake/photos.tscn
