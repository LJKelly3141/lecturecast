sb_lines <- function() {
  c("---", "title: \"Test board\"", "goal: \"One idea.\"", "minutes: [1, 2]",
    "terms:", "  equilibrium: \"The model\"", "---", "",
    "Intro text.", "",
    "# Hook", "",
    "## Option one {.hook option=\"A\"}", "",
    "::: sketch", "A courtroom.", ":::", "",
    "::: say", "It's important to note the equilibrium here. Hold on to that.", ":::", "",
    "## Option two {.hook option=\"B\"}", "",
    "::: mock", "### A slide", "- point", ":::", "",
    "::: say", "Short one.", ":::", "",
    "# Body", "",
    "## The model {slides=3}", "",
    "```{r}", "# ## not a heading", "x <- 1", "```", "",
    "::: {.manim file=\"scenes/a.py\" scene=\"Shift\"}", ":::", "",
    "::: steps", "- [F] one", "- [P] two", ":::", "",
    "::: move", "Slides right.", ":::", "",
    "::: say", "The equilibrium is where they meet.", "", "---", "", "Then [play: shift] it moves. [VERIFY slope]", ":::", "",
    "## Empty beat", "",
    "::: open", "- [ASK] Which hook?", ":::")
}

test_that("the storyboard parser finds sections, panels, blocks and visuals", {
  sb <- lc_sb_parse(sb_lines(), "x.qmd")
  expect_equal(sb$meta$title, "Test board")
  expect_length(sb$sections, 2)
  expect_equal(vapply(sb$panels, `[[`, "", "title"), c("Option one", "Option two", "The model", "Empty beat"))
  p3 <- sb$panels[[3]]
  expect_equal(p3$attrs$slides, "3")
  expect_equal(vapply(p3$visual, `[[`, "", "kind"), c("raw", "manim"))
  expect_true(any(grepl("# ## not a heading", p3$visual[[1]]$lines, fixed = TRUE)))
  expect_equal(p3$visual[[2]]$attrs$scene, "Shift")
  expect_equal(p3$steps, c("- [F] one", "- [P] two"))
  expect_equal(p3$move, "Slides right.")
  expect_true("hook" %in% sb$panels[[1]]$attrs$classes)
  expect_equal(sb$panels[[1]]$attrs$option, "A")
  expect_equal(sb$panels[[1]]$visual[[1]]$kind, "sketch")
  expect_equal(sb$panels[[2]]$visual[[1]]$kind, "mock")
  expect_length(sb$panels[[4]]$visual, 0)
  expect_equal(sb$open, "- [ASK] Which hook?")
  expect_true(any(grepl("Intro text", sb$intro)))
})

test_that("the parser stops on an unclosed block or chunk", {
  expect_error(lc_sb_parse(c("## A", "::: say", "words"), "x.qmd"), "never closed")
  expect_error(lc_sb_parse(c("## A", "```{r}", "x"), "x.qmd"), "never closed")
  expect_error(lc_sb_parse(c("::: say", "words", ":::"), "x.qmd"), "before the first")
})

test_that("the analysis times panels, counts one hook option, and marks problems", {
  sb <- lc_sb_parse(sb_lines(), "x.qmd")
  an <- lc_sb_analyze(sb, c(1, 2), 2.6, 30, 4)
  p <- an$panels
  expect_equal(p$slides, c(1L, 1L, 3L, 1L))
  expect_equal(p$counted, c(TRUE, FALSE, TRUE, TRUE))
  # Markers, tags and step breaks are not spoken.
  expect_equal(p$words[3], lc_sb_count_words("The equilibrium is where they meet. Then it moves."))
  expect_equal(an$total, sum(p$words[c(1, 3, 4)]) / 2.6)
  m <- an$marks
  expect_true(all(c("disclaimer", "banned phrase", "used before defined") %in% m$issue[m$panel == 1]))
  expect_true(all(c("no visual", "no narration") %in% m$issue[m$panel == 4]))
  expect_true("short video" %in% m$issue[m$panel == 0])
  expect_false("no goal" %in% m$issue)
  expect_equal(an$markers$marker, "[VERIFY slope]")
  expect_equal(an$markers$panel, 3)
  expect_equal(an$open, "- [ASK] Which hook?")
})

test_that("whole-video marks: no goal, long video, many sections, unplaced term", {
  lines <- c("---", "terms:", "  widget: \"Nowhere\"", "---",
             unlist(lapply(1:5, function(i) c(paste("#", i), paste("## Beat", i), "::: say", paste(rep("word", 200), collapse = " "), ":::"))))
  an <- lc_sb_analyze(lc_sb_parse(lines, "x.qmd"), c(NA, 2), 2.6, 1000, 4)
  issues <- an$marks$issue[an$marks$panel == 0]
  expect_true(all(c("no goal", "long video", "many sections", "term not placed") %in% issues))
})

