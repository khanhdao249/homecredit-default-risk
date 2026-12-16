# Dependencies for training and the lightweight checks.
deps <- c("data.table", "caTools", "glmnet", "xgboost", "lightgbm")
if ("--analysis" %in% commandArgs(trailingOnly = TRUE)) {
  deps <- c(deps, "knitr", "ggplot2", "ragg")
}
missing <- deps[!vapply(deps, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing)) install.packages(missing, repos = "https://cloud.r-project.org")
failed <- deps[!vapply(deps, requireNamespace, logical(1), quietly = TRUE)]
if (length(failed)) stop("Unable to load ", paste(failed, collapse = ", "))
print(vapply(deps, function(p) as.character(packageVersion(p)), character(1)))
