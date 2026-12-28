# Storyboards: the lecture as an outline of narrated beats, rendered as an
# HTML board the instructor approves before the deck and its notes are
# written. See project/plans/2026-12-06-storyboard-skill-plan.md.

lc_sb_blocks <- c("say", "steps", "move", "mock", "sketch", "manim", "open")

#' Render a storyboard as an HTML board
#'
#' A storyboard is a Quarto file that is the lecture's outline: `#` for each
#' section and `##` for each beat, one narrated move in the argument. A beat
#' becomes one panel on the board, whatever number of slides it later fills.
#' Each panel holds:
#'
#' * the visual: R or Python code chunks that draw the chart from the course's
#'   data files, images, a Manim scene named with the same div a deck uses
#'   (`::: {.manim file="scenes/x.py" scene="Name"}`), a `::: mock` of the
#'   slide's text, or a `::: sketch` for a scene not yet written;
#' * `::: steps`: what the viewer sees, in order (`[F]` for a fragment, `[P]`
#'   for a chart button);
#' * `::: move`: what animates, and on which words;
#' * `::: say`: the full draft narration, written for the ear. It becomes the
#'   deck's speaker notes once the board is approved.
#'
#' Heading attributes: `{slides=2}` for a beat that fills more than one slide,
#' and `{.hook option="A"}` for alternative opening hooks, shown side by side.
#' A `::: open` block holds the questions for the instructor and the numbers
#' still to verify; `[ASK ...]` and `[VERIFY ...]` markers anywhere in the file
#' are collected next to it.
#'
#' Front matter: `title`, `goal` (the one thing the viewer should leave with),
#' `minutes: [5, 10]` (the shortest and longest length wanted), and
#' `terms`, a map from each term to the title of the panel that defines it,
#' used to find a term said before it is defined.
#'
#' The board shows each panel's estimated time and a running total against
#' the length wanted, and runs the script review's sentence checks (see
#' [lint_notes()]) on the narration, marking each hit in the panel. Manim
#' scenes are rendered at low quality, with one still per section; a
#' rendered scene is cached and reused. Charts run where the storyboard
#' sits, so their data paths are relative to its folder.
#'
#' @param file Path to the storyboard `.qmd`.
#' @param out Path of the HTML board. Defaults to the storyboard's name with
#'   `.html`, beside it.
#' @param minutes Shortest and longest length wanted, in minutes. Overrides
#'   the front matter. `NA` for no limit at either end.
#' @param words_per_second Speaking rate for the time estimates.
#' @param max_words Narration sentences longer than this are marked.
#' @param max_sections More `#` sections than this gives a note suggesting a
#'   split into two videos.
#' @param manim If `FALSE`, Manim scenes are shown as placeholders and not
#'   rendered.
#' @param keep_previous If `TRUE` and the board exists, it is kept as
#'   `<name>-rev<N>.html` before the new one is written, so an earlier
#'   version can be compared or an idea recovered.
#' @param open If `TRUE`, open the board in the browser.
#' @param quiet If `TRUE`, print nothing.
#' @return Invisibly, a list: `html` (the board's path), `panels` (one row
#'   per panel with its section, title, slides, words, seconds and number of
#'   marks), `marks` (one row per mark), `open` (open items) and `minutes`
#'   (the estimated total).
#' @export
storyboard <- function(file = "storyboard.qmd", out = NULL, minutes = NULL, words_per_second = 2.6,
                       max_words = 30, max_sections = 4, manim = TRUE, keep_previous = TRUE,
                       open = interactive(), quiet = FALSE) {
  step <- "storyboard"
  if (!is.character(file) || length(file) != 1 || !file.exists(file)) {
    lc_abort(step, "Storyboard file not found.", file = as.character(file)[1],
             fix = "Start one with use_storyboard().")
  }
  if (!grepl("\\.qmd$", file, ignore.case = TRUE)) lc_abort(step, "A storyboard is a .qmd file.", file = file)
  if (!is.numeric(words_per_second) || length(words_per_second) != 1 || !(words_per_second > 0)) {
    lc_abort(step, "words_per_second must be a number above 0.")
  }
  file <- normalizePath(file)
  sb <- lc_sb_parse(readLines(file, warn = FALSE, encoding = "UTF-8"), file)
  if (length(sb$panels) == 0) {
    lc_abort(step, "The storyboard has no panels.", file = file,
             fix = "Give each beat a level-two heading (## Beat title), under level-one section headings (# Section).")
  }
  minutes <- lc_sb_minutes(minutes %||% sb$meta$minutes, file)
  an <- lc_sb_analyze(sb, minutes, words_per_second, max_words, max_sections)

  tmp <- tempfile("storyboard-")
  dir.create(tmp)
  on.exit(unlink(tmp, recursive = TRUE), add = TRUE)
  media <- lapply(seq_along(sb$panels), function(k) {
    lapply(Filter(function(v) v$kind == "manim", sb$panels[[k]]$visual), function(v) {
      if (!isTRUE(manim)) return(list(ok = FALSE, attrs = v$attrs, message = "Not rendered (manim = FALSE)."))
      lc_sb_manim(v$attrs, file, tmp, k, quiet)
    })
  })
  qmd <- lc_sb_qmd(sb, an, media, file)
  writeLines(qmd, file.path(tmp, "board.qmd"), useBytes = TRUE)
  file.copy(system.file("storyboard", "storyboard.css", package = "lecturecast", mustWork = TRUE), file.path(tmp, "storyboard.css"))
  js <- readLines(system.file("storyboard", "storyboard.js", package = "lecturecast", mustWork = TRUE), encoding = "UTF-8")
  writeLines(c("<script>", js, "</script>"), file.path(tmp, "storyboard.js.html"), useBytes = TRUE)
  lc_say(quiet, "Rendering the board with Quarto.")
  lc_run(lc_tool("quarto", step), c("render", "board.qmd", "--to", "html"), step = step, file = file,
         timeout = 1800, wd = tmp,
         fix = paste("A chart chunk failed, or Quarto cannot run its language. Run the chunk in the storyboard's folder to see the whole error.",
                      "Python chunks need Jupyter (python3 -m pip install jupyter); Python beside R needs reticulate's Python to have the packages."))
  html <- file.path(tmp, "board.html")
  if (!file.exists(html)) lc_abort(step, "Quarto finished but wrote no board.", file = file)

  out <- out %||% sub("\\.qmd$", ".html", file, ignore.case = TRUE)
  if (isTRUE(keep_previous) && file.exists(out)) {
    stem <- sub("\\.html?$", "", out, ignore.case = TRUE)
    old <- list.files(dirname(out), pattern = paste0("^", gsub("([.()+^$])", "\\\\\\1", basename(stem)), "-rev[0-9]+\\.html$"))
    n <- if (length(old)) max(as.integer(sub(".*-rev([0-9]+)\\.html$", "\\1", old))) + 1 else 1
    prev <- sprintf("%s-rev%d.html", stem, n)
    if (!file.rename(out, prev)) lc_abort(step, "Could not keep the previous board.", file = out)
    lc_say(quiet, "Kept the previous board as ", basename(prev), ".")
  }
  if (!file.copy(html, out, overwrite = TRUE)) lc_abort(step, "Could not write the board.", file = out)
  out <- normalizePath(out)

  if (!quiet) lc_sb_report(an, out)
  if (isTRUE(open)) utils::browseURL(out)
  invisible(list(html = out, panels = an$panels, marks = an$marks, open = an$open, minutes = an$total / 60))
}

