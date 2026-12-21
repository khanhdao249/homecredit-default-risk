#!/usr/bin/env Rscript
# Compare four feature sets with the same rows and fixed model settings.
suppressPackageStartupMessages(library(data.table))
setDTthreads(4L)
for (module in c("features", "evaluation", "lightgbm", "diagnostics")) {
  source(file.path("R", paste0(module, ".R")))
}
args <- commandArgs(trailingOnly = TRUE)
input <- if (length(args)) args[1] else "data/raw"
app <- read_table(input, "application_train")
train <- training_rows(app$TARGET)
y <- app$TARGET
x <- application_features(app)
rm(app)

ratios <- grep("_RATIO$", names(x), value = TRUE)
summaries <- setdiff(grep("^EXT", names(x), value = TRUE), paste0("EXT_SOURCE_", 1:3))
stopifnot(length(ratios) == 4L, length(summaries) == 11L)
omit <- list("Core" = c(ratios, summaries), "Core + ratios" = summaries,
             "Core + score features" = ratios, "All" = character())

fit_group <- function(group) {
  # Dropping the fields before encoding removes their missingness flags too.
  fields <- setdiff(names(x), omit[[group]])
  mat <- design_matrix(x[, fields, with = FALSE], train)
  a <- mat[train, , drop = FALSE]
  b <- mat[!train, , drop = FALSE]
  collect <- function(model, score) {
    stats <- diagnostics(y[!train], as.numeric(score), model)$performance
    data.frame(group = group, inputs = ncol(a), stats)
  }
  ridge <- glmnet::glmnet(a, y[train], family = "binomial", alpha = 0, lambda = .01,
                          thresh = 1e-6, standardize = TRUE)
  logit <- collect("Ridge logistic", predict(ridge, b, type = "response"))
  params <- modifyList(lgb_parameters(), list(seed = 69L, deterministic = TRUE,
                                             force_col_wise = TRUE))
  model <- fit_lgb(a, y[train], params, 600L)
  result <- rbind(logit, collect("LightGBM", predict(model, b)))
  print(result[, c("group", "model", "inputs", "roc_auc", "positives_in_top")])
  result
}

result <- do.call(rbind, lapply(names(omit), fit_group))
out <- file.path("artifacts", "feature-groups")
dir.create(out, showWarnings = FALSE, recursive = TRUE)
write.csv(result, file.path(out, "feature_groups.csv"), row.names = FALSE)
