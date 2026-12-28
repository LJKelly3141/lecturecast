# Notes that read badly aloud. The checks only report; nothing is edited,
# since the instructor approves every word that is voiced.

lc_lint_rules <- list(
  symbol = list(
    pattern = "(*UTF8)[%&=+<>#~\\x{00d7}\\x{00f7}\\x{2248}\\x{2260}\\x{2264}\\x{2265}\\x{2190}-\\x{21ff}\\x{2070}-\\x{209f}\\x{00b2}\\x{00b3}\\x{00b9}]|(?<=\\w)/(?=\\w)",
    advice = "Write the symbol as the words you would say (\"percent\", \"and\", \"equals\", \"A D one\")."
  ),
  abbreviation = list(
    pattern = "(?i)\\b(e\\.g|i\\.e|etc|vs|cf|approx|w/o?|aka)(\\.|\\b)",
    advice = "Say it in full: \"for example\", \"that is\", \"and so on\", \"versus\"."
  ),
  link = list(
    pattern = "(?i)\\bhttps?://|\\bwww\\.",
    advice = "A web address is hard to hear. Name the page and put the link on the slide or in the course site."
  ),
  room = list(
    pattern = "(?i)\\b(the room|in class|today in class|on the board|whiteboard|raise your hands?|your neighbou?r|the person next to you|pass (it|these) around|hand(ed)? out|click|clicking|press|tap)\\b",
    advice = "This was written for the live room. In the video nobody can click or talk to a neighbor, and the chart plays by itself."
  ),
  # Logan, 2026-12-05: never "hold on to that, because it matters later", or
  # variants of it.
  `banned phrase` = list(
    pattern = "(*UTF8)(?i)\\b(hold on ?to (this|that|it)|keep (this|that|it) in mind|(this|that|it)(['\\x{2019}]ll| will| is going to)? (matters?|be important|is important) later)\\b",
    advice = "Cut it. Asking the listener to hold on to something for later adds words and no information. When the idea is needed, say why it matters there."
  ),
  # Rules from Wikipedia:Signs of AI writing (WikiProject AI Cleanup, read
  # 2026-12-05); see project/plans/2026-12-05-ai-tells-proposal.md. Word lists
  # are the page's, by model era (GPT-4, GPT-4o, GPT-5).
  `ai vocabulary` = list(
    pattern = "(?i)\\b(additionally|boasts|bolster(s|ed)?|crucial|delv(e|es|ed|ing)|emphasizing|enduring|garner(s|ed)?|intricate|intricacies|interplay|landscape|meticulous(ly)?|pivotal|underscor(e|es|ed|ing)|tapestry|testament|valuable|vibrant|align(s)? with|enhanc(e|es|ed|ing)|fostering|highlighting|showcasing)\\b",
    advice = "A word chatbots overuse; listeners now hear it as machine-written. Use the plain word you would say in class."
  ),
  `not x but y` = list(
    pattern = "(*UTF8)(?i)\\bnot only\\b(?=.*\\bbut\\b)|\\bit(['\\x{2019}]s| is) not\\b(?=[^.;]*[,;]\\s*it(['\\x{2019}]s| is)\\b)|\\bisn['\\x{2019}]t\\b(?=[^.;]*[,;]\\s*it(['\\x{2019}]s| is)\\b)|\\bno \\w+, no \\w+(?=,? just\\b)|\\brather than\\b",
    advice = "Say what it is. Name both sides only when the contrast is the point, and then say how each works."
  ),
  `empty significance` = list(
    pattern = "(?i)\\b(serves? as|stands? as|functions? as|operates? as|represents? a|marks? an? (turning point|shift|milestone|new era|major|significant|pivotal)|valuable insights?|resonates? with|plays? an? (crucial|pivotal|key|vital|significant) role)\\b|,\\s*(highlighting|underscoring|emphasizing|reflecting|symbolizing|contributing to|fostering|ensuring|encompassing|enhancing)\\b",
    advice = "Use \"is\". Cut a trailing clause that only says something matters; show why it matters with the example."
  ),
  summary = list(
    pattern = "(?i)\\b(in summary|in conclusion|to sum up|to summarize)\\b|^\\W*overall,",
    advice = "A sentence that restates the one before it adds time and nothing new. Keep one recap, at the end, if the video needs it."
  ),
  disclaimer = list(
    pattern = "(*UTF8)(?i)\\bit(['\\x{2019}]s| is) (important to note|important to remember|worth noting|worth mentioning|crucial to)\\b",
    advice = "Make the point directly."
  ),
  `vague attribution` = list(
    pattern = "(?i)\\b((some )?(experts|critics|observers|scholars|economists|researchers) (argue|say|agree|believe|have (cited|noted|argued))|industry reports|studies (show|suggest|have shown)|research (shows|suggests))\\b",
    advice = "Name who said it, or drop the attribution and state the fact."
  ),
  `chatbot talk` = list(
    pattern = "(?i)\\b(i hope this helps|certainly!|of course!|absolutely!|great question|let me know|would you like|here is a (revised|rewritten|draft|summary|version|script))",
    advice = "Text from a chatbot reply, not narration. Delete it."
  ),
  promotional = list(
    pattern = "(?i)\\b(boasts an?|profound|exemplif(y|ies|ied)|commitment to|nestled|in the heart of|groundbreaking|renowned|diverse array|rich (history|heritage|tradition|culture|tapestry)|natural beauty)\\b",
    advice = "This sells instead of explains. Describe what happens."
  ),
  `stock ending` = list(
    pattern = "(?i)\\b(despite (these|those|the|its|their) (\\w+ )?challenges|faces? (several |many |significant |numerous )?challenges|future (outlook|prospects))\\b",
    advice = "A formula ending. Replace it with the one idea the listener should leave with."
  )
)