#' Start a storyboard
#'
#' Copies a starter storyboard with one example of each kind of panel. An
#' existing file is never overwritten. Render it with [storyboard()].
#'
#' @param path Where to write it, usually beside the deck it plans.
#' @param title The lecture's title.
#' @param quiet If `TRUE`, print nothing.
#' @return Invisibly, the path of the file.
#' @export
use_storyboard <- function(path = "storyboard.qmd", title = "Lecture title", quiet = FALSE) {
  step <- "storyboard"
  if (!is.character(path) || length(path) != 1 || !nzchar(path)) lc_abort(step, "path must be a single file path.")
  if (file.exists(path)) {
    lc_say(quiet, "Left ", path, " as it is; it already exists.")
    return(invisible(normalizePath(path)))
  }
  if (!dir.exists(dirname(path))) lc_abort(step, "The folder for the storyboard does not exist.", file = dirname(path))
  src <- readLines(system.file("storyboard", "template.qmd", package = "lecturecast", mustWork = TRUE), encoding = "UTF-8")
  at <- grep("^title: ", src)[1]
  src[at] <- paste0("title: \"", gsub("\"", "\\\"", title, fixed = TRUE), "\"")
  writeLines(src, path, useBytes = TRUE)
  lc_done(quiet, "Wrote ", path, ". Render it with storyboard(\"", path, "\").")
  invisible(normalizePath(path))
}

# ---- Parsing ---------------------------------------------------------------

# Pandoc attributes, as in {#id .class key="value" key=value}.
lc_sb_attrs <- function(x) {
  x <- trimws(x %||% "")
  x <- sub("^\\{", "", sub("\\}$", "", x))
  out <- list(id = NULL, classes = character(0))
  tok <- regmatches(x, gregexpr("[#.][A-Za-z0-9_-]+|[A-Za-z_][A-Za-z0-9_-]*=(\"[^\"]*\"|'[^']*'|[^\\s\"']+)", x, perl = TRUE))[[1]]
  for (t in tok) {
    if (startsWith(t, "#")) {
      out$id <- substring(t, 2)
    } else if (startsWith(t, ".")) {
      out$classes <- c(out$classes, substring(t, 2))
    } else {
      key <- sub("=.*$", "", t)
      val <- sub("^[^=]*=", "", t)
      out[[key]] <- sub("^([\"'])(.*)\\1$", "\\2", val)
    }
  }
  out
}

# A heading's text and its trailing {attributes}.
lc_sb_heading <- function(x) {
  m <- regmatches(x, regexec("^(.*?)\\s*(\\{[^}]*\\})\\s*$", x, perl = TRUE))[[1]]
  if (length(m)) list(text = trimws(m[2]), attrs = lc_sb_attrs(m[3])) else list(text = trimws(x), attrs = lc_sb_attrs(""))
}

# The class a div opens with: "::: say", "::: {.say}", "::: {.manim file=...}".
lc_sb_div_open <- function(line) {
  m <- regmatches(line, regexec("^\\s*(:{3,})\\s*(.*?)\\s*$", line, perl = TRUE))[[1]]
  if (!length(m) || !nzchar(m[3])) return(NULL)
  rest <- m[3]
  if (startsWith(rest, "{")) {
    a <- lc_sb_attrs(rest)
  } else {
    a <- lc_sb_attrs("")
    a$classes <- strsplit(rest, "\\s+")[[1]][1]
  }
  a
}

