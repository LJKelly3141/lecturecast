---
name: narration-pauses
description: Put natural pauses in a lecture video's narration with lecturecast's [pause: seconds] tags, so the voice sounds like a person teaching. Use when the instructor says "add pauses", "the voice is rushing", "make the narration sound more natural", "it needs a breath there", "check the pauses", "fix the pacing", and whenever speaker notes or a storyboard's narration are being written for video.
---

# Pauses in the narration

A voice reads straight through unless it is told to stop. A person teaching
leaves a breath after a question and a moment after the number that matters.
This skill decides where those go, and writes them as tags in the notes.

## The tag

`[pause: 0.7]` sets the silence, in seconds, between the word before it and
the word after it. `[pause]` alone is 0.7.

- It is the whole silence, not an extra. The voice's own gap is counted, and
  trimmed if it is longer, so 0.7 is 0.7 in Kokoro, Edge and ElevenLabs alike.
- The voice never reads it, and it is left out of the captions, the
  transcript and the word count.
- It goes after punctuation: a full stop, question mark, comma, colon or
  semicolon. From 0.1 to 5 seconds.
- It works beside play tags and `---` lines. Recorded narration ignores it: a
  recording keeps the pauses its narrator made.
- In an ElevenLabs podcast script, use that service's own cues, such as
  `[short pause]`, instead. This tag is for videos.

## Where pauses go

| Moment | Silence |
|---|---|
| After a spoken question, before its answer | 0.7 |
| After a key number, a newly named term or a punchline | 0.7 |
| Before a turn ("But", "Yet", "So") or a change of topic | 0.7 |
| Between two sentences that run together | 0.5 |
| At a comma, only where parallel items sound rushed | 0.4 |
| At a comma, for suspense before a number | 0.5 |

1. **Every spoken question gets a breath before its answer**, 0.7 seconds. It
   is a breath, not a wait for the viewer. A question that ends a slide or a
   fragment step already gets its pause from the change.
2. **Let the important thing land.** For the biggest moments, up to 0.8, and
   at most five of those in a video.
3. **Never pause inside a thought group.** Not between a number and its unit,
   inside a number or a named term, between an article or preposition and its
   noun, or between the subject and verb of a short clause.
4. **Do not pause everywhere.** Leave quick step-by-step passages tight. Do
   not add one where the picture is moving. Leave alone any gap that already
   sounds right.
5. **Keep the gaps in a list even.**
6. **Most pauses are punctuation.** Two short sentences pace better than one
   long one with a tag in it. Rewrite first, then tag.

If the project has its own rules file (`SCRIPT-RULES.md`, a style guide), it
wins over this table.

## Steps

1. **While writing notes or a storyboard**, put the pauses in with the words,
   by the table above.
2. **Review**: `lecturecast::lint_notes("<deck>.qmd")` reports
   `question without a pause`, `pause in a phrase` and `bad pause`.
   `storyboard()` marks the same three on the board.
3. **Propose, then apply.** Show the instructor each pause with the sentence
   around it. They approve the notes; add nothing to a deck without a yes.
4. **Build a draft with a local voice** (Kokoro) and preview the changed
   slides: `build_video("<deck>.qmd", slides = c(...))`.
5. **Measure before judging**:
   `lecturecast::check_audio("<video>.mp4", min_gap = 0.3, max_gap = 1.5)`
   lists sentence ends followed by less than 0.3 seconds of silence
   (`short gap`) and silences longer than 1.5 seconds (`long gap`). Propose a
   tag only for the short gaps that rules 3 and 4 allow.
6. **Listen.** The instructor hears the slides that changed before the full
   build.

**Cost.** Adding or moving a tag voices that slide again, in pieces. With an
ElevenLabs voice that uses credits, so settle the pauses in the draft.
Changing only the number in a tag costs nothing: the pieces come from the
cache.
