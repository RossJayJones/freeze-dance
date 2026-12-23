# Freeze dance

A freeze dance (musical statues) party game for young children, made for a TV
remote: arrow keys and one OK button.

- `web/index.html` is the whole game: one self-contained page.
- `android/` wraps it as a Google TV / Android TV app.

## Play in a browser

Run the commands below from this folder (`freeze-dance/`).

```
python -m http.server 8000 --directory web
```

Then open http://localhost:8000. Serve it over http rather than opening the file:
the YouTube player won't load from a `file://` page.

## Build the TV app

Needs JDK 17 and the Android SDK (platform 35, build-tools).

```
cd android
./gradlew assembleDebug
```

The APK lands in `android/app/build/outputs/apk/debug/app-debug.apk`.

### Install on the TV

1. On the TV: Settings → System → About, then press OK on **Android TV OS build**
   seven times to turn on developer options.
2. Settings → System → Developer options: turn on **USB debugging** (and
   **Wireless debugging** on newer Google TV).
3. Find the TV's IP address (Settings → Network & Internet), then:

```
adb connect <tv-ip>:5555      # accept the prompt on the TV
adb install -r android/app/build/outputs/apk/debug/app-debug.apk
```

The app shows up in the TV's Apps row as **Freeze dance**.

### How the app differs from the browser

- The page is served from `https://appassets.androidplatform.net` inside the app,
  so storage, saved songs and the YouTube player have a real web address.
- The WebView has no `speechSynthesis`, so the page calls `window.AndroidTV.speak()`
  and the app speaks with Android's text-to-speech.
- The remote's Back button calls `window.fdBack()`; on the first screen it leaves
  the app.
- "Add our music" uses the TV's file picker, which many TVs don't have.
