#' Read lecturecast settings
#'
#' Looks for `lecturecast.yml` next to the deck, then in each parent folder up
#' to the course root (the first folder holding `_quarto.yml` or `.git`).
#' The ElevenLabs key is never read from this file; it comes only from the
#' `ELEVENLABS_API_KEY` environment variable. A voice saved with
#' [save_voice()] can be named in place of its id.
#'
#' @param deck Path to the deck. Used to find the settings file.
#' @param config Path to a settings file. Overrides the search.
#' @return A list of settings with defaults filled in.
#' @export
lecturecast_config <- function(deck = NULL, config = NULL) {
  step <- "settings"
  path <- config %||% lc_find_config(deck)
  if (is.null(path)) {
    lc_abort(step, "No lecturecast.yml was found, so no voice is set.",
             fix = "Create lecturecast.yml next to the deck or at the course root, with voice: provider: and voice ids.")
  }
  if (!file.exists(path)) lc_abort(step, "Settings file does not exist.", file = path)
  raw <- tryCatch(yaml::read_yaml(path),
                  error = function(e) lc_abort(step, paste0("Settings file is not valid YAML: ", conditionMessage(e)), file = path))
  raw <- raw %||% list()
  if (is.list(raw)) raw$voice <- lc_fill_saved(raw$voice, path)
  cfg <- lc_config_defaults(raw)
  cfg$path <- normalizePath(path)
  lc_config_validate(cfg, path)
  cfg
}

lc_find_config <- function(deck) {
  if (is.null(deck)) return(NULL)
  dir <- normalizePath(dirname(deck), mustWork = FALSE)
  repeat {
    f <- file.path(dir, "lecturecast.yml")
    if (file.exists(f)) return(f)
    if (file.exists(file.path(dir, "_quarto.yml")) || file.exists(file.path(dir, ".git"))) {
      return(NULL)
    }
    parent <- dirname(dir)
    if (identical(parent, dir)) return(NULL)
    dir <- parent
  }
}

lc_config_defaults <- function(raw) {
  voice <- raw$voice %||% list()
  video <- raw$video %||% list()
  podcast <- raw$podcast %||% list()
  manim <- raw$manim %||% list()
  list(
    voice = list(
      provider = voice$provider,
      narrator = voice$narrator,
      host_a = voice$host_a,
      host_b = voice$host_b,
      model = voice$model %||% "eleven_multilingual_v2",
      dialogue_model = voice$dialogue_model %||% "eleven_v3",
      settings = voice$settings,
      recorded_dir = voice$recorded_dir,
      edge_rate = voice$edge_rate,
      kokoro_speed = voice$kokoro_speed %||% 1
    ),
    video = list(
      resolution = video$resolution %||% "1080p",
      fps = video$fps %||% 30,
      title_card = lc_card_setting(video$title_card),
      end_card = lc_card_setting(video$end_card),
      card_background = video$card_background %||% "#ffffff",
      card_color = video$card_color %||% "#222222",
      fragments = video$fragments %||% TRUE,
      animations = video$animations %||% TRUE,
      manim = video$manim %||% TRUE,
      animation_pace = video$animation_pace %||% "deck",
      animation_speed = video$animation_speed %||% 1,
      crossfade = video$crossfade %||% 0.5,
      lead_in = video$lead_in %||% 0.3,
      tail = video$tail %||% 0.5,
      card_seconds = video$card_seconds %||% 4,
      silent = video$silent %||% list(),
      thumbnail = video$thumbnail %||% 1,
      slide_number = video$slide_number %||% FALSE,
      out_dir = video$out_dir
    ),
    podcast = list(
      gap = podcast$gap %||% 0.35,
      mode = podcast$mode,
      host_a_name = podcast$host_a_name %||% "Host A",
      host_b_name = podcast$host_b_name %||% "Host B",
      continuity = isTRUE(podcast$continuity),
      dialogue_settings = podcast$dialogue_settings,
      out_dir = podcast$out_dir
    ),
    manim = list(
      background = manim$background,
      timeout = manim$timeout %||% 900
    )
  )
}

# Reveal's slide number formats: h.v and h/v count horizontal and vertical
# slides, c is one running count, c/t adds the total.
lc_slide_number_formats <- c("h.v", "h/v", "c", "c/t")

# A card setting is false, true, or a list of title and subtitle text.
lc_card_setting <- function(x) {
  if (is.null(x) || isFALSE(x)) return(NULL)
  if (isTRUE(x)) return(list())
  if (is.list(x)) {
    bad <- setdiff(names(x), c("title", "subtitle"))
    if (length(bad)) lc_abort("settings", paste0("Unknown card setting: ", paste(bad, collapse = ", "), ". Use title: and subtitle:."))
    return(x)
  }
  lc_abort("settings", "title_card: and end_card: must be true, false, or have title: and subtitle: lines.")
}

