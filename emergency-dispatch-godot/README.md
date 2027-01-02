# Emergency Dispatch

A game for two four-year-olds who share one remote and can't read yet, made with Godot 4.7.
The phone rings, a picture shows what's wrong, and the child picks who can help. Then the fire engine,
ambulance or police car drives across town, and holding OK sounds the siren that clears the traffic.
Five calls make a game, and the children take turns.

## Run it

```
cd ~/Work/freeze-dance/emergency-dispatch-godot
tools/bake.sh            # once, and after changing a shape, a view, a sound or a siren
~/.local/opt/godot/Godot_v4.7.2-stable_linux.x86_64 --path .
```

It opens full screen. Add `--windowed --resolution 1280x720` for a window. On a computer the 3D is drawn at
85% of the screen's size and stretched: `-- tweak=scale=1` draws all of it, and `tweak=msaa=2` smooths the edges.

## Controls

| | Remote or keyboard | Controller |
| --- | --- | --- |
| Pick a vehicle | Left, Right | Stick or D-pad |
| Start, answer, pick; hold for the siren | OK, Enter, Space | ✕, ○, Start |
| Back to the title; on the title it quits | Back, Escape | □ |

## How it goes

The duck and the frog are the two children. Before every call one of them shows whose turn it is, and stays in
the corner until the call is done. Five is an odd number, so the other child begins the next game.

1. The phone rings. OK answers it, and so does waiting.
2. A big picture shows the call, and a voice says it.
3. Three vehicles in the station's yard. Moving to one lights it up and sounds its own siren for a
   moment. A wrong one slips on a banana, turns right over and lands with a bump, and then it's time
   to try again.
4. The right one sets off, and stops behind the traffic. It waits there, safely, for as long as
   it takes. After 3 seconds a picture of the OK button shows.
5. OK sounds the siren, and the cars pull aside. Then comes the rescue, and everybody cheers:
   the house on fire is put out with the hose, the hurt knee gets a plaster, the runaway dog is taken home, the cat
   comes down the ladder, and grandpa gets a blanket and a hot drink.
6. After five calls, the duck, the frog and all three vehicles celebrate. OK plays again.

The first game has the calls in the order of the list. After that they're shuffled, never with the same vehicle twice
running. The traffic comes in four arrangements.

The siren:

- It sounds while OK is held, for at least 0.6 and at most 3 seconds. Then OK has to be let go
  and pressed again. The OK that picked the vehicle doesn't count.
- Every press moves the next lot of traffic, however short it is. If there's none in sight, it
  counts for the next one that is. Going on holding moves the ones after that as they come near.
- A car that has begun to move finishes, and never comes back.
- Some remotes say OK was let go the moment it was pressed. Then the siren sounds for 1.5
  seconds, because nobody can tell how long OK is really held. The log says so.

Nothing flashes: the lights swell and fade in turn, 1.5 changes a second.

## Adding a call

Calls are a list in `scripts/calls.gd`, and nothing else has to change:

```
{vehicle = "fire", say = "Oh no! The house is on fire!", yes = "Yes! Here comes the fire engine!",
	place = "burning_house", rescue = "hose", done = "Hooray! The fire is out! Well done!"}
```

A game has all the calls in the list, and keeps taking turns properly as long as there's an odd number of them. With an
even number the same child would begin every game. The children are `CHILDREN` in the same file.

1. `vehicle` is `fire`, `ambulance` or `police`.
2. `place` is what's at the end of the road, and `rescue` what happens there. They're names from `PLACES`
   in `scripts/plan.gd` and `RESCUES` in `scripts/drive.gd`, so a call like one that's there needs no code. A
   new *kind* of place is a function in `scripts/stage.gd` that builds it, like `_burning_house`, with its shapes
   in `scripts/draw/town.gd`. A new kind of rescue is a line in `RESCUES`, how long it takes and its
   sounds, and a function in `stage.gd` that moves the people, like `_at_playground`.
3. Put `say`, `yes` and `done` in `bake/lines.txt` and in `../letter-sounds/phrases.json`.
4. Run `tools/photos.sh`, which takes the picture of the call in its place, and then `tools/bake.sh`.

## Speech

Until a line is recorded, the TV's own voice says it. To record the parent's voice, see
[`letter-sounds/`](../letter-sounds/README.md): the lines are under "Emergency Dispatch", with a
clip for each call. Then run `tools/voice.sh`. Lines are looked up by their words, so the text in
`phrases.json` must match. The recordings are private: an APK with them in it mustn't be published.

## The sirens

`tools/sirens.py` works them out and writes them to `sirens/`. They loop without a join. Run
`tools/bake.sh` afterwards.

| | | |
| --- | --- | --- |
| Fire engine | `wail.wav` | a slow sweep, 600 to 1400 Hz and back in 2.4 s |
| Ambulance | `hilo.wav` | 660 and 880 Hz in turn, 0.6 s each |
| Police car | `yelp.wav` | the fire engine's sweep, six times as fast |

They have a sound bus of their own, with a limiter. `LEVEL` in `scripts/siren.gd` is how loud
they are, and must stay below the music: `test/music.py` checks.

## The music

