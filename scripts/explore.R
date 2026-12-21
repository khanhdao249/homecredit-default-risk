#!/usr/bin/env Rscript
suppressPackageStartupMessages(library(data.table))
setDTthreads(3L)
for (mod in c("features", "evaluation", "diagnostics", "exploration")) {
  source(file.path("R", paste0(mod, ".R")))
}
args <- commandArgs(TRUE)
input <- if (length(args)) args[1] else "data/raw"
app <- read_table(input, "application_train")
out <- file.path("artifacts", "exploration")
dir.create(out, recursive = TRUE, showWarnings = FALSE)
parts <- c(describe_applications(app), single_scores(app),
           feature_audit(application_features(app), training_rows(app$TARGET)))
for (name in names(parts)) {
  fwrite(parts[[name]], file.path(out, paste0(name, ".csv")), na = "NA")
}
print(parts$single_scores)
message("Saved summaries in ", out)
