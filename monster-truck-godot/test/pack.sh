#!/bin/bash
# Test only: runs a test on the contents of build/monster-truck-3d.apk, unpacked somewhere else, so that nothing can be
# found in this folder by mistake. APK=monster-truck-3d-no-voice.apk tries the other one.   test/pack.sh first level=medium
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
godot=${GODOT:-$HOME/.local/opt/godot/Godot_v4.7.2-stable_linux.x86_64}
to=$(mktemp -d)
trap 'rm -rf "$to"' EXIT
unzip -q "$here/build/${APK:-monster-truck-3d.apk}" 'assets/*' -d "$to"
mkdir -p "$to/data"
cp -r "$here/test" "$to/assets/test"
cd "$to/assets"
name=$1
shift
XDG_DATA_HOME="$to/data" "$godot" --path "$to/assets" --audio-driver Dummy ${GODOT_OPTIONS:-} "res://test/$name.tscn" -- pack "$@"
