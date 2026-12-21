# HOMECREDIT analysis guide

[Project overview](../README.md) · [Data setup](../data/README.md) · [Figure collection](../docs/originals/README.md) · [Model charts](../docs/figures/README.md)

I modeled payment difficulty to study which loan applications I would review first. In the [case study](study.md) I compare the performance and interpretability of ridge logistic regression, XGBoost and LightGBM. The five chapters below pair my R code with results from the HOMECREDIT application data.

| Step | What you can inspect | Source |
| --- | --- | --- |
| [01 · Exploratory data analysis](01-exploration.md) | Class imbalance, distributions, group rates, Welch tests, score coverage and one-variable models | [R Markdown](01-exploration.Rmd) |
| [02 · Feature engineering](02-features.md) | Four ratios, external score interactions, missingness, partial payments, loan aggregation and encoding | [R Markdown](02-features.Rmd) |
| [03 · Training](03-training.md) | A working four-model example, training settings, coefficients and feature selection | [R Markdown](03-training.Rmd) |
| [04 · Tuning](04-tuning.md) | Nine trials, expected improvement, early stopping and a three-fold check | [R Markdown](04-tuning.Rmd) |
| [05 · Validation](05-validation.md) | ROC, precision–recall, review capacity, calibration and loss | [R Markdown](05-validation.Rmd) |
| [Model comparison](study.md) | How engineered ratios, model choice and review capacity affected my results | [R Markdown](study.Rmd) |

## Reproduce the pages

Run these commands from the repository root with R installed.

```sh
Rscript scripts/install.R --analysis
Rscript scripts/render.R
```

The renderer draws the figures from [the saved aggregates](../results/README.md) and executes each notebook in a separate environment. It also runs a small synthetic training example. The two example chapters with synthetic records are explicitly labeled. I keep my additional plots in the figure collection.

To rerun the analysis on the actual inputs, follow the [data instructions](../data/README.md). Local experiments write to `artifacts/`. The renderer keeps reading the checked-in snapshot, so an experiment cannot silently change the published conclusions.

[Start with the exploratory analysis →](01-exploration.md)
