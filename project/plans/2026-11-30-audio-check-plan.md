# Audio Check Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `check_audio()`, a check that listens to a built video with a speech recognizer and reports each place where what is heard differs from the script: a word dropped, a word added, or a word heard as something else. Those spots usually mean a swallowed word, a mumbled join, or a bad pronunciation. It reports in the style of `lint_notes()` (a table with advice) and edits nothing.

**Why:** Logan hears dropped words and awkward joins in the Kokoro drafts; an agent cannot listen. Requested 2026-11-30 by the data-visulization (ECON 740) session; Logan said "build it", then asked for this plan first.

**Architecture:** A Python runner in `inst/python/` transcribes a WAV with mlx-whisper and prints the words with their times as JSON. R extracts the audio with FFmpeg, runs the runner once through `uv run` at pinned versions, reads the script from the build's own `-transcript.md` (slide numbers) and `.vtt` (times), normalizes both word lists, aligns them with word-level edit distance, and groups the differences into rows.

**Tech Stack:** R (processx, jsonlite, `utils::adist`, existing `lc_` helpers), Python 3.12 via uv, `mlx-whisper` (version pinned at Task 1), model `mlx-community/whisper-medium-mlx`, FFmpeg.

## Facts checked 2026-11-30

- The model is cached: `~/.cache/huggingface/hub/models--mlx-community--whisper-medium-mlx/snapshots/*/` holds `config.json`, `weights.npz`.
- `whisper-cli` is in `/opt/homebrew/bin` but has no ggml model, so it is not used.
- A build writes `<name>.mp4`, `<name>.vtt`, `<name>-transcript.md`, `<name>-chapters.txt` side by side (`R/build.R:287`).
- For `module-06-intro` the words of the VTT cues, joined in order, are identical to the words of the transcript body (1364 and 1364). So every script word gets its slide from the transcript and its time from its VTT cue, even when the recognizer drops it.
- Chapters are not per slide (7 chapters for that video), so they are not used for slide times.
- Not yet checked: whether the `mlx-whisper` package is in uv's cache. If not, the first run downloads it (network). Task 1 checks this first.

## Global Constraints

- Design rule 2 holds: if the recognizer fails, the check stops and says why.
- Nothing is edited: not the video, not the deck, not the build files.
- The script is never given to the recognizer as a prompt. That would bias it toward hearing the script and hide the errors this check exists to find.
- Numbers vs words, contractions, curly vs straight apostrophes, case, hyphens and punctuation are not reported (normalized away on both sides).
- No em-dashes in user-facing text (messages, README, docs, skill). No AI attribution anywhere.
- Tests that need uv and the model are skipped on CRAN and CI, like the Kokoro ones.
- Each task ends with a commit only after Logan says commit.

## Interface

```r
check_audio(video, model = "mlx-community/whisper-medium-mlx", max_gap = NULL, quiet = FALSE)
```

- `video`: path to a built `.mp4`. Its `.vtt` and `-transcript.md` must sit beside it (a build always writes them); if missing, stop and say to build again.
- `max_gap`: `NULL` (off) or seconds. When set, also report silences longer than this inside a slide (found with FFmpeg `silencedetect`), leaving out the pause at each slide change.
- Returns invisibly a data frame: `slide`, `title`, `time` (`m:ss`), `issue` (`dropped`, `added`, `heard differently`, `long gap`), `script`, `heard`, `advice`. Prints grouped by slide like `lc_print_lint()`, ending "Nothing was edited."
- `script` shows the differing words plus two words of context each side, so the spot can be found by ear.
- A dropped word at the end of a slide's text gets the issue `dropped (end of slide)`, which covers clipped segment ends.

## Review Focus

1. Normalization false positives: "$25" vs "twenty-five dollars", "it's" vs "it is", "data set" vs "dataset", "Module six" vs "Module 6". Each is a test in Task 3.
2. Alignment drift: one long dropped stretch must not shift every later word into a mismatch. Edit distance with a full backtrace prevents this; Task 4 tests a 10-word drop in the middle of 300 words.
3. Recognizer noise on names and jargon will show up as `heard differently`. The advice says to listen at that time and ignore it if the voice is right. A real-run count on module-06 goes in the ledger so Logan can judge the noise level.
4. Speed: an 8.5-minute video is about 1400 words. `adist` on words mapped to single characters runs in C; Task 4 times it.

