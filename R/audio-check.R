# check_audio(): listen to a built video with a speech recognizer and report
# where what is heard differs from the script. The script comes from the two
# files a build writes beside the video: the transcript (which slide each
# word is on) and the captions (when each word is said).

# ---- the script, word by word ----------------------------------------------

lc_split_words <- function(x) {
  w <- unlist(strsplit(paste(x, collapse = " "), "\\s+"), use.names = FALSE)
  w[nzchar(w)]
}

# The transcript as one row per slide: slide, title, text.
lc_read_transcript <- function(file) {
  lines <- readLines(file, warn = FALSE, encoding = "UTF-8")
  slide <- NA_integer_
  title <- ""
  rows <- list()
  for (ln in lines) {
    if (grepl("^## Slide [0-9]+", ln)) {
      slide <- as.integer(sub("^## Slide ([0-9]+).*$", "\\1", ln))
      title <- sub("^## Slide [0-9]+:? ?", "", ln)
    } else if (grepl("^#", ln) || !nzchar(trimws(ln))) {
      next
    } else if (!is.na(slide)) {
      rows[[length(rows) + 1]] <- data.frame(slide = slide, title = title, text = ln, stringsAsFactors = FALSE)
    }
  }
  if (!length(rows)) return(data.frame(slide = integer(0), title = character(0), text = character(0)))
  do.call(rbind, rows)
}

lc_parse_vtt_time <- function(x) {
  vapply(strsplit(x, ":", fixed = TRUE), function(p) {
    p <- as.numeric(p)
    sum(p * 60^(rev(seq_along(p)) - 1))
  }, 0)
}

# The captions as one row per cue: start, end, text.
lc_read_vtt <- function(file) {
  lines <- readLines(file, warn = FALSE, encoding = "UTF-8")
  at <- grep("-->", lines, fixed = TRUE)
  if (!length(at)) return(data.frame(start = numeric(0), end = numeric(0), text = character(0)))
  blank <- c(which(!nzchar(trimws(lines))), length(lines) + 1)
  rows <- lapply(at, function(k) {
    stop_at <- min(blank[blank > k]) - 1
    tm <- trimws(strsplit(sub("^(\\S+)\\s+-->\\s+(\\S+).*$", "\\1 \\2", lines[k]), " ")[[1]])
    data.frame(start = lc_parse_vtt_time(tm[1]), end = lc_parse_vtt_time(tm[2]),
               text = paste(if (stop_at > k) lines[(k + 1):stop_at] else "", collapse = " "),
               stringsAsFactors = FALSE)
  })
  do.call(rbind, rows)
}

# Every script word with its slide, title, time and whether it ends a slide.
lc_script_words <- function(transcript, vtt) {
  step <- "audio check"
  tr <- lc_read_transcript(transcript)
  cues <- lc_read_vtt(vtt)
  if (!nrow(tr)) lc_abort(step, "The transcript beside the video has no narration.", file = transcript)
  per_line <- lapply(seq_len(nrow(tr)), function(i) lc_split_words(tr$text[i]))
  words <- unlist(per_line)
  slide <- rep(tr$slide, lengths(per_line))
  title <- rep(tr$title, lengths(per_line))
  per_cue <- lapply(cues$text, lc_split_words)
  cue_words <- unlist(per_cue)
  if (!identical(words, cue_words)) {
    lc_abort(step, "The captions and the transcript beside the video do not hold the same words.",
             file = vtt, fix = "Build the video again, so the two files come from the same build.")
  }
  n <- lengths(per_cue)
  time <- unlist(lapply(seq_len(nrow(cues)), function(i) {
    if (n[i] == 0) return(numeric(0))
    cues$start[i] + (seq_len(n[i]) - 1) / n[i] * (cues$end[i] - cues$start[i])
  }))
  last <- c(slide[-1] != slide[-length(slide)], TRUE)
  data.frame(word = words, slide = slide, title = title, time = time, last = last,
             stringsAsFactors = FALSE)
}

# ---- normalizing, so only real differences remain ---------------------------