# Economics and statistics abbreviations a voice reads as a word or as
# letters, with what to say instead. Matched as capitalized here, whole
# words only, with an optional plural "s". Abbreviations people say as
# letters (GDP, CPI, Fed) are left alone.
lc_spoken_forms <- c(
  # Macroeconomics
  AD = "aggregate demand", AS = "aggregate supply",
  SRAS = "short-run aggregate supply", LRAS = "long-run aggregate supply",
  MPC = "marginal propensity to consume", MPS = "marginal propensity to save",
  MPI = "marginal propensity to import",
  NX = "net exports", NNP = "net national product",
  NAIRU = "the non-accelerating inflation rate of unemployment",
  FOMC = "the Federal Open Market Committee",
  # Microeconomics
  PPF = "production possibilities frontier", PPC = "production possibilities curve",
  MC = "marginal cost", MR = "marginal revenue", MB = "marginal benefit", MU = "marginal utility",
  TC = "total cost", TR = "total revenue", FC = "fixed cost", VC = "variable cost",
  ATC = "average total cost", AVC = "average variable cost", AFC = "average fixed cost",
  MPL = "marginal product of labor", MRP = "marginal revenue product",
  MRS = "marginal rate of substitution", DWL = "deadweight loss",
  # Statistics
  SD = "standard deviation", SE = "standard error", CI = "confidence interval",
  df = "degrees of freedom", OLS = "ordinary least squares",
  MLE = "maximum likelihood estimate", IID = "independent and identically distributed",
  CDF = "cumulative distribution function", SSE = "sum of squared errors",
  SSR = "sum of squared residuals", SST = "total sum of squares",
  MSE = "mean squared error", RMSE = "root mean squared error",
  ANOVA = "analysis of variance", H0 = "the null hypothesis", H1 = "the alternative hypothesis"
)

lc_spoken_pattern <- function() {
  keys <- names(lc_spoken_forms)[order(-nchar(names(lc_spoken_forms)))]
  paste0("(?<![\\w.])(", paste(keys, collapse = "|"), ")s?(?![\\w])")
}

