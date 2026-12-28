# Monster truck (prototype)

A spelling game. Drive a monster truck round an arena, jump the ramps, crush
the old cars, and collect the letters of a word in order.

This is a browser prototype with one word, "mud". It has no TV app, no words
file and no place on the website yet, and it hasn't been tried on the TV.

## Play it

```
python -m http.server 8000 --directory monster-truck/web
```

Then open <http://localhost:8000>.

- **Arrows** drive while held, in the direction pressed. Two together go
  diagonally, but one at a time is enough. With one arrow held, the truck
  drifts slightly to line up with a car, ramp or letter ahead.
- **OK** (Enter) honks the horn and repeats the word.
- **Back** (Escape) returns to the title screen. On the title it leaves.
- **Controller**: the stick or D-pad drives, ✕, ○, △ and Start are OK, □ is
  Back.
- **Mouse and touch**: press where the truck should go, or hold to lead it.
  Tap the truck or the scoreboard for OK.

## How a round goes

- The game says the word. The scoreboard shows its picture and three empty
  slots, but never the spelling.
- Every letter is in plain view from the start: one on the ground, one
  floating over a ramp (jump to catch it), and one standing on top of an old
  car. The other cars are just for crushing.
- The next letter of the word flies to its slot and says its sound. Any other
  letter hops, says its sound and stays put.
- Crushing the car with a letter on it collects the letter if it's the next
  one. If not, the letter stays on the flattened car, and driving over it
  again later collects it.
- If nobody drives for a while, the game repeats the word, then says its
  sounds slowly, and only then points to the next letter.
- At the end the letters line up on the ground. OK, an arrow or a tap starts
  one big jump over them (it goes by itself after about 9 seconds). Each
  letter says its sound as the truck passes, then the game says the word.
- Playing again moves the letters. Three layouts take turns.

There's no timer, score or way to lose.

## How it's made

It's all in `web/index.html`. The truck, cars and ramps are described as solid
shapes, and the page draws each one as an inked SVG when it loads. The truck
gets 16 facings that way, so nothing is rotated on screen to turn it. In play,
only transforms and opacity change. The fonts are Lilita One and Andika, with
their licences in `web/fonts/`.