lc_ones <- c("zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten",
             "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen",
             "eighteen", "nineteen")
lc_tens <- c("", "", "twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety")

lc_below_1000 <- function(n) {
  out <- character(0)
  if (n >= 100) {
    out <- c(lc_ones[n %/% 100 + 1], "hundred")
    n <- n %% 100
    if (n == 0) return(out)
  }
  if (n < 20) return(c(out, lc_ones[n + 1]))
  c(out, lc_tens[n %/% 10 + 1], if (n %% 10) lc_ones[n %% 10 + 1])
}

# A whole number as words, split into single tokens.
lc_int_words <- function(n) {
  if (n == 0) return("zero")
  scales <- c("", "thousand", "million", "billion", "trillion")
  out <- character(0)
  k <- 1
  while (n > 0 && k <= length(scales)) {
    part <- n %% 1000
    if (part > 0) out <- c(lc_below_1000(part), if (nzchar(scales[k])) scales[k], out)
    n <- n %/% 1000
    k <- k + 1
  }
  out
}

# A four-digit year as it is said: 2025 "twenty twenty five", 1990 "nineteen ninety".
lc_year_words <- function(n) {
  if (n >= 2000 && n <= 2009) return(lc_int_words(n))
  hi <- n %/% 100
  lo <- n %% 100
  c(lc_below_1000(hi), if (lo == 0) "hundred" else if (lo < 10) c("oh", lc_ones[lo + 1]) else lc_below_1000(lo))
}

lc_ordinal <- function(w) {
  last <- w[length(w)]
  irregular <- c(one = "first", two = "second", three = "third", five = "fifth", eight = "eighth",
                 nine = "ninth", twelve = "twelfth")
  last <- if (last %in% names(irregular)) irregular[[last]] else if (grepl("y$", last)) sub("y$", "ieth", last) else paste0(last, "th")
  c(w[-length(w)], last)
}

# Words for a number as written: "25", "1,500", "3.5", "2025".
lc_spell_number <- function(s) {
  plain <- gsub(",", "", s, fixed = TRUE)
  if (grepl(".", plain, fixed = TRUE)) {
    parts <- strsplit(plain, ".", fixed = TRUE)[[1]]
    whole <- if (nzchar(parts[1])) lc_int_words(as.numeric(parts[1])) else character(0)
    return(c(whole, "point", lc_ones[as.integer(strsplit(parts[2], "")[[1]]) + 1]))
  }
  n <- as.numeric(plain)
  if (!grepl(",", s, fixed = TRUE) && nchar(plain) == 4 && n >= 1100 && n <= 2099 && n %% 100 != 0) {
    return(lc_year_words(n))
  }
  lc_int_words(n)
}

lc_is_words <- c("it", "that", "there", "here", "what", "he", "she", "who", "where", "how", "when",
                 "why", "this")

# One word piece with apostrophes as "'" to its spoken tokens.
lc_expand_contraction <- function(p) {
  fixed <- list("can't" = c("can", "not"), "cannot" = c("can", "not"), "won't" = c("will", "not"),
                "let's" = c("let", "us"), "ok" = "okay", "dollar" = "dollars")
  if (p %in% names(fixed)) return(fixed[[p]])
  ends <- c("n't" = "not", "'re" = "are", "'ve" = "have", "'ll" = "will", "'m" = "am", "'d" = "would")
  for (e in names(ends)) {
    if (endsWith(p, e) && nchar(p) > nchar(e)) return(c(substr(p, 1, nchar(p) - nchar(e)), ends[[e]]))
  }
  if (endsWith(p, "'s")) {
    base <- substr(p, 1, nchar(p) - 2)
    if (base %in% lc_is_words) return(c(base, "is"))
  }
  gsub("'", "", p, fixed = TRUE)
}

