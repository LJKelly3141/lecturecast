# Saved voices. A voice id is a string nobody remembers, so each voice is kept
# under a plain name in a file for this user, outside every project. Any
# project can then say narrator: my clone voice. The file never holds an API key.

lc_voices_file <- function() {
  getOption("lecturecast.voices_file", file.path(tools::R_user_dir("lecturecast", "config"), "voices.yml"))
}

# "my clone voice", "My cloned voice" and "clone" are one name.
lc_voice_key <- function(name) {
  w <- strsplit(gsub("[^a-z0-9]+", " ", tolower(name)), " ", fixed = TRUE)[[1]]
  w <- sub("^(cloned|cloning)$", "clone", w)
  w <- w[!w %in% c("", "my", "the", "voice")]
  paste(w, collapse = " ")
}

lc_read_voices <- function() {
  f <- lc_voices_file()
  if (!file.exists(f)) return(list())
  tryCatch(yaml::read_yaml(f) %||% list(),
           error = function(e) lc_abort("saved voices", paste0("The saved voices file is not valid YAML: ", conditionMessage(e)), file = f))
}

lc_find_voice <- function(name, voices = lc_read_voices()) {
  key <- lc_voice_key(name)
  hit <- which(vapply(names(voices), lc_voice_key, "") == key)
  if (nzchar(key) && length(hit)) hit[[1]] else NA_integer_
}

#' Save a voice under a name, and look it up
#'
#' `save_voice()` keeps a voice id under a plain name, so nobody has to
#' remember it. `saved_voice()` gives it back. In any project's
#' `lecturecast.yml`, the name can stand in for the id:
#'
#' ```yaml
#' voice:
#'   narrator: my clone voice
#' ```
#'
#' The provider, model and voice settings then come from the saved voice,
#' unless the file sets a model or settings of its own. Saving a new id under
#' the same name replaces the old one everywhere the name is used; the old id
#' is kept in the file under `previous`. A project that names a voice by its
#' id is not changed.
#'
#' Voices are kept in one file for this user, outside every project:
#' `voices.yml` in `tools::R_user_dir("lecturecast", "config")`. It never
#' holds an API key. Names are matched loosely: "my clone voice", "My cloned
#' voice" and "clone" are the same.
#'
#' @param id The provider's id for the voice.
#' @param name The name to use for it.
#' @param provider `"elevenlabs"`, `"kokoro"` or `"edge"`.
#' @param model The ElevenLabs model to use with it, such as `"eleven_v4"`.
#'   When a saved voice is replaced and this is left out, the old model is
#'   kept.
#' @param settings A list of ElevenLabs voice settings. Kept the same way.
#' @param quiet If `TRUE`, print nothing.
#' @return A list with `name`, `provider`, `id`, `model`, `settings`, `saved`
#'   (the date) and `file`; invisibly from `save_voice()`.
#' @export
#' @examples
#' \dontrun{
#' save_voice("AbCdEfGhIjKlMnOpQrSt", model = "eleven_v4")
#' saved_voice("my clone voice")$id
#' }
save_voice <- function(id, name = "my clone voice", provider = "elevenlabs", model = NULL, settings = NULL,
                       quiet = FALSE) {
  step <- "saved voices"
  one <- function(x) is.character(x) && length(x) == 1 && !is.na(x) && nzchar(trimws(x))
  if (!one(name) || !nzchar(lc_voice_key(name))) lc_abort(step, "name must be a word or two that names the voice.")
  if (!one(id)) lc_abort(step, "id must be one voice id.")
  if (!one(provider) || !provider %in% c("elevenlabs", "kokoro", "edge")) {
    lc_abort(step, "provider must be elevenlabs, kokoro or edge.")
  }
  id <- trimws(id)
  # An API key pasted here by mistake must not be written, or shown.
  if (grepl("^(sk|xi)[_-]", id)) {
    lc_abort(step, "That looks like an API key, not a voice id. Nothing was saved.",
             fix = "Copy the voice id from the voice's page in ElevenLabs. The key belongs only in ELEVENLABS_API_KEY.")
  }
  if (provider == "elevenlabs" && !grepl("^[A-Za-z0-9]{15,40}$", id)) {
    lc_abort(step, paste0(id, " does not look like an ElevenLabs voice id (about 20 letters and digits). Nothing was saved."))
  }
  if (!is.null(model) && !one(model)) lc_abort(step, "model must be one model name.")
  if (!is.null(settings) && !is.list(settings)) lc_abort(step, "settings must be a list.")
  voices <- lc_read_voices()
  k <- lc_find_voice(name, voices)
  old <- if (is.na(k)) NULL else voices[[k]]
  same <- !is.null(old) && identical(old$provider, provider)
  new <- list(provider = provider, id = id,
              model = model %||% (if (same) old$model), settings = settings %||% (if (same) old$settings),
              saved = format(Sys.Date()), previous = old$previous)
  if (!is.null(old) && !identical(old$id, id)) {
    new$previous <- c(list(list(provider = old$provider, id = old$id, model = old$model, saved = old$saved)), old$previous)
  }
  new <- new[!vapply(new, is.null, TRUE)]
  if (is.na(k)) voices[[trimws(name)]] <- new else voices[[k]] <- new
  f <- lc_voices_file()
  lc_dir_create(dirname(f))
  tmp <- paste0(f, ".partial")
  on.exit(unlink(tmp), add = TRUE)
  writeLines(c("# Voices saved by lecturecast::save_voice(). No API keys here.", yaml::as.yaml(voices)), tmp)
  if (!file.rename(tmp, f)) lc_abort(step, "Could not write the saved voices file.", file = f)
  out <- saved_voice(name)
  lc_done(quiet, paste0("Saved \"", out$name, "\": ", out$provider, " voice ", out$id,
                        if (!is.null(out$model)) paste0(", model ", out$model), "."))
  invisible(out)
}

