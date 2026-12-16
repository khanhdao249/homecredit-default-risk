# HOMECREDIT Default Risk

**Dao Viet Khanh** · Retail credit risk internship project · R

How many predictors do we need to rank applications by the likelihood of payment difficulties? In my LightGBM experiment, **100 features achieved 0.7877 validation ROC-AUC**. Tripling that number to 300 improved the score by just **0.0029**.

[Read the analysis](analysis/study.md) · [View the four-page case study](docs/case-study.pdf) · [Open the R Markdown source](analysis/study.Rmd)

![Validation ROC-AUC rose from 0.6877 at one feature to 0.7877 at 100 and peaked at 0.7906 at 300.](docs/figures/feature-count.png)


The chart uses the [20 runs recorded in the original notebook](results/feature_sweep.csv). The runs share a validation split, so small differences are exploratory.

## What the models found

The [HOMECREDIT competition dataset](https://www.kaggle.com/competitions/home-credit-default-risk/data) contains 307,511 labeled applications. Only 24,825 (8.07%) have `TARGET = 1`. A model could reach 91.93% accuracy by missing every case of payment difficulty.

I reran the comparison using just the application table. All four models used the same 215,258 training and 92,253 validation rows. The last column counts how many of the 7,447 positive cases landed in the highest-scored 10% of applications.

| Application-only model | Inputs | ROC-AUC | Average precision | Cases in top 10% |
| --- | ---: | ---: | ---: | ---: |
| Ridge logistic regression | 84 | 0.7466 | 0.2214 | 2,360 |
| XGBoost | 84 | 0.7651 | 0.2477 | **2,570** |
| LightGBM | 84 | **0.7671** | **0.2498** | 2,558 |
| LightGBM with feature selection | 25 | 0.7633 | 0.2456 | 2,543 |

LightGBM led overall. XGBoost found 12 more cases at the 10% cutoff. Reducing LightGBM to 25 predictors cost 0.0038 ROC-AUC.

**Historical replay.** Using the original 387 prepared predictors, including credit history, LightGBM reached **0.7903 ROC-AUC** and **0.2833 average precision**. Its highest-scored tenth contained 37.9% of positive cases. The original preprocessing and early stopping differ from the application-only comparison. The [results guide](results/README.md) distinguishes both reruns from the scores in the March 2025 report.

## Run locally

From the repository root, use R with `Rscript` on your path. The demo generates 3,000 synthetic applications and runs all four models without competition files.

```sh
Rscript scripts/install.R
Rscript tests/checks.R
Rscript run.R demo
```

For the real comparison, place `application_train.csv` in `data/raw/` or supply its directory as the last argument. See [data setup](data/README.md) for all six history tables and optional prediction export.

```sh
Rscript scripts/profile.R
Rscript run.R application
```

Local runs write to `artifacts/`. The repository contains aggregate metrics, feature names and figures. Datasets, fitted models, credentials and submission files stay outside Git.

## Project map

| Path | Purpose |
| --- | --- |
| [`run.R`](run.R) | Run the synthetic, application-only or history workflow |
| [`R/`](R/) | Prepare features, aggregate loan histories, fit models and evaluate rankings |
| [`analysis/`](analysis/) | Read the notebook online or edit its R Markdown source |
| [`data/`](data/) | Get the dataset and select a workflow |
| [`results/`](results/) | Inspect aggregate metrics, profiles and experiment provenance |
| [`scripts/`](scripts/) | Install packages, rebuild charts, profile the data or replay the original model |
| [`tests/`](tests/) | Check joins, missing values, split integrity and metrics using invented records |

To rebuild the figures and GitHub notebook from the published aggregates, run `Rscript scripts/install.R --analysis` followed by `Rscript scripts/render.R`. These steps require no Kaggle download.

This is a study of a competition dataset. A validation ranking alone cannot establish that the scores are calibrated, fair across groups or suitable for lending decisions.
