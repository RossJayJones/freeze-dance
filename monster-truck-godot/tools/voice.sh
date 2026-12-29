#!/bin/bash
# Puts the family's own recordings, from letter-sounds/ at the top of the repo, into baked/voice.res. Whatever is missing
# is said by the machine's voice instead, so the game works without any. To leave them all out: tools/voice.sh none
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
godot=${GODOT:-$HOME/.local/opt/godot/Godot_v4.7.2-stable_linux.x86_64}
from=${LETTER_SOUNDS:-$here/../letter-sounds}
rm -f "$here/baked/voice.res"
if [ "${1:-}" = none ]; then
	echo "no recordings: the machine's voice says everything"
	exit
fi
if [ -f "$from/prepare.py" ]; then
	python3 -B "$from/prepare.py" || echo "some recordings couldn't be prepared"
fi
timeout 60 "$godot" --headless --path "$here" --script res://bake/voice.gd -- "$from/clips" "$from/phrases.json"