# Normalized tokens of a word vector, and for each token the index of the
# word it came from. Case, punctuation, apostrophe style, hyphens,
# contractions and digits vs words all come out the same on both sides.
lc_norm_words <- function(words) {
  tok <- character(0)
  src <- integer(0)
  scale <- c("thousand", "million", "billion", "trillion")
  pending <- FALSE
  emit <- function(t, i) {
    t <- t[nzchar(t)]
    tok <<- c(tok, t)
    src <<- c(src, rep(i, length(t)))
  }
  for (i in seq_along(words)) {
    w <- tolower(words[i])
    w <- gsub("[\u2018\u2019\u02bc`\u00b4]", "'", w)
    w <- gsub("[\u201c\u201d\"]", "", w)
    w <- gsub("&", " and ", w, fixed = TRUE)
    pieces <- strsplit(w, "[-\u2010\u2011\u2012\u2013\u2014/]+|\\s+")[[1]]
    for (p in pieces) {
      # Keep the point of ".86", which is a number, not punctuation.
      if (!grepl("^[^[:alnum:]$]*\\.[0-9]", p)) p <- sub("^[^[:alnum:]$']+", "", p)
      p <- sub("^[^[:alnum:]$.]*(\\.[0-9])", "\\1", p)
      p <- sub("^'+", "", p)
      p <- sub("[^[:alnum:]%']+$", "", p)
      p <- sub("'+$", "", p)
      if (!nzchar(p)) next
      m <- regmatches(p, regexec("^(\\$?)([0-9][0-9,]*(\\.[0-9]+)?|\\.[0-9]+)(%|st|nd|rd|th|s)?$", p))[[1]]
      if (length(m)) {
        out <- lc_spell_number(m[3])
        suf <- m[5]
        if (suf == "%") out <- c(out, "percent")
        if (suf %in% c("st", "nd", "rd", "th")) out <- lc_ordinal(out)
        if (suf == "s") {
          k <- length(out)
          out[k] <- if (grepl("y$", out[k])) sub("y$", "ies", out[k]) else paste0(out[k], "s")
        }
        # "$25" says "dollars" after the number; "$1.5 million" says it after "million".
        if (nzchar(m[2])) {
          nxt <- if (i < length(words)) tolower(gsub("[^[:alpha:]]", "", words[i + 1])) else ""
          if (nxt %in% scale) pending <- TRUE else out <- c(out, "dollars")
        }
        emit(out, i)
        next
      }
      if (!grepl("[0-9]", p)) p <- gsub(".", "", p, fixed = TRUE)
      p <- gsub("%", " percent", p, fixed = TRUE)
      for (q in strsplit(p, " ", fixed = TRUE)[[1]]) emit(lc_expand_contraction(q), i)
      if (pending && p %in% scale) {
        emit("dollars", i)
        pending <- FALSE
      }
    }
  }
  lc_canon_numbers(tok, src)
}

# ---- numbers as values -------------------------------------------------------

lc_num_kind <- c(
  stats::setNames(rep("ones", 10), lc_ones[1:10]),
  stats::setNames(rep("teen", 10), lc_ones[11:20]),
  stats::setNames(rep("tens", 8), lc_tens[3:10]),
  hundred = "hundred", thousand = "scale", million = "scale", billion = "scale", trillion = "scale"
)
lc_num_value <- c(stats::setNames(0:19, lc_ones), stats::setNames(seq(20, 90, 10), lc_tens[3:10]),
                  hundred = 100, thousand = 1e3, million = 1e6, billion = 1e9, trillion = 1e12)

