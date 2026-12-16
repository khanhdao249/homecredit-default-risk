# Recompute the aggregate statistics used in the case study without fitting a model.
suppressPackageStartupMessages(library(data.table))
source("R/features.R")
args <- commandArgs(trailingOnly = TRUE)
dir <- if (length(args)) args[1] else "data/raw"
app <- read_table(dir, "application_train")
x <- application_features(app)
x[, TARGET := app$TARGET]
profile <- x[, .(
  applications = .N, mean_age_years = mean(-app$DAYS_BIRTH[.I] / 365.25),
  median_income = median(AMT_INCOME_TOTAL, na.rm = TRUE),
  mean_ext_1 = mean(EXT_SOURCE_1, na.rm = TRUE),
  mean_ext_2 = mean(EXT_SOURCE_2, na.rm = TRUE),
  mean_ext_3 = mean(EXT_SOURCE_3, na.rm = TRUE)
), by = TARGET][order(TARGET)]
availability <- x[, .(applications = .N, positives = sum(TARGET),
                      positive_rate = mean(TARGET)), by = EXT_AVAILABLE][order(EXT_AVAILABLE)]
x[, band := cut(EXT_SOURCE_MEAN, breaks = seq(0, 1, by = .1),
                labels = FALSE, include.lowest = TRUE)]
bands <- x[!is.na(band), .(applications = .N, positives = sum(TARGET),
                           positive_rate = mean(TARGET)), by = band][order(band)]
missing <- data.table(field = names(app), missing = vapply(app, function(v) sum(is.na(v)), 0))
missing[field == "DAYS_EMPLOYED", missing := sum(is.na(x$Y_EMPLOYED))]
missing[, missing_rate := missing / nrow(app)]
out <- file.path("artifacts", "profile")
dir.create(out, recursive = TRUE, showWarnings = FALSE)
fwrite(profile, file.path(out, "profile.csv"))
fwrite(availability, file.path(out, "availability.csv"))
fwrite(bands, file.path(out, "bands.csv"))
fwrite(missing[order(-missing, field)], file.path(out, "missing.csv"))
print(profile)
