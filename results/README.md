# How to trace each result

[Project](../README.md) · [Walkthrough](../analysis/README.md) · [Model charts](../docs/figures/README.md)

These are aggregate snapshots. All rerun commands write to `artifacts/`, keeping the checked-in tables unchanged. Command examples assume the [data directory](../data/README.md) is in place.

| Published tables | Command or source | Local output under `artifacts/` |
| --- | --- | --- |
| [Profile](profile.csv), [availability](availability.csv), [score bands](bands.csv), [missingness](missing.csv) | `Rscript scripts/profile.R` | `profile/` |
| [EDA and feature audit](exploration/) | `Rscript scripts/explore.R` | `exploration/` |
| [Feature group comparison](application/feature_groups.csv) | `Rscript scripts/feature_groups.R` | `feature-groups/` |
| [Four fixed application models](application/) | `Rscript run.R application` | `application/` |
| [Tuned application LightGBM](tuning/) | `Rscript scripts/tune.R application` | `tuning-application/` |
| [Credit history model](replay/) | `Rscript scripts/replay.R path/to/prepared` with my prepared training matrix | `replay/` |
| [Feature-count experiment](feature_sweep.csv) | Twenty LightGBM fits with ranked predictors | Supplementary experiment |
| [Competition scores](report.csv) | Validation and Kaggle ROC-AUC from my competition runs | Supplementary experiment |

## Exploration and features

- `profile.csv` groups labeled applications by outcome. The employment placeholder counts as missing. The score bands use the upper endpoint times ten, so band 2 means a mean score above 0.1 and at most 0.2.
- [Category rates](exploration/categories.csv) show total and positive counts within each group. Small groups are pooled. Residual groups below 30 rows are omitted. [Summaries](exploration/summaries.csv) and [tests](exploration/tests.csv) include all finite observations for each variable. A p-value printed as zero reflects numerical precision.
- [Distribution curves](exploration/distributions.csv) use common smoothing bandwidths within variables. Only the income density filters values of 500,000 and above. [Single-score logistic models](exploration/single_scores.csv) each use their own complete cases and split.
- The [44-field audit](exploration/features.csv), [84 encoded columns](exploration/design.csv) and [correlation pairs](exploration/correlated_pairs.csv) use the training partition. The pairs meet an absolute Pearson threshold of 0.90. The audit does not drop these pairs.

## Reading each model directory

| File | Meaning |
| --- | --- |
| `split.csv` | Training and validation counts. Seed 69, stratified 70/30 split in the original row order. |
| `metrics.csv` | Input count, rounds, ROC-AUC, average precision and top-tenth counts. The prepared fit appears as LightGBM here and Credit history in the plots. |
| `performance.csv` | Ranking measures plus mean squared probability error (Brier score) and binary log loss. |
| `curves.csv` | At most 402 points per fit including the origin. Each saved point gives the selected share, recall, false-positive rate and precision. Metrics use every distinct score before thinning. |
| `capacity.csv` | Selected, positive, missed and false-positive counts, precision, recall and lift at 1%, 5%, 10%, 20%, 50% and 100%. The cutoff includes ties. |
| `calibration.csv` | Mean prediction and observed event rate within each tenth by average score rank. Decile 1 has the highest predicted risk. |
| `gain.csv` | Fraction of LightGBM's total split gain per feature that appears in at least one split. The application directory reports the full fixed fit. |
| [coefficients.csv](application/coefficients.csv) | Ridge log-odds coefficients on the original scale and multiplied by each input's training standard deviation. |

Average precision sums precision weighted by each increment in recall. ROC-AUC uses trapezoids after grouping tied scores. The first point on the ROC curve has zero recall and zero false-positive rate. Precision there is a plotting convention and is omitted in the precision–recall charts.

## Tuning logs

- [Partitions](tuning/partition.csv) give the 80/20 split inside outer training. [Trials](tuning/trials.csv) link each grid row to its selected round and best inner validation AUC. The full [learning log](tuning/learning.csv) includes rounds after each trial's peak.
- [Fold results](tuning/folds.csv) vary the fitting rows at fixed selected settings. The training sample overlaps the search sample. These scores describe stability, while the separate validation rows supply the final comparison.
- A demo run and the optional history workflow write to separate directories. Neither contributes synthetic performance numbers to this snapshot.

## Credit history and feature selection

I tested 20 sets of ranked variables. The final experiment was labeled 388. The prepared matrix I used for the credit history model has 387 inputs after I excluded the ID and target. I prepared the matrix before splitting and selected round 1,130 by early stopping on validation data.

I used different feature sets and tuning choices across my [competition runs](../docs/originals/models.md). I keep their leaderboard scores separate from the application-only experiments. Private test labels were unavailable.

## Reference environment

The saved runs used R 4.4.3 RC on macOS with data.table 1.16.4, caTools 1.18.3, glmnet 4.1-8, xgboost 1.7.8.1 and lightgbm 4.6.0. The notebooks and charts used knitr 1.49, ggplot2 4.0.2 and ragg 1.3.3. The installer uses installed packages when available and fetches missing packages from CRAN. Versions and platforms may affect the final digits.
