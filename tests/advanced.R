# Lightweight tests for aggregate metrics, search decisions and the release snapshot.
source("R/evaluation.R")
source("R/diagnostics.R")
source("R/tuning.R")
source("R/exploration.R")
library(data.table)
near <- function(x, y) isTRUE(all.equal(unname(x), unname(y), tolerance = 1e-8))
read_result <- function(dir, name) read.csv(file.path("results", dir, paste0(name, ".csv")))

# Equal scores must enter together. Reordering tied rows preserves the metrics.
y <- c(1, 0, 1, 0)
score <- c(.9, .9, .6, .1)
d <- diagnostics(y, score, "example")
rev_d <- diagnostics(rev(y), rev(score), "example")
stopifnot(near(d$performance$roc_auc, .625),
          near(d$performance$average_precision, .5 * .5 + .5 * 2/3),
          near(d$performance$brier, mean((y - score)^2)),
          near(d$performance$log_loss, -mean(log(c(.9, .1, .6, .9)))),
          identical(d$capacity, rev_d$capacity), identical(d$curves, rev_d$curves),
          d$capacity$selected[1] == 2, sum(d$calibration$rows) == 4)
constant <- diagnostics(y, rep(.5, 4), "constant")
stopifnot(near(constant$performance$roc_auc, .5),
          near(constant$performance$average_precision, .5),
          nrow(constant$calibration) == 1, all(constant$capacity$lift == 1))
perfect <- diagnostics(y, y, "perfect")
stopifnot(near(perfect$performance$roc_auc, 1), near(perfect$performance$brier, 0),
          is.finite(perfect$performance$log_loss))
cats <- category_summary(c("A", "A", "A", "B", NA), c(1, 1, 0, 1, 0), "sample", 2)
stopifnot(cats[group == "Other / rare", rows] == 2, near(cats[group == "A", rate], 2/3))

# Recompute the adaptive choices without training any models.
grid <- candidates()
trials <- read_result("tuning", "trials")
learning <- read_result("tuning", "learning")
stopifnot(nrow(grid) == 192, all(grid$num_leaves <= 2^grid$max_depth),
          nrow(trials) == 9, !anyDuplicated(trials$candidate))
for (i in seq_len(nrow(trials))) {
  row <- trials[i, ]
  path <- subset(learning, trial == i)
  stopifnot(identical(path$round, seq_len(row$evaluated)),
            near(row$auc, max(path$inner_auc)), which.max(path$inner_auc) == row$best_round,
            near(unlist(grid[row$candidate, ]), unlist(row[names(grid)])))
  if (i > 5) {
    previous <- trials[seq_len(i - 1), ]
    ei <- expected_improvement(grid, previous$candidate, previous$auc)
    stopifnot(which.max(ei) == row$candidate, all(ei[previous$candidate] == -Inf))
  }
}

s <- read_result("tuning", "split")
tuned <- read_result("tuning", "metrics")
stopifnot(tuned$rounds == trials$best_round[which.max(trials$auc)],
          tuned$features == nrow(read_result("exploration", "design")),
          sum(s$rows) == sum(read.csv("results/profile.csv")$applications))
for (name in c("folds", "partition")) {
  a <- read_result("tuning", name)
  stopifnot(sum(a$rows) == s$rows[1], sum(a$positives) == s$positives[1])
}
for (dir in c("application", "tuning", "replay")) {
  stopifnot(identical(read_result(dir, "split"), s))
  perf <- read_result(dir, "performance")
  cap <- read_result(dir, "capacity")
  curves <- read_result(dir, "curves")
  bins <- read_result(dir, "calibration")
  for (m in perf$model) {
    p <- perf[perf$model == m, ]
    a <- cap[cap$model == m, ]
    b <- bins[bins$model == m, ]
    line <- curves[curves$model == m, ]
    top <- a[a$fraction == .1, ]
    stopifnot(nrow(top) == 1, top$selected == p$top_scored,
              top$caught == p$positives_in_top, near(top$recall, p$recall_at_10pct),
              all(a$caught + a$missed == s$positives[2]),
              all(a$caught + a$false_positives == a$selected),
              sum(b$rows) == s$rows[2], near(sum(b$observed * b$rows), s$positives[2]),
              all(diff(b$predicted) <= 0), nrow(line) <= 402,
              all(diff(line$recall) >= 0), all(diff(line$fpr) >= 0),
              near(tail(line$share, 1), 1), near(tail(line$recall, 1), 1))
  }
}
# Compare the two all-field refits with the fixed application models.
groups <- read_result("application", "feature_groups")
full <- subset(groups, group == "All")
fixed <- read_result("application", "performance")
stopifnot(nrow(groups) == 8L, all(table(groups$group, groups$model) == 1L),
          all(groups$top_scored == ceiling(s$rows[2] * .10)),
          near(groups$positives_in_top / s$positives[2], groups$recall_at_10pct))
for (nm in names(fixed)[-1]) {
  stopifnot(near(full[[nm]], fixed[[nm]][match(full$model, fixed$model)]))
}
# Verify every locally linked file in all Markdown documents.
files <- c("README.md", list.files(c("analysis", "results", "data", "docs"),
                                  pattern = "[.](Rmd|md)$", recursive = TRUE, full.names = TRUE))
for (file in files) {
  lines <- readLines(file, warn = FALSE, encoding = "UTF-8")
  links <- unlist(regmatches(lines, gregexpr("(?<=\\]\\()[^)]+(?=\\))", lines, perl = TRUE)))
  for (link in links[!grepl("^https://", links)]) {
    if (!file.exists(file.path(dirname(file), link))) stop("Broken link in ", file, " to ", link)
  }
}
for (folder in c("originals", "figures")) {
  dir <- file.path("docs", folder)
  index <- paste(readLines(file.path(dir, "README.md"), encoding = "UTF-8"), collapse = " ")
  plots <- list.files(dir, pattern = "[.]png$", recursive = TRUE)
  stopifnot(length(plots) == if (folder == "originals") 94 else 22,
            all(vapply(plots, function(f) grepl(paste0("(", f, ")"), index, fixed = TRUE), logical(1))))
}
message("Metrics, trial logs, folds, links and gallery checks passed.")