lc_sb_is_div_close <- function(line) grepl("^\\s*:{3,}\\s*$", line)

lc_sb_parse <- function(lines, file) {
  step <- "storyboard"
  lines <- sub("\r$", "", lines)
  meta <- list()
  body <- lines
  if (length(lines) && grepl("^---\\s*$", lines[1])) {
    ends <- which(grepl("^(---|\\.\\.\\.)\\s*$", lines))
    ends <- ends[ends > 1]
    if (!length(ends)) lc_abort(step, "The front matter has no closing --- line.", file = file)
    yml <- paste(lines[seq_len(ends[1] - 1)][-1], collapse = "\n")
    meta <- tryCatch(yaml::yaml.load(yml) %||% list(),
                     error = function(e) lc_abort(step, paste0("The front matter is not valid YAML: ", conditionMessage(e)), file = file))
    body <- if (ends[1] < length(lines)) lines[(ends[1] + 1):length(lines)] else character(0)
  }
  sections <- list()
  panels <- list()
  intro <- character(0)
  open <- character(0)
  cur_section <- 0L
  cur <- NULL
  fence <- NULL
  block <- NULL
  depth <- 0L

  flush <- function() {
    if (!is.null(cur)) panels[[length(panels) + 1]] <<- cur
    cur <<- NULL
  }
  add_visual <- function(kind, ln, attrs = NULL) {
    v <- cur$visual
    n <- length(v)
    if (kind == "raw" && n && v[[n]]$kind == "raw") {
      v[[n]]$lines <- c(v[[n]]$lines, ln)
    } else {
      v[[n + 1]] <- list(kind = kind, lines = ln, attrs = attrs)
    }
    cur$visual <<- v
  }
  for (line in body) {
    # Code fences: nothing inside is a heading or a div.
    if (!is.null(fence)) {
      if (grepl(paste0("^\\s*", fence, "\\s*$"), line) || grepl(paste0("^\\s*", substr(fence, 1, 1), "{", nchar(fence), ",}\\s*$"), line)) fence <- NULL
      if (!is.null(block)) block$lines <- c(block$lines, line) else if (!is.null(cur)) add_visual("raw", line) else intro <- c(intro, line)
      next
    }
    fm <- regmatches(line, regexec("^\\s*(`{3,}|~{3,})", line))[[1]]
    if (length(fm)) {
      fence <- fm[2]
      if (!is.null(block)) block$lines <- c(block$lines, line) else if (!is.null(cur)) add_visual("raw", line) else intro <- c(intro, line)
      next
    }
    # Inside a captured block: track nesting until it closes.
    if (!is.null(block)) {
      if (lc_sb_is_div_close(line)) {
        if (block$depth == 0L) {
          kind <- block$kind
          if (kind == "open") {
            open <- c(open, block$lines)
          } else if (is.null(cur)) {
            lc_abort(step, sprintf("A ::: %s block sits before the first ## panel heading.", kind), file = file)
          } else if (kind %in% c("mock", "sketch", "manim")) {
            add_visual(kind, block$lines, block$attrs)
          } else {
            cur[[kind]] <- c(cur[[kind]], if (length(cur[[kind]])) "", block$lines)
          }
          block <- NULL
          next
        }
        block$depth <- block$depth - 1L
      } else if (!is.null(lc_sb_div_open(line))) {
        block$depth <- block$depth + 1L
      }
      block$lines <- c(block$lines, line)
      next
    }
    if (depth == 0L) {
      h <- regmatches(line, regexec("^(#{1,2})\\s+(.*)$", line))[[1]]
      if (length(h)) {
        hd <- lc_sb_heading(h[3])
        flush()
        if (h[2] == "#") {
          sections[[length(sections) + 1]] <- list(title = hd$text, attrs = hd$attrs)
          cur_section <- length(sections)
        } else {
          if (cur_section == 0L) {
            sections[[1]] <- list(title = "", attrs = lc_sb_attrs(""))
            cur_section <- 1L
          }
          cur <- list(title = hd$text, attrs = hd$attrs, section = cur_section, visual = list(),
                      say = character(0), steps = character(0), move = character(0))
        }
        next
      }
      a <- lc_sb_div_open(line)
      if (!is.null(a) && length(a$classes) && a$classes[1] %in% lc_sb_blocks) {
        block <- list(kind = a$classes[1], attrs = a, lines = character(0), depth = 0L)
        next
      }
    }
    if (!is.null(lc_sb_div_open(line))) depth <- depth + 1L else if (lc_sb_is_div_close(line) && depth > 0L) depth <- depth - 1L
    if (!is.null(cur)) add_visual("raw", line) else if (cur_section == 0L) intro <- c(intro, line)
  }
  if (!is.null(block)) lc_abort(step, sprintf("A ::: %s block is never closed.", block$kind), file = file)
  if (!is.null(fence)) lc_abort(step, "A code chunk is never closed.", file = file)
  flush()
  # Raw lines that are only blank do not count as a visual.
  for (k in seq_along(panels)) {
    panels[[k]]$visual <- Filter(function(v) v$kind != "raw" || any(nzchar(trimws(v$lines))), panels[[k]]$visual)
  }
  list(meta = meta, sections = sections, panels = panels, intro = intro, open = open)
}

