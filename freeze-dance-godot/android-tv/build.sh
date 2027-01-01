#!/bin/bash
# Builds build/freeze-dance-3d.apk, a debug build for the TV, or for a phone. See "On the TV" in README.md for what it needs.
# It has the family's own recordings in it, if there are any here, so it must never be published. With "no-voice" they're
# left out, and it's build/freeze-dance-3d-no-voice.apk.
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
godot=${GODOT:-$HOME/.local/opt/godot/Godot_v4.7.2-stable_linux.x86_64}
version=4.7.2.stable
apk=freeze-dance-3d.apk
recordings=
if [ "${1:-}" = no-voice ]; then
	apk=freeze-dance-3d-no-voice.apk
	recordings=none
	trap '"'$here'/tools/voice.sh"' EXIT      # put them back for playing here
elif [ -n "${1:-}" ]; then
	echo "usage: build.sh [no-voice]"
	exit 1
fi
# The preset is marked not runnable on purpose: with a runnable one, Godot itself calls adb, and stops the adb server
# as it closes, which drops the connection to the TV.
source=$HOME/.local/share/godot/export_templates/$version/android_source.zip
[ -f "$source" ] || { echo "Godot's Android template is missing: $source"; exit 1; }

# Bake here, then build from a copy without music/ and tools/, so that Godot's importer leaves nothing in them. The tunes are
# baked in.
"$here/tools/bake.sh"
"$here/tools/voice.sh" $recordings
stage=$here/build/stage
rm -rf "$stage"
mkdir -p "$stage"
touch "$here/build/.gdignore"
cp -r "$here"/{android-tv,art,baked,fonts,scripts,shaders,export_presets.cfg,main.tscn,project.godot,splash.png} "$stage/"
rm -f "$stage/android-tv/.gdignore"      # the launcher's pictures are needed
out=$here/build/$apk
here=$stage

# Godot's Android project, fresh each time, with our changes on top
mkdir -p "$here/android/build"
touch "$here/android/.gdignore"
echo "$version" > "$here/android/.build_version"
unzip -q "$source" -d "$here/android/build"
cd "$here/android/build"
chmod +x gradlew
cp "$here/android-tv/GodotApp.java" src/main/java/com/godot/game/GodotApp.java
mkdir -p res/drawable-xhdpi res/drawable res/drawable-nodpi
mkdir -p res/drawable-television       # a phone's screen may be any shape, so there GodotApp.java draws it
cp "$here/android-tv/fm_splash.xml" res/drawable-television/
cp "$here/android-tv/fm_splash_phone.xml" res/drawable/fm_splash.xml
cp "$here/android-tv/"fm_splash_*.png res/drawable-nodpi/
cp "$here/android-tv/fm_theme.xml" res/values/
cp "$here/android-tv/banner.png" res/drawable-xhdpi/tv_banner.png
mkdir -p res/drawable-xxhdpi res/drawable-xxxhdpi     # sharper ones, for launchers that ask for them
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
# no touchscreen needed, and let it find the TV's speech engine and file picker (Android 11 on)
put('    <application\n', '''    <uses-feature android:name="android.hardware.touchscreen" android:required="false" />
    <uses-feature android:name="android.software.leanback" android:required="false" />

    <queries>
        <intent><action android:name="android.intent.action.TTS_SERVICE" /></intent>
        <intent><action android:name="android.intent.action.OPEN_DOCUMENT" /><category android:name="android.intent.category.OPENABLE" /><data android:mimeType="audio/*" /></intent>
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

rm -f "$out"
"$godot" --headless --path "$here" --import
"$godot" --headless --path "$here" --export-debug "Android TV" "$out"
cd "$(dirname "$out")"
rm -rf "$stage"
# When /tmp is full, Godot cuts files short without a word, and the game stops as it starts. So compare them.
here=${out%/build/*}      # with the originals, not the copy
for f in "$here"/baked/*.res "$here"/fonts/*.woff2; do
	f=${f#"$here"/}
	unzip -p "$out" "assets/$f" | cmp - "$here/$f" || { rm -f "$out"; echo "$f isn't whole in the APK, so the APK has been removed. Is /tmp full?"; exit 1; }
done
if [ "$recordings" = none ] && [[ $(unzip -l "$out") =~ voice\.res|/clips/|/songs/ ]]; then
	rm -f "$out"
	echo "There are recordings or songs in it!"
	exit 1
fi
ls -l "$out"
