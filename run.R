#!/usr/bin/env Rscript
suppressPackageStartupMessages(library(data.table))
setDTthreads(4L)
source("R/features.R")
source("R/evaluation.R")
source("R/lightgbm.R")
source("R/diagnostics.R")
source("R/compare.R")

args <- commandArgs(trailingOnly = TRUE)
predict_test <- "--predict" %in% args
args <- args[args != "--predict"]
mode <- if (length(args)) args[1] else "demo"
input <- if (length(args) >= 2L) args[2] else "data/raw"
if (!mode %in% c("demo", "application", "history") || length(args) > 2L ||
    (mode == "demo" && (predict_test || length(args) > 1L))) {
  stop("Usage: Rscript run.R demo | {application|history} [directory] [--predict]")
}
out <- file.path("artifacts", mode)

if (mode == "demo") {
  source("R/demo.R")
  message("Using synthetic data. Scores only test the workflow.")
  app <- demo_applications()
} else {
  app <- read_table(input, "application_train")
}
y <- app$TARGET
train <- training_rows(y)
app[, TARGET := NULL]
if (predict_test) {
  test <- read_table(input, "application_test")
  stopifnot(setequal(names(app), names(test)))
  app <- rbindlist(list(app, test), use.names = TRUE)
  rm(test)
}
x <- application_features(app)
rm(app)
if (mode == "history") {
  source("R/history.R")
  x <- add_history(x, input)
}
labeled <- seq_along(y)
mat <- design_matrix(x[labeled], train)
result <- compare_models(mat, y, train, demo = mode == "demo")
write_run(out, result$metrics, result$gain, y, train)
save_diagnostics(out, result$diagnostics)
write.csv(result$coefficients, file.path(out, "coefficients.csv"), row.names = FALSE)

if (predict_test) {
  # Relearn preprocessing on all labeled rows. Test rows never set the schema.
  rm(mat)
  fit <- seq_len(nrow(x)) <= length(y)
  mat <- design_matrix(x, fit)
  final <- fit_lgb(mat[fit, , drop = FALSE], y, result$params, result$rounds)
  scores <- predict(final, mat[!fit, , drop = FALSE])
  save_scores(x$SK_ID_CURR[!fit], scores, out)
}
