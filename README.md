# lecturecast

Turn Quarto reveal.js slides into narrated lecture videos, and course material into two-voice podcast episodes.

Each slide's speaker notes are its script. lecturecast voices them, captures the rendered slides in headless Chrome, plays fragments and Plotly chart animations on cue, and joins everything with FFmpeg. Every step checks its own output and stops with a plain message naming the step, the file and the fix.

## What it makes

- **Lecture videos.** `<deck>.mp4`, captions (`<deck>.vtt`) and a transcript (`<deck>-transcript.md`). Fragments appear when the narration reaches them. A play tag in the notes, such as `[play: AD falls]`, plays that chart button at exactly that point; the voice never reads it, and the narration waits for the animation to finish. Optional title and end cards.
- **Podcasts.** `<episode>.mp3` with embedded chapters, a transcript and a chapter list, from a plain-text two-host script.

The voice is a setting: Kokoro (free, runs on your computer, no account), Microsoft Edge voices (free, no account, needs the internet), ElevenLabs (stock or cloned voices, with an ElevenLabs account), or your own recordings. If the chosen voice fails, the build stops, says what to install and names the other voices you can set; it never switches to another voice on its own.

Each voiced segment is cached. After editing one slide's notes, a rebuild voices only that slide.

## Install

The repository is private for now, so installing needs a GitHub token with access to it (`GITHUB_PAT` in `~/.Renviron`):

```r
remotes::install_github("LJKelly3141/lecturecast")
```

lecturecast also needs these tools:

- [Quarto](https://quarto.org), to render the decks (lecturecast never renders them itself).
- Google Chrome, for capturing slides.
- [FFmpeg](https://ffmpeg.org), including `ffprobe`.
- For Kokoro or Edge voices, and for `check_audio()`, [uv](https://docs.astral.sh/uv/). lecturecast runs all three through uv at pinned versions, so nothing else needs installing. For Kokoro, a lock file fixes the version of every package it uses. The first Kokoro build downloads the voice model; later builds reuse it. `check_audio()` uses the Whisper speech recognizer, which runs only on Apple Silicon Macs; its first run downloads the recognizer and its model.
- For Python charts in a storyboard (optional), Jupyter in the Python that Quarto uses, with the packages the charts need: `python3 -m pip install jupyter matplotlib`. A storyboard that mixes Python and R chunks runs Python through the R package reticulate, whose Python needs the same packages. R charts and Manim scenes do not need Jupyter.
- For ElevenLabs, an API key in the `ELEVENLABS_API_KEY` environment variable. The key is never read from a settings file. Save your voice once with `save_voice("<voice id>")`, and any project can then say `narrator: my clone voice`.

Check what is found:

```r
lecturecast::lecturecast_check()
```

## Use

Start a settings file at the project root, beside `_quarto.yml`:

```r
library(lecturecast)
use_lecturecast()
```

This writes `lecturecast.yml` with a Kokoro voice (am_michael) and sends videos to `build/video/`, outside the rendered site. Keep `build/` in `.gitignore`. An existing settings file is never overwritten.

Render the deck with Quarto, then build:

```r
build_video("slides/week7.qmd")
```

`build_video()` takes the deck's `.qmd` or its rendered `.html`. Given a `.qmd`, it finds the render through the project's `_quarto.yml` and stops if the render is missing or older than the `.qmd`. A slide without notes must be marked silent, with a length in seconds, in `lecturecast.yml` or with `data-silent` on the slide. To build only some slides, for a test, use `build_video("slides/week7.qmd", slides = 1:5)`.

The video hides the deck's controls, progress bar, menu and slide number. To keep the slide number, so students can name the slide they are asking about, set `video: slide_number: true` in `lecturecast.yml` (the deck's own format) or a reveal.js format such as `"c/t"`. The number counts slides as the HTML deck does, so it does not change on a fragment step.

Before building, check that the notes read well aloud:

```r
lecture_script("slides/week7.qmd")   # every word, as it will be voiced
lint_notes("slides/week7.qmd")       # what a listener will stumble on
```

`lint_notes()` reports symbols, abbreviations such as "e.g.", web addresses, economics and statistics acronyms such as SRAS (with the words to say instead), phrases written for a live room, and long sentences. It changes nothing. `vignette("narration", package = "lecturecast")` explains how to write notes for the ear.

After building, check what the voice actually said:

```r
check_audio("build/video/week7.mp4")
```

`check_audio()` transcribes the video's audio with a speech recognizer (Whisper, run on this computer through uv; Apple Silicon Macs) and compares it word by word with the script the build wrote beside the video. It reports each word that was dropped, added or heard as something else, with its slide and time, so you know where to listen for a swallowed word, a mumbled join or a mispronunciation. Digits and words, contractions, apostrophes and punctuation are not counted as differences. The recognizer sometimes mishears names and jargon that the voice said correctly, so each row is a place to listen. `check_audio(max_gap = 2)` also reports silences of two seconds or more inside a slide. It changes nothing. The first run needs the internet to fetch the recognizer.

For a podcast, write a script with `HOST_A:` and `HOST_B:` lines and `##` chapter headings, then:

```r
build_podcast("podcasts/sticky-wages.txt")
```

## YouTube

`build_video()` also writes `week7-chapters.txt`, a chapter list in the form YouTube reads from a description, and `week7-thumbnail.jpg` from the title slide (`video: thumbnail:` in `lecturecast.yml` picks another slide). To upload the video with its captions, chapters and thumbnail:

```r
youtube_login()   # once per computer, in an interactive R session
youtube_upload("build/video/week7.mp4", title = "Week 7: Sticky wages",
               description = "Chapter 12 of Principles of Macroeconomics 3e.",
               playlist = "https://www.youtube.com/playlist?list=...",
               dry_run = TRUE)
```

The dry run prints exactly what would be sent; run it again without `dry_run` to upload. Videos are unlisted unless `privacy` says otherwise. Each upload is recorded in `lecturecast-youtube.json` beside `lecturecast.yml` (keep it in git), so running again updates the same video instead of uploading a duplicate. YouTube cannot swap a video's file, so a rebuilt video stops the upload unless `replace = TRUE`: the new video then takes the old one's playlist place, and the old one is set to private. The OAuth client comes from `YT_CLIENT_ID` and `YT_CLIENT_SECRET` in `~/.Renviron`.

## With an AI assistant

lecturecast is designed to be used with an AI assistant. It ships four skills. `lecture-storyboard` plans a lecture as an outline of narrated beats and renders it with `storyboard()` as an HTML board for the instructor to approve. Each panel shows the real chart, Manim scene or slide mock, the steps the viewer sees and the full draft narration, with its time and the script review's marks. `lecture-video` reviews a deck's notes with `lint_notes()`, drafts each rewrite for the instructor to approve, applies only the approved changes, previews the changed slides and builds the video. `narration-pauses` puts natural pauses in the narration with `[pause: 0.7]` tags. `youtube-upload` shows the instructor a dry run and uploads only after they approve the title, privacy and playlist. The package itself never calls an AI.

In a coursepack course, `coursepack::install_skills()` copies these skills into the course when lecturecast is installed, and coursepack's course-slides skill hands off to it when a deck should become a video.

## Licence

MIT. See `LICENSE.md`.
