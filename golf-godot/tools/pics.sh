#!/bin/bash
# Photographs the voxel models for the flat pictures (art/pics): faces, balls, clubs and the star. Run it after changing
# how one of them looks, then run tools/bake.sh. It needs a screen, and opens a window for a few seconds.
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
godot=${GODOT:-$HOME/.local/opt/godot/Godot_v4.7.2-stable_linux.x86_64}
timeout 100 "$godot" --path "$here" --audio-driver Dummy res://bake/pics.tscn
