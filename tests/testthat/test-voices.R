local_voices <- function(env = parent.frame()) {
  f <- file.path(withr::local_tempdir(.local_envir = env), "config", "voices.yml")
  withr::local_options(lecturecast.voices_file = f, .local_envir = env)
  f
}
id1 <- "AbCdEfGhIjKlMnOpQrSt"
id2 <- "ZyXwVuTsRqPoNmLkJiHg"

test_that("a saved voice is found by name, however it is said", {
  f <- local_voices()
  expect_error(saved_voice(), "No voice is saved", class = "lecturecast_error")
  save_voice(id1, model = "eleven_v4", quiet = TRUE)
  for (n in c("my clone voice", "My cloned voice", "clone", "the clone voice")) expect_equal(saved_voice(n)$id, id1)
  expect_error(saved_voice("podcast"), "Saved names: my clone voice")
  expect_true(file.exists(f))
})

test_that("a new id replaces the old one, keeps the model and remembers the old id", {
  f <- local_voices()
  save_voice(id1, model = "eleven_v4", settings = list(stability = 0.5), quiet = TRUE)
  save_voice(id2, name = "my cloned voice", quiet = TRUE)
  v <- saved_voice()
  expect_equal(v$id, id2)
  expect_equal(v$model, "eleven_v4")
  expect_equal(v$settings$stability, 0.5)
  y <- yaml::read_yaml(f)
  expect_length(y, 1)
  expect_equal(y[[1]]$previous[[1]]$id, id1)
  save_voice(id2, quiet = TRUE)
  expect_length(yaml::read_yaml(f)[[1]]$previous, 1)
})

test_that("an API key or a mistyped id is never saved", {
  f <- local_voices()
  err <- expect_error(save_voice("sk_0123456789abcdef0123"), "API key", class = "lecturecast_error")
  expect_false(grepl("0123456789", conditionMessage(err)))
  expect_error(save_voice("not an id"), "does not look like")
  expect_false(file.exists(f))
})

test_that("a settings file can name the voice, from any folder", {
  local_voices()
  save_voice(id1, model = "eleven_v4", quiet = TRUE)
  cfg <- lecturecast_config(config = write_config(c("voice:", "  narrator: my clone voice")))
  expect_equal(cfg$voice$provider, "elevenlabs")
  expect_equal(lc_voice_id(cfg, "narrator"), id1)
  expect_equal(cfg$voice$model, "eleven_v4")
  own <- lecturecast_config(config = write_config(c("voice:", "  provider: elevenlabs", "  model: eleven_v3", "  narrator: my clone voice")))
  expect_equal(own$voice$model, "eleven_v3")
  expect_error(lecturecast_config(config = write_config(c("voice:", "  provider: kokoro", "  narrator: my clone voice"))),
               "is from elevenlabs, but provider: is kokoro")
  expect_error(lecturecast_config(config = write_config(c("voice:", "  narrator: my other voice"))), "No voice is saved")
  # Ids are left alone.
  raw <- lecturecast_config(config = write_config(c("voice:", "  provider: kokoro", "  narrator: am_michael")))
  expect_equal(raw$voice$narrator, "am_michael")
  d <- withr::local_tempdir()
  use_lecturecast(d, provider = "elevenlabs", narrator = "my clone voice", quiet = TRUE)
  expect_equal(lecturecast_config(file.path(d, "deck.qmd"))$voice$narrator, id1)
})
