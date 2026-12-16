# Parameters from the feature-count experiment. The notebook left bagging
# frequency at zero, so its bagging fraction had no effect.
lgb_parameters <- function() {
  list(objective = "binary", metric = "auc", boosting_type = "gbdt",
       learning_rate = 0.0270331, num_leaves = 86L, max_depth = 6L,
       feature_fraction = 0.5378528, min_data_in_leaf = 188L,
       num_threads = 4L, verbosity = -1L)
}

gain_table <- function(model) {
  tab <- as.data.frame(lightgbm::lgb.importance(model, percentage = TRUE))
  data.frame(feature = tab$Feature, gain = tab$Gain)
}

fit_lgb <- function(x, y, params, rounds, validation = list()) {
  data <- lightgbm::lgb.Dataset(x, label = y)
  lightgbm::lgb.train(params = params, data = data, nrounds = rounds,
                      valids = validation, verbose = -1L,
                      early_stopping_rounds = if (length(validation)) 100L else NULL)
}

save_scores <- function(ids, score, path) {
  stopifnot(!anyDuplicated(ids), !anyNA(ids), length(ids) == length(score),
            all(is.finite(score)), all(score >= 0 & score <= 1))
  stopifnot(is.numeric(ids), all(ids == as.integer(ids)))
  write.csv(data.frame(SK_ID_CURR = as.integer(ids), TARGET = score),
            file.path(path, "submission.csv"), row.names = FALSE)
}