#' @rdname save_voice
#' @export
saved_voice <- function(name = "my clone voice") {
  voices <- lc_read_voices()
  k <- if (is.character(name) && length(name) == 1 && !is.na(name)) lc_find_voice(name, voices) else NA
  if (is.na(k)) {
    lc_abort("saved voices", paste0("No voice is saved as \"", as.character(name)[1], "\"."), file = lc_voices_file(),
             fix = paste0(if (length(voices)) paste0("Saved names: ", paste(names(voices), collapse = ", "), ". "),
                          "Save it once with save_voice(\"<voice id>\", name = \"", as.character(name)[1], "\")."))
  }
  v <- voices[[k]]
  list(name = names(voices)[k], provider = v$provider, id = v$id, model = v$model, settings = v$settings,
       saved = v$saved, file = lc_voices_file())
}

# Replace saved names in the voice: section of a settings file with their ids.
# A name has a space in it or matches a saved voice; anything else is an id.
lc_fill_saved <- function(voice, path) {
  if (!is.list(voice) || identical(voice$provider, "recorded")) return(voice)
  voices <- NULL
  for (role in c("narrator", "host_a", "host_b")) {
    x <- voice[[role]]
    if (!is.character(x) || length(x) != 1 || is.na(x)) next
    if (is.null(voices)) voices <- lc_read_voices()
    if (is.na(lc_find_voice(x, voices)) && !grepl("\\s", trimws(x))) next
    v <- saved_voice(x)
    if (is.null(voice$provider)) voice$provider <- v$provider
    if (!identical(voice$provider, v$provider)) {
      lc_abort("settings", paste0("voice: ", role, ": \"", x, "\" is from ", v$provider, ", but provider: is ", voice$provider, "."),
               file = path, fix = paste0("Set provider: ", v$provider, ", or use a ", voice$provider, " voice."))
    }
    voice[[role]] <- v$id
    if (is.null(voice$model)) voice$model <- v$model
    if (is.null(voice$settings)) voice$settings <- v$settings
  }
  voice
}