lc_sb_mins <- function(m) if (m == 1) "1 minute" else sprintf("%g minutes", m)

lc_sb_minutes <- function(x, file) {
  if (is.null(x)) return(c(NA_real_, 10))
  x <- suppressWarnings(as.numeric(unlist(x)))
  if (length(x) == 1) x <- c(NA_real_, x)
  if (length(x) != 2 || any(!is.na(x) & x <= 0) || (!anyNA(x) && x[1] > x[2])) {
    lc_abort("storyboard", "minutes must be two numbers, the shortest and longest length wanted, as in minutes: [5, 10].", file = file)
  }
  x
}

# ---- Analysis --------------------------------------------------------------

# Narration as the listener hears it: no markers, tags, comments or markup.
lc_sb_spoken <- function(say) {
  x <- paste(say, collapse = "\n")
  x <- gsub("<!--.*?-->", " ", x, perl = TRUE)
  x <- gsub("\\[(VERIFY|ASK)[^]]*\\]", " ", x, perl = TRUE)
  x <- gsub("\\[play:[^]]*\\]", " ", x, perl = TRUE)
  x <- gsub(lc_pause_regex, " ", x, perl = TRUE)
  x <- gsub("(?m)^\\s*---\\s*$", "", x, perl = TRUE)
  x <- gsub("\\[([^]]*)\\]\\([^)]*\\)", "\\1", x, perl = TRUE)
  x <- gsub("\\[([^]]*)\\]\\{[^}]*\\}", "\\1", x, perl = TRUE)
  x <- gsub("[*_`]+", "", x)
  x <- gsub("[ \t]+", " ", x)
  trimws(x)
}

lc_sb_count_words <- function(x) {
  w <- strsplit(trimws(x), "\\s+")[[1]]
  sum(grepl("[[:alnum:]]", w))
}

lc_sb_markers <- function(lines) {
  m <- regmatches(lines, gregexpr("\\[(VERIFY|ASK)[^]]*\\]", lines, perl = TRUE))
  unlist(m)
}

lc_sb_analyze <- function(sb, minutes, wps, max_words, max_sections) {
  panels <- sb$panels
  n <- length(panels)
  marks <- list()
  mark <- function(k, issue, found, advice, sentence = "") {
    marks[[length(marks) + 1]] <<- data.frame(panel = k, title = if (k > 0) panels[[k]]$title else "Whole video",
                                              issue = issue, found = found, sentence = sentence, advice = advice,
                                              stringsAsFactors = FALSE)
  }
  words <- integer(n)
  pauses <- numeric(n)
  slides <- integer(n)
  hook <- logical(n)
  for (k in seq_len(n)) {
    p <- panels[[k]]
    spoken <- lc_sb_spoken(p$say)
    words[k] <- lc_sb_count_words(spoken)
    s <- suppressWarnings(as.integer(p$attrs$slides %||% 1L))
    slides[k] <- if (is.na(s) || s < 0) 1L else s
    hook[k] <- "hook" %in% p$attrs$classes
    if (!length(p$visual)) mark(k, "no visual", "nothing on screen", "Add the chart, image, Manim scene, a ::: mock of the slide text, or a ::: sketch.")
    if (!nzchar(spoken)) mark(k, "no narration", "no ::: say", "Write the full narration for this beat in ::: say, as it will be spoken.")
    if (nzchar(spoken)) {
      hits <- lc_lint_sentences(spoken, max_words)
      for (i in seq_len(nrow(hits))) mark(k, hits$issue[i], hits$found[i], hits$advice[i], hits$sentence[i])
      say <- paste(p$say, collapse = "\n")
      pauses[k] <- sum(lc_pause_seconds(lc_pause_tags(say)), na.rm = TRUE)
      for (step_text in strsplit(say, "(?m)^\\s*---\\s*$", perl = TRUE)[[1]]) {
        hits <- lc_pause_issues(step_text)
        for (i in seq_len(nrow(hits))) mark(k, hits$issue[i], hits$found[i], hits$advice[i], hits$sentence[i])
      }
    }
  }
  # Terms said before the panel that defines them.
  terms <- sb$meta$terms
  if (length(terms)) {
    titles <- vapply(panels, function(p) tolower(p$title), "")
    for (term in names(terms)) {
      where <- match(tolower(as.character(terms[[term]])[1]), titles)
      if (is.na(where)) {
        mark(0, "term not placed", term, sprintf("terms: says \"%s\" is defined in a panel titled \"%s\", and no panel has that title.",
                                                 term, as.character(terms[[term]])[1]))
        next
      }
      pat <- paste0("(?i)\\b\\Q", term, "\\E\\b")
      for (k in seq_len(where - 1)) {
        if (grepl(pat, lc_sb_spoken(panels[[k]]$say), perl = TRUE)) {
          mark(k, "used before defined", term, sprintf("\"%s\" is first explained in panel %d, \"%s\". Define it here, or say it in plain words until then.",
                                                       term, where, panels[[where]]$title))
        }
      }
    }
  }
  seconds <- words / wps + pauses
  # Hook options are alternatives: only the longest of a run counts.
  counted <- rep(TRUE, n)
  group <- integer(n)
  g <- 0L
  for (k in seq_len(n)) {
    if (hook[k]) {
      if (k == 1 || !hook[k - 1] || panels[[k - 1]]$section != panels[[k]]$section) g <- g + 1L
      group[k] <- g
    }
  }
  for (gg in setdiff(unique(group), 0L)) {
    ks <- which(group == gg)
    counted[ks] <- FALSE
    counted[ks[which.max(seconds[ks])]] <- TRUE
  }
  total <- sum(seconds[counted])
  n_sections <- sum(vapply(sb$sections, function(s) nzchar(s$title), TRUE))
  if (is.null(sb$meta$goal) || !nzchar(trimws(as.character(sb$meta$goal)[1]))) {
    mark(0, "no goal", "no goal: line", "Name the one thing the viewer should leave with, as goal: in the front matter.")
  }
  if (!is.na(minutes[2]) && total > minutes[2] * 60) {
    mark(0, "long video", sprintf("about %.1f minutes", total / 60),
         sprintf("Longer than the %s wanted. Cut a beat, or split the video in two at a section break.", lc_sb_mins(minutes[2])))
  }
  if (!is.na(minutes[1]) && total < minutes[1] * 60) {
    mark(0, "short video", sprintf("about %.1f minutes", total / 60),
         sprintf("Shorter than the %s wanted. The idea may need another example or a step explained.", lc_sb_mins(minutes[1])))
  }
  if (n_sections > max_sections) {
    mark(0, "many sections", sprintf("%d sections", n_sections),
         "More sections than one video's goal usually needs. Consider two videos.")
  }
  open <- c(trimws(sb$open[nzchar(trimws(sb$open))]))
  found <- list()
  for (k in seq_len(n)) {
    p <- panels[[k]]
    mk <- lc_sb_markers(c(p$say, p$steps, p$move, unlist(lapply(p$visual, `[[`, "lines"))))
    if (length(mk)) found[[length(found) + 1]] <- data.frame(panel = k, marker = mk, stringsAsFactors = FALSE)
  }
  found <- if (length(found)) do.call(rbind, found) else data.frame(panel = integer(0), marker = character(0))
  marks <- if (length(marks)) do.call(rbind, marks) else
    data.frame(panel = integer(0), title = character(0), issue = character(0), found = character(0),
               sentence = character(0), advice = character(0), stringsAsFactors = FALSE)
  pdf <- data.frame(
    panel = seq_len(n),
    section = vapply(panels, function(p) sb$sections[[p$section]]$title, ""),
    title = vapply(panels, `[[`, "", "title"),
    slides = slides, words = words, seconds = round(seconds, 1),
    hook = hook, counted = counted,
    marks = vapply(seq_len(n), function(k) sum(marks$panel == k), 0L),
    stringsAsFactors = FALSE
  )
  list(panels = pdf, marks = marks, open = open, markers = found, total = total, minutes = minutes,
       group = group, n_sections = n_sections)
}

