# A transcript and captions pair like the ones build_video() writes.
audio_fixture <- function(dir = withr::local_tempdir(.local_envir = parent.frame())) {
  writeLines(c("# Test deck", "", "## Slide 1: Opening", "", "This is Module 6. It\u2019s about charts.", "",
               "## Slide 2: Money", "", "Prices rose to $25 and then 30%.", ""),
             file.path(dir, "deck-transcript.md"))
  writeLines(c("WEBVTT", "", "1", "00:00:00.000 --> 00:00:02.000", "This is Module 6.", "",
               "2", "00:00:02.000 --> 00:00:04.000", "It\u2019s about charts.", "",
               "3", "00:00:05.000 --> 00:00:09.000", "Prices rose to $25", "and then 30%.", ""),
             file.path(dir, "deck.vtt"))
  list(dir = dir, transcript = file.path(dir, "deck-transcript.md"), vtt = file.path(dir, "deck.vtt"),
       video = file.path(dir, "deck.mp4"))
}

heard_words <- function(text, start = 0, step = 0.3) {
  w <- strsplit(text, " ")[[1]]
  data.frame(text = w, start = start + (seq_along(w) - 1) * step, end = start + seq_along(w) * step,
             stringsAsFactors = FALSE)
}

test_that("script words carry their slide, time and slide end", {
  f <- audio_fixture()
  sw <- lc_script_words(f$transcript, f$vtt)
  expect_equal(nrow(sw), 14)
  expect_equal(sw$slide, rep(c(1L, 2L), c(7, 7)))
  expect_equal(sw$time[1:4], c(0, 0.5, 1, 1.5))
  expect_equal(sw$time[sw$word == "Prices"], 5)
  expect_equal(which(sw$last), c(7L, 14L))
  expect_equal(sw$title[14], "Money")
})

test_that("captions that do not match the transcript stop the check", {
  f <- audio_fixture()
  v <- readLines(f$vtt)
  writeLines(sub("charts", "graphs", v), f$vtt)
  expect_error(lc_script_words(f$transcript, f$vtt), "do not hold the same words", class = "lecturecast_error")
})

test_that("writing differences are normalized away", {
  same <- function(x, y) expect_equal(lc_norm_words(x)$tok, lc_norm_words(y)$tok)
  same(c("$25"), c("twenty-five", "dollars"))
  same(c("$1.5", "million"), c("one", "point", "five", "million", "dollars"))
  same(c("30%"), c("thirty", "percent"))
  same(c("It\u2019s"), c("it", "is"))
  same(c("it's"), c("It", "is"))
  same(c("don\u2019t", "can't"), c("do", "not", "can", "not"))
  same(c("Module", "6."), c("module", "six"))
  same(c("1,500"), c("one", "thousand", "five", "hundred"))
  same(c("2025"), c("twenty", "twenty-five"))
  same(c("4th"), c("fourth"))
  same(c("21st"), c("twenty-first"))
  same(c("1990s"), c("nineteen", "nineties"))
  same(c("3.5"), c("three", "point", "five"))
  same(c("\u201cDemand", "falls\u201d:"), c("demand", "falls"))
  same(c("U.S."), c("US"))
  same(c("OK,"), c("okay"))
  same(c("panel\u2019s"), c("panels"))
})

test_that("each token knows which word it came from", {
  n <- lc_norm_words(c("Rose", "$25", "today"))
  expect_equal(n$tok, c("rose", "25", "dollars", "today"))
  expect_equal(n$src, c(1L, 2L, 2L, 3L))
})

test_that("an exact match gives no rows", {
  f <- audio_fixture()
  sw <- lc_script_words(f$transcript, f$vtt)
  heard <- heard_words("This is module six. It's about charts. Prices rose to $25 and then 30 percent.")
  expect_equal(nrow(lc_audio_rows(sw, heard)), 0)
})

test_that("a dropped, an added and a misheard word are each one row", {
  f <- audio_fixture()
  sw <- lc_script_words(f$transcript, f$vtt)
  heard <- heard_words("This is module six. It's charts. Prices rose um to $25 and then 30 percent.")
  out <- lc_audio_rows(sw, heard)
  expect_equal(out$issue, c("dropped", "added"))
  expect_equal(out$script[1], "6. It\u2019s [about] charts.")
  expect_equal(out$heard[1], "(nothing)")
  expect_equal(out$slide, c(1L, 2L))
  expect_equal(out$heard[2], "um")
  expect_equal(out$script[2], "Prices rose [ ] to $25")

  heard <- heard_words("This is module six. It's about carts. Prices rose to $25 and then 30 percent.")
  out <- lc_audio_rows(sw, heard)
  expect_equal(out$issue, "heard differently")
  expect_equal(out$heard, "carts.")
  expect_equal(out$time, "0:02")
})

test_that("a word missing at the end of a slide is marked as such", {
  f <- audio_fixture()
  sw <- lc_script_words(f$transcript, f$vtt)
  heard <- heard_words("This is module six. It's about. Prices rose to $25 and then 30 percent.")
  out <- lc_audio_rows(sw, heard)
  expect_equal(out$issue, "dropped (end of slide)")
})

test_that("a word split or joined differently is not reported", {
  sw <- data.frame(word = c("the", "data", "set", "is", "big"), slide = 1L, title = "", time = 0:4,
                   last = c(FALSE, FALSE, FALSE, FALSE, TRUE), stringsAsFactors = FALSE)
  expect_equal(nrow(lc_audio_rows(sw, heard_words("the dataset is big"))), 0)
})