lc_config_validate <- function(cfg, path) {
  step <- "settings"
  providers <- c("kokoro", "edge", "elevenlabs", "recorded")
  p <- cfg$voice$provider
  if (is.null(p) || !p %in% providers) {
    lc_abort(step, paste0("voice: provider: must be one of ", paste(providers, collapse = ", "), "."),
             file = path, fix = "Set voice: provider: in lecturecast.yml.")
  }
  if (p == "recorded" && is.null(cfg$voice$recorded_dir)) {
    lc_abort(step, "provider is recorded but voice: recorded_dir: is not set.", file = path,
             fix = "Set voice: recorded_dir: to the folder holding your audio files.")
  }
  if (p == "kokoro") {
    sp <- cfg$voice$kokoro_speed
    if (!is.numeric(sp) || length(sp) != 1 || is.na(sp) || sp < 0.5 || sp > 2) {
      lc_abort(step, "voice: kokoro_speed: must be a number from 0.5 to 2 (1 = normal).", file = path)
    }
    for (role in c("narrator", "host_a", "host_b")) {
      id <- cfg$voice[[role]]
      if (!is.null(id) && !(is.character(id) && length(id) == 1 && grepl("^[ab][fm]_[a-z]+$", id))) {
        lc_abort(step, paste0("voice: ", role, ": ", as.character(id)[1], " is not a Kokoro voice. ",
                              "Kokoro voice ids look like af_heart or am_michael."), file = path,
                 fix = "Use an English Kokoro voice: af_ or am_ (American), bf_ or bm_ (British).")
      }
    }
  }
  for (k in c("crossfade", "lead_in", "tail", "card_seconds", "fps")) {
    val <- cfg$video[[k]]
    if (!is.numeric(val) || length(val) != 1 || is.na(val) || val < 0 || (k %in% c("card_seconds", "fps") && val == 0)) {
      lc_abort(step, paste0("video: ", k, ": must be a number of seconds (or frames per second for fps)."), file = path)
    }
  }
  for (k in c("card_background", "card_color")) {
    if (!grepl("^#([0-9a-fA-F]{3}|[0-9a-fA-F]{6})$", cfg$video[[k]])) {
      lc_abort(step, paste0("video: ", k, ": must be a hex colour such as \"#ffffff\"."), file = path)
    }
  }
  for (k in c("fragments", "animations", "manim")) {
    if (!is.logical(cfg$video[[k]]) || length(cfg$video[[k]]) != 1 || is.na(cfg$video[[k]])) {
      lc_abort(step, paste0("video: ", k, ": must be true or false."), file = path)
    }
  }
  if (!cfg$video$animation_pace %in% c("deck", "sentence")) {
    lc_abort(step, "video: animation_pace: must be deck or sentence.", file = path)
  }
  sp <- cfg$video$animation_speed
  if (!is.numeric(sp) || length(sp) != 1 || is.na(sp) || sp <= 0) {
    lc_abort(step, "video: animation_speed: must be a number above 0 (1 = the deck's own speed).", file = path)
  }
  th <- cfg$video$thumbnail
  if (!is.numeric(th) || length(th) != 1 || is.na(th) || th < 1 || th != round(th)) {
    lc_abort(step, "video: thumbnail: must be a slide number (1 = the title slide).", file = path)
  }
  sn <- cfg$video$slide_number
  if (!(isTRUE(sn) || isFALSE(sn) || (is.character(sn) && length(sn) == 1 && sn %in% lc_slide_number_formats))) {
    lc_abort(step, paste0("video: slide_number: must be true, false, or one of ",
                          paste0("\"", lc_slide_number_formats, "\"", collapse = ", "), "."), file = path)
  }
  if (!is.numeric(cfg$podcast$gap) || length(cfg$podcast$gap) != 1 || cfg$podcast$gap < 0) {
    lc_abort(step, "podcast: gap: must be a number of seconds.", file = path)
  }
  for (sec in c("video", "podcast")) {
    d <- cfg[[sec]]$out_dir
    if (!is.null(d) && (!is.character(d) || length(d) != 1 || !nzchar(d))) {
      lc_abort(step, paste0(sec, ": out_dir: must be a folder path."), file = path)
    }
  }
  if (!cfg$video$resolution %in% names(lc_resolutions)) {
    lc_abort(step, paste0("video: resolution: must be one of ", paste(names(lc_resolutions), collapse = ", "), "."),
             file = path)
  }
  bg <- cfg$manim$background
  if (!is.null(bg) && !(is.character(bg) && length(bg) == 1 && grepl("^#([0-9a-fA-F]{3}|[0-9a-fA-F]{6})$", bg))) {
    lc_abort(step, "manim: background: must be a hex colour such as \"#ffffff\".", file = path)
  }
  to <- cfg$manim$timeout
  if (!is.numeric(to) || length(to) != 1 || is.na(to) || to <= 0) {
    lc_abort(step, "manim: timeout: must be a number of seconds above 0.", file = path)
  }
  invisible(TRUE)
}

# A folder named in the settings file. A relative path is relative to the
# settings file's folder, so a course-root lecturecast.yml can say
# out_dir: build/video.
lc_settings_dir <- function(cfg, x) {
  if (is.null(x)) return(NULL)
  if (grepl("^(/|~|[A-Za-z]:)", x)) return(path.expand(x))
  file.path(dirname(cfg$path), x)
}

# Where finished files go: the function argument, else the settings file's
# out_dir for that product, else beside the input.
lc_out_dir <- function(arg, cfg, section, input) {
  arg %||% lc_settings_dir(cfg, cfg[[section]]$out_dir) %||% dirname(input)
}

lc_resolutions <- list(
  "720p" = c(1280L, 720L),
  "1080p" = c(1920L, 1080L),
  "1440p" = c(2560L, 1440L),
  "2160p" = c(3840L, 2160L)
)

# The voice id for a role, or stop if it is not set.
lc_voice_id <- function(cfg, role) {
  id <- cfg$voice[[role]]
  if (cfg$voice$provider != "recorded" && (is.null(id) || !nzchar(id))) {
    lc_abort("settings", paste0("voice: ", role, ": is not set."), file = cfg$path,
             fix = paste0("Set voice: ", role, ": to a voice id for the ", cfg$voice$provider, " provider."))
  }
  id
}
