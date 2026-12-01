# Whisper, the speech recognizer behind check_audio(). A Python runner in
# inst/python transcribes one WAV with mlx-whisper (Apple Silicon) and writes
# the words with their times as JSON. One run per check, so no long-lived
# process as with Kokoro.

lc_whisper_version <- "0.4.3"
lc_whisper_python <- "3.12"
lc_whisper_model <- "mlx-community/whisper-medium-mlx"

# The command that runs the recognizer, through uv at a pinned version.
lc_whisper_command <- function() {
  uv <- lc_find_tool("uv")
  if (!nzchar(uv)) {
    lc_abort("audio check", "uv is not installed, and the speech recognizer runs through it.",
             fix = "Install uv (https://docs.astral.sh/uv/), then run lecturecast_check().")
  }
  ver <- getOption("lecturecast.whisper_version", lc_whisper_version)
  c(uv, "run", "-q", "--no-project", "--python", lc_whisper_python,
    "--with", paste0("mlx-whisper==", ver),
    "python", system.file("python", "lecturecast_whisper.py", package = "lecturecast"))
}

lc_find_whisper <- function() {
  cmd <- tryCatch(lc_whisper_command(), lecturecast_error = function(e) "")
  paste(cmd, collapse = " ")
}

# The audio of a video as 16 kHz mono WAV, the form Whisper reads.
lc_extract_wav <- function(video, out, step = "audio check") {
  lc_run(lc_tool("ffmpeg", step), c("-y", "-loglevel", "error", "-i", video, "-vn",
                                    "-ac", "1", "-ar", "16000", "-c:a", "pcm_s16le", out),
         step = step, file = video, timeout = 300)
  lc_duration(out, step)
}

# Recognized words of a WAV: a data frame with text, start, end (seconds).
lc_transcribe <- function(wav, model = lc_whisper_model, seconds = NULL) {
  step <- "audio check"
  cmd <- lc_whisper_command()
  json <- tempfile("whisper-", fileext = ".json")
  on.exit(unlink(json), add = TRUE)
  # Medium runs several times faster than real time on Apple Silicon; the
  # first run may also download the package and the model.
  timeout <- 900 + 2 * (seconds %||% 600)
  lc_run(cmd[1], c(cmd[-1], wav, model, json), step = step, file = wav, timeout = timeout,
         env = c("current", TMPDIR = tempdir()),
         fix = "Run lecturecast_check(); the first run needs the internet to fetch the recognizer.")
  if (!file.exists(json)) lc_abort(step, "The recognizer finished but wrote no words.", file = wav)
  res <- jsonlite::fromJSON(json, simplifyVector = FALSE)
  w <- res$words
  if (!length(w)) lc_abort(step, "The recognizer heard no words in the audio.", file = wav)
  data.frame(text = vapply(w, function(x) as.character(x$text), ""),
             start = vapply(w, function(x) as.numeric(x$start), 0),
             end = vapply(w, function(x) as.numeric(x$end), 0),
             stringsAsFactors = FALSE)
}
