# Pauses in the narration. A tag such as [pause: 0.7] in the notes sets how
# long the silence is, in seconds, between the words before it and the words
# after it. The voice never reads it. The words on each side are voiced
# separately and joined with exactly that much silence, so a pause is the same
# length in every voice.

lc_pause_regex <- "(?i)\\[\\s*pause\\s*(?::([^\\]\\n]*))?\\]"

# [pause] alone: the breath after a spoken question.
lc_pause_default <- 0.7
lc_pause_range <- c(0.1, 5)

# The pause tags in one text, as written.
lc_pause_tags <- function(text) {
  regmatches(text, gregexpr(lc_pause_regex, text, perl = TRUE))[[1]]
}

# Their lengths in seconds; NA for one that is not a usable number.
lc_pause_seconds <- function(tags) {
  if (!length(tags)) return(numeric(0))
  x <- trimws(sub(lc_pause_regex, "\\1", tags, perl = TRUE))
  bare <- !grepl(":", tags, fixed = TRUE)
  x <- sub("\\s*(s|sec|secs|seconds?)$", "", x, ignore.case = TRUE)
  out <- suppressWarnings(as.numeric(x))
  out[bare] <- lc_pause_default
  out[!is.na(out) & (out < lc_pause_range[1] | out > lc_pause_range[2])] <- NA
  out
}

lc_check_pauses <- function(text) {
  tags <- unlist(lapply(text, lc_pause_tags))
  bad <- tags[is.na(lc_pause_seconds(tags))]
  if (length(bad)) {
    lc_abort("script", paste0("The notes have ", bad[1], ", which is not a pause length."),
             fix = sprintf("Write the seconds as a number from %g to %g, for example [pause: 0.7].",
                           lc_pause_range[1], lc_pause_range[2]))
  }
  invisible(TRUE)
}

# The text without its pause tags; text that has none is left exactly as it is.
lc_strip_pauses <- function(x) {
  has <- grepl(lc_pause_regex, x, perl = TRUE)
  x[has] <- lc_tidy_spaces(gsub(lc_pause_regex, " ", x[has], perl = TRUE))
  x
}

# Silence at the start and end of a sound file, in seconds: the time before
# the first and after the last 10 ms that is louder than -40 dB.
lc_edge_silence <- function(file, step) {
  raw <- tempfile("edge-", fileext = ".raw")
  on.exit(unlink(raw), add = TRUE)
  lc_run(lc_tool("ffmpeg", step), c("-y", "-hide_banner", "-loglevel", "error", "-i", file,
                                     "-ac", "1", "-ar", "8000", "-f", "s16le", raw), step = step, file = file)
  x <- readBin(raw, "integer", n = file.size(raw) / 2, size = 2, signed = TRUE, endian = "little")
  n <- length(x) %/% 80
  if (n == 0) return(c(0, 0))
  level <- sqrt(colMeans(matrix(as.numeric(x[seq_len(n * 80)])^2, nrow = 80)))
  loud <- which(level > 32768 * 10^(-40 / 20))
  if (!length(loud)) return(c(n / 100, 0))
  c((loud[1] - 1) / 100, (n - loud[length(loud)]) / 100)
}

