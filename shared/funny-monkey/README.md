# Funny Monkey

The shared brand for the games: a round badge with a monkey face and the words
FUNNY MONKEY, in the same classic cartoon style as the games (inked outlines,
a warm muted palette, a dusk sky in flat bands). Each game shows it when it starts. It appears in two steps that
look like one:

1. **Native splash.** The app's theme uses `@drawable/fm_splash` as its window
   background. Android shows it as soon as the app is launched, while the
   WebView starts up. The WebView stays `INVISIBLE` behind it.
2. **Page intro.** The page opens on the same picture in the same place. Once
   that first frame is drawn, the page calls `AndroidTV.ready()`, and the app
   shows the WebView with `postVisualStateCallback`. Then the intro plays for
   about 2.5 s: the monkey crouches and zips out of sight in a puff of dust,
   peeks back over the edge, pops up with a squash and stretch, and winks with
   a twinkle. The letters hop, the badge bounces, and the intro fades into the
   game. It makes no sound. If the page never calls
   `ready()`, the app shows it anyway after 5 s.

OK or Back skips the intro. While it shows, it keeps every key to itself, so
the game's menu doesn't react to the press that skipped it. With reduced
motion, it shows the still badge for 1.5 s. It moves only with transforms and
opacity on small layers, then removes itself.

## Files

- `logo.svg`: the whole splash at 960×540, with the lettering as outlines, so
  no font is needed.
- `intro.html`: the page snippet, made of markup, style and script.
- `android-res/`: `fm_splash.xml` plus its two PNGs, the background and the
  badge. `make.py` writes all three.
- `make.py`: draws all of the above. Run it only when the art changes. It
  needs `fonttools` and Chromium, and downloads Lilita One (SIL Open Font
  License) for the letter shapes.
- `sync.py`: pastes `intro.html` into each game's page.

## Adding it to a game

1. In `web/index.html`, put these two lines straight after `<body>`, then run
   `python3 shared/funny-monkey/sync.py`:

   ```
   <!-- funny-monkey:begin -->
   <!-- funny-monkey:end -->
   ```

   `sync.py` replaces whatever is between the markers in every
   `*/web/index.html`. It skips and lists pages without markers, so a game
   only gets the intro when it asks for it. `sync.py --check` changes nothing
   and exits 1 if any page has drifted from `intro.html`. `--only <game>`
   (repeatable) limits either to those game folders, for example while
   another change to a page is in progress.
2. In `android/app/build.gradle.kts`, add the shared resources:
   `sourceSets["main"].res.srcDirs("../../../shared/funny-monkey/android-res")`
3. In `themes.xml`, set `android:windowBackground` to `@drawable/fm_splash`.
   Keep a `@color/stage` colour: the app switches to it once the page shows.
4. In `MainActivity.kt`, copy what freeze-dance or road-builder does:
   - the `showPage()` / `showAnyway` code;
   - `ready()` on the bridge;
   - the WebView starting `INVISIBLE` with `offscreenPreRaster`;
   - the 5 s fallback.

## For the game's own code

- `FM.showing` is true while the intro is up. `FM.after(fn)` runs `fn` once it
  has gone, so use it for anything that makes a sound on its own at start-up.
- The intro takes over the Back hook `window.fdBack` while it shows: Back
  skips the intro instead of leaving the app. The game sets `window.fdBack` as
  usual. If a game's `MainActivity` calls a different name, change `HOOK` in
  `make.py`'s script and remake.
- A game that reads the browser Gamepad API itself bypasses the key events, so
  it must check `window.FM?.showing` (see road-builder's `press()`).