# ---- Manim -----------------------------------------------------------------

# Render one scene at low quality for the board: each section's clip and its
# last frame, copied into the render folder. Failures come back as a message
# for the panel; no log is written beside the storyboard.
lc_sb_manim <- function(attrs, file, tmp, k, quiet) {
  res <- tryCatch({
    spec <- lc_manim_spec(list(attrs), slide = k, deck = file)
    cfg_path <- lc_find_config(file)
    cfg <- if (!is.null(cfg_path)) lecturecast_config(config = cfg_path) else {
      d <- lc_config_defaults(list())
      d$path <- file.path(dirname(file), "lecturecast.yml")
      d
    }
    cfg$video$fps <- 15
    paths <- lc_manim_paths(spec, cfg)
    lc_say(quiet, "Rendering Manim scene ", spec$scene, " for panel ", k, ".")
    secs <- lc_manim_render(paths, spec, c(w = 854L, h = 480L), cfg, lc_cache_dir())
    clips <- character(nrow(secs))
    stills <- character(nrow(secs))
    for (i in seq_len(nrow(secs))) {
      clips[i] <- sprintf("manim-%02d-%02d.mp4", k, i)
      stills[i] <- sprintf("manim-%02d-%02d.png", k, i)
      file.copy(secs$file[i], file.path(tmp, clips[i]), overwrite = TRUE)
      lc_last_frame(file.path(tmp, clips[i]), file.path(tmp, stills[i]))
    }
    list(ok = TRUE, attrs = attrs, name = sub("^autocreated$", "start", secs$name), clip = clips, still = stills, seconds = secs$seconds)
  }, lecturecast_error = function(e) {
    list(ok = FALSE, attrs = attrs, message = paste(cli::ansi_strip(conditionMessage(e)), collapse = " "))
  })
  res
}

# ---- The board -------------------------------------------------------------

lc_html <- function(x) {
  x <- gsub("&", "&amp;", x, fixed = TRUE)
  x <- gsub("<", "&lt;", x, fixed = TRUE)
  x <- gsub(">", "&gt;", x, fixed = TRUE)
  gsub("\"", "&quot;", x, fixed = TRUE)
}

lc_sb_time <- function(s) {
  s <- round(s)
  sprintf("%d:%02d", s %/% 60, s %% 60)
}

lc_sb_raw <- function(...) c("```{=html}", paste0(...), "```", "")

lc_sb_palette <- c("#2f6f8f", "#b5562f", "#5b7f3a", "#7a4f9a", "#a8842a", "#3d7d74", "#9a3f5c", "#55657a")