# Voice a text that may hold pause tags. `voice_piece(text, out)` voices plain
# text. Returns what it returns: the file, its timing and whether every part
# came from the cache. A voice's own silence at a join counts toward the
# pause, and is trimmed when there is more of it than the tag asks for.
lc_voice_paused <- function(text, voice_piece, out) {
  if (!grepl(lc_pause_regex, text, perl = TRUE)) return(voice_piece(text, out))
  step <- "voice (pauses)"
  lc_check_pauses(text)
  base <- tools::file_path_sans_ext(out)
  want <- lc_pause_seconds(lc_pause_tags(text))
  parts <- strsplit(paste0(gsub(lc_pause_regex, "\001", text, perl = TRUE), "\001"), "\001", fixed = TRUE)[[1]]
  parts <- lc_tidy_spaces(c(parts, rep("", length(want) + 1 - length(parts))))
  said <- which(nzchar(parts))
  n <- length(said)
  # Pause before the first words, between each pair, and after the last.
  slot <- findInterval(seq_along(want), said) + 1
  gap <- vapply(seq_len(n + 1), function(s) sum(want[slot == s]), 0)

  files <- character(n)
  durs <- numeric(n)
  edge <- matrix(0, n, 2)
  timings <- vector("list", n)
  cached <- TRUE
  for (k in seq_len(n)) {
    got <- voice_piece(parts[said[k]], sprintf("%s-b%d.mp3", base, k))
    cached <- cached && isTRUE(got$cached)
    files[k] <- got$file
    durs[k] <- lc_duration(got$file, step)
    edge[k, ] <- lc_edge_silence(got$file, step)
    timings[k] <- list(got$timing)
  }
  # Trim a join only inside its own silence, leaving 0.05 s beside each word.
  cut <- matrix(0, n, 2)
  add <- gap
  if (n) {
    add[1] <- max(0, gap[1] - edge[1, 1])
    add[n + 1] <- max(0, gap[n + 1] - edge[n, 2])
  }
  for (k in seq_len(max(0, n - 1))) {
    over <- edge[k, 2] + edge[k + 1, 1] - gap[k + 1]
    add[k + 1] <- max(0, -over)
    if (over > 0) {
      cut[k, 2] <- min(over, max(0, edge[k, 2] - 0.05))
      cut[k + 1, 1] <- min(over - cut[k, 2], max(0, edge[k + 1, 1] - 0.05))
    }
  }
  len <- durs - cut[, 1] - cut[, 2]
  starts <- cumsum(add[seq_len(n)]) + c(0, cumsum(len))[seq_len(n)]

  filters <- character(0)
  order <- character(0)
  for (k in seq_len(n + 1)) {
    if (add[k] > 0.0005) {
      filters <- c(filters, sprintf("aevalsrc=0|0:s=48000:d=%.4f[g%d]", add[k], k))
      order <- c(order, sprintf("[g%d]", k))
    }
    if (k <= n) {
      filters <- c(filters, sprintf(paste0("[%d:a]aresample=48000,aformat=sample_fmts=fltp:channel_layouts=stereo,",
                                           "atrim=start=%.4f:end=%.4f,asetpts=PTS-STARTPTS[p%d]"),
                                    k - 1, cut[k, 1], durs[k] - cut[k, 2], k))
      order <- c(order, sprintf("[p%d]", k))
    }
  }
  joined <- paste0(base, "-paced.wav")
  graph <- paste(c(filters, paste0(paste(order, collapse = ""), sprintf("concat=n=%d:v=0:a=1[a]", length(order)))),
                 collapse = ";")
  lc_run(lc_tool("ffmpeg", step), c("-y", "-hide_banner", "-loglevel", "error", as.vector(rbind(rep("-i", n), files)),
                                     "-filter_complex", graph, "-map", "[a]", "-ar", "48000", "-ac", "2", joined),
         step = step, file = joined)
  total <- sum(add) + sum(len)
  got <- lc_duration(joined, step)
  if (abs(got - total) > 0.1) {
    lc_abort(step, sprintf("The narration with its pauses is %.2f s long, expected %.2f s.", got, total), file = joined)
  }
  timings <- lapply(seq_len(n), function(k) {
    tm <- timings[[k]]
    if (is.null(tm)) return(NULL)
    tm$start <- pmin(pmax(tm$start - cut[k, 1], 0), len[k])
    tm$end <- pmin(pmax(tm$end - cut[k, 1], 0), len[k])
    tm
  })
  list(file = joined, timing = lc_join_timing(parts[said], timings, starts, len), cached = cached)
}

# ---- checks on the notes ----------------------------------------------------

# Pause problems in one stretch of narration (one fragment step, tags still
# in it): a question answered without a breath, a pause that splits a phrase,
# and a tag with no usable length.
lc_pause_issues <- function(text) {
  rows <- list()
  add <- function(issue, found, sentence, advice) {
    rows[[length(rows) + 1]] <<- data.frame(issue = issue, found = found, sentence = sentence, advice = advice,
                                            stringsAsFactors = FALSE)
  }
  text <- enc2utf8(text)
  tags <- lc_pause_tags(text)
  for (bad in tags[is.na(lc_pause_seconds(tags))]) {
    add("bad pause", bad, "", sprintf("Write the seconds as a number from %g to %g, for example [pause: 0.7]. The build stops on this tag.",
                                      lc_pause_range[1], lc_pause_range[2]))
  }
  mid <- regmatches(text, gregexpr("(*UTF8)[^\\s\\[\\]]*[\\p{L}\\p{N}%$]\\s*\\[\\s*(?i:pause)\\s*(:[^\\]\\n]*)?\\]", text, perl = TRUE))[[1]]
  for (m in mid) {
    add("pause in a phrase", trimws(m), "",
        "This pause splits a phrase. Put it after a full stop, question mark, comma, colon or semicolon.")
  }
  # A waiting animation is a pause too; one the voice talks over is not.
  tg <- gregexpr(lc_tag_regex, text, perl = TRUE)
  t2 <- text
  regmatches(t2, tg) <- lapply(regmatches(t2, tg), function(x) {
    ifelse(grepl(",\\s*over\\s*\\]$", x, ignore.case = TRUE, perl = TRUE), " ", " [pause] ")
  })
  bits <- strsplit(paste0(gsub(lc_pause_regex, "\001", t2, perl = TRUE), "\001"), "\001", fixed = TRUE)[[1]]
  asks <- "[?][\"'\u201d\u2019)]*$"
  for (b in bits) {
    s <- lc_sentences(b)
    for (k in seq_len(max(0, length(s) - 1))) {
      if (grepl(asks, s[k], perl = TRUE) && !grepl(asks, s[k + 1], perl = TRUE)) {
        add("question without a pause", "no pause", s[k],
            "The answer follows at once. Put [pause: 0.7] after the question, so the listener has a breath before it.")
      }
    }
  }
  if (!length(rows)) {
    return(data.frame(issue = character(0), found = character(0), sentence = character(0), advice = character(0),
                      stringsAsFactors = FALSE))
  }
  do.call(rbind, rows)
}
