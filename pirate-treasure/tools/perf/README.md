# Performance tools for the TV

Scripts used to measure Pirate Treasure on the test TV over Chrome DevTools Protocol.
Read "The family TV" in `AGENTS.md` first: only use these when the TV is free.

Needs node 22+ (global WebSocket), adb at `~/Android/Sdk/platform-tools/adb`, and a
debug build (WebView debugging on). Set `TV=<tv-ip>:5555` in the environment for the TV's address.

- `install.sh`: build the debug APK, install it, launch Pirate Treasure, skip the intro.
  `APKDIR=<some>/pirate-treasure/android ./install.sh` builds another checkout (for a baseline).
- `scen.mjs <label> [names]`: the scenario suite (title, idle, sail, deliver, read, cannon,
  find, reveal). Each scenario runs twice: once timing rAF and long tasks, once tracing
  (DirectRenderer::DrawFrame = frames actually drawn, RasterTask, BeginMainFrame).
  `VOY=7` picks the voyage (7 = "Big and not big", which has the kraken). Results are appended to
  `results.jsonl`.
- `sum.py <label>...`: table of the results. raf = fps/p95 ms/long tasks(max ms), t = drawn fps and rasters a second.
- `exp.mjs '[["label","js"],...]'`: A/B experiments: run JS in the page, then trace.
- `bmf.mjs`, `sa.mjs`, `fc.mjs`: who asks for page frames; `cpuprof.mjs '<js>' ms`: CPU profile;
  `layers.mjs`: composited layers with sizes and reasons; `go.mjs reload|voy N`; `state.mjs '<js>'`.
- `desktop/`: headless Chromium checks (serve `web/` on :8765 first; `fittest.mjs` also wants the
  old page on :8766). `sailtest.mjs` checks taps, holds, turns, bumps, hazards and plays a voyage.
  `fittest.mjs` compares clue font sizes between two builds.

`results.jsonl` labels: `base` (44c1a76, with Helicopter Rescue busy in the background, so
contaminated), `clean-base` (44c1a76, clean), `fix1`, `fix2`, `final` (partial, see the report).
