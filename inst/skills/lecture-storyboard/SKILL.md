---
name: lecture-storyboard
description: Plan a lecture or video as a storyboard and render it as an HTML board with lecturecast::storyboard(), for the instructor to approve before any deck or speaker notes are written. One panel per beat of the outline (not per slide), each with the real chart from the data files, a Manim scene, an image, a mock of the slide text or a sketch, the steps the viewer sees, what moves on which words, and the full draft narration. Use when the instructor says "storyboard", "make a storyboard", "plan the video", "plan the lecture", "outline the video with visuals", "show me the board", or asks to revise a storyboard.
---

# Lecture storyboard

The storyboard is where a lecture is designed. The instructor reviews it as an
HTML board and approves it before the deck and its notes are written. Most of
the review is about wording and the hook, so the board carries the real
visuals and the full narration, not summaries.

Order of work in lecturecast: (`lecture-script`: design brief and numbers) →
**`lecture-storyboard`** → deck (`lecture-slides`, or Manim scenes) →
`lecture-video` (review the notes, build, check the audio).

## Rules

1. **The instructor approves; you propose.** Never write the deck or its notes
   from a board that has not been approved. Show the board after each round of
   changes; revise on their notes.
2. **The file sits beside the deck** in the course folder: `storyboard.qmd`
   (or `<deck-name>-storyboard.qmd` when a folder holds several decks). The
   board renders beside it. Writing in the course folder needs the
   instructor's permission for that folder, like any other edit there.
3. **Numbers come first.** Every number on a panel, on screen or spoken, comes
   from a data file or a computation in the course, never from memory. Draw
   charts from the file in a code chunk and guard the values the narration
   says with `stopifnot()`. A number not yet checked is marked
   `[VERIFY what and where]` and blocks the build. Made-up teaching numbers are
   labelled "Illustration" on screen. Never estimate, interpolate or invent a
   value.
4. **Panels follow the outline, not the slides.** One `##` per beat: one
   narrated move in the argument. A beat may fill several slides
   (`{slides=2}`); a cold open may be split into several beats.
5. **Full narration.** `::: say` holds every sentence as it will be spoken,
   written to the narration rules (below and in `lecture-video`). The approved
   `say` becomes the deck's notes nearly word for word.
6. **Open questions do not block.** Put them in `::: open` as `[ASK ...]`, and
   keep working. Do not stop to ask what the board can show as options.
7. **Respect the course's own rules file.** If the project has one
   (`SCRIPT-RULES.md`, a series plan, a style guide), read it first and follow
   it on top of this skill.

## Steps

1. **Read what exists.** The design brief or the instructor's request, the
   learning goal, the readings or chapter section, the data files, any
   existing deck for this lecture, and the project's rules file. If there is
   no goal, propose one sentence and put it in the front matter's `goal:`.
2. **Start the file** with `lecturecast::use_storyboard("path/storyboard.qmd",
   title = "...")` (never overwrites), then replace the example panels.
3. **Write the outline first**: `#` sections and `##` beats only, each beat a
   one-line heading that states its move. Check the arc: hook, the core idea
   at the centre (not a shortcut to it), the payoff, the summary.
4. **Hooks: offer two or three.** As `## ... {.hook option="A"}` panels in
   the first section; the board shows them side by side and counts only the
   longest in the length. A hook is a real situation with stakes, a question
   or a puzzle, never a definition. Keep it short (about 20 seconds).
5. **Fill each panel**:
   - the visual: an R or Python chunk drawing the chart from the data file; a
     Manim scene with the same div a deck uses,
     `::: {.manim file="scenes/x.py" scene="Name" inputs="data/x.csv"}` and
     `:::` (paths as in a deck: relative to the folder holding
     `lecturecast.yml`, or the storyboard's folder when there is none); an
     image; a `::: mock` with the slide's title and text; or a `::: sketch`
     describing a scene not yet written;
   - `::: steps`: what the viewer sees, in order, `[F]` for a fragment and
     `[P]` for a chart button;
   - `::: move`: what animates, and on which words. One cue per narrated
     move;
   - `::: say`: the full narration. A `---` line marks where the next step
     starts; `[play: label]` marks a chart button; `[pause: 0.7]` sets a
     silence (see the `narration-pauses` skill).
6. **Terms.** List each technical term in the front matter's `terms:` with
   the title of the panel that defines it; the board marks any panel that
   says it earlier. Every formula step gets a one-line "why" in the
   narration.
7. **Render**: `lecturecast::storyboard("path/storyboard.qmd")`. It runs the
   chunks, renders the Manim scenes at low quality (cached), estimates each
   panel's time and the total against `minutes: [min, max]`, runs the script
   review's sentence checks on the narration, and keeps the previous board as
   `storyboard-rev<N>.html`.
8. **Fix what the board marks before showing it**: every "to fix" item, a
   total outside the length wanted, a panel with no visual or no narration.
   Then run the self-review below.
9. **Show the instructor the board** (the HTML path; open it for them if
   asked). Report in a few lines: beats, slides, length, open items, and the
   choices they need to make (which hook). Revise on their notes and render
   again; each round keeps the last version.
10. **After approval**, the deck is built from the board: one or more slides
    per beat, the chart chunks moved over, `say` into `::: notes`, steps as
    fragments and `[play: ...]` tags. Then `lecture-video` takes over.

## Narration rules (the short version)

- One goal per video, two or three points that serve it, 5 to 10 minutes.
- Write the way you talk: contractions, about 20 words a sentence at most,
  short and long sentences mixed, no punctuation the ear cannot hear.
- Say the link: "so", "because", "but". A section opens with the question it
  answers. Tie a new term to the plain words already used.
- Say it while it appears: narration names what is on screen as it appears;
  never read slide text aloud word for word.
- Say something concrete: no vague verdicts, the right quantifier, metaphors
  that are literally true. Analogy art must stay true to the subject.
- End each passage on its takeaway, as a full sentence.
- Put `[pause: 0.7]` after every spoken question that is answered in the same
  step, and after a number or term that has to land.
- None of the phrases `lint_notes()` marks: "hold on to that, it matters
  later", "it's important to note", "not only ... but", "serves as",
  "delve", "pivotal", "in conclusion", "experts say".

## Self-review before showing the board

- Does every panel serve the goal? Is the core idea the centre?
- Is any term used before it is defined? Any formula step without its why?
- Does every number trace to a file? Is every unchecked one marked?
- Does each `move` line have one cue per narrated move, and do the words in
  `say` name what appears as it appears?
- Is the length inside the range wanted, and does each hook option work on
  its own?
- Read each `say` aloud in your head: would a listener follow it without the
  screen?

## Setup notes

- Quarto must be installed. Python chunks need Jupyter in Quarto's Python
  (`python3 -m pip install jupyter matplotlib`); Python chunks beside R
  chunks run through reticulate, whose Python needs the packages.
- Manim runs through `uvx` (installed with uv) or an installed `manim`. If it
  is missing, the panel says so and the board still renders. Use
  `manim = FALSE` to skip rendering scenes while iterating on wording.
- Render errors are never written into the course folder.
