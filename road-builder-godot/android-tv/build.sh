#!/bin/bash
# Builds build/road-builder-3d.apk, a debug build for the TV, or for a phone. See "On the TV" in README.md for what it needs.
# It has the family's own recordings in it, if there are any here, so it must never be published. With "no-voice" they're
# left out, and it's build/road-builder-3d-no-voice.apk.
#
# "store" makes build/road-builder-store.aab instead: a release bundle for the Play Store, without recordings. It takes its
# settings from the environment, so that nothing private is ever written here (see "For the Play Store" in README.md):
#   STORE_ID=<package id>  STORE_CODE=<whole number, higher each time>  STORE_VERSION=<such as 1.0>
#   GODOT_ANDROID_KEYSTORE_RELEASE_PATH, _USER and _PASSWORD: the upload key. Without it, the bundle isn't signed.
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
godot=${GODOT:-$HOME/.local/opt/godot/Godot_v4.7.2-stable_linux.x86_64}
version=4.7.2.stable
apk=road-builder-3d.apk
recordings=
if [ "${1:-}" = no-voice ]; then
	apk=road-builder-3d-no-voice.apk
	recordings=none
	trap '"$here/tools/voice.sh"' EXIT      # put them back for playing here
elif [ "${1:-}" = store ]; then
	apk=road-builder-store.aab
	recordings=none
	id=${STORE_ID:-com.example.roadbuilder} code=${STORE_CODE:-1} name=${STORE_VERSION:-1.0} signed=false
	[[ $id =~ ^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$ && $code =~ ^[1-9][0-9]*$ && $name =~ ^[0-9][0-9.]*$ ]] || { echo "STORE_ID, STORE_CODE or STORE_VERSION isn't right"; exit 1; }
	[ "$id" != com.roadbuilder3d.tv ] || { echo "That id is the family TV's own"; exit 1; }
	key=${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:-}
	if [ -n "$key" ]; then
		[ -f "$key" ] && [ -n "${GODOT_ANDROID_KEYSTORE_RELEASE_USER:-}" ] && [ -n "${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:-}" ] || { echo "The key needs its file, its name (_USER) and its password"; exit 1; }
		case $(realpath "$key") in "$(realpath "$here/..")"/*) echo "Keep the key outside this repo: it's public"; exit 1;; esac
		signed=true
	fi
	# Godot only takes these from the file, so they're put in for the length of the build
	kept=$(mktemp)
	cp "$here/export_presets.cfg" "$kept"
	trap 'cp "$kept" "$here/export_presets.cfg"; rm -f "$kept"; "$here/tools/voice.sh"' EXIT
	python3 - "$here/export_presets.cfg" "$id" "$code" "$name" $signed <<'P'
import re, sys
p, id, code, name, signed = sys.argv[1:]
a, b = open(p).read().split("[preset.1]")
for k, v in [("package/unique_name", '"%s"' % id), ("version/code", code), ("version/name", '"%s"' % name), ("package/signed", signed)]:
    b, n = re.subn("(?m)^%s=.*$" % k, lambda m: "%s=%s" % (k, v), b)
    assert n == 1, k
open(p, "w").write(a + "[preset.1]" + b)
P
elif [ -n "${1:-}" ]; then
	echo "usage: build.sh [no-voice | store]"
	exit 1
fi
# The presets are marked not runnable on purpose: with a runnable one, Godot itself calls adb, and stops the adb server
# as it closes, which drops the connection to the TV.
source=$HOME/.local/share/godot/export_templates/$version/android_source.zip
[ -f "$source" ] || { echo "Godot's Android template is missing: $source"; exit 1; }

# Godot's Android project, fresh each time, with our changes on top
rm -rf "$here/android"
mkdir -p "$here/android/build" "$here/build"
touch "$here/android/.gdignore" "$here/build/.gdignore"
echo "$version" > "$here/android/.build_version"
unzip -q "$source" -d "$here/android/build"
cd "$here/android/build"
chmod +x gradlew
cp "$here/android-tv/GodotApp.java" src/main/java/com/godot/game/GodotApp.java
mkdir -p res/drawable-{xhdpi,xxhdpi,xxxhdpi} res/drawable res/drawable-nodpi
mkdir -p res/drawable-television       # a phone's screen may be any shape, so there GodotApp.java draws it
cp "$here/android-tv/fm_splash.xml" res/drawable-television/
cp "$here/android-tv/fm_splash_phone.xml" res/drawable/fm_splash.xml
cp "$here/android-tv/"fm_splash_*.png res/drawable-nodpi/
cp "$here/android-tv/fm_theme.xml" res/values/
cp "$here/android-tv/banner_320.png" res/drawable-xhdpi/tv_banner.png      # a TV takes the size its screen needs
cp "$here/android-tv/banner_480.png" res/drawable-xxhdpi/tv_banner.png
cp "$here/android-tv/banner_640.png" res/drawable-xxxhdpi/tv_banner.png
echo 'android.builder.sdkDownload=false' >> gradle.properties   # never add to the SDK by itself
python3 - src/main/AndroidManifest.xml <<'P'
import sys
p = sys.argv[1]
s = open(p).read()
def put(old, new):
    global s
    assert s.count(old) == 1, old
    s = s.replace(old, new)
# no touchscreen needed, and let it find the TV's speech engine (Android 11 on)
put('    <application\n', '''    <uses-feature android:name="android.hardware.touchscreen" android:required="false" />
    <uses-feature android:name="android.software.leanback" android:required="false" />

    <queries>
        <intent><action android:name="android.intent.action.TTS_SERVICE" /></intent>
    </queries>

    <application
        android:banner="@drawable/tv_banner"
''')
# so that starting it again with another level reaches the game that's running
put('android:launchMode="singleInstancePerTask"', 'android:launchMode="singleTask"')
put('android:theme="@style/GodotAppSplashTheme"', 'android:theme="@style/FunnyMonkeyTheme"')
put('android:supportsPictureInPicture="true"', 'android:supportsPictureInPicture="false"')
open(p, 'w').write(s)
P

"$godot" --headless --path "$here" --import
"$here/tools/bake.sh"
"$here/tools/voice.sh" $recordings
"$godot" --headless --path "$here" --import   # so that the export takes in what was just baked
rm -f "$here/build/$apk"
if [ "${1:-}" = store ]; then
	"$godot" --headless --path "$here" --export-release "Play Store" "$here/build/$apk"
	in=assetPackInstallTime/assets          # Godot puts the game in a pack that is installed along with the app
else
	"$godot" --headless --path "$here" --export-debug "Android TV" "$here/build/$apk"
	in=assets
fi
# When /tmp is full, or your share of it, Godot puts in only part of a big file and says that all is well
for f in "$here"/baked/*.res; do
	unzip -p "$here/build/$apk" "$in/${f#"$here"/}" | cmp - "$f" || { rm "$here/build/$apk"; echo "The app didn't get all of $f. Is /tmp full?"; exit 1; }
done
if [ "$recordings" = none ] && [[ $(unzip -l "$here/build/$apk") == *voice.res* ]]; then
	rm "$here/build/$apk"
	echo "There are recordings in it!"
	exit 1
fi
ls -l "$here/build/$apk"
if [ "${1:-}" = store ]; then
	echo "$id, version $name ($code), signed: $signed"
	[ "$id" != com.example.roadbuilder ] || echo "That's only a stand-in id, which the Play Store refuses. Choose the real one with STORE_ID."
	[ $signed = true ] || echo "It isn't signed, so it can't be uploaded."
fi