`tools/music.py` writes both tunes to `music/`: `town.wav`, and `party.wav` for the celebration. Run `tools/bake.sh`
afterwards. They have a bus of their own, with `LEVEL` in `scripts/music.gd`, and go quieter while somebody speaks.

## On the TV

Ask before touching the family TV: somebody may be using it. Put its address in place of `TV_IP`:
it's under Settings → Network & Internet. Developer options and USB debugging must be on:
[the freeze dance README](../freeze-dance-godot/README.md#install-on-the-tv) says how.

```
cd ~/Work/freeze-dance/emergency-dispatch-godot
android-tv/build.sh                                   # makes build/emergency-dispatch.apk
adb connect TV_IP:5555                                # say yes on the TV if it asks
adb -s TV_IP:5555 install -r build/emergency-dispatch.apk
```

It's in the Apps row as **Emergency Dispatch** (`com.emergencydispatch.tv`). Raise `version/code`
in `export_presets.cfg` for each build that goes on the TV. `android-tv/build.sh no-voice` makes one
without the recordings. What the build needs once is in
[golf's README](../golf-godot/README.md#on-the-tv).

### How late is the siren?

```
adb -s TV_IP:5555 logcat -c
adb -s TV_IP:5555 logcat -s godot ED3D
```

In the drive, every OK gives lines like these (the numbers are made up):

```
OK down: key 23 from Remote, 9 ms on its way to the app
ED3D OK 7: 21 ms from the key to the game, 0.1 ms more to start the siren, and about 120 ms for the device to sound it: heard after about 141 ms
OK up: held 1240 ms, 22 repeats
ED3D OK 7 let go after 1240 ms, with 22 repeats while held
```

The device's own figure is only what it admits to. A TV's picture and a soundbar add more, which
only ears can tell. For that there's a lag test, where OK shows a dot and plays a blip:

```
adb -s TV_IP:5555 shell am force-stop com.emergencydispatch.tv
adb -s TV_IP:5555 shell am start -n com.emergencydispatch.tv/com.godot.game.GodotAppLauncher --es lag 1
```

Left and Right hold the dot back, 20 ms at a time. When the two come together, the number on the
screen is how much later the sound is than the picture. Back quits, and after that the game opens as
usual. On a computer: `godot --path . -- lag`.

### Picture quality

`medium`, for the TV, draws the 3D at two thirds of the size, with plainer shadows and trees. `low` draws it at
half, with no shadows but a dark patch under each vehicle. Words and buttons are always sharp.

```
C=com.emergencydispatch.tv/com.godot.game.GodotAppLauncher
adb shell am start -n $C --es level low               # also while it's running
```

The log has a line a second with the frame rate, frame times and draw calls. On a computer:
`-- level=low log`.

## How it's made

- `scripts/start.gd`: the order things start in. `intro.gd` is the Funny Monkey.
- `scripts/game.gd`: the screens, the controls, and the log of each press.
- `scripts/calls.gd`: the calls, and the two children. `music.gd`: the music.
- `scripts/siren.gd`: how long a burst lasts. `sound.gd`: every other sound, worked out from sums.
- `scripts/drive.gd`: the rules of the drive: the traffic, who has pulled aside, and the rescue. Nothing that's seen.
- `scripts/stage.gd`: everything in 3D, drawn where `drive.gd` says. `vehicle.gd` is one vehicle, and `fx.gd` the
  smoke, water, confetti and lights.
- `scripts/plan.gd`: where everything stands, and where the camera is in each scene.
- `scripts/draw/`: the shapes. Only the bake runs these.
- `scripts/show.gd`: what lies flat over the 3D: the name, the buttons and the picture of the call.
- `shaders/`: the town works out its own sunlight, which is cheap. Only what moves, and the ground, take real shadows.
- `store.gd` hands out what `tools/bake.sh` saved in `baked/`.
- `tools/photos.sh` takes the pictures of the calls, and `tools/badge.sh` the icon and the banner.

The bake leaves out every triangle that no camera in `plan.gd` ever sees: the far sides of things, and what's always
beside the picture. So **after moving a camera or a vehicle, run the bake again**, or there may be holes.

Lengths are in metres, but the rules count in units of 1/40 m. The flat pictures are laid out for 1920×1080: keep
what matters 96 from the sides and 54 from the top and bottom. Add new effects to `show_off()` in `stage.gd`, or
their first use may stop the TV.

Nothing is saved yet. Touch and the mouse aren't there yet either.

## Tests

```
python3 test/sirens.py                                    # the joins of the loops, and the notes
python3 test/music.py                                     # the joins of the tunes, and the sirens are quieter
godot --path . res://test/play.tscn -- part=call          # two whole games, with real keys; also part=siren and part=odd
godot --path . res://test/lights.tscn                     # under 2 changes a second?
godot --path . --audio-driver Dummy res://test/hear.tscn  # what comes out of the siren's bus. Never with --fixed-fps
godot --path . res://test/shots.tscn -- out=/tmp size=1920x1080
XDG_DATA_HOME=$(mktemp -d) MESA_SHADER_CACHE_DISABLE=true godot --path . res://test/first.tscn -- level=medium
test/pack.sh play part=call                               # on what's really in the APK
```