# Replace each run of spoken number words with one token holding its value,
# so "twenty twenty one", "two thousand twenty one" and "2021" (spelled out
# earlier) all become "2021", "zero point eight six" and ".86" become
# "0.86", and "a hundred and forty three" becomes "143". Years are read in
# pairs ("nineteen oh seven", "twenty twenty six"). Digits read one by one
# ("three three") stay separate numbers.
lc_canon_numbers <- function(tok, src) {
  n <- length(tok)
  kind <- function(k) if (k >= 1 && k <= n && tok[k] %in% names(lc_num_kind)) lc_num_kind[[tok[k]]] else ""
  out_tok <- character(0)
  out_src <- integer(0)
  i <- 1L
  while (i <= n) {
    starts <- nzchar(kind(i)) ||
      (tok[i] == "a" && kind(i + 1) %in% c("hundred", "scale")) ||
      (tok[i] == "point" && kind(i + 1) == "ones")
    if (!starts) {
      out_tok <- c(out_tok, tok[i])
      out_src <- c(out_src, src[i])
      i <- i + 1L
      next
    }
    total <- 0
    cur <- 0
    hi <- NA_real_
    last <- "none"
    have <- FALSE
    at <- src[i]
    flush <- function() {
      if (have) {
        v <- if (!is.na(hi)) hi * 100 + cur else total + cur
        out_tok <<- c(out_tok, format(v, scientific = FALSE, trim = TRUE))
        out_src <<- c(out_src, at)
      }
      total <<- 0
      cur <<- 0
      hi <<- NA_real_
      last <<- "none"
      have <<- FALSE
    }
    two_digit <- function() is.na(hi) && total == 0 && cur >= 10 && cur < 100
    j <- i
    repeat {
      if (j > n) break
      t <- tok[j]
      k <- kind(j)
      if (t == "a" && last == "none" && kind(j + 1) %in% c("hundred", "scale")) {
        at <- src[j]
      } else if (t == "and" && last %in% c("hundred", "scale") && kind(j + 1) %in% c("ones", "teen", "tens")) {
        # "a hundred and forty three": the "and" is part of the number.
      } else if (t == "point" && kind(j + 1) == "ones") {
        int <- if (!is.na(hi)) hi * 100 + cur else total + cur
        if (!have) at <- src[j]
        digits <- character(0)
        while (kind(j + 1) == "ones") {
          j <- j + 1L
          digits <- c(digits, as.character(lc_num_value[[tok[j]]]))
        }
        out_tok <- c(out_tok, paste0(format(int, scientific = FALSE, trim = TRUE), ".", paste(digits, collapse = "")))
        out_src <- c(out_src, at)
        have <- FALSE
        flush()
      } else if (t == "oh" && last %in% c("teen", "tens", "ones") && two_digit() && kind(j + 1) == "ones") {
        hi <- cur
        cur <- 0
        last <- "oh"
      } else if (k == "ones") {
        if (last %in% c("ones", "teen")) {
          flush()
          at <- src[j]
        }
        cur <- cur + lc_num_value[[t]]
        last <- "ones"
        have <- TRUE
      } else if (k %in% c("teen", "tens")) {
        if (last %in% c("teen", "tens", "ones") && two_digit()) {
          hi <- cur
          cur <- lc_num_value[[t]]
        } else if (last %in% c("teen", "tens", "ones", "oh")) {
          flush()
          at <- src[j]
          cur <- lc_num_value[[t]]
        } else {
          cur <- cur + lc_num_value[[t]]
        }
        last <- k
        have <- TRUE
      } else if (k == "hundred") {
        cur <- max(cur, 1) * 100
        last <- "hundred"
        have <- TRUE
      } else if (k == "scale") {
        base <- if (!is.na(hi)) hi * 100 + cur else cur
        total <- total + max(base, 1) * lc_num_value[[t]]
        hi <- NA_real_
        cur <- 0
        last <- "scale"
        have <- TRUE
      } else {
        break
      }
      j <- j + 1L
    }
    flush()
    i <- j
  }
  list(tok = out_tok, src = out_src)
}

# Whisper sometimes writes one number as several words: "0" ".86", "3" ",000", "19" ".8" "%".
# Join such pieces back into one word.
lc_join_number_pieces <- function(heard) {
  if (nrow(heard) < 2) return(heard)
  keep <- rep(TRUE, nrow(heard))
  prev <- 1L
  for (k in 2:nrow(heard)) {
    if (grepl("^([.,][0-9]|%)", heard$text[k]) && grepl("[0-9]$", heard$text[prev])) {
      heard$text[prev] <- paste0(heard$text[prev], heard$text[k])
      heard$end[prev] <- heard$end[k]
      keep[k] <- FALSE
    } else {
      prev <- k
    }
  }
  heard <- heard[keep, , drop = FALSE]
  rownames(heard) <- NULL
  heard
}

