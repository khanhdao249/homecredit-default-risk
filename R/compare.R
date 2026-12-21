# Use fixed budgets for the public comparison. Validation labels are used
# only for reporting, including when we reduce the LightGBM feature set.
compare_models <- function(x, y, train, demo = FALSE) {
  fit_x <- x[train, , drop = FALSE]
  val_x <- x[!train, , drop = FALSE]
  fit_y <- y[train]
  reports <- list()
  record <- function(model, scores, rounds = NA_integer_, features = ncol(x)) {
    report <- diagnostics(y[!train], as.numeric(scores), model)
    reports[[model]] <<- report
    data.frame(model, features, rounds, evaluate(y[!train], as.numeric(scores)))
  }

  message("Fitting ridge logistic regression")
  ridge <- glmnet::glmnet(fit_x, fit_y, family = "binomial", alpha = 0,
                          lambda = 0.01, thresh = 1e-6, standardize = TRUE)
  logistic <- record("Ridge logistic", predict(ridge, val_x, type = "response"))
  weights <- as.numeric(coef(ridge))[-1L]
  coefficients <- data.frame(feature = colnames(fit_x), estimate = weights,
                             per_sd = weights * apply(fit_x, 2, sd))
  rm(ridge)

  message("Fitting XGBoost")
  set.seed(69)
  xgb_rounds <- if (demo) 20L else 200L
  xgb <- xgboost::xgb.train(
    params = list(objective = "binary:logistic", eval_metric = "auc",
                  tree_method = "hist", max_depth = 6L, eta = 0.08,
                  subsample = 0.8, colsample_bytree = 0.7, nthread = 4L),
    data = xgboost::xgb.DMatrix(fit_x, label = fit_y, nthread = 4L),
    nrounds = xgb_rounds, verbose = 0
  )
  boosted <- record("XGBoost", predict(xgb, val_x), xgb_rounds)
  rm(xgb)
  invisible(gc())

  message("Fitting LightGBM and ranking predictors by training gain")
  params <- lgb_parameters()
  params$seed <- 69L
  params$deterministic <- TRUE
  params$force_col_wise <- TRUE
  rounds <- if (demo) 40L else 600L
  if (demo) params$min_data_in_leaf <- 20L
  model <- fit_lgb(fit_x, fit_y, params, rounds)
  full <- record("LightGBM", predict(model, val_x), rounds)
  importance <- gain_table(model)
  keep <- head(importance$feature, 25L)
  small <- fit_lgb(fit_x[, keep, drop = FALSE], fit_y, params, rounds)
  reduced <- record("LightGBM reduced", predict(small, val_x[, keep, drop = FALSE]),
                    rounds, length(keep))
  list(diagnostics = reports, coefficients = coefficients,
       metrics = rbind(logistic, boosted, full, reduced), gain = importance,
       params = params, rounds = rounds)
}