# Narration with each found phrase marked, in markdown.
lc_sb_mark_say <- function(say, marks) {
  x <- paste(say, collapse = "\n")
  # Find every match in the text as written, then mark from the end so the
  # positions stay right.
  hits <- list()
  for (issue in unique(marks$issue)) {
    pat <- if (issue == "acronym") lc_spoken_pattern() else lc_lint_rules[[issue]]$pattern
    if (is.null(pat)) next
    m <- gregexpr(pat, x, perl = TRUE)[[1]]
    if (m[1] < 0) next
    advice <- marks$advice[marks$issue == issue][1]
    for (j in seq_along(m)) {
      hits[[length(hits) + 1]] <- data.frame(start = m[j], len = attr(m, "match.length")[j],
                                             tip = gsub("\"", "'", paste0(issue, ": ", advice)), stringsAsFactors = FALSE)
    }
  }
  if (length(hits)) {
    h <- do.call(rbind, hits)
    h <- h[h$len > 0, , drop = FALSE]
    h <- h[order(h$start, -h$len), , drop = FALSE]
    keep <- rep(TRUE, nrow(h))
    last <- 0
    for (j in seq_len(nrow(h))) {
      if (h$start[j] <= last) keep[j] <- FALSE else last <- h$start[j] + h$len[j] - 1
    }
    h <- h[keep, , drop = FALSE]
    for (j in rev(seq_len(nrow(h)))) {
      a <- h$start[j]
      b <- a + h$len[j] - 1
      x <- paste0(substr(x, 1, a - 1), "[", substr(x, a, b), "]{.sb-hit title=\"", h$tip[j], "\"}",
                  substr(x, b + 1, nchar(x)))
    }
  }
  # Markers stand out on the board.
  x <- gsub("\\[((VERIFY|ASK)[^]]*)\\]", "[\\1]{.sb-marker}", x, perl = TRUE)
  x <- gsub("\\[play:\\s*([^]]*)\\]", "[\u25b6 \\1]{.sb-play}", x, perl = TRUE)
  x <- gsub("(?i)\\[pause(?::\\s*([^]]*))?\\]", "[pause \\1]{.sb-play}", x, perl = TRUE)
  x <- gsub("(?m)^\\s*---\\s*$", "[next step]{.sb-break}", x, perl = TRUE)
  strsplit(x, "\n", fixed = TRUE)[[1]]
}

lc_sb_steps <- function(lines) {
  x <- gsub("\\[F\\]", "[F]{.sb-tag .sb-f title=\"fragment\"}", lines)
  x <- gsub("\\[P\\]", "[P]{.sb-tag .sb-p title=\"chart button\"}", x)
  gsub("\\[((VERIFY|ASK)[^]]*)\\]", "[\\1]{.sb-marker}", x, perl = TRUE)
}

lc_sb_manim_html <- function(m) {
  a <- m$attrs
  label <- sprintf("%s in %s", lc_html(a$scene %||% "?"), lc_html(a$file %||% "?"))
  if (!isTRUE(m$ok)) {
    return(lc_sb_raw('<div class="sb-manim sb-manim-missing"><div class="sb-kind">Manim scene</div><div class="sb-manim-name">',
                     label, '</div><div class="sb-manim-msg">', lc_html(m$message), "</div></div>"))
  }
  vids <- paste0(sprintf('<video muted playsinline preload="auto" data-i="%d" src="%s"></video>', seq_along(m$clip) - 1, m$clip), collapse = "")
  strip <- paste0(sprintf('<button class="sb-still" data-i="%d" title="%s"><img src="%s" alt="Section %s"><span>%s</span></button>',
                          seq_along(m$still) - 1, lc_html(m$name), m$still, lc_html(m$name), lc_html(m$name)), collapse = "")
  lc_sb_raw('<div class="sb-manim"><div class="sb-kind">Manim \u00b7 ', label, ' \u00b7 ', lc_sb_time(sum(m$seconds)),
            '</div><div class="sb-manim-stage">', vids, '</div><div class="sb-manim-strip">', strip, "</div></div>")
}

