# The notebook reads only published aggregates. It never writes application rows.
source("scripts/figures.R")
knitr::knit("analysis/study.Rmd", output = "analysis/study.md", quiet = TRUE)
