# AGENTS.md

This repo holds party games for young children, played on a Google TV with
the remote. Each game is a web page wrapped in a small Android TV app.

## Layout

Each game has its own top-level folder:

```
<game>/
  README.md        how to play, build and install this game
  web/index.html   the whole game: one self-contained page
  android/         Kotlin WebView app that bundles web/ as its assets
```

`shared/funny-monkey/` holds the Funny Monkey splash and intro that every
game starts with. See "The Funny Monkey splash" below.

Current games:

- `freeze-dance/`: freeze dance (musical statues) with built-in music,
  curated YouTube videos, the family's own songs, and an exercise mode.
- `road-builder/`: drive a bulldozer to a house, laying road round rocks,
  water and holes.
- `helicopter-rescue-godot/`: fly a helicopter over a forest, lift animals who
  need help on a rescue line, and carry them to a shelter.
- `golf-godot/`: counting golf. Count the squares to the flag and pick a club.
  The courses live in `levels.md`, which the game reads from GitHub's `main`.
- `monster-truck-godot/`: spell words by driving a monster truck to the letters.
- `pirate-treasure/`: a reading game. Sail a ship square by square to the
  island each clue describes, collecting treasure on the way to the X. The
  voyages live in `web/levels.md`.

To start a new game, copy `freeze-dance/android/` into the new folder, then:

- change `namespace` and `applicationId` in `app/build.gradle.kts`;
- move the package directory under `app/src/main/java/` to match;
- set `rootProject.name` in `settings.gradle.kts`;
- set `app_name` in `res/values/strings.xml`;
- set the game's background colour: `stage` in `res/values/themes.xml` and
  `setBackgroundColor` in `MainActivity.kt`;
- redraw `banner.png` (320×180) and `ic_launcher.png`.

Keep the asset path `../../web`, so the app always ships the current page.
The copy already brings the splash with it. Add the intro markers to the
page as described below.

## The Funny Monkey splash

Each game opens on the Funny Monkey badge. Android shows it as a native
splash at launch, and the page then plays a short intro (about 2.5 s) that
starts from the same picture, so the hand-over doesn't show. OK or Back skips
the intro. Everything lives in `shared/funny-monkey/`, and its `README.md`
has the details.

For a new game:

- In `web/index.html`, put `<!-- funny-monkey:begin -->` and
  `<!-- funny-monkey:end -->` on two lines straight after `<body>`. Then run
  `python3 shared/funny-monkey/sync.py`, which pastes the intro between them.
  Pages without the markers are skipped.
- Change the intro only in `shared/funny-monkey/`: run `make.py` there, then
  `sync.py`. Don't edit the pasted copy in a page. `sync.py --check` reports
  any page that has drifted.
- In `app/build.gradle.kts`, add
  `sourceSets["main"].res.srcDirs("../../../shared/funny-monkey/android-res")`.
- In `themes.xml`, set `android:windowBackground` to `@drawable/fm_splash`.
- In `MainActivity.kt`, the WebView starts `INVISIBLE`. The page calls
  `AndroidTV.ready()` once its first frame is drawn. The app then shows the
  WebView via `postVisualStateCallback`, and swaps the window background for
  `@color/stage`. If `ready()` never comes, it shows the page after 5 s anyway.

Copying `freeze-dance/android/` brings the last three with it. Only the page
markers need adding by hand.

While the intro shows, it keeps the keys and the Back hook (`fdBack`) to
itself, and `FM.showing` is true. Use `FM.after(fn)` for anything that would
make a sound at start-up. If the page reads the Gamepad API itself, check
`window.FM?.showing` there, because those presses don't come as keys.

## Who plays

The players are small children who can't read yet, and a parent holds the remote.

- Every instruction is spoken as well as shown.
- Text on screen is short and large.
- There's no failure state, scoring against the child, or time pressure. Praise
  freely.
- Content is gentle: no scary themes, ads, links out, or chat.

## The page (`web/index.html`)

