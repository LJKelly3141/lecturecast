# Plan: a storyboard skill and `storyboard()` for lecturecast

**Goal:** an instructor approves a lecture as a rendered HTML board before the deck and its speaker notes are written. Panels follow the outline, not the slides: one panel per beat of the presentation (one move in the argument), and a beat may become one slide or several. Each panel shows the beat's heading, the real visual (chart drawn from the data file, image, or a mock of the text), the steps the viewer sees, how many slides it becomes, and the full draft narration, written for the ear (Decision 5).

**Why:** Logan, 2026-12-06, via the ECON 740 (data-visulization) session: storyboards for the two Module 7 lectures came out as markdown tables because lecturecast has no storyboard tool. Logan: a storyboard is always an HTML-rendered board showing what goes on each slide. Logan in this session: "Yes" to planning it first; the script skill will then use it. Then: "I also don't know that each slide needs a panel. One panel might represent more than one slide. It's more to do with the outline of the presentation than it is to do with each slide."

**Status:** built 2026-12-06 (Logan: "Yes, build the thing"). Not committed; commit only when Logan says so. Python chunks were not tested end to end: this machine's Quarto Python has no Jupyter, and reticulate's Python has no matplotlib. Trial board: scratchpad m07/tell-dashboard-story-storyboard.html (sections 1 and 2 real charts, section 3 sketches). The FRED unemployment file has no value for October 2025; the trial leaves the gap and marks it [VERIFY].

## Skill layout (answer to Logan's question)

Several focused skills with one thin omnibus over them, as Logan suggested. Why this suits an agent:

- An agent sees every skill's one-line description all the time but loads a skill's body only when it applies. Small skills keep the loaded text to the stage at hand, and each one triggers on its own words ("storyboard", "review the script", "build the video").
- Each stage is useful alone. ECON 740 needs only the storyboard now; a finished deck needs only review and build.
- The omnibus holds the order and the approval gates only, and points to each skill. No rule lives in two places.

Proposed set (names are Decision 2):

| Skill | Does | Status |
|:--|:--|:--|
| `lecture-make` (omnibus) | Order: design brief, storyboard, deck and script, review, build. Gates. | new |
| `lecture-storyboard` | Builds and revises the HTML board with `storyboard()`. | this plan |
| `lecture-script` | Design brief, numbers, writing the notes to the rules. | planned 2026-12-05; updated to call `lecture-storyboard` for its Stage 4 |
| `lecture-slides` | Deck building | planned in the slides move |
| `lecture-video` | Review (`lint_notes()`), build, `check_audio()` | exists |

## The storyboard file

`storyboard.qmd` beside the deck, ordinary Quarto, so charts are real R (or Python) chunks reading the course's data files. It is the outline: `#` for each section, `##` for each beat (one panel). A panel may hold more than one visual when its beat spans several slides, and an optional `slides` attribute says how many slides the beat becomes (default 1), so the board shows the slide count without one panel per slide.

```markdown
---
title: "Lecture 1 of 2: Capstone dashboard"
goal: "Students can write a chart title that states the finding."
deck: slides/tell-dashboard-story.qmd
---

# A title states the finding

## Same chart, two titles {slides=2}

```{r}
unrate <- readr::read_delim("assets/data/UNRATE.csv")
# chart code that will move into the deck
```

::: steps
- [F] Topic title: "Unemployment rate, 2000 to 2026"
- [F] Finding title with its numbers
:::

::: say
Only the title changes. The topic title makes the reader work; the finding title says what to look for. (Wilke 22)
:::
```

**Manim illustrations** (Logan, 2026-12-06: Manim will be used for illustrations a lot). A panel names a scene with the same div the deck already uses, `::: {.manim file="scenes/market.py" scene="DemandShift"}`, so the scene moves into the deck unchanged. Quarto does not run it; `storyboard()` does, before the Quarto render, through the package's existing Manim code (`R/manim.R`) at low quality with its cache. The panel shows the clip, playable and looping, plus one still per Manim section so the steps can be read without playing it. A scene not yet written can be a `::: sketch` with a drawing or a description, which the board marks as "scene to write". Python charts (matplotlib, plotly) work as ordinary Quarto Python chunks next to R ones.

A panel with no chunk can hold an image (`![](...)`) or a text mock (`::: mock` with the bullets as the slide would show them). `[P]` steps take the play tag's button name.

## The function

`storyboard(file = "storyboard.qmd", open = TRUE)`:

1. Renders the file with Quarto to `storyboard.html` using a board layout the package ships (`inst/storyboard/`: CSS and a Lua filter that wraps each `##` and its contents into a panel card). Cards sit in a grid, two or three across, each numbered, with the visual on top and steps and narration below. Plotly and other widgets stay live, so `[P]` buttons can be tried.
2. Reports per section and in total: the slide count and the estimated narration length from the `say` text (same words-per-second as `lint_notes()`), and the whole-video checks already in `lc_lint_video()` (no goal, long video, many sections), so the length problem shows up before the script is written.
3. Flags a panel with no visual or no `say`.
4. Runs the sentence-level script review rules from `lint_notes()` (long sentences, banned phrase, the AI-writing signs, spoken forms) on each panel's `say`, and shows the hits in the panel, so wording problems are caught on the board. The approved `say` text becomes the deck's notes.

