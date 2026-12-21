# Keep stratification and row order consistent across the model comparisons.
training_rows <- function(y) {
  if (!is.numeric(y) || any(!y %in% 0:1) || min(tabulate(y + 1, 2)) < 4) {
    stop("TARGET needs both 0 and 1, with at least four rows per class.")
  }
  set.seed(69)
  caTools::sample.split(y, SplitRatio = 0.70)
}

# Group equal scores before computing metrics. Larger scores always mean TARGET = 1.
evaluate <- function(y, score) {
  stopifnot(length(y) == length(score), all(y %in% 0:1), length(unique(y)) == 2,
            all(is.finite(score)), all(score >= 0 & score <= 1))
  ord <- order(score, decreasing = TRUE)
  end <- cumsum(rle(score[ord])$lengths)
  hits <- cumsum(y[ord])[end]
  tpr <- c(0, hits / sum(y))
  fpr <- c(0, (end - hits) / sum(y == 0))
  auc <- sum(diff(fpr) * (head(tpr, -1) + tail(tpr, -1)) / 2)
  ap <- sum(diff(tpr) * hits / end)
  # Include ties at the cutoff so an arbitrary row order cannot affect recall.
  top <- which(end >= length(y) / 10)[1L]
  data.frame(roc_auc = auc, average_precision = ap,
             top_scored = end[top], positives_in_top = hits[top],
             recall_at_10pct = hits[top] / sum(y))
}

write_run <- function(path, metrics, importance, y, train) {
  dir.create(path, recursive = TRUE, showWarnings = FALSE)
  split <- data.frame(split = c("train", "validation"),
                      rows = c(sum(train), sum(!train)),
                      positives = c(sum(y[train]), sum(y[!train])))
  write.csv(split, file.path(path, "split.csv"), row.names = FALSE)
  write.csv(metrics, file.path(path, "metrics.csv"), row.names = FALSE)
  write.csv(importance, file.path(path, "gain.csv"), row.names = FALSE)
  writeLines(capture.output(sessionInfo()), file.path(path, "session.txt"))
  print(metrics, digits = 6, row.names = FALSE)
  message("Saved local results in ", path)
}
