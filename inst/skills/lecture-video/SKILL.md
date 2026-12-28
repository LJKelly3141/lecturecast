---
name: lecture-video
description: Write, review and revise a Quarto reveal.js deck's speaker notes so they read well aloud, then build the narrated lecture video with lecturecast. Run it as the first step whenever slides are being made or their speaker notes drafted, so notes are written for the ear from the start. Use when the instructor says "make slides", "draft the speaker notes", "review the notes for video", "check my speaker notes", "make the notes sound right for narration", "lint the notes", "build the lecture video", or asks to turn a deck into a narrated video.
---

# Lecture video: notes review, then build

**Run this first when making slides.** Whenever a deck is being written or
its speaker notes drafted, apply the rules and spoken forms below while
drafting, then run `lint_notes()` on the first render. Notes written for
the ear serve the classroom too, and the deck is ready for video without a
second pass.

lecturecast voices each slide's speaker notes word for word. This skill gets
the notes ready for a listener, with the instructor approving every change,
then builds the video. The package never calls an AI and never edits notes;
this skill is where drafting happens, and the instructor decides.

## Rules

1. **The instructor approves every word.** Propose; never edit the deck
   source until the instructor says yes to that change. Show before and
   after for each item.
2. **Edit the source, not the render.** Notes live in the deck's `.qmd`
   (`::: notes` blocks). Every lecturecast function takes the `.qmd` and
   reads its rendered `.html` (found through the project's `_quarto.yml`
   output-dir). lecturecast never renders: if the render is missing or
   older than the `.qmd`, it stops and says so. After approved edits, the
   instructor (or you, if asked) re-renders with `quarto render`.
3. **The deck may belong to another project.** If the `.qmd` is outside the
   current workspace, write the proposals to a file in the current project
   and ask before touching the deck.