lc_sb_panel <- function(k, p, an, media, color) {
  row <- an$panels[k, ]
  pm <- an$marks[an$marks$panel == k, , drop = FALSE]
  opt <- p$attrs$option
  badges <- c(
    if (row$slides != 1) sprintf('<span class="sb-badge">%d slides</span>', row$slides) else '<span class="sb-badge">1 slide</span>',
    sprintf('<span class="sb-badge">%s</span>', lc_sb_time(row$seconds)),
    if (nrow(pm)) sprintf('<span class="sb-badge sb-badge-warn">%d to fix</span>', nrow(pm))
  )
  out <- c(sprintf("::: {#p%02d .sb-panel%s style=\"--sec: %s\"}", k, if (row$hook) " .sb-hookpanel" else "", color),
           lc_sb_raw('<div class="sb-head"><span class="sb-num">', sprintf("%02d", k), "</span>",
                     if (!is.null(opt)) paste0('<span class="sb-option">Option ', lc_html(opt), "</span>"),
                     '<h3>', lc_html(p$title), '</h3><div class="sb-badges">', paste(badges, collapse = ""), "</div></div>"),
           "::: {.sb-visual}")
  mi <- 0
  for (v in p$visual) {
    if (v$kind == "raw") {
      out <- c(out, v$lines, "")
    } else if (v$kind == "mock") {
      out <- c(out, "::: {.sb-mock}", v$lines, ":::", "")
    } else if (v$kind == "sketch") {
      out <- c(out, "::: {.sb-sketch}", lc_sb_raw('<div class="sb-kind">Scene to write</div>'), v$lines, ":::", "")
    } else if (v$kind == "manim") {
      mi <- mi + 1
      out <- c(out, lc_sb_manim_html(media[[mi]]))
    }
  }
  if (!length(p$visual)) out <- c(out, lc_sb_raw('<div class="sb-empty">Nothing on screen yet</div>'))
  out <- c(out, ":::", "")
  if (length(p$steps)) out <- c(out, "::: {.sb-steps}", lc_sb_raw('<div class="sb-label">On screen</div>'), lc_sb_steps(p$steps), ":::", "")
  if (length(p$move)) out <- c(out, "::: {.sb-move}", lc_sb_raw('<div class="sb-label">Moves</div>'), p$move, ":::", "")
  if (length(p$say)) {
    out <- c(out, "::: {.sb-say}", lc_sb_raw('<div class="sb-label">Narration <span>', row$words, " words</span></div>"),
             lc_sb_mark_say(p$say, pm), ":::", "")
  }
  if (nrow(pm)) {
    items <- sprintf('<li><b>%s</b> <code>%s</code><span>%s</span></li>', lc_html(pm$issue), lc_html(pm$found), lc_html(pm$advice))
    out <- c(out, lc_sb_raw('<details class="sb-marks"><summary>', nrow(pm), if (nrow(pm) == 1) " thing" else " things",
                            ' to fix</summary><ul>', paste(items, collapse = ""), "</ul></details>"))
  }
  c(out, ":::", "")
}

lc_sb_timeline <- function(an, colors) {
  p <- an$panels
  total <- an$total
  cap <- an$minutes[2]
  scale <- max(total, if (!is.na(cap)) cap * 60 else 0, 1)
  segs <- character(0)
  for (k in which(p$counted)) {
    w <- 100 * p$seconds[k] / scale
    segs <- c(segs, sprintf('<a class="sb-seg" href="#p%02d" style="width:%.3f%%;background:%s" title="%02d %s \u00b7 %s"></a>',
                            k, w, colors[k], k, lc_html(p$title[k]), lc_sb_time(p$seconds[k])))
  }
  ticks <- character(0)
  for (j in 1:2) {
    if (!is.na(an$minutes[j])) {
      ticks <- c(ticks, sprintf('<span class="sb-tick" style="left:%.3f%%"><span>%s %g min</span></span>',
                                100 * an$minutes[j] * 60 / scale, c("min", "max")[j], an$minutes[j]))
    }
  }
  paste0('<div class="sb-timeline"><div class="sb-track">', paste(segs, collapse = ""), "</div>", paste(ticks, collapse = ""), "</div>")
}

