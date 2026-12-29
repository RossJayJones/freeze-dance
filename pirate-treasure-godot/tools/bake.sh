#!/bin/bash
# Works out every shape, sound and picture ahead of time, into baked/things.res. Run it after changing the
# drawings (art.gd, sea_art.gd, kit.gd), sound.gd, pictures.gd, levels.md or anything in art/. The game still runs without it, but starts more slowly.
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
godot=${GODOT:-$HOME/.local/opt/godot/Godot_v4.7.2-stable_linux.x86_64}
timeout 200 "$godot" --headless --path "$here" --script res://bake/bake.gd