4. **Keep what lecturecast depends on:**
   - Play tags (`[play: AD falls]`) must name a chart button on the slide
     exactly as the button shows it (case and end punctuation aside), or the
     build stops. The voice never reads a tag, so the sentence around it
     must make sense without it. Older decks cue charts by quoting the label
     in the narration ("AD falls"); keep those quotes exact, or convert them
     to tags.
   - A `---` line between parts of a slide's notes marks a fragment step.
     Keep the same number of parts. Leave a blank line above and below
     each `---`, or Quarto reads it as YAML and the render fails ("Error
     reading metadata").
   - A button label may hold commas and apostrophes; tags match
     `[play: Cook's distance]` and `[play: Extend to 7,000 pounds]`.
   - A pause tag (`[pause: 0.7]`) sets the silence, in seconds, between the
     words on each side. The voice never reads it. Where they go is in the
     `narration-pauses` skill.
   - A slide with no notes must stay silent (`data-silent` or
     `video: silent:` in `lecturecast.yml`).
5. **Do not shorten the teaching.** Split long sentences; keep every idea.
   When drafting, don't repeat a content word or phrase across a sentence
   break ("...this course. In this course..."). On a page the eye skips
   over it; read aloud, the ear hears it as filler. Use a pronoun or a
   different word. Key terms may recur; the back-to-back echo is the
   problem. The same goes for a word said twice inside one sentence
   ("counts each bin, and draws the counts"). Lint flags both; a deliberate
   parallel ("sticky wages and sticky prices") can stay.
6. **Do not change quotations.** A sentence quoting the textbook is flagged
   but left as is unless the instructor chooses to paraphrase.
7. **No em-dashes** in the narration.

## Steps

0. **Settings.** If the project has no `lecturecast.yml`, offer
   `lecturecast::use_lecturecast()`: Kokoro voice am_michael, videos
   to `build/video/`. It never overwrites an existing file. For the
   instructor's own cloned voice, see "The instructor's cloned voice" below.
1. **Read the script.** `lecturecast::lecture_script("<deck>.qmd")` shows
   every word as it will be voiced.
2. **Lint.** `lecturecast::lint_notes("<deck>.qmd")` returns one row per
   issue: `slide`, `title`, `issue`, `found`, `sentence`, `advice`.
   Issues: `symbol`, `abbreviation`, `link`, `acronym`, `room`,
   `long sentence`, `repetition`, and the pacing checks `dead air`, `animation not cued`,
   `static slide` and `static after animation` (see "Show, don't tell"
   below). Pauses: `question without a pause`, `pause in a phrase` and
   `bad pause` (see the `narration-pauses` skill).
3. **Draft the review file** (`<deck>-narration-review.md`): for each
   flagged sentence, a numbered item with Before, Proposed and a one-line
   reason. Group into "Proposed changes" and "Recommend no change" (with
   the reason). Also look for things the lint cannot see: "Ask:" prompts
   meant for the room, references to "last week's slides", gestures
   ("this one here"), and anything that assumes the viewer can interact.
4. **Get decisions.** The instructor answers yes, no or their own wording
   per item.
5. **Apply only the approved items** to the `.qmd`, render, run
   `lint_notes()` again and report what is left.
6. **Preview** the changed slides only:
   `build_video("<deck>.qmd", slides = c(...))`. Unchanged slides come
   from the cache.
7. **Build** the full video with `build_video("<deck>.qmd")`. Report the
   output paths and length.
8. **Listen by proxy.** `lecturecast::check_audio("<video>.mp4")`
   transcribes the built audio and returns one row per place the recognizer
   heard something other than the script: `slide`, `title`, `time`,
   `issue` (`dropped`, `dropped (end of slide)`, `added`,
   `heard differently`, `long gap` with `max_gap =` and `short gap` with
   `min_gap =`), `script` (the
   differing words in brackets, with context), `heard`, `advice`. Report
   the rows to the instructor with their times so they can listen there.
   Do not reword notes from this alone: names and jargon are often
   misheard when the voice is fine. Proposed rewrites go through steps 3
   to 6 like any other.

## The instructor's cloned voice

When the instructor says "my clone voice", "my cloned voice" or "my
ElevenLabs voice", look it up; never ask them for the id, and never say it
cannot be found before running this:

```r
lecturecast::saved_voice("my clone voice")
```

It works from any folder and gives the provider, id and model. To use it in
a project, name it in `lecturecast.yml`; the provider and model come with it:

```yaml
voice:
  narrator: my clone voice
```

- **A new clone.** When the instructor gives a new id ("my new clone voice is
  ..."), save it: `lecturecast::save_voice("<id>")`. Every project that uses
  the name follows; the old id is kept in the file. A project whose
  `lecturecast.yml` holds the old id itself does not follow, so offer to
  change that line to the name.
- **Drafts stay on Kokoro.** The clone uses paid credits. Build with it only
  for a final the instructor has approved, and only when they say so. Keep
  the two apart with a second settings file, for example
  `build_video("<deck>.qmd", config = "lecturecast-draft.yml")`.
- **Never write an API key** in any file. `save_voice()` refuses one.

## Show, don't tell

The picture should move with the narration. A slide that sits still while
the voice explains for a minute is a lecture with the projector off. This is
partly the script and partly how the slide is built, so fix both.

- **No dead air.** Every slide is narrated, including section slides (a one
  or two sentence transition) and the closing slides. The title slide gets a
  short spoken intro in the deck's YAML:

  ```yaml
  title-slide-attributes:
    data-notes: "Welcome. This lecture is ... In the next twenty minutes ..."
  ```

  Then drop the title slide from `video: silent:` and set
  `video: title_card: false`, so the deck's own title slide opens the video.
- **Keep the overview short.** An agenda slide is about 20 seconds of
  narration (roughly 50 words). Name the parts; save the explanations for
  the slides that show them.
- **Change the picture at least every 30 seconds** (`lint_notes(max_still =)`
  sets the limit; it estimates time from the word count). Ways to do it:
  - *Progressive reveal.* Make the bullets fragments (`::: {.incremental}`
    around a list, or a `::: {.fragment}` block around each point) and split the notes with a line
    holding only `---` before each point's narration: one more part than
    the slide has fragment steps, the first part playing before any appears.
  - *Chart steps.* Every playable button on a chart gets a play tag at the
    exact point in the notes where it should play:
    `Watch what happens when demand falls. [play: AD falls] Real GDP drops...`
    The narration is voiced in pieces split at the tags. The animation
    starts as the words before the tag end, and the narration waits for it
    to finish before going on, so voice and chart stay in step. For a long
    animation the voice should talk over, write `[play: Play, over]`: the
    chart starts at the tag and the narration carries on. The first button
    of each chart shows the starting state and need not be tagged.
    `lint_notes()` reports buttons never played and tags naming no button.
  - *More steps.* If a chart's story has a long explanation before its first
    button, add a button (or a fragment) for the part being explained, so
    the viewer sees it as it is described. This is a change to the slide,
    so propose it to the instructor like any other edit.
  - *Play the whole, then point at the parts.* When one button plays a
    multi-step story (a tariff in three steps) and the narration then walks
    through the steps, the chart must not sit at its end state. Give the
    chart one button per step whose frames are just that step's end state
    (a single frame, `transition: {duration: 0}`), and put a tag for each
    step (`[play: Inputs cost more]`) where that step is discussed. The whole plays first; then the chart
    jumps back to step 1, step 2 and step 3 in time with the explanation.
    Tags are not read aloud, so step labels can be any short name. Put
    the step buttons in a second updatemenus entry with `visible: false`:
    the visible button row stays short and does not overflow, and
    lecturecast still finds and plays hidden buttons on cue.
    `lint_notes()` reports this as `static after animation`.
  - *Split the slide.* Two ideas, two slides.
- **Script the animations.** Every chart slide's notes say what plays and
  when, with play tags; describe what the viewer is watching
  ("Watch the supply curve slide right") rather than only stating results.

## Spoken forms

`lint_notes()` flags these abbreviations as `acronym` (case-sensitive, whole
word, optional plural "s"). A voice reads them as a word or as letters. In
the narration, write the spoken form. On a slide where the abbreviation
appears many times, spelling out the first use and using a short spoken
form after ("demand", "supply") is fine if the instructor prefers.
Abbreviations people say as letters (GDP, CPI, Fed) are not flagged.

The table must match `lc_spoken_forms` in `R/lint.R`; a test checks it.

| Abbreviation | Say |
|---|---|
| AD | aggregate demand |
| AS | aggregate supply |
| SRAS | short-run aggregate supply |
| LRAS | long-run aggregate supply |
| MPC | marginal propensity to consume |
| MPS | marginal propensity to save |
| MPI | marginal propensity to import |
| NX | net exports |
| NNP | net national product |
| NAIRU | the non-accelerating inflation rate of unemployment |
| FOMC | the Federal Open Market Committee |
| PPF | production possibilities frontier |
| PPC | production possibilities curve |
| MC | marginal cost |
| MR | marginal revenue |
| MB | marginal benefit |
| MU | marginal utility |
| TC | total cost |
| TR | total revenue |
| FC | fixed cost |
| VC | variable cost |
| ATC | average total cost |
| AVC | average variable cost |
| AFC | average fixed cost |
| MPL | marginal product of labor |
| MRP | marginal revenue product |
| MRS | marginal rate of substitution |
| DWL | deadweight loss |
| SD | standard deviation |
| SE | standard error |
| CI | confidence interval |
| df | degrees of freedom |
| OLS | ordinary least squares |
| MLE | maximum likelihood estimate |
| IID | independent and identically distributed |
| CDF | cumulative distribution function |
| SSE | sum of squared errors |
| SSR | sum of squared residuals |
| SST | total sum of squares |
| MSE | mean squared error |
| RMSE | root mean squared error |
| ANOVA | analysis of variance |
| H0 | the null hypothesis |
| H1 | the alternative hypothesis |

Symbols follow the same idea: "R²" is "R squared", "AD₁" is "aggregate
demand one", "10%" is "10 percent" (some voices read "%" correctly; listen
before changing).

## Background

`vignette("narration", package = "lecturecast")` explains the rules for
writing to be heard, with sources.
