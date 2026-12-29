#!/bin/bash
# Puts the family's own recordings, from letter-sounds/ at the top of the repo, into baked/voice.res. Whatever is missing
# is said another way, so the game works without any. To leave them all out: tools/voice.sh none
# It takes the clips that letter-sounds/prepare.py has made, so run that first after recording.
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
godot=${GODOT:-$HOME/.local/opt/godot/Godot_v4.7.2-stable_linux.x86_64}
from=${LETTER_SOUNDS:-$here/../letter-sounds}
to=${VOICE_OUT:-res://baked/voice.res}
[ -n "${VOICE_OUT:-}" ] || rm -f "$here/baked/voice.res"
if [ "${1:-}" = none ]; then
	echo "no recordings: the machine's voice says everything"
	exit
fi
timeout 60 "$godot" --headless --path "$here" --script res://bake/voice.gd -- "$(realpath "$from")/clips" "$(realpath "$from")/phrases.json" "$to"
