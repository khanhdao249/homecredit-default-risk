# HOMECREDIT Default Risk

**Dao Viet Khanh** · Retail credit risk internship project · R

How many cases of payment difficulty could a model identify if only one application in ten could be reviewed? In a validation sample of **92,253 applications**, tuned LightGBM ranked **2,572 of 7,447 positive cases** in the top tenth. That is **34.54% recall** at **27.88% precision**.

[Read the walkthrough](analysis/README.md) · [Browse original figures](docs/originals/README.md) · [Explore rebuilt charts](docs/figures/README.md) · [Four-page case study](docs/case-study.pdf)

![Positive cases captured as the review pool increases, compared with random ordering](docs/figures/capture.png)

## Follow the project

| Stage | What happens | R implementation |
| --- | --- | --- |
| [01 · Exploratory data analysis](analysis/01-exploration.md) | Examine 307,511 labeled applications, compare outcome groups and test each external score | [Exploration](R/exploration.R) |
| [02 · Feature engineering](analysis/02-features.md) | Derive ratios, resolve missing values and summarize six related credit tables | [Applications](R/features.R) · [Loan histories](R/history.R) |
| [03 · Model training](analysis/03-training.md) | Fit ridge logistic regression, XGBoost and two LightGBM variants on the same split | [Training](R/compare.R) |
| [04 · Tuning](analysis/04-tuning.md) | Inspect nine LightGBM trials, per-round learning curves and three validation folds | [Bayesian search](R/tuning.R) |
| [05 · Validation](analysis/05-validation.md) | Compare ranking, review capacity, calibration, Brier score and log loss | [Metrics](R/evaluation.R) · [Diagnostics](R/diagnostics.R) |

## Application-only results

The positive class, `TARGET = 1`, represents payment difficulty. It accounts for 8.07% of the [HOMECREDIT competition data](https://www.kaggle.com/competitions/home-credit-default-risk/data). All five fits used the same stratified split. The tuning search used only the training partition. Each model's highest-scored tenth contains 9,226 applications.

| Model | Inputs | ROC-AUC | Average precision | Cases in top 10% |
| --- | ---: | ---: | ---: | ---: |
| Ridge logistic regression | 84 | 0.7466 | 0.2214 | 2,360 |
| XGBoost | 84 | 0.7651 | 0.2477 | 2,570 |
| LightGBM | 84 | 0.7671 | 0.2498 | 2,558 |
| Reduced LightGBM | 25 | 0.7633 | 0.2456 | 2,543 |
| Tuned LightGBM | 84 | **0.7672** | **0.2502** | **2,572** |

Tuning selected 417 rounds and gained 14 cases over fixed LightGBM. XGBoost came within two cases of the tuned fit at this cutoff. These small differences on a shared validation sample give limited evidence that the ordering would persist on new data.

## From the original internship

![Original validation ROC-AUC as the number of ranked predictors increases](docs/figures/feature-count.png)

The historical [20-run feature experiment](results/feature_sweep.csv) reached **0.7877 ROC-AUC with 100 inputs**. Expanding to 300 added about 0.0029. A separate replay of the saved 387-input matrix reached 0.7903. It used preprocessing performed before the split and validation-based early stopping. The [case study](analysis/study.md) and [results guide](results/README.md) explain why this comparison differs from the application-only results.

### Figure archive

**Offline viewer** · Open [docs/gallery.html](docs/gallery.html) in a browser after downloading and extracting the repository. Search by subject, filter by collection, and switch between original versions. The Markdown galleries above work directly on GitHub.

The [complete index](docs/originals/README.md) links 95 source appearances across 47 topics, including all 20 notebook plots. One identical diagram is shared between the report and slides, leaving 94 distinct files. Source variants appear together. The [22 rebuilt figures](docs/figures/README.md) include charts for which only code or numbers survived, alongside new diagnostics.

[Exploration](docs/originals/exploration.md) · [External scores](docs/originals/scores.md) · [Feature engineering](docs/originals/engineering.md) · [Models and validation](docs/originals/models.md) · [Method illustrations](docs/originals/concepts.md)

## Run locally

From the repository root with R installed, try the demo on 3,000 generated applications. No Kaggle download is needed for these steps.

```sh
Rscript scripts/install.R --analysis
Rscript tests/checks.R
Rscript tests/advanced.R
Rscript run.R demo
Rscript scripts/tune.R demo
Rscript scripts/render.R
```

To reproduce the application-only runs, follow [data setup](data/README.md) and place `application_train.csv` in `data/raw/`.

```sh
Rscript scripts/profile.R data/raw
Rscript scripts/explore.R data/raw
Rscript run.R application data/raw
Rscript scripts/tune.R application data/raw
```

The optional history workflow uses six additional tables. Its joins, fits, tuning and test export were checked with synthetic records because the complete raw history export was unavailable. The original prepared matrix is separate and stays local.

Rebuilt plots and notebooks use the curated [results](results/README.md). New local runs write to `artifacts/`. Raw records, trained objects and prediction files are excluded from Git. The project studies a competition dataset. A validation ranking alone cannot establish suitability for lending decisions.