# ---- aligning the script with what was heard --------------------------------

# Word-level edit distance between token vectors a (script) and b (heard).
# Returns the differing stretches as rows of token ranges: i1..i2 in a,
# j1..j2 in b; an empty range has its end one before its start.
lc_align_words <- function(a, b) {
  lev <- unique(c(a, b))
  if (length(lev) > 20000) lc_abort("audio check", "The script has too many different words to align.")
  code <- intToUtf8(0x4E00 + seq_along(lev) - 1, multiple = TRUE)
  sa <- paste(code[match(a, lev)], collapse = "")
  sb <- paste(code[match(b, lev)], collapse = "")
  d <- utils::adist(sa, sb, counts = TRUE)
  ops <- strsplit(attr(d, "trafos")[1], "")[[1]]
  spans <- list()
  cur <- NULL
  i <- 0L
  j <- 0L
  for (op in ops) {
    if (op == "M") {
      if (!is.null(cur)) spans[[length(spans) + 1]] <- cur
      cur <- NULL
      i <- i + 1L
      j <- j + 1L
      next
    }
    if (is.null(cur)) cur <- c(i1 = i + 1L, i2 = i, j1 = j + 1L, j2 = j)
    if (op %in% c("S", "D")) i <- i + 1L
    if (op %in% c("S", "I")) j <- j + 1L
    cur[["i2"]] <- i
    cur[["j2"]] <- j
  }
  if (!is.null(cur)) spans[[length(spans) + 1]] <- cur
  if (!length(spans)) return(data.frame(i1 = integer(0), i2 = integer(0), j1 = integer(0), j2 = integer(0)))
  s <- as.data.frame(do.call(rbind, spans))
  # Join stretches one matched word apart, so one stumble is one row.
  k <- 1
  while (k < nrow(s)) {
    if (s$i1[k + 1] - s$i2[k] <= 2 && s$j1[k + 1] - s$j2[k] <= 2) {
      s$i2[k] <- s$i2[k + 1]
      s$j2[k] <- s$j2[k + 1]
      s <- s[-(k + 1), ]
    } else {
      k <- k + 1
    }
  }
  rownames(s) <- NULL
  s
}

lc_audio_advice <- c(
  "dropped" = paste("The recognizer did not hear these words. Listen at this time. If the voice",
                    "swallowed them, reword the sentence so they are not squeezed between other words."),
  "dropped (end of slide)" = paste("The last words of the slide were not heard, which often means",
                                   "the audio is cut off. Listen at this time; if it is cut, end the",
                                   "slide's notes with a full stop and build again."),
  "added" = paste("The recognizer heard words that are not in the script. Listen at this time:",
                  "this is often a mumbled join between two words, and sometimes noise in a pause."),
  "heard differently" = paste("Listen at this time. If the voice said it wrong, reword it or spell it",
                              "as it sounds. Names and jargon are often misheard by the recognizer when",
                              "the voice is fine; then ignore this row."),
  "long gap" = paste("A silence inside the slide. Listen at this time. If it is not a planned pause,",
                     "check the slide's fragments and animations against its notes."),
  "short gap" = paste("The next sentence starts almost at once. If it sounds rushed, put [pause: 0.5]",
                      "between them in the notes. Leave quick step-by-step passages tight.")
)

lc_audio_empty <- function() {
  data.frame(slide = integer(0), title = character(0), time = character(0), seconds = numeric(0),
             issue = character(0), script = character(0), heard = character(0), advice = character(0),
             stringsAsFactors = FALSE)
}

# The script words around word range lo..hi, the range itself in brackets.
# An empty range (hi < lo) is a place between words, shown as "[ ]".
lc_in_context <- function(sw, lo, hi, n = 2) {
  same <- function(k) k >= 1 & k <= nrow(sw)
  at <- if (hi >= lo) lo else max(1, hi)
  sl <- sw$slide[at]
  before <- (lo - n):(lo - 1)
  before <- before[same(before)]
  before <- before[sw$slide[before] == sl]
  after <- (hi + 1):(hi + n)
  after <- after[same(after)]
  after <- after[sw$slide[after] == sl]
  mid <- if (hi >= lo) paste(sw$word[lo:hi], collapse = " ") else ""
  paste(c(sw$word[before], paste0("[", if (nzchar(mid)) mid else " ", "]"), sw$word[after]), collapse = " ")
}

