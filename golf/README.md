# Counting golf

A counting game made for a TV remote: arrow keys and one OK button. Hit a
golf ball across a course of squares, from the tee to the flag, counting the
squares to choose each shot. Each player picks an animal golfer (a fox, a
bear, a rabbit or a penguin) who walks the course and swings the club. A
friendly mole in a golf cap is the caddie: he sits small in the bottom-left
corner, says every instruction, and pops out of the hole to cheer.

It's drawn in the same classic cartoon style as Helicopter rescue. The page
is `web/index.html`, and `android/` wraps it as a TV app.

## How to play

- **Title screen**: **1 player** or **2 players** (and **Carry on**, if a
  round was left part way). The arrows choose, OK picks.
- **Pick a golfer**: four big cards, Fox, Bear, Rabbit and Penguin, each
  wearing the player's cap colour. Left and right move (the name is spoken),
  OK picks. With two players, player one picks and then player two; the
  first player's animal is greyed out with their ball on it and is skipped.
  Back goes to the previous pick. The last picks are remembered
  (`golf.who`).
- **Pick a course**: each card shows the first hole, the name, and one to
  three flags for how tricky it is. A round is 3 holes.
- **Each hole** starts with the camera flying slowly from the tee to the flag
  while the mole says "Here's the hole!", then back to the ball. OK skips it
  (and sends the cup mole back down).
