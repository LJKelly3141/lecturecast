test_that("check reports every item without external tools", {
  local_mocked_bindings(
    lc_find_tool = function(tool) "",
    lc_find_chrome = function() "",
    lc_find_jupyter = function() ""
  )
  withr::local_envvar(ELEVENLABS_API_KEY = "", YT_CLIENT_ID = "", YT_CLIENT_SECRET = "")
  out <- lecturecast_check(quiet = TRUE)
  expect_s3_class(out, "data.frame")
  expect_equal(
    out$item,
    c("quarto", "chrome", "ffmpeg", "ffprobe", "edge-tts", "kokoro", "whisper", "manim", "latex", "dvisvgm", "jupyter", "ELEVENLABS_API_KEY",
      "YT_CLIENT_ID, YT_CLIENT_SECRET")
  )
  expect_false(any(out$found))
  expect_match(out$install[out$item == "kokoro"], "Install uv")
  expect_match(out$install[out$item == "ffmpeg"], "Install FFmpeg")
  expect_false(anyNA(out$install))
  printed <- cli::ansi_strip(paste(capture.output(lecturecast_check(), type = "message"), collapse = "\n"))
  expect_match(printed, "Install Quarto")
})

test_that("check finds tools that are present", {
  local_mocked_bindings(
    lc_find_tool = function(tool) paste0("/fake/bin/", tool),
    lc_find_chrome = function() "/fake/chrome",
    lc_find_jupyter = function() "/fake/bin/python3"
  )
  withr::local_envvar(ELEVENLABS_API_KEY = "sk_secret_value", YT_CLIENT_ID = "id", YT_CLIENT_SECRET = "secret")
  out <- lecturecast_check(quiet = TRUE)
  expect_true(all(out$found))
  expect_true(all(is.na(out$install)))
  expect_equal(out$detail[out$item == "edge-tts"], "/fake/bin/edge-tts")
  expect_equal(out$detail[out$item == "manim"], "/fake/bin/manim")
  expect_match(out$detail[out$item == "kokoro"], "^/fake/bin/uv run .*--script .*lecturecast_kokoro[.]py$")
  expect_match(out$detail[out$item == "whisper"], "^/fake/bin/uv run .*mlx-whisper==")
})

test_that("the API key value is never shown", {
  withr::local_envvar(ELEVENLABS_API_KEY = "sk_secret_value")
  out <- lecturecast_check(quiet = TRUE)
  expect_false(any(grepl("sk_secret_value", unlist(out))))
  printed <- capture.output(lecturecast_check(), type = "message")
  expect_false(any(grepl("sk_secret_value", printed)))
})

test_that("edge-tts falls back to uvx", {
  local_mocked_bindings(
    lc_find_tool = function(tool) if (tool == "uvx") "/fake/uvx" else ""
  )
  expect_equal(lc_find_edge_tts(), paste0("/fake/uvx edge-tts@", lc_edge_version))
})

test_that("an option overrides the PATH lookup", {
  withr::local_options(lecturecast.ffmpeg = "/no/such/ffmpeg")
  expect_equal(lc_find_tool("ffmpeg"), "")
})

test_that("jupyter is found only when Quarto's Python has its packages", {
  withr::local_envvar(QUARTO_PYTHON = "/no/such/python")
  expect_equal(lc_find_jupyter(), "")
})
