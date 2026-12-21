# A small, auditable Bayesian search. LightGBM sees only the inner fit set
# and inner validation set. Its final refit uses the full outer training set.
candidates <- function(demo = FALSE) {
  grid <- expand.grid(learning_rate = c(.035, .065, .095), num_leaves = c(15L, 31L, 63L),
                      max_depth = c(5L, 7L, 9L), min_data_in_leaf = if (demo) c(10L, 25L) else c(60L, 180L),
                      feature_fraction = c(.55, .8), bagging_fraction = c(.7, 1),
                      KEEP.OUT.ATTRS = FALSE)
  subset(grid, num_leaves <= 2^max_depth)
}

# Gaussian process with a fixed radial basis kernel and a small diagonal
# term for numerical stability. Expected improvement trades off fit and uncertainty.
expected_improvement <- function(grid, tried, auc) {
  x <- apply(grid, 2, function(v) (v - min(v)) / diff(range(v)))
  kernel <- function(a, b) {
    d2 <- outer(rowSums(a^2), rowSums(b^2), "+") - 2 * tcrossprod(a, b)
    exp(-pmax(d2, 0) / (2 * .85^2))
  }
  seen <- x[tried, , drop = FALSE]
  k <- kernel(x, seen)
  inv <- solve(kernel(seen, seen) + diag(1e-5, nrow(seen)))
  z <- (auc - mean(auc)) / max(sd(auc), 1e-8)
  gain <- drop(k %*% inv %*% z) - max(z)
  sigma <- sqrt(pmax(1e-12, 1 - rowSums((k %*% inv) * k)))
  ei <- gain * pnorm(gain / sigma) + sigma * dnorm(gain / sigma)
  ei[tried] <- -Inf
  ei
}

trial_params <- function(row) {
  params <- modifyList(lgb_parameters(), as.list(row))
  params$seed <- 69L
  params$deterministic <- TRUE
  params$force_col_wise <- TRUE
  params$bagging_freq <- 1L
  params$num_threads <- 3L
  params
}

search_lgb <- function(features, y, demo = FALSE) {
  # 'features' and 'y' contain ONLY the outer training rows.
  set.seed(42)
  fit <- caTools::sample.split(y, SplitRatio = .8)
  mat <- design_matrix(features, fit)
  grid <- candidates(demo)
  warm <- sample.int(nrow(grid), if (demo) 3L else 5L)
  tried <- integer()
  trials <- data.frame()
  curves <- list()
  for (i in seq_len(if (demo) 5L else 9L)) {
    initial <- i <= length(warm)
    id <- if (initial) warm[i] else which.max(expected_improvement(grid, tried, trials$auc))
    tried <- c(tried, id)
    params <- trial_params(grid[id, ])
    # Rebuild the datasets for each trial because min_data_in_leaf can change.
    d <- lightgbm::lgb.Dataset(mat[fit, , drop = FALSE], label = y[fit])
    v <- lightgbm::lgb.Dataset(mat[!fit, , drop = FALSE], label = y[!fit], reference = d)
    model <- lightgbm::lgb.train(params, d, nrounds = if (demo) 65L else 450L,
                                 valids = list(training = d, inner = v), verbose = -1L,
                                 early_stopping_rounds = if (demo) 10L else 40L)
    log <- model$record_evals
    inner <- unlist(log$inner$auc$eval)
    curves[[i]] <- data.frame(trial = i, round = seq_along(inner),
                              train_auc = unlist(log$training$auc$eval), inner_auc = inner)
    best <- which.max(inner)
    trials <- rbind(trials, data.frame(trial = i, candidate = id,
                    method = if (initial) "Initial" else "Expected improvement",
                    grid[id, ], best_round = best, evaluated = length(inner), auc = inner[best]))
    message(sprintf("Trial %d  |  inner AUC %.6f  |  best round %d", i, inner[best], best))
    rm(model, d, v)
    invisible(gc())
  }
  winner <- which.max(trials$auc)
  list(params = trial_params(grid[tried[winner], ]), rounds = trials$best_round[winner],
       trials = trials, learning = do.call(rbind, curves),
       partition = data.frame(partition = c("Inner fit", "Inner validation"),
                              rows = c(sum(fit), sum(!fit)),
                              positives = c(sum(y[fit]), sum(y[!fit]))))
}

# Fold-local preprocessing and a fixed set of hyperparameters. These folds
# overlap the search data, so use them to diagnose stability, not for final scoring.
check_folds <- function(features, y, params, rounds, k = 3L) {
  set.seed(2025)
  fold <- integer(length(y))
  for (label in 0:1) {
    idx <- which(y == label)
    fold[idx] <- sample(rep(seq_len(k), length.out = length(idx)))
  }
  do.call(rbind, lapply(seq_len(k), function(j) {
    message("Checking fold ", j)
    fit <- fold != j
    mat <- design_matrix(features, fit)
    model <- fit_lgb(mat[fit, ], y[fit], params, rounds)
    score <- predict(model, mat[!fit, ])
    data.frame(fold = j, rows = sum(!fit), positives = sum(y[!fit]), evaluate(y[!fit], score))
  }))
}