lc_sb_qmd <- function(sb, an, media, file) {
  dir <- dirname(file)
  title <- as.character(sb$meta$title %||% tools::file_path_sans_ext(basename(file)))[1]
  chunks <- unlist(lapply(sb$panels, function(p) unlist(lapply(p$visual, `[[`, "lines"))))
  langs <- unique(sub("^\\s*(`{3,}|~{3,})\\s*\\{([A-Za-z]+).*$", "\\2", grep("^\\s*(`{3,}|~{3,})\\s*\\{[A-Za-z]", chunks, value = TRUE)))
  langs <- c(langs, unique(sub("^\\s*(`{3,}|~{3,})\\s*\\{([A-Za-z]+).*$", "\\2",
                              grep("^\\s*(`{3,}|~{3,})\\s*\\{[A-Za-z]", sb$intro, value = TRUE))))
  yq <- function(x) paste0("\"", gsub("\"", "\\\\\"", x), "\"")
  head <- c("---", paste0("title: ", yq(title)), "format:", "  html:", "    embed-resources: true",
            "    toc: false", "    anchor-sections: false", "    css: storyboard.css", "    fig-width: 8", "    fig-height: 4.5", "    fig-dpi: 144",
            "    include-after-body:", "      - file: storyboard.js.html",
            "execute:", "  echo: false", "  warning: false", "  message: false",
            paste0("resource-path: [", yq(dir), ", \".\"]"))
  if ("r" %in% langs) head <- c(head, "knitr:", "  opts_knit:", paste0("    root.dir: ", yq(dir)))
  head <- c(head, "---", "")
  setup <- character(0)
  if (!"r" %in% langs && "python" %in% langs) {
    setup <- c("```{python}", "#| include: false", "import os", paste0("os.chdir(", yq(dir), ")"), "```", "")
  }
  n <- length(sb$panels)
  sec_of <- vapply(sb$panels, `[[`, 0L, "section")
  colors <- lc_sb_palette[(sec_of - 1) %% length(lc_sb_palette) + 1]
  p <- an$panels
  whole <- an$marks[an$marks$panel == 0, , drop = FALSE]
  goal <- as.character(sb$meta$goal %||% "")[1]
  target <- if (all(is.na(an$minutes))) "" else if (is.na(an$minutes[1])) sprintf("up to %g min", an$minutes[2]) else
    if (is.na(an$minutes[2])) sprintf("at least %g min", an$minutes[1]) else sprintf("%g to %g min wanted", an$minutes[1], an$minutes[2])
  status <- if (nrow(whole[whole$issue %in% c("long video", "short video"), , drop = FALSE])) "sb-stat-warn" else "sb-stat-ok"
  n_open <- length(an$open) + nrow(an$markers)
  stats <- paste0(
    sprintf('<div class="sb-stat"><b>%d</b><span>beats</span></div>', n),
    sprintf('<div class="sb-stat"><b>%d</b><span>slides</span></div>', sum(p$slides[p$counted])),
    sprintf('<div class="sb-stat %s"><b>%s</b><span>about, %s</span></div>', status, lc_sb_time(an$total), lc_html(target)),
    sprintf('<div class="sb-stat%s"><b>%d</b><span>to fix</span></div>', if (nrow(an$marks)) " sb-stat-warn" else " sb-stat-ok", nrow(an$marks)),
    sprintf('<div class="sb-stat%s"><a href="#sb-open"><b>%d</b><span>open items</span></a></div>', if (n_open) " sb-stat-ask" else "", n_open)
  )
  wholehtml <- if (nrow(whole)) paste0('<ul class="sb-whole">', paste(sprintf("<li><b>%s</b> %s. %s</li>", lc_html(whole$issue),
                                                                              lc_html(whole$found), lc_html(whole$advice)), collapse = ""), "</ul>") else ""
  out <- c(head, setup,
           lc_sb_raw('<header class="sb-top"><div class="sb-eyebrow">Storyboard</div>',
                     if (nzchar(goal)) paste0('<p class="sb-goal"><span>Goal</span>', lc_html(goal), "</p>") else
                       '<p class="sb-goal sb-goal-missing"><span>Goal</span>No goal: line yet</p>',
                     '<div class="sb-stats">', stats, "</div>", lc_sb_timeline(an, colors), wholehtml, "</header>"))
  if (any(nzchar(trimws(sb$intro)))) out <- c(out, "::: {.sb-intro}", sb$intro, ":::", "")
  for (s in seq_along(sb$sections)) {
    ks <- which(sec_of == s)
    if (!length(ks)) next
    sec <- sb$sections[[s]]
    col <- colors[ks[1]]
    secs <- sum(p$seconds[ks][p$counted[ks]])
    out <- c(out, sprintf("::: {.sb-section style=\"--sec: %s\"}", col),
             lc_sb_raw('<div class="sb-section-head"><h2>', lc_html(if (nzchar(sec$title)) sec$title else "Beats"), "</h2><span>",
                       length(ks), if (length(ks) == 1) " beat" else " beats", " \u00b7 ", sum(p$slides[ks][p$counted[ks]]), if (sum(p$slides[ks][p$counted[ks]]) == 1) " slide \u00b7 " else " slides \u00b7 ",
                       lc_sb_time(secs), "</span></div>"),
             "::: {.sb-grid}")
    k_i <- 1
    while (k_i <= length(ks)) {
      k <- ks[k_i]
      if (an$group[k] > 0) {
        grp <- ks[an$group[ks] == an$group[k]]
        out <- c(out, "::: {.sb-hooks}", lc_sb_raw('<div class="sb-hooks-label">Hook options: choose one</div>'), "::: {.sb-hooks-row}")
        for (g in grp) out <- c(out, lc_sb_panel(g, sb$panels[[g]], an, media[[g]], colors[g]))
        out <- c(out, ":::", ":::", "")
        k_i <- k_i + length(grp)
      } else {
        out <- c(out, lc_sb_panel(k, sb$panels[[k]], an, media[[k]], colors[k]))
        k_i <- k_i + 1
      }
    }
    out <- c(out, ":::", ":::", "")
  }
  # Open items.
  out <- c(out, "::: {#sb-open .sb-open}", lc_sb_raw("<h2>Open items</h2>"))
  if (length(an$open)) out <- c(out, sb$open, "")
  if (nrow(an$markers)) {
    items <- sprintf('<li><a href="#p%02d">%02d %s</a> <span class="sb-marker">%s</span></li>', an$markers$panel, an$markers$panel,
                     lc_html(p$title[an$markers$panel]), lc_html(an$markers$marker))
    out <- c(out, lc_sb_raw('<div class="sb-label">Marked in the panels</div><ul class="sb-markers">', paste(items, collapse = ""), "</ul>"))
  }
  if (!length(an$open) && !nrow(an$markers)) out <- c(out, lc_sb_raw('<p class="sb-none">None.</p>'))
  out <- c(out, ":::", "")
  out
}

lc_sb_report <- function(an, out) {
  p <- an$panels
  lc_done(FALSE, sprintf("Storyboard: %d beats, %d slides, about %s.", nrow(p), sum(p$slides[p$counted]), lc_sb_time(an$total)))
  whole <- an$marks[an$marks$panel == 0, , drop = FALSE]
  for (i in seq_len(nrow(whole))) cli::cli_alert_warning(lc_esc(paste0(whole$issue[i], ": ", whole$found[i], ". ", whole$advice[i])))
  np <- sum(an$marks$panel > 0)
  if (np) cli::cli_alert_warning(lc_esc(sprintf("%d things to fix in the panels; each is marked on the board.", np)))
  n_open <- length(an$open) + nrow(an$markers)
  if (n_open) cli::cli_alert_info(lc_esc(sprintf("%d open items, listed at the bottom of the board.", n_open)))
  cli::cli_alert_info(lc_esc(paste0("Board: ", out)))
}
