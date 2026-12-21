#!/usr/bin/env Rscript
suppressPackageStartupMessages(library(data.table))
setDTthreads(3L)
for (mod in c("features", "evaluation", "lightgbm", "diagnostics", "tuning")) {
  source(file.path("R", paste0(mod, ".R")))
}
args <- commandArgs(TRUE)
mode <- if (length(args)) args[1] else "demo"
dir <- if (length(args) > 1L) args[2] else "data/raw"
if (!mode %in% c("demo", "application", "history") || length(args) > 2L) {
  stop("Usage: Rscript scripts/tune.R {demo|application|history} [directory]")
}
if (mode == "demo") {
  source("R/demo.R")
  app <- demo_applications()
} else {
  app <- read_table(dir, "application_train")
}
y <- app$TARGET
train <- training_rows(y)
x <- application_features(app)
rm(app)
if (mode == "history") {
  source("R/history.R")
  x <- add_history(x, dir)
}
out <- file.path("artifacts", paste0("tuning-", mode))
dir.create(out, showWarnings = FALSE, recursive = TRUE)
search <- search_lgb(x[train], y[train], demo = mode == "demo")
for (name in c("trials", "learning", "partition")) {
  write.csv(search[[name]], file.path(out, paste0(name, ".csv")), row.names = FALSE)
}
folds <- check_folds(x[train], y[train], search$params, search$rounds)
write.csv(folds, file.path(out, "folds.csv"), row.names = FALSE)

# Freeze hyperparameters and round count before reading outer validation outcomes.
mat <- design_matrix(x, train)
model <- fit_lgb(mat[train, ], y[train], search$params, search$rounds)
score <- predict(model, mat[!train, ])
d <- diagnostics(y[!train], score, "Tuned LightGBM")
metrics <- data.frame(features = ncol(mat), rounds = search$rounds, d$performance)
write_run(out, metrics, gain_table(model), y, train)
save_diagnostics(out, list(d))
