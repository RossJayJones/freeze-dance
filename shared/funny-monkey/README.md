# Funny Monkey

The shared brand for the games: a round badge with a monkey face and the words
FUNNY MONKEY, in a classic cartoon style (inked outlines, a warm muted palette, a
dusk sky in flat bands). Every game opens on it, in two steps that look like one:

1. **Splash.** Android shows the picture as soon as the app is launched, with three
   hopping dots, while the game loads and draws everything once behind it.
2. **Intro.** The game opens on the same picture in the same place, then calls
   `app.ready()`, and Android takes its own away. The intro plays for about 2.5 s: the
   monkey crouches and zips out of sight in a puff of dust, peeks back over the edge,
   pops up with a squash and stretch, and winks with a twinkle. The letters hop, the
   badge bounces, and it fades into the game. It makes no sound.

OK or Back skips the intro. While it shows, it keeps every key to itself, so the
game's title doesn't react to the press that skipped it.

## What the games use

Each game has its own copies, so nothing here is read while building or playing.

| Here | In each game | Copied by |
| --- | --- | --- |
| the drawings in `intro.html` | `art/intro/` | `node tools/art.mjs`, then `tools/bake.sh` |
| `android-res/` (`fm_splash.xml` and two PNGs) | `android-tv/fm_splash*` | hand |

- `scripts/intro.gd` in each game moves the drawings. The movement was copied from the
  script in `intro.html` by hand, so changing it there changes nothing in the games.
- `splash.png` in each game is the whole picture, shown on a computer while Godot starts.
  `make.py` doesn't make it: it's the badge on its background. From
  `android-res/drawable-nodpi/`:
  `magick fm_splash_bg.png fm_splash_badge.png -gravity center -composite splash.png`
- `android-tv/GodotApp.java` in each game has the splash's dots, and `ready()`.

## Files

- `make.py`: draws everything below. Run it only when the art changes. It needs
  `fonttools` and Chromium, and downloads Lilita One (SIL Open Font License) for the
  letter shapes.
- `intro.html`: the drawings, each in a layer with its place. The style and script after
  them are from when the games were web pages.
- `android-res/`: Android's splash: the background, the badge, and the XML that puts
  them together.
- `logo.svg`: the whole splash at 960×540, with the lettering as outlines, so no font is
  needed.
- `sync.py`: pasted `intro.html` into the web versions of the games. There are none now, so
  it has nothing to do.

## Changing the art

1. Change `make.py` and run it.
2. In every game, run `node tools/art.mjs` and `tools/bake.sh`, copy the three files from
   `android-res/` into `android-tv/`, and make a new
   `splash.png`.
3. Watch the start of a game on the TV: the change from splash to intro shouldn't show.

A new game copied from another already has all of this.