- **The mole's speech bubble** is the only instruction on the play screen:
  a few big words and a picture ("Aim!" with the arrow pad, "Pick a club!"
  with a club, "Count the squares!" with a numbered square, "Press OK!",
  and with two players "Fox, aim!" with the fox's face). It pops in as he
  speaks, and he bobs while talking. After a few seconds, or at once if it
  would cover the ball, the golfer or the trail, it shrinks to a small tab
  with just the picture. The idle reminder brings it back; tapping the
  bubble or the mole says it again. Everything is spoken as before; there's
  no title text or instruction bar.
- **The golfer** stands beside the ball facing the aim: side on (mirrored)
  for left and right, seen from behind aiming up, from the front aiming
  down. Turning the arrow turns the golfer. They hold the club being
  chosen. Standing, they blink, waggle the club and swish their tail.
- **A shot has three steps**, and Back steps back through them:
  1. **Aim**: the arrows point a big arrow from the ball up, down, left or
     right (no diagonals). OK (it acts when you let go). Tapping the course
     points that way; tapping the way it already points goes on.
  2. **Pick a club**: one big card in the middle of the screen, with the
     club's picture, name, range as numerals and as dots on a 1 to 10 strip,
     and a picture of whether it rolls or flies: Putter 1–3 (rolls), Iron
     3–6 (flies), Driver 6–10 (flies). Left and right slide to the next card
     (it stops at the ends, so the clubs run short to long) and the voice
     says it: "Iron. 3 to 6 squares." The neighbouring cards peek out each
     side. OK picks. Each turn starts on the Iron. Tap the arrows to slide,
     tap the card to pick.
     - In sand, the club step is skipped: the **Sand wedge** 1–3 (flies) is
       chosen for you.
  3. **Count the squares**: a trail of squares lights up along the arrow,
     starting at the club's least. The arrow along the aim adds a square,
     the opposite arrow takes one away, and the end square shows the
     number (there's no panel). **OK hits.** By touch, tap a trail square
     to count to it; tap the end square, the ball or the golfer to hit.
- **The swing**: the putter takes a small backswing and a tap; the iron,
  wedge and driver a full backswing, a pause, a fast downswing and a
  follow-through. The ball leaves at contact, with a thwack and a puff of
  grass (sand for the wedge).
- **Between shots** the golfer hops along to the ball (about a second),
  the camera following. With two players, the one whose turn it isn't
  stands aside by their own ball, out of the way of the trail.
- **Look** shows the whole hole, zoomed out. **Hold OK** while aiming (the
  small eye button, bottom right, fills up as you hold); let go to come back. In a
  browser, **L** does it too (press again, or OK or Back, to come back), and
  so does the triangle (Y) button on a controller. The eye button can be
  tapped.
- As the ball goes, each square it crosses gets its number, and the voice
  counts "1, 2, 3…".
- **The ball must land exactly on the hole** to go in. Flying shots only care
  where they land, so they go over water and trees. A flying ball that would
  land on a tree drops back to the square before it; one that would leave the
  course bounces off the hedge. A rolling putt stops when it reaches sand,
  stops in the square before a tree or the edge, rolls past the hole (it has
  to stop on it), and goes in a pond if it rolls into one.
- **Water**: splash! A frog (or a duck, every other time) pops up with the
  ball and hops it back to where it was hit from. The shot counts, with no
  extra penalty. The golfer shrugs and smiles while it's fetched.
- **In the hole**, the golfer hurries over beside the flag and jumps for joy,
  club held high.
- A hole finished in more than one shot is summed up: "7 and 5 makes 12!"
- After 10 shots on a hole the mole says "Let me help!" and the ball goes in,
  so a hole never drags on.

## Scores

Shots are shown as little balls, never as bare numbers.

- **Solo**: the par is a row of dashed slots at the top left, with a star
  after it. Finish within par for a gold star. Either way there's praise.
- **Two players** take turns, player one then player two, called by their
  animals ("Fox's turn!", "Bear got it in 3!"), skipping
  anyone whose ball is in. Both balls can share a square. After each hole
  both players are praised, and the one with fewer shots gets a star.
  At the end the fewer shots overall wins the trophy and the other player
  gets a medal (a tie gives two trophies). Each player keeps a colour (red,
  blue) for their ball and their golfer's cap; the score pills and sheets
  show the golfer's face.
- The round is saved after every shot (`golf.round` in localStorage), with
  the golfers chosen, so **Carry on** picks it up again with the same
  animals.

## Courses: `web/levels.md`

Courses are a plain text file anyone can edit. The page fetches it from
GitHub (`raw.githubusercontent.com`, this repo's `main` branch) for at most
4 seconds, and keeps the last good copy. Otherwise it uses the copy bundled
next to the page, and if even that can't be read, a copy of the whole file
inlined in the page (paste it in again, as `EMBED`, when `levels.md` changes). On the public website it reads only the site's own copy. `?levels=local`
skips GitHub. Problems are printed to the console and kept in
`window.golfProblems`.

```
## Course: Daisy Meadow

Hole: Hello hole
Par: 2
^..........^
............
..S.....H...
............
^....::....^
```

- `## Course:` starts a course; the first 3 holes are a round. Order the
  courses gentle to tricky.
- `Hole:` and a name, then `Par:`, then the map, one line per row.
- Map marks: `.` grass, `S` tee, `H` hole, `^` tree, `:` sand, `~` water.
  Short rows are filled with grass. At most 30 across and 20 down.
- The page checks each hole by trying every shot: a hole that can't be
  finished is left out, and a par below the fewest possible shots is raised.
  It also warns if the tee is more than 10 squares across or down from the
  hole, since counts are meant to stay at 10 or below.

## Play in a browser

Run this from this folder (`golf/`):

```
python -m http.server 8000 --directory web
```

Then open http://localhost:8000/.

## Build the TV app

Needs JDK 17 (via `mise.toml`) and the Android SDK (platform 35, build-tools).

```
cd android
mise exec -- ./gradlew assembleDebug
adb connect <tv-ip>:5555
adb install -r app/build/outputs/apk/debug/app-debug.apk
```

The app id is `com.countinggolf.tv`, and it shows up in the TV's Apps row as
**Counting golf**. See [the freeze dance README](../freeze-dance/README.md#install-on-the-tv)
for turning on developer options and adb on the TV.

`MainActivity.kt` differs from the other games for Look:

- **Triangle (Y) is L.** The face buttons ✕/A, ○/B and Start are OK and □/X
  is Back, as in the other games, but Y is forwarded as `KEYCODE_L`, keeping
  its action and times, so it opens and closes Look.
- **Holding OK reaches the page as a real hold.** The page starts Look
  600 ms after OK goes down and does the short-press action on OK's key-up,
  so it needs the key-down and key-up at the times they happen. The remote's
  OK (`DPAD_CENTER`/`ENTER`) isn't touched and goes straight to the WebView,
  and the face buttons forward each `ACTION_DOWN` and `ACTION_UP` as it
  comes. Only `tap()`, used for the stick and D-pad arrows, sends key-down
  and key-up together; never send OK through it. If OK is ever handled in
  the app (say, to stop Android's long press), still pass both the down and
  the up on to the WebView.
- **Still to check on the TV**: that a long press of the remote's OK gives
  the page repeated key-downs and then one key-up, and opens nothing of
  Android's own; and that Triangle on the controller opens Look.

The banner (320×180) and launcher icon are drawn by `art/make.mjs` from the
game's own art. Redraw them with `node art/make.mjs`, run from `android/`
(needs node, chromium and ImageMagick; it fetches the Lilita One font).

The page is one file, `web/index.html`, with the font in `web/fonts/`.
`window.golfTest` lets tests read the game state; `golfTest.sheet()` draws
every golfer in every view, and `golfTest.t` holds when the last swing,
walk, cheer and shrug started.

Golfers are drawn in Helicopter Rescue's −50…50 animal box and scaled up.
Each is a few layers in one 200×200 box (tail, body, arms with club, head
with blinking lids), moved only with transforms and Web Animations; a
layer's drawing is replaced only when the view or club changes.