---

### Task 1: Whisper runner and its R wrapper

**Files:** Create `inst/python/lecturecast_whisper.py`, `R/whisper.R`; modify `R/check.R` (row "whisper", "checking a video's audio"); test `tests/testthat/test-whisper.R`.

- [ ] Check whether uv can resolve `mlx-whisper` offline; if not, record that the first run downloads it, and pin the current version.
- [ ] Runner: `python lecturecast_whisper.py <wav> <model> <out.json>`; calls `mlx_whisper.transcribe(wav, path_or_hf_repo=model, word_timestamps=True, language="en", condition_on_previous_text=False)`; writes `{"version", "words": [{"text", "start", "end"}]}`. Library output goes to stderr, as in the Kokoro runner.
- [ ] R: `lc_whisper_command()`, `lc_find_whisper()`, `lc_transcribe(wav, model)` returning a data frame `text, start, end`; one-shot `lc_run()` with a timeout scaled to the audio length; failure stops with the runner's last stderr lines.
- [ ] Audio extraction: FFmpeg to 16 kHz mono WAV in `tempdir()`, deleted on exit.
- [ ] Live test (skipped on CRAN/CI): a short Kokoro or fixture clip comes back with words in increasing time.

### Task 2: Script words with slide and time

**Files:** Create `R/audio-check.R`; test `tests/testthat/test-audio-check.R`.

- [ ] `lc_script_words(video)`: read `-transcript.md` into (slide, title, text) and `.vtt` into cues; split both into words; stop if the word sequences differ (the build files do not match, so say to build again). Each word gets slide, title, and a time interpolated within its cue.
- [ ] Mark the last word of each slide (for `dropped (end of slide)`).
- [ ] Tests on a small fixture pair, including a mismatched pair that stops.

### Task 3: Normalizer

- [ ] `lc_norm_words(x)`: lowercase; curly to straight apostrophes; common contractions expanded (`it's`, `don't`, `can't`, `you'll`, `let's`, ...); hyphens and slashes split; `$N` to "N dollars"; `N%` to "N percent"; integers, decimals and ordinals to words; punctuation dropped. Returns tokens plus, for each token, the index of the original word it came from (so rows can quote the original text).
- [ ] Tests for each case in Review Focus 1.

### Task 4: Alignment and rows

- [ ] Map each distinct normalized token to one character, `utils::adist(a, b, counts = TRUE)`, read the `trafos` string (M, S, I, D).
- [ ] Group runs of non-M into spans; drop a span whose two sides are equal once spaces are removed ("data set" vs "dataset"). Classify: all D = `dropped`, all I = `added`, else `heard differently`.
- [ ] Time of a span: the script time of its first word (from Task 2); for `added`, the recognizer's time.
- [ ] Advice per issue (dropped: "Listen at this time. If the word is missing, rephrase the sentence around it or add a comma before it, and rebuild this slide." etc.).
- [ ] Tests: exact match gives no rows; one drop, one add, one substitution; a 10-word drop in 300 words gives one row and no drift; timing on 1400 words.

### Task 5: `check_audio()`, gaps, docs

- [ ] Export `check_audio()` with roxygen; argument checks as in `lint_notes()`.
- [ ] `max_gap`: FFmpeg `silencedetect` (`noise=-40dB`, `d=max_gap`); keep silences whose midpoint falls inside a slide's speech, not across a slide change.
- [ ] Printer in the `lc_print_lint()` style.
- [ ] README section, lecture-video skill step ("after a build, run check_audio()"), ledger entry.

### Task 6: First use

- [ ] Run on `/Volumes/SSD8TB/Sync/UWRF/Teaching/data-visulization/build/video-draft/module-06-intro.mp4` (read only). Record run time and row counts by issue in the ledger.
- [ ] Reply to the data-visulization session with how to call it and the module-06 result.

## Open decisions for Logan

1. Function name: `check_audio()` (proposed), or another.
2. Recognizer: mlx-whisper with the cached medium model (proposed). The alternative is `whisper-cli`, which would need a ggml model download.
3. Gap check off by default (`max_gap = NULL`), or on with a default such as 2 seconds.
4. Whether `build_video()` should offer to run the check at the end, or it stays a separate call (proposed: separate, for now).
