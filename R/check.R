#' Check which tools and keys lecturecast can find
#'
#' Reports whether Quarto, Chrome, FFmpeg, ffprobe, the `edge-tts` command,
#' Kokoro and the Whisper speech recognizer (both run through uv),
#' Manim (on PATH or through uv), LaTeX and `dvisvgm` (for math text in
#' Manim scenes), Jupyter in Quarto's Python (optional, for Python charts in
#' storyboards), and the `ELEVENLABS_API_KEY`, `YT_CLIENT_ID` and
#' `YT_CLIENT_SECRET` environment variables are available. Values are never printed, only
#' whether they are set. Each missing item is a warning line with how to
#' install it.
#'
#' @param quiet If `TRUE`, print nothing.
#' @return Invisibly, a data frame with columns `item`, `found`, `detail`,
#'   `needed_for` and `install` (how to install a missing item, else `NA`).
#' @export
#' @examples
#' lecturecast_check()
lecturecast_check <- function(quiet = FALSE) {
  key_set <- nzchar(Sys.getenv("ELEVENLABS_API_KEY"))
  yt_set <- nzchar(Sys.getenv("YT_CLIENT_ID")) && nzchar(Sys.getenv("YT_CLIENT_SECRET"))
  edge <- lc_find_edge_tts()
  rows <- list(
    lc_row("quarto", lc_find_tool("quarto"), "rendering decks"),
    lc_row("chrome", lc_find_chrome(), "capturing slides"),
    lc_row("ffmpeg", lc_find_tool("ffmpeg"), "assembling video and audio"),
    lc_row("ffprobe", lc_find_tool("ffprobe"), "checking every output"),
    lc_row("edge-tts", edge, "voice provider: edge"),
    lc_row("kokoro", lc_find_kokoro(), "voice provider: kokoro"),
    lc_row("whisper", lc_find_whisper(), "check_audio()"),
    lc_row("manim", lc_find_manim(), "Manim scenes"),
    lc_row("latex", lc_find_tool("latex"), "math text in Manim scenes"),
    lc_row("dvisvgm", lc_find_tool("dvisvgm"), "math text in Manim scenes"),
    lc_row("jupyter", lc_find_jupyter(), "optional: Python charts in storyboards"),
    data.frame(
      item = "ELEVENLABS_API_KEY",
      found = key_set,
      detail = if (key_set) "set" else "not set",
      needed_for = "voice provider: elevenlabs"
    ),
    data.frame(
      item = "YT_CLIENT_ID, YT_CLIENT_SECRET",
      found = yt_set,
      detail = if (yt_set) "set" else "not set",
      needed_for = "youtube_upload()"
    )
  )
  out <- do.call(rbind, rows)
  out$install <- ifelse(out$found, NA_character_, vapply(out$item, lc_install_hint, "", USE.NAMES = FALSE))
  if (!quiet) lc_print_check(out)
  invisible(out)
}

lc_row <- function(item, path, needed_for) {
  found <- !is.null(path) && nzchar(path)
  data.frame(
    item = item,
    found = found,
    detail = if (found) path else "not found",
    needed_for = needed_for
  )
}

lc_print_check <- function(out) {
  cli::cli_h2("lecturecast check")
  for (i in seq_len(nrow(out))) {
    msg <- paste0(out$item[i], ": ", out$detail[i], " (", out$needed_for[i], ")")
    if (out$found[i]) {
      cli::cli_alert_success("{msg}")
    } else {
      cli::cli_alert_warning("{msg}")
      cli::cli_bullets(c(" " = lc_esc(out$install[i])))
    }
  }
}

# How to install a missing tool, or set a missing key.
lc_install_hint <- function(item) {
  mac <- identical(Sys.info()[["sysname"]], "Darwin")
  uv <- if (mac) "Install uv: brew install uv" else "Install uv: https://docs.astral.sh/uv/"
  tex <- "Install a TeX system with dvisvgm: MacTeX (https://tug.org/mactex/) or TeX Live (https://tug.org/texlive/)."
  ffmpeg <- if (mac) "Install FFmpeg: brew install ffmpeg" else "Install FFmpeg: https://ffmpeg.org/download.html"
  hint <- switch(item,
    quarto = "Install Quarto: https://quarto.org/docs/get-started/",
    chrome = "Install Google Chrome, or set the CHROMOTE_CHROME environment variable to its path.",
    ffmpeg = , ffprobe = ffmpeg,
    uv = , "edge-tts" = , kokoro = , whisper = , manim = uv,
    latex = , dvisvgm = tex,
    jupyter = "Install Jupyter in the Python Quarto uses: python3 -m pip install jupyter",
    ELEVENLABS_API_KEY = "Only for ElevenLabs voices: add ELEVENLABS_API_KEY to ~/.Renviron and restart R.",
    "YT_CLIENT_ID, YT_CLIENT_SECRET" = "Only for YouTube uploads: add both to ~/.Renviron and restart R.",
    paste("Install", item)
  )
  if (grepl("[.]$", hint)) hint else paste0(hint, ".")
}

# Path to a command-line tool, or "" if absent. An option
# `lecturecast.<tool>` overrides the PATH lookup.
lc_find_tool <- function(tool) {
  opt <- getOption(paste0("lecturecast.", tool))
  if (!is.null(opt)) return(if (file.exists(opt)) opt else "")
  unname(Sys.which(tool))
}

lc_find_chrome <- function() {
  opt <- getOption("lecturecast.chrome", Sys.getenv("CHROMOTE_CHROME"))
  if (nzchar(opt)) return(if (file.exists(opt)) opt else "")
  if (requireNamespace("chromote", quietly = TRUE)) {
    path <- tryCatch(chromote::find_chrome(), error = function(e) NULL)
    if (!is.null(path) && file.exists(path)) return(path)
  }
  ""
}

# edge-tts on PATH, else run through `uvx` when uv is installed.
lc_find_edge_tts <- function() {
  cmd <- tryCatch(lc_edge_command(), lecturecast_error = function(e) "")
  paste(cmd, collapse = " ")
}

# The Python Quarto runs (QUARTO_PYTHON, else python3), if it has the
# packages Quarto needs to run Python chunks; "" otherwise.
lc_find_jupyter <- function() {
  py <- Sys.getenv("QUARTO_PYTHON")
  if (!nzchar(py)) py <- lc_find_tool("python3")
  if (!nzchar(py) || !file.exists(py)) return("")
  res <- tryCatch(processx::run(py, c("-c", "import nbformat, nbclient, ipykernel"), error_on_status = FALSE, timeout = 30),
                  error = function(e) NULL)
  if (!is.null(res) && identical(res$status, 0L)) py else ""
}
