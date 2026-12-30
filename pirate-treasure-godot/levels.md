# Pirate Treasure voyages

This is the file to edit: pirate-treasure-godot/levels.md. The game on the TV reads it from GitHub's main branch each time it starts, so a change there reaches the TV by itself.

How to edit (it's fine on a phone, on github.com):
- "## Sea:" and a name starts a sea on the sea chart. Every voyage below it is in that sea, until the next "## Sea:".
- Each voyage starts with "## Voyage:" and a name.
- "Islands:" lists what's on the sea, split by commas. The game always adds the X on its hill.
- Each clue is a line starting with "- ": the sentence, then → (or ->), then the island it leads to.
- The last clue of a voyage must lead to the X.
- "Hazards:" is optional: shark (up to 3), croc, kraken, or none, split by commas. Without it, the hazards build up from voyage to voyage.
- Use only words from the Words and Special words lists, and only . and ! for punctuation.
- Problems show on the grown-ups' screen (the gear on the title screen).
- This file is public: never put names, ages, addresses or other personal details in it.

## Special words
the, is, was, has, and, are

## Words
pot, cup, bag, box, pig, dog, cat, hen, crab, frog, tub, mud, hut, rock, hill, sand, in, on, it, not, big, X

## Sea: Pig Bay

## Voyage: Pig in the tub
Islands: pig in tub, cat on hut, frog on rock, dog in mud, hen, crab
- The pot is in the tub. → pig
- The cup is on the cat. → cat
- The bag is on the frog. → frog
- The box is on the hill! → X

## Voyage: Hen and crab
Islands: hen, crab, cat, hut, frog on rock, dog in mud
- The cup is on the hen. → hen
- The pot is on the crab. → crab
- The bag is on the rock. → rock
- The box is on the hill! → X

## Voyage: In or on
Hazards: shark, croc
Islands: tub, hut, mud, rock, sand, cat
- The pot is in the tub. → tub
- The cup is on the hut. → hut
- The bag is in the mud. → mud
- The box is on the hill! → X

## Voyage: Is it on the rock
Islands: frog on rock, frog, hen on hut, hen, crab, pig in tub
- The cup is on the frog. It is on the rock. → frog on rock
- The pot is on the hen. It is on the hut. → hen on hut
- The bag is on the crab. → crab
- The box is on the hill! → X

## Sea: Mud Sea

## Voyage: Pig in the mud
Tune: Treasure Hop
Islands: pig in mud, pig in tub, dog in mud, dog, cat on hut, cat
- The pot is on the pig. The pig is in the mud. → pig in mud
- The cup is on the cat. The cat is on the hut. → cat on hut
- The bag is on the dog. The dog is in the mud. → dog in mud
- The box is on the hill! → X

## Voyage: Not in the mud
Islands: dog in mud, dog, pig in tub, pig, hen, crab
- The cup is on the dog. The dog is not in the mud! → dog
- The pot is on the pig. The pig is not in the tub! → pig
- The bag is on the hen. → hen
- The box is on the hill! → X

## Voyage: Big pig
Tune: Sleepy Lagoon
Islands: big pig, pig, big cat, cat on hut, big frog, frog on rock
- The pot is on the big pig. → big pig
- The cup is on the cat. It is not big! → cat on hut
- The bag is on the big frog. → big frog
- The box is on the hill! → X

## Voyage: Big and not big
Hazards: shark, shark, croc, kraken
Islands: big dog, dog in mud, big crab, crab, big hen, hen on rock
- The cup is on the dog. The dog is not big! → dog in mud
- The pot is on the big crab. → big crab
- The bag is on the hen. It is on the rock. → hen on rock
- The box is not in the mud. It is on the hill! → X
