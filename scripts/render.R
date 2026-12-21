# Rebuild charts from the curated snapshot, then knit each chapter in isolation.
# The training example runs on generated records. No Kaggle data are needed.
source("scripts/diagnostic_plots.R")
chapters <- sort(list.files("analysis", pattern = "[.]Rmd$", full.names = TRUE))
for (chapter in chapters) {
  message("Rendering ", chapter)
  output <- sub("[.]Rmd$", ".md", chapter)
  knitr::knit(chapter, output = output, quiet = TRUE, envir = new.env(parent = globalenv()))
  lines <- sub("[[:blank:]]+$", "", readLines(output, warn = FALSE))
  writeLines(lines[seq_len(max(which(nzchar(lines))))], output)
}
