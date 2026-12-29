#!/usr/bin/env python3
"""Test only: makes a folder like letter-sounds/ with beeps in place of the recordings, as long as the words would take.
clips.py <folder> [main]      with "main", the lines marked optional are left out"""
import json, math, pathlib, struct, sys, wave

here = pathlib.Path(__file__).resolve().parent
out = pathlib.Path(sys.argv[1])
phrases = json.loads((here / '../../letter-sounds/phrases.json').read_text())
(out / 'clips/phrases').mkdir(parents=True, exist_ok=True)
(out / 'phrases.json').write_text(json.dumps(phrases))
n = 0
for g in phrases['groups']:
    for p in g['phrases']:
        if p['game'] != 'helicopter-rescue-godot' or 'main' in sys.argv and (p.get('optional') or g.get('optional')):
            continue
        n += 1
        secs = 0.35 + len(p['text']) * 0.055
        with wave.open(str(out / 'clips/phrases' / (p['id'] + '.wav')), 'wb') as w:
            w.setparams((1, 2, 22050, 0, 'NONE', ''))
            w.writeframes(b''.join(struct.pack('<h', int(6000 * math.sin(i * (0.09 + n % 7 * 0.01)))) for i in range(int(secs * 22050))))
print(n, 'beeps')
