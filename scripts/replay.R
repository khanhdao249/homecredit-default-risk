# Recheck the historical model using the author's already prepared matrices.
# These local inputs are optional and are not part of the public workflow.
source("R/evaluation.R")
source("R/diagnostics.R")
source("R/lightgbm.R")
args <- commandArgs(trailingOnly = TRUE)
if (!length(args) || length(args) > 2 || (length(args) == 2 && args[2] != "--predict")) {
  stop('Usage: Rscript scripts/replay.R "directory with trusted RDS files" [--predict]')
}

read_prepared <- function(split) {
  path <- file.path(args[1], paste0("application_", split, "_no_na.rds"))
  df <- as.data.frame(readRDS(path))
  stopifnot("SK_ID_CURR" %in% names(df), !anyDuplicated(df$SK_ID_CURR),
            !anyNA(df$SK_ID_CURR), !anyDuplicated(names(df)),
            all(vapply(df, is.numeric, logical(1))), !anyNA(df))
  df
}

app <- read_prepared("train")
train <- training_rows(app$TARGET)
y <- app$TARGET
features <- setdiff(names(app), c("SK_ID_CURR", "TARGET"))
x <- as.matrix(app[features])
rm(app)
stopifnot(all(is.finite(x)))
params <- lgb_parameters()
valid <- lightgbm::lgb.Dataset(x[!train, ], label = y[!train])
model <- fit_lgb(x[train, ], y[train], params, 10000L, list(valid = valid))
scores <- predict(model, x[!train, ])
metrics <- data.frame(model = "LightGBM", features = ncol(x), rounds = model$best_iter,
                      evaluate(y[!train], scores))
out <- file.path("artifacts", "replay")
write_run(out, metrics, gain_table(model), y, train)
save_diagnostics(out, list(diagnostics(y[!train], scores, "Historical replay")))

if ("--predict" %in% args) {
  test <- read_prepared("test")
  stopifnot(setequal(names(test), c("SK_ID_CURR", features)))
  final <- fit_lgb(x, y, params, model$best_iter)
  save_scores(test$SK_ID_CURR, predict(final, as.matrix(test[features])), out)
}