# Where the picture changes in a slide's notes, as character positions in
# `text`: each fragment step (a --- line) and the first quote of each chart
# button label. Returns the positions, the button labels quoted and those
# never quoted.
lc_visual_changes <- function(text, buttons, n_fragments = 0L) {
  at <- integer(0)
  sep <- gregexpr("\n\\s*(---|\\|)\\s*\n", text, perl = TRUE)[[1]]
  kind <- character(0)
  if (n_fragments > 0 && sep[1] > 0) {
    at <- c(at, as.integer(sep))
    kind <- c(kind, rep("fragment", length(sep)))
  }
  labels <- if (is.null(buttons) || !is.data.frame(buttons)) character(0) else buttons$label
  keys <- lc_label_key(labels)
  quoted <- character(0)
  unknown <- character(0)
  tg <- gregexpr(lc_tag_regex, enc2utf8(text), perl = TRUE)[[1]]
  if (tg[1] > 0) {
    # Tags mark the changes exactly; quotes are then ordinary text.
    tl <- trimws(sub(lc_tag_regex, "\\1", regmatches(enc2utf8(text), list(tg))[[1]], perl = TRUE))
    at <- c(at, as.integer(tg))
    kind <- c(kind, rep("button", length(tg)))
    tk <- lc_label_key(tl)
    quoted <- unique(tk[tk %in% keys])
    unknown <- unique(tl[!tk %in% keys])
  } else if (length(keys)) {
    m <- gregexpr("(*UTF8)[\"\\x{201c}]([^\"\\x{201c}\\x{201d}]+)[\"\\x{201d}]", enc2utf8(text), perl = TRUE)[[1]]
    if (m[1] > 0) {
      ph <- regmatches(enc2utf8(text), list(m))[[1]]
      k <- lc_label_key(sub("^.", "", sub(".$", "", ph)))
      hit <- k %in% keys & !duplicated(k)
      at <- c(at, as.integer(m)[hit])
      kind <- c(kind, rep("button", sum(hit)))
      quoted <- unique(k[hit])
    }
  }
  # The first button of each menu shows the chart's starting state, which is
  # already on screen, so it need not be cued.
  playable <- if (length(labels)) buttons$button > 0 else logical(0)
  o <- order(at)
  list(at = at[o], kind = kind[o], uncued = unique(labels[playable & !keys %in% quoted]), unknown = unknown)
}

# Content words said at the end of one sentence and again at the start of
# the next. Words of four letters or more, apart from common function words
# and the slide title's own words (a slide about sticky wages may say
# "wages" often), are compared by a rough stem, so "course" and "courses"
# match.
lc_repeat_stop <- c(
  "about", "after", "again", "also", "back", "because", "been", "before", "being", "both", "come", "could",
  "does", "doing", "done", "down", "each", "even", "every", "first", "from", "going", "good", "have", "here",
  "into", "just", "know", "like", "look", "make", "many", "more", "most", "much", "must", "next", "only",
  "other", "over", "same", "says", "should", "show", "shows", "some", "still", "such", "take", "than", "that",
  "that's", "their", "them", "then", "there", "there's", "these", "they", "they're", "thing", "things", "this",
  "those", "through", "time", "under", "very", "want", "well", "were", "what", "what's", "when", "where",
  "which", "while", "will", "with", "would", "your", "you're", "you'll", "you've", "it's", "here's", "let's"
)

lc_stem <- function(w) {
  w <- sub("'s$", "", w)
  w <- sub("ies$", "y", w)
  w <- ifelse(grepl("ss$", w), w, sub("s$", "", w))
  w <- ifelse(nchar(w) >= 6, sub("(ing|ed)$", "", w), w)
  w
}

# Every word of a sentence, and which are content words (with their stems).
lc_words <- function(x) {
  x <- gsub("[\u2018\u2019]", "'", tolower(x))
  w <- regmatches(x, gregexpr("[a-z0-9]+('[a-z]+)?", x))[[1]]
  content <- nchar(w) >= 4 & !w %in% lc_repeat_stop & !grepl("^[0-9]", w)
  data.frame(word = w, stem = lc_stem(w), content = content, stringsAsFactors = FALSE)
}

lc_content_stems <- function(x) {
  w <- lc_words(x)
  stats::setNames(w$stem[w$content], w$word[w$content])
}