Also `use_storyboard(dir)`: copies a starter `storyboard.qmd` without overwriting.

Later, not in this plan: `deck_from_storyboard()` to seed the deck's slides and chart chunks from an approved board, splitting a multi-slide beat at its visuals.

## Advice from the Real-World Statistics with R session (2026-12-06)

Asked at Logan's request. It built the storyboards for videos 2, 3 and 5 of the statistics video series, which Logan liked. Files: `/Volumes/SSD8TB/Sync/UWRF/My_Books/real-world-statistics-with-r/videos/` (`02-skew/storyboard/`, `05-hypothesis-testing/storyboard/`, each video's `status.md`). Read only.

Folded into this plan:

- **Panels are narrated moves**, as here. A cold open may be split into several panels.
- **A `move` block per panel**: what animates, and on which words. This becomes the cue placement in the deck and the Manim scene's sections.
- **Time per panel and a running total** against the target length, with the floor shown too (Logan flagged a revision that fell under 5 minutes). `storyboard()` warns when the total falls under the floor as well as over the cap.
- **Numbers first.** A compute script reads the raw sources and writes the values before the board is drawn; `sources.md` lists each number with its file and source; `[VERIFY]` blocks release; illustrative numbers are labelled "Illustration" on screen. `storyboard()` lists `[VERIFY]` items found in the file.
- **Open items at the bottom of the board**, as `[ASK]` and `[VERIFY]` lists, not as questions that block. They go in a `::: open` block, which the board shows in a box after the last panel.
- **Keep each revision.** `storyboard()` writes `storyboard.html` and keeps the previous one as `storyboard-rev<N>.html`, so an idea that was turned down can be recovered.
- **Offer two or three hook options** on the board. Logan redid the first hook every time. The skill asks for them, and `::: {.hook option="A"}` panels are shown side by side.
- **Checks the board should run** (things caught too late on video 3 and video 2): define before use (a term in `say` that is first explained in a later panel), and a one-line "why" for each formula step. The skill requires both; `storyboard()` checks define-before-use against a `terms:` list in the front matter.
- **Analogy art must be true to the subject** (a thumbnail was rejected as "not statistically accurate"). Goes in the skill's self-review list.
- **Keep render error logs out of the storyboard folder.**
- **Manim stills** (correction from the statistics session, 2026-12-08): its board stills were Manim, one storyboard scene per panel rendered with `manim -s`, and the real scenes were written again after approval. `storyboard()` renders the deck's own scene file, which removes that second pass.
- **The core idea is the centre**, not a shortcut to it; plain words over jargon. These go in the skill's review list.

Conflicts with what Logan asked for:

- **Narration in full or in short.** The ECON 740 request said the narration in short. The statistics session says to put the full draft narration on the board: most of Logan's review was about wording, and on video 2 the approved board became the script almost word for word, which made script approval quick. Decided 2026-12-06 (Decision 5): full narration.

## Tasks

- [x] 1. Filter, CSS and starter template in `inst/storyboard/`; test render of a board with an R chart, a Python chart, a Manim scene, a sketch, an image and a text mock.
- [x] 2. `storyboard()` and `use_storyboard()` in `R/storyboard.R`, with tests (panel parsing, length estimate, flags). Docs and NAMESPACE.
- [x] 3. `inst/skills/lecture-storyboard/SKILL.md`: when to use; read the design brief and goal; one panel per beat of the outline, not per slide; every chart drawn from the data file named in the chunk, numbers guarded with `stopifnot()` (no estimated or invented values, per Logan's rules); `say` is the full draft narration, written to the `lecture-script` writing rules; render, show the instructor the HTML, revise on their notes; approval gates the deck.
- [x] 4. Update `2026-12-05-script-skill-plan.md`: Stage 4 calls `lecture-storyboard`; add the `lecture-make` omnibus; Task 3 lists the new skill.
- [x] 5. Try it on the ECON 740 Module 7 Lecture 1 storyboard (read only from that repo; the board file is written here in a scratch folder, or in the course repo only if Logan grants that path). Logan reviews the HTML.
- [x] 6. Reply to the data-visulization session with how to use it.

## Open decisions for Logan

1. ~~The storyboard file as Quarto with `steps` and `say` blocks, or a YAML list plus separate chart scripts.~~ Decided 2026-12-06: Quarto, with Manim handled as above (Logan: "Sure, it does").
2. ~~Names.~~ Decided 2026-12-06: `lecture-storyboard`, `lecture-make` for the omnibus, `storyboard()` (Logan: "Yeah, sure, that sounds great.").
3. ~~Build the omnibus now, or after `lecture-script` exists.~~ Decided 2026-12-06: after `lecture-script` exists (Logan: "wait until the script skill exists").
4. ~~Where the board lives.~~ Decided 2026-12-06: beside the deck in the course folder (Logan: "beside the deck in the course folder").
5. ~~Narration on the board: full draft or short summary.~~ Decided 2026-12-06: the full narration (Logan: "The full narration.").
