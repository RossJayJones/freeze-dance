"""Test only: beeps in place of recordings, one for each line in bake/lines.txt, about as long as somebody would take.
python3 test/placeholder.py <an empty folder>     Then: LETTER_SOUNDS=<that folder> tools/voice.sh, or see voice.gd."""
import json, math, pathlib, struct, sys, wave
here, to = pathlib.Path(__file__).resolve().parent.parent, pathlib.Path(sys.argv[1])
(to / "clips/phrases").mkdir(parents=True)
phrases = []
for i, line in enumerate((here / "bake/lines.txt").read_text().splitlines()):
    phrases.append({"id": f"golf-{i}", "game": "golf-godot", "text": line})
    secs = .32 if len(line) < 3 else .3 + len(line) * .055
    with wave.open(str(to / f"clips/phrases/golf-{i}.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(22050)
        w.writeframes(b"".join(struct.pack("<h", int(6000 * math.sin(k * (300 + i * 5) * 6.283 / 22050))) for k in range(int(secs * 22050))))
(to / "phrases.json").write_text(json.dumps({"groups": [{"title": "Golf", "phrases": phrases}]}))