- Use one file with inline CSS, JS and SVG, and no build step or framework.
  The exception is fonts: they sit in `web/fonts/` with their licence, and load
  with a relative `@font-face`. Never link to Google Fonts. Draw art as SVG
  in code. Synthesise sound with Web Audio.
- Controls are the remote only: arrow keys, Enter/OK and Back. Every screen
  must work with those alone. Make the focused thing obvious, with a big
  highlight. Mouse and touch can work too, but are never required.
- The family also plays with a game controller. The WebView doesn't report
  gamepads to the page, so `MainActivity.kt` turns the stick and D-pad into
  arrow keys (repeating while held) and the face buttons into OK and Back.
  In a browser the page reads the Gamepad API itself.
- Speech goes through one helper. Inside the app, use
  `window.AndroidTV.speak(text)` and `window.AndroidTV.stop()`, because the
  WebView has no `speechSynthesis`. In a browser, use `speechSynthesis`.
- Back: the app calls `window.fdBack()`. Return `true` if the page handled it,
  for example by going up a screen. Return `false` on the first screen to leave
  the app. Rename the hook per game if you like, but keep `MainActivity.kt`
  in step.
- The TV's WebView gives the page 960×540 CSS pixels (1920×1080 at 2×). If you
  lay out on a fixed-size stage and scale it, put it in a `position:fixed;
  inset:0; overflow:hidden` box and measure that box. Anything wider than the
  screen widens the page, `innerWidth` then reports the wrong size, and the
  game shows at full size, cut off. A desktop browser doesn't show this.
- Store data with `localStorage` for settings and IndexedDB for files. Inside
  the app the page is served from `https://appassets.androidplatform.net`, so
  storage persists.
- External content is limited to YouTube through the IFrame API, from a
  curated list of video IDs in the code. Never ask the user to paste a link.
  The one other source allowed is Pirate Treasure's levels file, fetched from
  `raw.githubusercontent.com` (this repo's `main` branch), with the copy
  bundled in the app as the fallback. It's plain text that the page checks
  before use; it never loads code or other pages.

## Performance: the TV is slow

The test TV is low-powered (MStar M7332, 1.8 GB RAM, Android 11), and a
desktop browser hides problems that make it drop to 10–20 fps.

- Animate with CSS transforms or the Web Animations API on small separate
  layers, such as one `<svg>` per moving body part. Never change SVG
  attributes or path data every frame: that re-rasterises the whole drawing.
- Loop repeated motion as Web Animations, so it runs on the compositor thread.
  Keep `requestAnimationFrame` work tiny.
- Create a YouTube player only while it's playing, and destroy it afterwards.
  Even an idle hidden iframe causes 60–130 ms stalls.
- Use few big blurs, filters, shadows and full-screen repaints.

Measure on the TV, not by eye on a desktop:

- Debug builds turn on WebView debugging.
- Run `adb forward tcp:9333 localabstract:webview_devtools_remote_<pid>` and
  talk Chrome DevTools Protocol to it.
- Measure rAF timing, long tasks, and Tracing `DrawFrame` counts.
- `adb screenrecord` tops out at about 15 fps, so it can't judge smoothness.

## Build and run

Run these from a game's folder:

```
python -m http.server 8000 --directory web               # play in a browser
cd android && mise exec -- ./gradlew assembleDebug      # JDK 17 via mise.toml
adb connect <tv-ip>:5555
adb install -r android/app/build/outputs/apk/debug/app-debug.apk
```

Serve the page over http, not `file://`, or YouTube won't load. The Android SDK
is at `~/Android/Sdk`, and each `android/local.properties` (gitignored) points
to it.

## The family TV

The test device is the household's TV, and people may be using it.

- Don't install, launch, force-stop, or send key events to it unless the user
  has just said it's free.
- Prefer testing in a desktop browser first.

## Conventions

- Commit messages describe what changed for the player, for example
  "Add exercise mode".
- Check a page's script parses before committing: extract the `<script>` and
  run `node --check` on it.
