test_that("pause tags are read, with a default, and bad ones stop the build", {
  expect_equal(lc_pause_seconds(lc_pause_tags("A. [pause: 0.7] B. [Pause] C. [pause:1.5 s] D. [pause: 1 second]")), c(0.7, 0.7, 1.5, 1))
  expect_true(all(is.na(lc_pause_seconds(c("[pause: long]", "[pause: 0]", "[pause: 60]", "[pause: ]")))))
  expect_error(lc_parse_tags("Wait. [pause: long] Go."), "not a pause length", class = "lecturecast_error")
  expect_length(lc_pause_tags("Pause and think. [a pause here] [pauses]"), 0)
})

test_that("pauses leave the spoken text and its positions alone", {
  p <- lc_parse_tags("Which one? [pause: 0.7] The first. [play: AD falls] Output drops. [pause] Done.")
  expect_equal(p$text, "Which one? The first. Output drops. Done.")
  expect_equal(p$pieces, c("Which one? [pause: 0.7] The first.", "Output drops. [pause] Done."))
  expect_equal(p$tags$pos, lc_nows("Which one? The first."))
  expect_equal(p$paced, "Which one? [pause: 0.7] The first. Output drops. [pause] Done.")
  # Text without pauses is untouched, so audio already in the cache is found.
  x <- "Plain  text,\n\nas written."
  expect_identical(lc_parse_tags(x)$text, x)
  expect_identical(lc_parse_tags(x)$paced, x)
})

# A voice that says each word as a 0.5 s tone, with silence at both ends.
tone_voice <- function(lead, trail, seen = NULL) {
  function(txt, out) {
    if (!is.null(seen)) seen$text <- c(seen$text, txt)
    processx::run("ffmpeg", c("-y", "-loglevel", "error", "-f", "lavfi", "-i", "sine=frequency=440:duration=0.5",
                              "-af", sprintf("adelay=%d,apad=pad_dur=%g", as.integer(lead * 1000), trail), "-ar", "48000",
                              sub("[.]mp3$", "-tone.wav", out)))
    list(file = sub("[.]mp3$", "-tone.wav", out), timing = data.frame(text = txt, start = lead, end = lead + 0.5), cached = TRUE)
  }
}

test_that("the silence between words is what the tag asks for, short or long of the voice's own", {
  skip_if_no_ffmpeg()
  dir <- withr::local_tempdir()
  seen <- new.env()
  gap_at <- function(v) {
    s <- lc_silences(v$file, 0.05)
    s <- s[s$start > 0.2 & s$end < lc_duration(v$file, "t") - 0.02, ]
    s$end - s$start
  }
  more <- lc_voice_paused("One. [pause: 1.2] Two.", tone_voice(0.1, 0.2, seen), file.path(dir, "a.mp3"))
  expect_equal(seen$text, c("One.", "Two."))
  expect_equal(gap_at(more), 1.2, tolerance = 0.05)
  expect_true(more$cached)
  less <- lc_voice_paused("One. [pause: 0.4] Two.", tone_voice(0.3, 0.5), file.path(dir, "b.mp3"))
  expect_equal(gap_at(less), 0.4, tolerance = 0.08)
  # Captions follow the words: the second tone starts one pause after the first ends.
  expect_equal(less$timing$start[2] - less$timing$end[1], 0.4, tolerance = 0.03)
  expect_equal(more$timing$start[2] - more$timing$end[1], 1.2, tolerance = 0.03)
  # Two tags side by side add up, and text without tags is voiced as it is.
  two <- lc_voice_paused("One. [pause: 0.5] [pause: 0.5] Two.", tone_voice(0.1, 0.1), file.path(dir, "c.mp3"))
  expect_equal(gap_at(two), 1, tolerance = 0.06)
  plain <- lc_voice_paused("One. Two.", function(t, o) list(file = o, text = t), "x.mp3")
  expect_equal(plain, list(file = "x.mp3", text = "One. Two."))
})

test_that("a pause at an edge, or with nothing said, is silence of that length", {
  skip_if_no_ffmpeg()
  dir <- withr::local_tempdir()
  end <- lc_voice_paused("One. [pause: 1]", tone_voice(0.1, 0.2), file.path(dir, "a.mp3"))
  expect_equal(lc_duration(end$file, "t"), 0.1 + 0.5 + 1, tolerance = 0.04)
  only <- lc_voice_paused("[pause: 0.6]", tone_voice(0.1, 0.2), file.path(dir, "b.mp3"))
  expect_equal(lc_duration(only$file, "t"), 0.6, tolerance = 0.04)
  expect_null(only$timing)
})

test_that("pauses and play tags work together", {
  skip_if_no_ffmpeg()
  dir <- withr::local_tempdir()
  cfg <- lecturecast_config(config = write_config(c("voice:", "  provider: edge"), dir = dir))
  p <- lc_parse_tags("Which? [pause: 1] This. [play: A] Done.")
  piece <- function(txt, out) lc_voice_paused(txt, tone_voice(0, 0), out)
  v <- lc_voice_tagged(p$pieces, data.frame(over = FALSE), list(list(files = c("f", "g"), seconds = 0.5)), piece, cfg,
                       file.path(dir, "s"))
  expect_equal(v$at, 2, tolerance = 0.04)
  expect_equal(paste(v$timing$text, collapse = " "), p$text)
  expect_equal(lc_duration(v$file, "t"), 2 + 1 + 0.15 + 0.5, tolerance = 0.03)
})

test_that("the review finds questions with no breath and pauses that split a phrase", {
  iss <- function(x) lc_pause_issues(x)$issue
  expect_equal(iss("Which one should you use? The median. It resists outliers."), "question without a pause")
  expect_equal(iss("Which one should you use? [pause: 0.7] The median."), character(0))
  expect_equal(iss("Which one? [play: Show median] The median."), character(0))
  expect_equal(iss("Which one? [play: Show median, over] The median."), "question without a pause")
  expect_equal(iss("Is it big? Is it small? [pause: 0.7] Neither."), character(0))
  expect_equal(iss("It ends on a question. Which one?"), character(0))
  expect_equal(iss("It rose by 5 [pause: 0.5] percent."), "pause in a phrase")
  expect_equal(iss("It rose, [pause: 0.4] then fell."), character(0))
  expect_equal(iss("Wait. [pause: long] Go."), "bad pause")
  out <- lc_lint_slides(fake_slides("Which one is typical? The median is."))
  expect_equal(out$issue, "question without a pause")
  expect_equal(nrow(lc_lint_slides(fake_slides("Which one is typical? [pause: 0.7] The median is."))), 0)
  # A new fragment step or slide already gives the listener a break.
  expect_equal(nrow(lc_lint_slides(fake_slides("Which one is typical?\n\n---\n\nThe median is.", n_fragments = 1))), 0)
})

test_that("short gaps after a sentence are found from the measured silences", {
  f <- audio_fixture()
  sw <- lc_script_words(f$transcript, f$vtt)
  heard <- heard_words("This is Module 6. It's about charts. Prices rose to $25 and then 30%.")
  # "6." ends at 1.2 s; the slide's other sentence end closes the slide.
  tight <- lc_short_gap_rows(sw, heard, data.frame(start = 1.15, end = 1.3), 0.3)
  expect_equal(tight$issue, "short gap")
  expect_equal(tight$slide, 1L)
  expect_match(tight$heard, "0.15 s")
  expect_equal(nrow(lc_short_gap_rows(sw, heard, data.frame(start = 1.1, end = 1.6), 0.3)), 0)
  expect_error(check_audio(f$vtt, min_gap = 0), "min_gap", class = "lecturecast_error")
})