# A repeat the ear catches: the same content word close on both sides of the
# sentence break, fewer than `gap` words apart (as in "...this course. In this course").
lc_repeated_words <- function(prev, cur, title = "", gap = 5) {
  a <- lc_words(prev)
  b <- lc_words(cur)
  skip <- lc_content_stems(title)
  a$dist <- nrow(a) - seq_len(nrow(a))
  b$dist <- seq_len(nrow(b)) - 1
  hits <- character(0)
  for (k in which(b$content & !b$stem %in% skip)) {
    m <- which(a$content & a$stem == b$stem[k])
    if (length(m) && min(a$dist[m]) + b$dist[k] < gap) hits <- c(hits, b$word[k])
  }
  unique(hits)
}

# Number words come back in spoken numbers ("twenty-two point three to
# thirty-six point four"), so they never count as repeats in one sentence.
lc_number_words <- c(
  "zero", "three", "seven", "eight", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen",
  "seventeen", "eighteen", "nineteen", "twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty",
  "ninety", "hundred", "thousand", "million", "billion", "trillion", "point", "percent", "half", "halves",
  "quarter", "third", "fourth", "fifth", "tenth", "minus", "times"
)

# A content word of five letters or more said twice in one sentence (as in
# "counts each bin, and draws the counts"), compared by stem. Quoted text,
# such as a button or book title, is left out.
lc_repeated_within <- function(sentence) {
  x <- gsub("\"[^\"]*\"|\u201c[^\u201d]*\u201d", " ", sentence)
  w <- lc_words(x)
  w <- w[w$content & nchar(sub("'s$", "", w$word)) >= 5 & !w$stem %in% lc_stem(lc_number_words), ]
  unique(w$word[duplicated(w$stem)])
}

# Stretches of narration with nothing changing on screen, one per gap
# between changes: words, the text that starts it, and which change it
# follows (0 for the start of the slide, k for the k-th change).
lc_still_stretches <- function(text, at) {
  cuts <- c(1L, at, nchar(text) + 1L)
  out <- lapply(seq_len(length(cuts) - 1), function(k) {
    piece <- substr(text, cuts[k], cuts[k + 1] - 1)
    piece <- gsub(lc_tag_regex, " ", piece, perl = TRUE)
    piece <- trimws(gsub("(^|\n)\\s*(---|\\|)\\s*(\n|$)", " ", piece, perl = TRUE))
    n <- if (nzchar(piece)) length(strsplit(piece, "\\s+")[[1]]) else 0
    data.frame(words = n, start = piece, after = k - 1L, stringsAsFactors = FALSE)
  })
  do.call(rbind, out)
}

# Words a fragment shows that the narration says before the fragment
# appears (Mayer's temporal contiguity: words and picture together). A
# word counts only if it is five letters or more, and is not already on
# screen: not in the title, the slide's other text, or an earlier fragment.
# `steps` is the notes split at fragment breaks, so steps[k + 1] is spoken
# with fragment k. A word said again in fragment k's own narration is not
# counted. One hit per fragment, at the first sentence that says it.
lc_talking_ahead <- function(steps, ftext, screen, title) {
  n <- length(ftext)
  if (n == 0 || length(steps) != n + 1) return(list())
  stems_of <- function(x) {
    w <- lc_words(paste(x, collapse = " "))
    unique(w$stem[w$content & nchar(w$word) >= 5])
  }
  shown <- stems_of(c(title, if (!is.null(screen) && nrow(screen)) screen$text[!screen$fragment]))
  hits <- list()
  for (k in seq_len(n)) {
    new <- setdiff(stems_of(ftext[k]), shown)
    shown <- union(shown, stems_of(ftext[k]))
    # Words the narration says again when the fragment appears are a preview
    # followed by the real moment, which is fine.
    w_own <- lc_words(steps[k + 1])
    new <- setdiff(new, w_own$stem[w_own$content])
    if (!length(new)) next
    for (sent in unlist(lapply(steps[seq_len(k)], lc_sentences))) {
      w <- lc_words(sent)
      said <- unique(w$word[w$content & w$stem %in% new])
      if (length(said)) {
        hits[[length(hits) + 1]] <- list(words = said, sentence = sent, step = k)
        break
      }
    }
  }
  hits
}

