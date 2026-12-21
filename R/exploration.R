# EDA stays separate from feature fitting. These descriptive summaries cover
# all labeled applications. No applicant identifiers are exported.
category_summary <- function(group, target, label, min_rows = 30L) {
  group <- as.character(group)
  group[is.na(group) | !nzchar(group)] <- "Missing"
  sizes <- table(group)
  group[group %in% names(sizes)[sizes < min_rows]] <- "Other / rare"
  df <- data.table::data.table(group, target)
  out <- df[, .(rows = .N, positives = sum(target)), by = group]
  out[, `:=`(variable = label, rate = positives / rows)]
  out[order(rate)]
}

describe_applications <- function(app) {
  target <- app$TARGET
  score_cols <- paste0("EXT_SOURCE_", 1:3)
  scores <- as.matrix(app[, score_cols, with = FALSE])
  days <- app$DAYS_EMPLOYED
  days[days == 365243] <- NA
  income <- app$AMT_INCOME_TOTAL
  groups <- list(
    Gender = app$CODE_GENDER,
    Income = cut(income, c(-Inf, 75000, 150000, 300000, 500000, Inf), right = FALSE,
                 labels = c("Under 75k", "75k to <150k", "150k to <300k", "300k to <500k", "500k or more")),
    Education = app$NAME_EDUCATION_TYPE, Occupation = app$OCCUPATION_TYPE,
    Property = app$FLAG_OWN_REALTY, Car = app$FLAG_OWN_CAR,
    Family = app$NAME_FAMILY_STATUS,
    Children = ifelse(app$CNT_CHILDREN > 0, "With children", "Without children"),
    Contract = app$NAME_CONTRACT_TYPE
  )
  cats <- data.table::rbindlist(lapply(names(groups), function(nm) {
    category_summary(groups[[nm]], target, nm)
  }))
  # Suppress the very small residual categories in the published breakdown.
  cats <- cats[rows >= 30L]
  variables <- list(Age = -app$DAYS_BIRTH / 365.25, Tenure = -days / 365.25,
                    Income = income, Children = app$CNT_CHILDREN,
                    Score1 = scores[, 1], Score2 = scores[, 2], Score3 = scores[, 3],
                    ScoreMean = rowMeans(scores, na.rm = TRUE))
  stats <- data.table::rbindlist(lapply(names(variables), function(nm) {
    v <- variables[[nm]]
    d <- data.table::data.table(target, v = as.numeric(v))
    d[is.finite(v), .(variable = nm, n = .N, average = mean(v), median = median(v),
                      q25 = quantile(v, .25), q75 = quantile(v, .75)), by = target]
  }))
  tests <- data.table::rbindlist(lapply(names(variables), function(nm) {
    v <- variables[[nm]]
    test <- t.test(v[target == 1], v[target == 0])
    data.frame(variable = nm, mean_difference = unname(diff(rev(test$estimate))),
               low = test$conf.int[1], high = test$conf.int[2], p_value = test$p.value)
  }))
  # Both target groups use the same plotting range and bandwidth.
  limits <- list(Age = c(18, 72, 1), Tenure = c(0, 52, 1), Income = c(0, 5e5, 14000),
                 Children = c(0, 20, 1))
  densities <- data.table::rbindlist(lapply(names(variables), function(nm) {
    spec <- if (nm %in% names(limits)) limits[[nm]] else c(0, 1, .035)
    v <- variables[[nm]]
    if (nm == "Income") v[v >= 5e5] <- NA_real_
    data.table::rbindlist(lapply(0:1, function(cls) {
      sample <- v[target == cls & is.finite(v)]
      f <- density(sample, n = 151L, from = spec[1], to = spec[2], bw = spec[3])
      data.frame(variable = nm, target = cls, rows = length(sample), value = f$x, density = f$y)
    }))
  }))
  list(categories = cats, distributions = densities, summaries = stats, tests = tests)
}

# Repeat the notebook's one-score logistic models. Each source uses its own
# complete cases, so the three validation populations differ.
single_scores <- function(app) {
  outputs <- lapply(paste0("EXT_SOURCE_", 1:3), function(nm) {
    ok <- is.finite(app[[nm]])
    d <- data.frame(y = app$TARGET[ok], x = app[[nm]][ok])
    fit <- training_rows(d$y)
    model <- glm(y ~ x, data = d[fit, ], family = binomial())
    pred <- predict(model, d[!fit, ], type = "response")
    report <- diagnostics(d$y[!fit], as.numeric(pred), nm)
    data <- data.frame(source = nm, present = sum(ok), missing = mean(!ok),
                       validation = sum(!fit), positives = sum(d$y[!fit]),
                       auc = report$performance$roc_auc)
    list(metrics = data, curves = report$curves)
  })
  list(single_scores = data.table::rbindlist(lapply(outputs, "[[", "metrics")),
       single_curves = data.table::rbindlist(lapply(outputs, "[[", "curves")))
}

feature_audit <- function(x, train) {
  fields <- setdiff(names(x), c("SK_ID_CURR", "TARGET"))
  overview <- data.table::rbindlist(lapply(fields, function(name) {
    v <- x[[name]][train]
    numeric <- is.numeric(v)
    missing <- if (numeric) !is.finite(v) else is.na(v)
    data.frame(feature = name, type = if (numeric) "Numeric" else "Categorical",
               missing = sum(missing), missing_share = mean(missing),
               median = if (numeric && any(!missing)) median(v[!missing]) else NA_real_)
  }))
  mat <- design_matrix(x, train)
  r <- cor(mat[train, , drop = FALSE])
  high <- which(abs(r) >= .9 & upper.tri(r), arr.ind = TRUE)
  related <- data.frame(first = rownames(r)[high[, 1]], second = colnames(r)[high[, 2]],
                        correlation = r[high])
  list(features = overview, correlated_pairs = related,
       design = data.frame(feature = colnames(mat), train_sd = apply(mat[train, ], 2, sd)))
}