# Rows for each place the heard words differ from the script.
lc_audio_rows <- function(sw, heard) {
  heard <- lc_join_number_pieces(heard)
  a <- lc_norm_words(sw$word)
  b <- lc_norm_words(heard$text)
  spans <- lc_align_words(a$tok, b$tok)
  rows <- list()
  for (k in seq_len(nrow(spans))) {
    s <- spans[k, ]
    ia <- if (s$i2 >= s$i1) s$i1:s$i2 else integer(0)
    jb <- if (s$j2 >= s$j1) s$j1:s$j2 else integer(0)
    if (identical(paste(a$tok[ia], collapse = ""), paste(b$tok[jb], collapse = ""))) next
    if (length(ia)) {
      lo <- min(a$src[ia])
      hi <- max(a$src[ia])
    } else {
      # Between two script words: after the word before the stretch.
      hi <- if (s$i1 > 1) a$src[s$i1 - 1] else 0L
      lo <- hi + 1L
    }
    at <- if (length(ia)) lo else max(1L, hi)
    issue <- if (!length(jb)) "dropped" else if (!length(ia)) "added" else "heard differently"
    if (issue == "dropped" && any(sw$last[lo:hi])) issue <- "dropped (end of slide)"
    hw <- unique(b$src[jb])
    seconds <- if (length(jb)) heard$start[b$src[s$j1]]
      else if (s$j1 > 1) heard$end[b$src[s$j1 - 1]]
      else sw$time[at]
    rows[[length(rows) + 1]] <- data.frame(
      slide = sw$slide[at], title = sw$title[at], time = lc_hms(seconds), seconds = seconds,
      issue = issue, script = lc_in_context(sw, lo, hi),
      heard = if (length(hw)) paste(heard$text[hw], collapse = " ") else "(nothing)",
      advice = lc_audio_advice[[issue]], stringsAsFactors = FALSE)
  }
  if (!length(rows)) return(lc_audio_empty())
  do.call(rbind, rows)
}

# ---- long silences ----------------------------------------------------------

# Silences of at least `min_gap` seconds in a WAV, from FFmpeg silencedetect.
lc_silences <- function(wav, min_gap, step = "audio check") {
  res <- lc_run(lc_tool("ffmpeg", step), c("-hide_banner", "-nostats", "-i", wav, "-af",
                                           paste0("silencedetect=noise=-40dB:d=", min_gap), "-f", "null", "-"),
                step = step, file = wav, timeout = 300)
  txt <- strsplit(res$stderr, "\n")[[1]]
  st <- as.numeric(sub(".*silence_start: *([0-9.]+).*", "\\1", grep("silence_start", txt, value = TRUE)))
  en <- as.numeric(sub(".*silence_end: *([0-9.]+).*", "\\1", grep("silence_end", txt, value = TRUE)))
  n <- min(length(st), length(en))
  data.frame(start = st[seq_len(n)], end = en[seq_len(n)])
}

# Silences that fall inside one slide's narration, not at a slide change or
# before the first word or after the last.
lc_gap_rows <- function(sw, sil) {
  if (!nrow(sil)) return(lc_audio_empty())
  first_time <- sw$time[c(TRUE, sw$slide[-1] != sw$slide[-nrow(sw)])]
  rows <- list()
  for (k in seq_len(nrow(sil))) {
    s <- sil$start[k]
    e <- sil$end[k]
    if (s < min(sw$time) || e > max(sw$time) + 1) next
    if (any(first_time > s - 0.5 & first_time <= e + 0.5)) next
    before <- max(c(1L, which(sw$time <= s)))
    rows[[length(rows) + 1]] <- data.frame(
      slide = sw$slide[before], title = sw$title[before], time = lc_hms(s), seconds = s,
      issue = "long gap", script = lc_in_context(sw, before + 1L, before),
      heard = sprintf("%.1f s of silence", e - s), advice = lc_audio_advice[["long gap"]],
      stringsAsFactors = FALSE)
  }
  if (!length(rows)) return(lc_audio_empty())
  do.call(rbind, rows)
}