# Slide text of eight words or more that the narration says word for word
# (Mayer's redundancy principle).
lc_read_aloud <- function(screen, text, min_words = 8) {
  if (is.null(screen) || !nrow(screen)) return(list())
  said <- paste0(" ", paste(lc_words(text)$word, collapse = " "), " ")
  hits <- list()
  for (t in unique(screen$text)) {
    w <- lc_words(t)$word
    if (length(w) >= min_words && grepl(paste0(" ", paste(w, collapse = " "), " "), said, fixed = TRUE)) {
      hits[[length(hits) + 1]] <- list(words = length(w), text = t)
    }
  }
  hits
}

# The deck's `goal:` line from a .qmd's front matter, or "" if it has none.
lc_deck_goal <- function(qmd) {
  lines <- readLines(qmd, warn = FALSE, encoding = "UTF-8")
  if (!length(lines) || trimws(lines[1]) != "---") return("")
  end <- which(trimws(lines[-1]) %in% c("---", "..."))[1]
  if (is.na(end)) return("")
  meta <- tryCatch(yaml::yaml.load(paste(lines[2:end], collapse = "\n")), error = function(e) NULL)
  g <- if (is.list(meta)) meta$goal else NULL
  if (is.character(g) && length(g) == 1) trimws(g) else ""
}

# Whole-video checks: one learning goal, and a length and number of
# sections that one goal can carry. Rows use slide 0.
lc_lint_video <- function(slides, goal = NA_character_, max_minutes = 10, max_sections = 4,
                          words_per_second = 2.6) {
  rows <- list()
  add <- function(issue, found, advice) {
    rows[[length(rows) + 1]] <<- data.frame(slide = 0L, title = "Whole video", issue = issue, found = found,
                                            sentence = "", advice = advice, stringsAsFactors = FALSE)
  }
  if (!is.na(goal) && !nzchar(goal)) {
    add("no goal", "no goal: line",
        "Name the one thing the viewer should leave with: add goal: \"...\" to the deck's front matter. The review prints it first, so every pass starts from it.")
  }
  notes <- lc_strip_pauses(gsub(lc_tag_regex, " ", paste(slides$notes, collapse = " "), perl = TRUE))
  words <- length(lc_words(notes)$word)
  mins <- words / words_per_second / 60
  if (mins > max_minutes) {
    add("long video", sprintf("about %d minutes", round(mins)),
        sprintf("One video, one goal. Past about %d minutes, check whether this is two videos.", max_minutes))
  }
  n_sec <- if ("section" %in% names(slides)) sum(slides$section) else 0L
  if (n_sec > max_sections) {
    add("many sections", sprintf("%d sections", n_sec),
        "Two or three points serve one goal. Check whether some sections belong in another video.")
  }
  if (!length(rows)) return(NULL)
  do.call(rbind, rows)
}

# One row per issue in a set of slides from lc_read_slides(). `max_still` is
# the longest the picture may sit unchanged, in seconds, estimated at
# `words_per_second` (Edge voices speak at roughly 2.6).
# The checks that look at one sentence at a time: the pattern rules, the
# abbreviations to say in full, and long sentences. Used on a deck's notes
# and on a storyboard's narration.
lc_lint_sentences <- function(text, max_words = 30) {
  rows <- list()
  add <- function(issue, found, sent, advice) {
    rows[[length(rows) + 1]] <<- data.frame(issue = issue, found = found, sentence = sent, advice = advice,
                                            stringsAsFactors = FALSE)
  }
  for (sent in lc_sentences(text)) {
    for (issue in names(lc_lint_rules)) {
      r <- lc_lint_rules[[issue]]
      m <- regmatches(sent, gregexpr(r$pattern, sent, perl = TRUE))[[1]]
      if (length(m)) add(issue, paste(unique(m), collapse = " "), sent, r$advice)
    }
    m <- regmatches(sent, gregexpr(lc_spoken_pattern(), sent, perl = TRUE))[[1]]
    if (length(m)) {
      keys <- unique(sub("s$", "", m))
      say <- paste(sprintf("%s as \"%s\"", keys, lc_spoken_forms[keys]), collapse = "; ")
      add("acronym", paste(keys, collapse = " "), sent,
          paste0("The voice reads these as a word or as letters. Say ", say,
                 ". If one is inside a quoted button name, leave the quote as it is."))
    }
    n <- length(strsplit(trimws(sent), "\\s+")[[1]])
    if (n > max_words) {
      add("long sentence", sprintf("%d words", n), sent,
          "Listeners cannot reread. Split it so each sentence carries one idea.")
    }
  }
  if (length(rows) == 0) {
    return(data.frame(issue = character(0), found = character(0), sentence = character(0), advice = character(0),
                      stringsAsFactors = FALSE))
  }
  do.call(rbind, rows)
}

