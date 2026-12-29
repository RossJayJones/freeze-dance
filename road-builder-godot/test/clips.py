#!/usr/bin/env python3
"""Test only: makes a folder like letter-sounds/ with beeps in place of the recordings, as long as the words would take.
clips.py <folder> [main]      with "main", the last ones in bake/lines.txt (numbers of gems) are left out"""
import json, math, pathlib, struct, sys, wave

here = pathlib.Path(__file__).resolve().parent
out = pathlib.Path(sys.argv[1])
(out / 'clips/phrases').mkdir(parents=True, exist_ok=True)
lines = (here / '../bake/lines.txt').read_text().split('\n')[:-1]
main = lines[:lines.index('Wow! So many gems!')]
say = main if 'main' in sys.argv else lines
phrases = [{'id': f'rb-{i}', 'game': 'road-builder-godot', 'text': t} for i, t in enumerate(lines)]
(out / 'phrases.json').write_text(json.dumps({'groups': [{'title': 'Road builder', 'phrases': phrases}]}))
for i, t in enumerate(say):
    secs = 0.35 + len(t) * 0.055
    with wave.open(str(out / 'clips/phrases' / f'rb-{i}.wav'), 'wb') as w:
        w.setparams((1, 2, 22050, 0, 'NONE', ''))
        w.writeframes(b''.join(struct.pack('<h', int(6000 * math.sin(n * (0.09 + i % 7 * 0.01)))) for n in range(int(secs * 22050))))
print(len(say), 'beeps')
