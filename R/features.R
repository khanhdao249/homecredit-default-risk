check_keys <- function(df, keys, label) {
  if (!all(keys %in% names(df)) || anyNA(df[, keys, with = FALSE]) ||
      anyDuplicated(df, by = keys)) {
    stop(label, " must have unique, non-missing ", paste(keys, collapse = " + "))
  }
}

read_table <- function(dir, name, columns = NULL) {
  path <- file.path(dir, paste0(name, ".csv"))
  if (!file.exists(path)) stop("Missing ", path, ". See data/README.md.")
  df <- data.table::fread(path, select = columns, na.strings = c("", "NA"))
  if (anyDuplicated(names(df)) || !all(columns %in% names(df))) {
    stop("Check headers in ", path, ". Missing: ",
         paste(setdiff(columns, names(df)), collapse = ", "))
  }
  df
}

safe_ratio <- function(a, b) {
  z <- a / b
  z[!is.finite(z)] <- NA_real_
  z
}

# These are row-level operations. No split statistics are used here.
application_features <- function(app) {
  check_keys(app, "SK_ID_CURR", "Applications")
  fields <- c("SK_ID_CURR", "AMT_ANNUITY", "AMT_CREDIT", "AMT_INCOME_TOTAL",
              "AMT_GOODS_PRICE", "DAYS_BIRTH", "DAYS_EMPLOYED", "DAYS_REGISTRATION",
              "DAYS_ID_PUBLISH", "DAYS_LAST_PHONE_CHANGE", paste0("EXT_SOURCE_", 1:3),
              "NAME_CONTRACT_TYPE", "NAME_EDUCATION_TYPE", "NAME_INCOME_TYPE",
              "FLAG_OWN_CAR", "FLAG_OWN_REALTY", "CNT_CHILDREN", "CNT_FAM_MEMBERS",
              "REGION_POPULATION_RELATIVE", "REGION_RATING_CLIENT_W_CITY",
              "REG_CITY_NOT_WORK_CITY", "HOUR_APPR_PROCESS_START",
              "DEF_30_CNT_SOCIAL_CIRCLE", "DEF_60_CNT_SOCIAL_CIRCLE",
              "AMT_REQ_CREDIT_BUREAU_YEAR")
  missing <- setdiff(fields, names(app))
  if (length(missing)) stop("Missing application fields: ", paste(missing, collapse = ", "))
  x <- app[, fields, with = FALSE]
  docs <- grep("^FLAG_DOCUMENT_[0-9]+$", names(app), value = TRUE)
  if (length(docs)) x[, NFLAG_DOCUMENTS := rowSums(app[, docs, with = FALSE], na.rm = TRUE)]
  x[DAYS_EMPLOYED == 365243, DAYS_EMPLOYED := NA]
  x[, `:=`(
    Y_AGE = floor(-DAYS_BIRTH / 365.25),
    Y_EMPLOYED = floor(-DAYS_EMPLOYED / 365.25),
    M_REG = floor(-DAYS_REGISTRATION / 30),
    M_ID_PUB = floor(-DAYS_ID_PUBLISH / 30),
    FLAG_RECENT_JOB = as.integer(DAYS_EMPLOYED >= -365),
    FLAG_NEW_PHONE = as.integer(DAYS_LAST_PHONE_CHANGE >= -365),
    ANNUITY_TO_CREDIT_RATIO = safe_ratio(AMT_ANNUITY, AMT_CREDIT),
    INCOME_TO_CREDIT_RATIO = safe_ratio(AMT_INCOME_TOTAL, AMT_CREDIT),
    GOODS_PRICE_TO_INCOME_RATIO = safe_ratio(AMT_GOODS_PRICE, AMT_INCOME_TOTAL),
    GOODS_PRICE_TO_CREDIT_RATIO = safe_ratio(AMT_GOODS_PRICE, AMT_CREDIT),
    EXT_SOURCE_MIN = pmin(EXT_SOURCE_1, EXT_SOURCE_2, EXT_SOURCE_3, na.rm = TRUE),
    EXT_SOURCE_MAX = pmax(EXT_SOURCE_1, EXT_SOURCE_2, EXT_SOURCE_3, na.rm = TRUE),
    EXT1_SQ = EXT_SOURCE_1^2, EXT2_SQ = EXT_SOURCE_2^2, EXT3_SQ = EXT_SOURCE_3^2,
    EXT1_EXT2_PRODUCT = EXT_SOURCE_1 * EXT_SOURCE_2,
    EXT2_EXT3_PRODUCT = EXT_SOURCE_2 * EXT_SOURCE_3,
    EXT1_EXT3_PRODUCT = EXT_SOURCE_1 * EXT_SOURCE_3,
    EXT_PRODUCTS = EXT_SOURCE_1 * EXT_SOURCE_2 * EXT_SOURCE_3
  )]
  ext <- as.matrix(x[, .(EXT_SOURCE_1, EXT_SOURCE_2, EXT_SOURCE_3)])
  x[, EXT_AVAILABLE := rowSums(!is.na(ext))]
  x[, EXT_SOURCE_MEAN := safe_ratio(rowSums(ext, na.rm = TRUE), EXT_AVAILABLE)]
  x[, c("DAYS_BIRTH", "DAYS_EMPLOYED", "DAYS_REGISTRATION", "DAYS_ID_PUBLISH") := NULL]
  x
}

# Encode an entire batch in one pass. Only fitting rows determine category
# levels, missingness flags, medians and which columns have nonzero variance.
design_matrix <- function(x, fit_rows) {
  stopifnot(is.logical(fit_rows), length(fit_rows) == nrow(x), any(fit_rows), !anyNA(fit_rows))
  cols <- list()
  for (field in setdiff(names(x), c("SK_ID_CURR", "TARGET"))) {
    v <- x[[field]]
    if (is.character(v) || is.factor(v)) {
      known <- sort(unique(as.character(v[fit_rows])), method = "radix")
      for (level in known) {
        key <- paste(field, level, sep = "_")
        cols[[key]] <- as.integer(!is.na(v) & v == level)
      }
    } else {
      stopifnot(is.numeric(v) || is.logical(v))
      v <- as.numeric(v)
      missing <- !is.finite(v)
      if (all(missing[fit_rows])) next
      if (any(missing[fit_rows])) cols[[paste0(field, "_NA")]] <- as.integer(missing)
      v[missing] <- median(v[fit_rows & !missing])
      cols[[field]] <- v
    }
  }
  varies <- vapply(cols, function(v) diff(range(v[fit_rows])) > 0, logical(1))
  if (!any(varies)) stop("No varying predictors in training data.")
  mat <- do.call(cbind, cols[varies])
  colnames(mat) <- make.names(colnames(mat), unique = TRUE)
  storage.mode(mat) <- "double"
  mat
}