lc_lint_slides <- function(slides, max_words = 30, max_still = 30, words_per_second = 2.6, repeat_gap = 5) {
  rows <- list()
  add <- function(s, issue, found, sentence, advice) {
    rows[[length(rows) + 1]] <<- data.frame(slide = s$index, title = lc_title(s), issue = issue,
                                            found = found, sentence = sentence, advice = advice,
                                            stringsAsFactors = FALSE)
  }
  for (i in seq_len(nrow(slides))) {
    s <- slides[i, ]
    buttons <- if ("buttons" %in% names(slides)) slides$buttons[[i]] else NULL
    if (!nzchar(s$notes)) {
      where <- if (s$index == 1) {
        "Give the title slide a short spoken intro: in the deck's YAML, add title-slide-attributes: with data-notes: \"...\"."
      } else {
        "Add ::: notes, even a one-sentence transition, so the video never sits silent."
      }
      add(s, "dead air", if (is.na(s$silent)) "no notes" else sprintf("silent %g s", s$silent), "",
          paste("Nothing is said while this slide shows.", where))
      next
    }
    for (step_text in strsplit(paste0("\n", s$notes, "\n"), "\n\\s*(---|\\|)\\s*\n")[[1]]) {
      pz <- lc_pause_issues(step_text)
      for (k in seq_len(nrow(pz))) add(s, pz$issue[k], pz$found[k], pz$sentence[k], pz$advice[k])
    }
    raw <- paste0("\n", lc_strip_pauses(s$notes), "\n")
    ch <- lc_visual_changes(raw, buttons, s$n_fragments)
    # Scene slides: tags name sections lint cannot see, and the motion is
    # inside the scene. The build reports their timing instead.
    scene <- "manim" %in% names(slides) && length(slides$manim[[i]]) > 0
    if (!scene && length(ch$unknown)) {
      add(s, "unknown tag", paste(sprintf("[play: %s]", ch$unknown), collapse = " "), "",
          "No chart button on this slide has that label, so the build will stop. Use a label exactly as the button shows it.")
    }
    if (length(ch$uncued)) {
      add(s, "animation not cued", paste(sprintf("\"%s\"", ch$uncued), collapse = " "), "",
          "The chart has buttons the narration never plays. Put [play: label] in the notes at the moment each should play.")
    }
    st <- lc_still_stretches(raw, ch$at)
    st$secs <- st$words / words_per_second
    st$after_button <- st$after > 0 & ch$kind[pmax(st$after, 1)] == "button"
    for (k in which(!scene & st$after_button & st$secs > max_still)) {
      add(s, "static after animation", sprintf("about %d s unchanged", round(st$secs[k])), lc_sentences(st$start[k])[1],
          paste0("The narration walks through what the animation showed while the chart sits at its end. ",
                 "Give the chart a button for each step that jumps to that step's state, and put [play: label] where each step is discussed, ",
                 "so the whole plays first and then each step is shown again as it is explained."))
    }
    other <- st[!st$after_button, ]
    if (!scene && nrow(other) && max(other$secs) > max_still) {
      k <- which.max(other$secs)
      add(s, "static slide", sprintf("about %d s unchanged", round(other$secs[k])), lc_sentences(other$start[k])[1],
          paste0("Show, don't just tell. Reveal the points as they are spoken (fragments, with --- between their notes), ",
                 "play a chart step with a [play: label] tag, or split the slide."))
    }
    text <- gsub("\n\\s*(---|\\|)\\s*\n", "\n\n", gsub(lc_tag_regex, "", raw, perl = TRUE))
    # Repeats count within a fragment step; a new step is a new moment.
    steps <- strsplit(gsub(lc_tag_regex, "", raw, perl = TRUE), "\n\\s*(---|\\|)\\s*\n")[[1]]
    screen <- if ("screen" %in% names(slides)) slides$screen[[i]] else NULL
    ftext <- if ("fragment_text" %in% names(slides)) slides$fragment_text[[i]] else character(0)
    for (h in lc_talking_ahead(steps, ftext, screen, s$title)) {
      add(s, "ahead of the picture", paste(h$words, collapse = " "), h$sentence,
          paste0("This is said before it appears on screen (it shows at step ", h$step, "). ",
                 "Move the sentence after that step's --- break, so the words and the picture arrive together."))
    }
    for (h in lc_read_aloud(screen, text)) {
      add(s, "reading the slide", sprintf("%d words", h$words), h$text,
          "The voice reads this slide text word for word, and listeners learn less from the same words heard and read. Shorten the slide text to a label, or say it differently.")
    }
    for (step_text in if (repeat_gap > 0) steps else character(0)) {
      st_sents <- lc_sentences(step_text)
      for (sent in st_sents) {
        rep_words <- lc_repeated_within(sent)
        if (length(rep_words)) {
          add(s, "repetition", paste(rep_words, collapse = " "), sent,
              "The listener hears this word twice in one sentence. Use a pronoun or a different word, or rephrase. A deliberate parallel can stay.")
        }
      }
      for (k in seq_along(st_sents)[-1]) {
        rep_words <- lc_repeated_words(st_sents[k - 1], st_sents[k], s$title, repeat_gap)
        if (length(rep_words)) {
          add(s, "repetition", paste(rep_words, collapse = " "), st_sents[k],
              "The listener hears this twice in a row. Drop the repeat, or use a pronoun or a different word.")
        }
      }
    }
    hits <- lc_lint_sentences(text, max_words)
    for (k in seq_len(nrow(hits))) add(s, hits$issue[k], hits$found[k], hits$sentence[k], hits$advice[k])
  }
  if (length(rows) == 0) {
    return(data.frame(slide = integer(0), title = character(0), issue = character(0), found = character(0),
                      sentence = character(0), advice = character(0), stringsAsFactors = FALSE))
  }
  do.call(rbind, rows)
}