# Sentence ends inside a slide followed by less than `min_gap` seconds of
# silence. The place comes from the recognizer's word times, matched to the
# script; the length comes from the measured silences.
lc_short_gap_rows <- function(sw, heard, sil, min_gap) {
  heard <- lc_join_number_pieces(heard)
  a <- lc_norm_words(sw$word)
  b <- lc_norm_words(heard$text)
  spans <- lc_align_words(a$tok, b$tok)
  # Which heard token each script token matched, NA inside a difference.
  to <- rep(NA_integer_, length(a$tok))
  i <- 1L
  j <- 1L
  for (k in seq_len(nrow(spans) + 1)) {
    end <- if (k <= nrow(spans)) spans$i1[k] - 1L else length(a$tok)
    if (end >= i) to[i:end] <- j + seq_len(end - i + 1L) - 1L
    if (k <= nrow(spans)) {
      i <- spans$i2[k] + 1L
      j <- spans$j2[k] + 1L
    }
  }
  ends <- which(grepl("[.?!][\"'\u201d\u2019)]*$", sw$word) & !sw$last)
  rows <- list()
  for (w in ends) {
    x <- to[which(a$src == w)]
    y <- to[which(a$src == w + 1L)]
    if (!length(x) || !length(y) || anyNA(c(x[length(x)], y[1]))) next
    t1 <- heard$end[b$src[x[length(x)]]]
    t2 <- heard$start[b$src[y[1]]]
    if (is.na(t1) || is.na(t2)) next
    near <- sil$end > t1 - 0.25 & sil$start < t2 + 0.25
    gap <- if (any(near)) max((sil$end - sil$start)[near]) else 0
    if (gap >= min_gap) next
    rows[[length(rows) + 1]] <- data.frame(
      slide = sw$slide[w], title = sw$title[w], time = lc_hms(t1), seconds = t1,
      issue = "short gap", script = lc_in_context(sw, w + 1L, w),
      heard = sprintf("%.2f s of silence", gap), advice = lc_audio_advice[["short gap"]],
      stringsAsFactors = FALSE)
  }
  if (!length(rows)) return(lc_audio_empty())
  do.call(rbind, rows)
}

# ---- the exported check ----------------------------------------------------