test_that("minutes accept one or two numbers and reject nonsense", {
  expect_equal(lc_sb_minutes(NULL, "x"), c(NA, 10))
  expect_equal(lc_sb_minutes(8, "x"), c(NA, 8))
  expect_equal(lc_sb_minutes(list(5, 10), "x"), c(5, 10))
  expect_error(lc_sb_minutes(c(10, 5), "x"), "shortest and longest")
  expect_error(lc_sb_minutes(c(1, 2, 3), "x"), "shortest and longest")
})

test_that("narration marks each phrase the review found", {
  say <- "It's important to note this. Hold on to that, because it matters later. [play: go] [VERIFY x]"
  marks <- lc_lint_sentences(lc_sb_spoken(say))
  out <- paste(lc_sb_mark_say(say, marks), collapse = "\n")
  expect_match(out, "[It's important to note]{.sb-hit", fixed = TRUE)
  expect_match(out, "[Hold on to that]{.sb-hit", fixed = TRUE)
  expect_match(out, "[it matters later]{.sb-hit", fixed = TRUE)
  expect_match(out, "{.sb-play}", fixed = TRUE)
  expect_match(out, "[VERIFY x]{.sb-marker}", fixed = TRUE)
})

test_that("heading attributes are read", {
  h <- lc_sb_heading("Two titles {#p2 .hook option=\"A\" slides=2}")
  expect_equal(h$text, "Two titles")
  expect_equal(h$attrs$id, "p2")
  expect_equal(h$attrs$classes, "hook")
  expect_equal(h$attrs$option, "A")
  expect_equal(h$attrs$slides, "2")
  expect_equal(lc_sb_heading("Plain")$text, "Plain")
})

test_that("use_storyboard writes a starter and never overwrites", {
  dir <- withr::local_tempdir()
  f <- file.path(dir, "storyboard.qmd")
  use_storyboard(f, title = "My \"talk\"", quiet = TRUE)
  expect_true(file.exists(f))
  expect_true(any(grepl("title: \"My \\\"talk\\\"\"", readLines(f), fixed = TRUE)))
  writeLines("mine", f)
  use_storyboard(f, quiet = TRUE)
  expect_equal(readLines(f), "mine")
  sb <- lc_sb_parse(readLines(system.file("storyboard", "template.qmd", package = "lecturecast")), "t.qmd")
  expect_gte(length(sb$panels), 3)
})

test_that("storyboard() renders a board and keeps the previous one", {
  skip_on_cran()
  skip_if_not(nzchar(Sys.which("quarto")), "quarto not installed")
  dir <- withr::local_tempdir()
  f <- file.path(dir, "storyboard.qmd")
  use_storyboard(f, quiet = TRUE)
  r <- storyboard(f, open = FALSE, quiet = TRUE)
  expect_true(file.exists(r$html))
  html <- paste(readLines(r$html, warn = FALSE), collapse = "\n")
  expect_match(html, "sb-panel")
  expect_match(html, "Hook options")
  expect_equal(nrow(r$panels), 3)
  storyboard(f, open = FALSE, quiet = TRUE)
  expect_true(file.exists(file.path(dir, "storyboard-rev1.html")))
})

test_that("pauses count toward a panel's time, not its words, and are shown and checked", {
  board <- function(say) {
    sb <- lc_sb_parse(c("---", "title: \"T\"", "goal: \"G\"", "---", "", "# S", "", "## One", "", "::: sketch", "A.", ":::", "",
                        "::: say", say, ":::"), "x.qmd")
    lc_sb_analyze(sb, c(NA, NA), 2.6, 30, 4)
  }
  without <- board("Which one is typical? The median is.")
  with <- board("Which one is typical? [pause: 0.7] The median is.")
  expect_equal(with$panels$words, without$panels$words)
  expect_equal(with$panels$seconds - without$panels$seconds, 0.7, tolerance = 0.11)
  expect_true("question without a pause" %in% without$marks$issue)
  expect_false("question without a pause" %in% with$marks$issue)
  shown <- lc_sb_mark_say("Which? [pause: 0.7] That. [pause] Yes.", without$marks[0, ])
  expect_match(shown, "[pause 0.7]{.sb-play}", fixed = TRUE)
  expect_false(grepl("[pause:", shown, fixed = TRUE))
})
