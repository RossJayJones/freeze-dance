set -e
ADB="$HOME/Android/Sdk/platform-tools/adb -s ${TV:?set TV=<tv-ip>:5555}"
HERE="$(cd "$(dirname "$0")" && pwd)"
cd "${APKDIR:-$HERE/../../android}" && mise exec -- ./gradlew assembleDebug -q 2>&1 | tail -3
$ADB install -r app/build/outputs/apk/debug/app-debug.apk | tail -1
$ADB shell am start -n com.piratetreasure.tv/.MainActivity >/dev/null
sleep 4
$ADB shell dumpsys activity activities | grep -q 'mResumedActivity.*piratetreasure' || $ADB shell am start -n com.piratetreasure.tv/.MainActivity >/dev/null
sleep 8
cd "$HERE" && node state.mjs 'window.FM?.showing&&FM.skip(),ptState().scr'