test_that("a long drop does not shift the rest of the script", {
  set.seed(1)
  vocab <- c("chart", "panel", "scale", "series", "filter", "trend", "cause", "base", "rate", "view",
             "story", "reader", "level", "shape", "timing")
  script <- sample(vocab, 300, replace = TRUE)
  sw <- data.frame(word = script, slide = 1L, title = "", time = seq_along(script) / 3,
                   last = c(rep(FALSE, 299), TRUE), stringsAsFactors = FALSE)
  heard <- heard_words(paste(script[-(141:150)], collapse = " "))
  out <- lc_audio_rows(sw, heard)
  expect_equal(nrow(out), 1)
  expect_equal(out$issue, "dropped")
})

test_that("alignment of a lecture-length script is quick", {
  script <- rep(c("the", "unemployment", "rate", "counts", "only", "people", "who", "want", "a", "job"), 150)
  heard <- script[-c(200, 700, 1200)]
  elapsed <- system.time(lc_align_words(script, heard))[["elapsed"]]
  expect_lt(elapsed, 5)
})

test_that("silences inside a slide are reported, those at a slide change are not", {
  f <- audio_fixture()
  sw <- lc_script_words(f$transcript, f$vtt)
  sil <- data.frame(start = c(1.2, 4.1), end = c(2.9, 4.9))
  out <- lc_gap_rows(sw, sil)
  expect_equal(nrow(out), 1)
  expect_equal(out$slide, 1L)
  expect_equal(out$issue, "long gap")
  expect_match(out$heard, "1.7 s of silence")
})

test_that("check_audio stops on a missing video or build file", {
  f <- audio_fixture()
  expect_error(check_audio(f$video), "video was not found", class = "lecturecast_error")
  file.create(f$video)
  unlink(f$vtt)
  expect_error(check_audio(f$video), "missing beside the video", class = "lecturecast_error")
  expect_error(check_audio(f$video, max_gap = -1), "max_gap", class = "lecturecast_error")
})

test_that("check_audio reports with a mocked recognizer", {
  skip_if_no_ffmpeg()
  f <- audio_fixture()
  processx::run("ffmpeg", c("-y", "-loglevel", "error", "-f", "lavfi", "-i", "sine=frequency=440:duration=2",
                            "-c:a", "aac", f$video))
  local_mocked_bindings(lc_transcribe = function(wav, model, seconds) {
    heard_words("This is module six. It's charts. Prices rose to $25 and then 30 percent.")
  })
  out <- check_audio(f$video, quiet = TRUE)
  expect_equal(out$issue, "dropped")
  expect_named(out, c("slide", "title", "time", "seconds", "issue", "script", "heard", "advice"))
  printed <- capture.output(check_audio(f$video), type = "message")
  expect_true(any(grepl("Nothing was edited", printed)))
})

test_that("the recognizer runs on real speech", {
  skip_on_cran()
  skip_on_ci()
  skip_if_no_ffmpeg()
  skip_if(!nzchar(lc_find_whisper()), "uv not installed")
  skip_if(Sys.info()[["sysname"]] != "Darwin" || Sys.info()[["machine"]] != "arm64", "needs Apple Silicon")
  skip_if(!nzchar(Sys.which("say")), "no macOS say command")
  dir <- withr::local_tempdir()
  aiff <- file.path(dir, "s.aiff")
  processx::run("say", c("-o", aiff, "The unemployment rate counts only people who want a job."))
  wav <- file.path(dir, "s.wav")
  lc_extract_wav(aiff, wav)
  w <- lc_transcribe(wav)
  expect_gt(nrow(w), 5)
  expect_true(all(diff(w$start) >= 0))
  expect_true(any(grepl("unemployment", w$text, ignore.case = TRUE)))
})

test_that("spoken numbers and digits come out as the same value", {
  same <- function(x, y) expect_equal(lc_norm_words(x)$tok, lc_norm_words(y)$tok)
  same(c("zero", "point", "eight", "six."), c(".86."))
  same(c("point", "six", "eight"), c("0.68"))
  same(c("a", "hundred", "and", "forty-three", "tries."), c("143", "tries."))
  same(c("the", "hundred", "and", "seventeen"), c("the", "117"))
  same(c("per", "hundred", "visits"), c("per", "100", "visits"))
  same(c("two", "thousand", "twenty-one,"), c("2021,"))
  same(c("twenty", "twenty-one"), c("2021"))
  same(c("nineteen", "oh", "seven"), c("1907"))
  same(c("nineteen", "eighty-seven"), c("1987"))
  same(c("eighteen", "sixty-five"), c("1865"))
  same(c("two", "thousand", "seven"), c("2007"))
  same(c("nineteen", "hundred"), c("1900"))
  same(c("fifty-three", "point", "two", "percent."), c("53.2%."))
  same(c("three", "thousand", "counties"), c("3,000", "counties"))
  expect_equal(lc_norm_words(c("about", "three", "point", "three."))$tok, c("about", "3.3"))
  expect_equal(lc_norm_words(c("three", "three"))$tok, c("3", "3"))
  expect_equal(lc_norm_words(c("a", "chart"))$tok, c("a", "chart"))
})

test_that("number pieces Whisper splits apart are joined", {
  heard <- data.frame(text = c("is", "0", ".86.", "about", "3", ",000", "19", ".8", "%"), start = 0:8,
                      end = 1:9, stringsAsFactors = FALSE)
  out <- lc_join_number_pieces(heard)
  expect_equal(out$text, c("is", "0.86.", "about", "3,000", "19.8%"))
  expect_equal(out$end, c(1, 3, 4, 6, 9))
})
