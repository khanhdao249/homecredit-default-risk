# Calculate metrics at every distinct score before thinning curves for display.
# Only aggregate points, rates and counts are written to disk.
diagnostics <- function(y, score, model) {
  m <- evaluate(y, score)
  idx <- order(score, decreasing = TRUE)
  end <- cumsum(rle(score[idx])$lengths)
  hits <- cumsum(y[idx])[end]
  recall <- hits / sum(y)
  fpr <- (end - hits) / sum(y == 0)
  precision <- hits / end

  # Keep the first and last endpoints and sample more densely near the top.
  show <- unique(round(seq(1, sqrt(length(end)), length.out = 401)^2))
  curve <- data.frame(model, share = c(0, end[show] / length(y)),
                      recall = c(0, recall[show]), fpr = c(0, fpr[show]),
                      precision = c(1, precision[show]))
  cutoffs <- c(.01, .05, .1, .2, .5, 1)
  take <- vapply(cutoffs, function(k) which(end >= length(y) * k)[1L], integer(1))
  capacity <- data.frame(model, fraction = cutoffs, selected = end[take],
                         caught = hits[take], missed = sum(y) - hits[take],
                         false_positives = end[take] - hits[take],
                         recall = recall[take], precision = precision[take],
                         lift = precision[take] / mean(y))

  bins <- pmin(10, ceiling(10 * rank(-score, ties.method = "average") / length(y)))
  calibration <- do.call(rbind, lapply(sort(unique(bins)), function(b) {
    keep <- bins == b
    data.frame(model, decile = b, rows = sum(keep), predicted = mean(score[keep]),
               observed = mean(y[keep]))
  }))
  clipped <- pmax(1e-15, pmin(1 - 1e-15, score))
  metrics <- data.frame(model, m, brier = mean((score - y)^2),
                        log_loss = -mean(y * log(clipped) + (1 - y) * log1p(-clipped)))
  list(curves = curve, capacity = capacity, calibration = calibration, performance = metrics)
}

save_diagnostics <- function(path, reports) {
  dir.create(path, recursive = TRUE, showWarnings = FALSE)
  for (name in names(reports[[1]])) {
    values <- do.call(rbind, lapply(reports, function(x) x[[name]]))
    write.csv(values, file.path(path, paste0(name, ".csv")), row.names = FALSE)
  }
}
