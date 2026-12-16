# Where the numbers came from

| Files | Source and interpretation |
| --- | --- |
| [`application/`](application/) | New run of `Rscript run.R application` on the original competition training CSV. Model budgets were fixed before scoring the validation rows. |
| [`replay/`](replay/) | New run of `Rscript scripts/replay.R` on the saved matrix with 387 predictors. Early stopping selected round 1,130. The prepared data are excluded. |
| [`feature_sweep.csv`](feature_sweep.csv) | Twenty LightGBM validation values transcribed from the feature-count experiment in the original R export. The final count of 388 is the original chart label. The available replay matrix has 387 inputs after removing ID and target. |
| [`report.csv`](report.csv) | Chapter 4 of the March 2025 internship report. These earlier runs used different preprocessing and model settings. The Kaggle column contains reported scores that cannot be checked with the unlabeled test file. |
| [`profile.csv`](profile.csv), [`availability.csv`](availability.csv), [`bands.csv`](bands.csv), [`missing.csv`](missing.csv) | Recomputed by `scripts/profile.R`. Score bands are numbered by their upper endpoint times ten. Employment placeholders count as missing. |

## Reading a model run

- `split.csv` gives row and positive counts. Both runs use `caTools::sample.split`, seed 69 and the same original row order.
- `metrics.csv` gives the number of input columns, boosting rounds where applicable, validation ROC-AUC, average precision and top-decile counts. The top tenth rounds up and includes tied scores at the cutoff. Average precision is the sum of precision weighted by each increment in recall.
- `gain.csv` lists only features used for at least one LightGBM split. Each value is a fraction of total split gain. A model can take more inputs than appear in this file.

The public application workflow learns imputations and category levels inside the training split. The archived table was created before splitting. Repeated model selection on the same validation rows limits the evidence for small differences. The history workflow was checked on synthetic tables because the complete raw history export was unavailable.

## Reference environment

The checked-in runs used R 4.4.3 RC on macOS with data.table 1.16.4, caTools 1.18.3, glmnet 4.1-8, xgboost 1.7.8.1 and lightgbm 4.6.0. The notebook and charts used knitr 1.49, ggplot2 4.0.2 and ragg 1.3.3. The installer uses installed packages when available and fetches missing packages from CRAN. Versions and platforms may affect the final digits.