#' Listen to a built video for places where the voice goes wrong
#'
#' Transcribes the video's audio with a speech recognizer (Whisper, run on
#' this computer) and compares what it hears, word by word, with the script.
#' Each place where a word is dropped, a word is added, or a word is heard as
#' something else is reported with its slide and time. Those places usually
#' mean the voice swallowed a word, mumbled a join between two words, or
#' mispronounced something, so they are the places to listen to.
#'
#' The script is read from the two files the build wrote beside the video:
#' `<name>-transcript.md` (which slide each word is on) and `<name>.vtt`
#' (when it is said). Differences that are only in the writing are not
#' reported: numbers written as digits or words, contractions ("it's" and
#' "it is"), curly and straight apostrophes, capitals, hyphens and
#' punctuation. The recognizer can mishear names and jargon that the voice
#' said correctly, so treat each row as a place to listen, not as a verdict.
#' Nothing is edited.
#'
#' The first run downloads the recognizer through uv (and the model, if it
#' is not already on this computer), so it needs the internet once. It runs
#' on Apple Silicon Macs.
#'
#' @param video Path to a video made by [build_video()], with its `.vtt` and
#'   `-transcript.md` beside it.
#' @param model The Whisper model to use: a Hugging Face repository in MLX
#'   form, or a local folder holding one.
#' @param max_gap `NULL` (the default) to skip the silence check, or a number
#'   of seconds: silences at least this long inside a slide's narration are
#'   reported too. Pauses at slide changes are left out.
#' @param min_gap `NULL` (the default) to skip it, or a number of seconds:
#'   sentence ends inside a slide followed by less silence than this are
#'   reported. `0.3` finds the ones that usually sound rushed.
#' @param quiet If `TRUE`, print nothing.
#' @return Invisibly, a data frame with one row per place and columns
#'   `slide`, `title`, `time` (`m:ss`), `seconds`, `issue` (`dropped`,
#'   `dropped (end of slide)`, `added`, `heard differently`, `long gap` or
#'   `short gap`),
#'   `script` (the script words, the differing ones in brackets, with two
#'   words on each side), `heard` and `advice`.
#' @export
check_audio <- function(video, model = lc_whisper_model, max_gap = NULL, min_gap = NULL, quiet = FALSE) {
  step <- "audio check"
  if (!is.character(video) || length(video) != 1 || !file.exists(video)) {
    lc_abort(step, "The video was not found.", file = if (is.character(video)) video[1])
  }
  if (!is.null(max_gap) && (!is.numeric(max_gap) || length(max_gap) != 1 || is.na(max_gap) || max_gap <= 0)) {
    lc_abort(step, "max_gap must be NULL or a positive number of seconds.")
  }
  if (!is.null(min_gap) && (!is.numeric(min_gap) || length(min_gap) != 1 || is.na(min_gap) || min_gap <= 0)) {
    lc_abort(step, "min_gap must be NULL or a positive number of seconds.")
  }
  base <- tools::file_path_sans_ext(video)
  vtt <- paste0(base, ".vtt")
  transcript <- paste0(base, "-transcript.md")
  for (f in c(vtt, transcript)) {
    if (!file.exists(f)) {
      lc_abort(step, "The build file this check reads is missing beside the video.", file = f,
               fix = "Check a video made by build_video(), or build it again.")
    }
  }
  sw <- lc_script_words(transcript, vtt)
  wav <- tempfile("audio-check-", fileext = ".wav")
  on.exit(unlink(wav), add = TRUE)
  seconds <- lc_extract_wav(video, wav, step)
  lc_say(quiet, sprintf("Listening to %s (%s) with %s.", basename(video), lc_hms(seconds), basename(model)))
  heard <- lc_transcribe(wav, model, seconds)
  out <- lc_audio_rows(sw, heard)
  if (!is.null(max_gap)) out <- rbind(out, lc_gap_rows(sw, lc_silences(wav, max_gap, step)))
  if (!is.null(min_gap)) out <- rbind(out, lc_short_gap_rows(sw, heard, lc_silences(wav, 0.05, step), min_gap))
  out <- out[order(out$seconds), , drop = FALSE]
  rownames(out) <- NULL
  if (!quiet) lc_print_audio(out, nrow(sw))
  invisible(out)
}

lc_print_audio <- function(out, n_words) {
  if (nrow(out) == 0) {
    cli::cli_alert_success(lc_esc(sprintf("The recognizer heard all %d script words as written.", n_words)))
    return(invisible())
  }
  for (sl in unique(out$slide)) {
    rows <- out[out$slide == sl, ]
    cli::cli_h3(lc_esc(sprintf("Slide %d: %s", sl, rows$title[1])))
    for (k in seq_len(nrow(rows))) {
      cli::cli_alert_warning(lc_esc(sprintf("%s %s: %s | heard: %s", rows$time[k], rows$issue[k],
                                            rows$script[k], rows$heard[k])))
    }
  }
  counts <- table(out$issue)
  cli::cli_text("")
  cli::cli_text(lc_esc(sprintf("%d place%s to listen to on %d slide%s: %s.", nrow(out), if (nrow(out) == 1) "" else "s",
                               length(unique(out$slide)), if (length(unique(out$slide)) == 1) "" else "s",
                               paste(sprintf("%s %d", names(counts), as.integer(counts)), collapse = ", "))))
  cli::cli_text("The advice column says what to listen for. Nothing was edited.")
  invisible()
}
