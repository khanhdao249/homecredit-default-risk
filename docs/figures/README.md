# HOMECREDIT · Model diagnostics

[Walkthrough](../../analysis/README.md) · [Figure collection](../originals/README.md) · [Aggregate data](../../results/README.md)

Choose any figure to open the full image. The [case study plotting code](../../scripts/figures.R) and [diagnostic plots](../../scripts/diagnostic_plots.R) generate these 22 charts. Run `Rscript scripts/render.R` from the repository root to reproduce them.

I generated the application charts from the [EDA](../../analysis/01-exploration.md), [training runs](../../analysis/03-training.md) and [tuning logs](../../analysis/04-tuning.md). The credit history plots use a separate prepared matrix and validation-based early stopping. The ranked-feature chart shows a supplementary experiment on a single split.

## Exploratory analysis

| Age, tenure, income and children | External score densities |
| --- | --- |
| [![Age, tenure, income and children](population.png)](population.png) | [![External score densities](external-scores.png)](external-scores.png) |

| Education and income groups | Occupation groups |
| --- | --- |
| [![Education and income groups](education-income.png)](education-income.png) | [![Occupation groups](occupations.png)](occupations.png) |

| Household, ownership and contract groups | Mean external score bands |
| --- | --- |
| [![Household, ownership and contract groups](household.png)](household.png) | [![Mean external score bands](score-bands.png)](score-bands.png) |

## Features and training

| Missing values before imputation | Single-score logistic ROC curves |
| --- | --- |
| [![Missing values before imputation](feature-missingness.png)](feature-missingness.png) | [![Single-score logistic ROC curves](single-score-roc.png)](single-score-roc.png) |

| Ridge coefficients per standard deviation | Ranked feature experiment |
| --- | --- |
| [![Ridge coefficients per standard deviation](ridge-coefficients.png)](ridge-coefficients.png) | [![Ranked feature experiment](feature-count.png)](feature-count.png) |

| Credit history model top ten | Credit history model top 30 |
| --- | --- |
| [![Credit history model top ten](gain.png)](gain.png) | [![Credit history model top 30](gain-30.png)](gain-30.png) |

## Tuning and comparison

| Bayesian search trials | Training and inner validation by round |
| --- | --- |
| [![Bayesian search trials](search.png)](search.png) | [![Training and inner validation by round](learning-curve.png)](learning-curve.png) |

| Split gain before and after tuning | Ranking across all six fits |
| --- | --- |
| [![Split gain before and after tuning](gain-comparison.png)](gain-comparison.png) | [![Ranking across all six fits](comparison.png)](comparison.png) |

## Validation

| ROC comparison | ROC curves by model |
| --- | --- |
| [![ROC comparison](roc.png)](roc.png) | [![ROC curves by model](roc-panels.png)](roc-panels.png) |

| Precision and recall | Precision and recall by model |
| --- | --- |
| [![Precision and recall](precision-recall.png)](precision-recall.png) | [![Precision and recall by model](pr-panels.png)](pr-panels.png) |

| Positive cases by review capacity | Calibration by validation decile |
| --- | --- |
| [![Positive cases by review capacity](capture.png)](capture.png) | [![Calibration by validation decile](calibration.png)](calibration.png) |
