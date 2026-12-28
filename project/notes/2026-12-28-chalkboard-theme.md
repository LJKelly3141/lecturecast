# Chalkboard look for Manim scenes: saved reference

Logan asked to save the look of the equation videos as a theme (2026-12-28), and said a green chalkboard would be fun too. Saved for reference; no theme is built yet.

Copies in `work/chalkboard-theme/` (not in git), from `/Volumes/SSD8TB/Sync/video-podcast/2026-influential-equations/`:

- `10-rocket.mp4`: finished draft segment, about 50 s, black board throughout.
- `chalk.py`: the whole look; scenes subclass `Chalk`.
- `seg_10_rocket.py`: the scene in that video.
- `segment_timing.R`: voices each part and saves its length and word times.

What the look is, as described by the video-podcast session:

- Board: flat #1D1F21 with soft cloudy patches and fine noise from a fixed seed.
- Chalk: a grain mask over every mark. Lettering is Chalkboard SE Bold, a macOS font, so other systems need a fallback.
- Write on: `write()`, `draw()`, `rub()`, `taps()`. Write off: `wipe()`, a felt eraser in three passes that leaves a faint smear.
- Timing: `on("phrase")`, `cue("label")`, `until()`; prints LATE, OFF and OVER.
- Layout: `opening()`, `meaning()`, `header()`.
- Slow to render: 2 to 5 minutes per 45 to 85 s segment.

Green board: not built or tested. Board colour and chalk palette should be settings of one theme. On green, check the green, teal and blue chalk, the smears and the eraser; `manim: background` must match too.

Also open: `segment_timing.R` uses unexported functions (`lc_prepare_voice`, `lc_parse_tags`, `lc_transcribe`), so a theme needs a supported way to get part lengths and word times before a scene renders.