#' Find speaker notes that will read badly aloud
#'
#' Reads the rendered deck's speaker notes and reports what a listener will
#' stumble on: symbols and subscripts, abbreviations such as "e.g.", web
#' addresses, economics and statistics abbreviations such as "SRAS" (with
#' the words to say instead), phrases written for the live room ("the room
#' can see", "click"), banned phrases ("hold on to that, because it matters
#' later" and its variants), phrasing that marks a script as machine-written
#' (overused words such as "delve" and "pivotal", "not only ... but",
#' "serves as", "in conclusion", "it's important to note", "experts argue",
#' leftover chatbot replies, promotional words, and the "despite these
#' challenges" ending), long sentences, a content word repeated across a
#' sentence break ("...this course. In this course...") or within one
#' sentence ("counts each bin, and draws the counts"), and the pacing of the picture: slides
#' with no narration (dead air), chart buttons the notes never play,
#' stretches of narration over a slide that does not change, and narration
#' that walks through an animation's steps after it has finished playing.
#' It also checks that words and picture arrive together: narration that
#' names what a fragment shows before the fragment appears, and slide text
#' of eight words or more that the voice reads word for word. Pauses are
#' checked too: a question answered with no pause after it, a `[pause]` tag
#' that splits a phrase, and one with no usable length. Nothing is changed; edit the notes in the
#' deck's source and render it again. See
#' `vignette("narration", package = "lecturecast")` for the reasoning.
#'
#' @param deck Path to the deck's `.qmd`, or to its rendered reveal.js `.html`.
#'   A `.qmd` is mapped to its render using the project's `_quarto.yml`;
#'   lecturecast never renders, so a missing or out-of-date render stops.
#' @param max_words Sentences longer than this many words are reported.
#' @param max_still Report a slide when its picture would sit unchanged for
#'   longer than this many seconds of narration, estimated from the word
#'   count. Fragment steps and cued chart buttons count as changes.
#' @param repeat_gap Report a content word said at the end of one sentence
#'   and again at the start of the next, fewer than this many words apart
#'   across the break ("...this course. In this course..."). Words in the
#'   slide's title are left out. A content word of five letters or more said
#'   twice in one sentence is reported too, apart from number words
#'   ("twenty", "point") and quoted text. `0` turns both checks off.
#' @param max_minutes,max_sections Whole-video checks, for one learning goal
#'   per video: a note when the narration runs longer than about this many
#'   minutes, or the deck has more than this many sections (level-one
#'   headings). When `deck` is a `.qmd`, a missing `goal:` line in its front
#'   matter is noted too, and a present one is printed at the top.
#' @param quiet If `TRUE`, print nothing.
#' @return Invisibly, a data frame with one row per issue and columns `slide`,
#'   `title`, `issue`, `found`, `sentence` and `advice`.
#' @export
lint_notes <- function(deck, max_words = 30, max_still = 30, repeat_gap = 5, max_minutes = 10,
                       max_sections = 4, quiet = FALSE) {
  goal <- if (is.character(deck) && length(deck) == 1 && grepl("\\.qmd$", deck, ignore.case = TRUE) &&
              file.exists(deck)) lc_deck_goal(deck) else NA_character_
  deck <- lc_check_deck(deck)
  for (a in list(list(max_minutes, "max_minutes"), list(max_sections, "max_sections"))) {
    if (!is.numeric(a[[1]]) || length(a[[1]]) != 1 || is.na(a[[1]]) || a[[1]] <= 0) {
      lc_abort("lint notes", paste(a[[2]], "must be a positive number."))
    }
  }
  if (!is.numeric(max_words) || length(max_words) != 1 || is.na(max_words) || max_words < 1) {
    lc_abort("lint notes", "max_words must be a positive number.")
  }
  if (!is.numeric(max_still) || length(max_still) != 1 || is.na(max_still) || max_still <= 0) {
    lc_abort("lint notes", "max_still must be a positive number of seconds.")
  }
  if (!is.numeric(repeat_gap) || length(repeat_gap) != 1 || is.na(repeat_gap) || repeat_gap < 0) {
    lc_abort("lint notes", "repeat_gap must be a number of words (0 turns the check off).")
  }
  b <- lc_open_deck(deck, 1280L, 720L)
  on.exit(try(b$close(), silent = TRUE), add = TRUE)
  slides <- lc_read_slides(b, deck)
  out <- lc_lint_slides(slides, max_words, max_still, repeat_gap = repeat_gap)
  out <- rbind(lc_lint_video(slides, goal, max_minutes, max_sections), out)
  attr(out, "goal") <- goal
  if (!quiet) {
    if (!is.na(goal) && nzchar(goal)) cli::cli_alert_info(lc_esc(paste("Goal:", goal)))
    lc_print_lint(out)
  }
  invisible(out)
}

lc_print_lint <- function(out) {
  if (nrow(out) == 0) {
    cli::cli_alert_success("No notes found that read badly aloud.")
    return(invisible())
  }
  for (sl in unique(out$slide)) {
    rows <- out[out$slide == sl, ]
    cli::cli_h3(lc_esc(if (sl == 0) "Whole video" else sprintf("Slide %d: %s", sl, rows$title[1])))
    for (k in seq_len(nrow(rows))) {
      cli::cli_alert_warning(lc_esc(sprintf("%s (%s): %s", rows$issue[k], rows$found[k], rows$sentence[k])))
    }
  }
  counts <- table(out$issue)
  cli::cli_text("")
  cli::cli_text(lc_esc(sprintf("%d issue%s on %d slide%s: %s.", nrow(out), if (nrow(out) == 1) "" else "s",
                               length(unique(out$slide)), if (length(unique(out$slide)) == 1) "" else "s",
                               paste(sprintf("%s %d", names(counts), as.integer(counts)), collapse = ", "))))
  cli::cli_text("The advice column says what to change. Nothing was edited.")
  invisible()
}
