# 03 · Train the models on the same applications

[Analysis guide](README.md) · [Original model charts](../docs/originals/models.md) · [R Markdown](03-training.Rmd)



## Fix the split and training budgets

The comparison starts from `application_train.csv`. A stratified split with seed 69 keeps the positive share close to 8.07% in each partition. All four fits use the same row order and evaluation cases. Only the fitting partition determines preprocessing and feature selection.


``` r
split <- read.csv("../results/application/split.csv")
split$prevalence <- split$positives / split$rows
knitr::kable(split, format = "pipe", digits = 5)
```



|split      |   rows| positives| prevalence|
|:----------|------:|---------:|----------:|
|train      | 215258|     17378|    0.08073|
|validation |  92253|      7447|    0.08072|

| Fit | Training settings | Question |
| --- | --- | --- |
| Ridge logistic | Binomial likelihood, standardization, L2 penalty 0.01 | How well do linear contributions on the log-odds scale rank cases? |
| XGBoost | 200 rounds, depth 6, rate 0.08, row fraction 0.8, feature fraction 0.7 | What does a tree ensemble add? |
| LightGBM | 600 rounds, depth 6, rate 0.0270331, up to 86 leaves, minimum 188 rows per leaf | How does the notebook's fixed configuration transfer to the smaller dataset? |
| Reduced LightGBM | Same settings, 25 inputs with the highest split gain in the preceding fit | How much performance survives feature selection? |

The depth limit also constrains the number of possible leaves. The fixed LightGBM settings use a feature fraction of 0.5378528. The original bagging frequency was zero, so its row-sampling fraction had no effect.

## Run the training code on synthetic data

This example fits all four models with shorter training budgets. The example verifies the pipeline and reports the names of the fitted models. The scores later in this chapter come from the full training CSV.


``` r
library(data.table)
for (module in c("demo", "features", "evaluation", "diagnostics", "lightgbm", "compare")) {
  source(paste0("../R/", module, ".R"), local = TRUE)
}
app <- demo_applications()
train <- training_rows(app$TARGET)
x <- design_matrix(application_features(app), train)
fits <- compare_models(x, app$TARGET, train, demo = TRUE)
fits$metrics$model
```

```
## [1] "Ridge logistic"   "XGBoost"          "LightGBM"         "LightGBM reduced"
```

For the full run, [run.R](../run.R) reads the application table and passes `demo = FALSE` to the same [comparison function](../R/compare.R). The fixed fits use no validation-based stopping. The [LightGBM helpers](../R/lightgbm.R) also support early stopping in the separate historical replay.

## Compare the four fixed fits


``` r
baseline <- read.csv("../results/application/metrics.csv")
knitr::kable(baseline[c("model", "features", "roc_auc", "average_precision",
                         "positives_in_top")], format = "pipe", digits = 4,
             col.names = c("Model", "Inputs", "ROC-AUC", "Avg. precision", "Cases in top 10%"))
```



|Model            | Inputs| ROC-AUC| Avg. precision| Cases in top 10%|
|:----------------|------:|-------:|--------------:|----------------:|
|Ridge logistic   |     84|  0.7466|         0.2214|             2360|
|XGBoost          |     84|  0.7651|         0.2477|             2570|
|LightGBM         |     84|  0.7671|         0.2498|             2558|
|LightGBM reduced |     25|  0.7633|         0.2456|             2543|

Full LightGBM led on ROC-AUC. XGBoost found 12 more cases among the highest-ranked tenth. The reduced fit removed 59 inputs at a cost of about **0.0038 ROC-AUC**. A fixed review capacity and a ranking across all thresholds can favor different models.

## Inspect the fitted relationships

![Ridge logistic coefficients scaled by one training standard deviation](../docs/figures/ridge-coefficients.png)

The signed coefficients show how predicted log-odds change when one input increases by one training standard deviation and the others stay fixed. For an indicator, one standard deviation is usually smaller than the jump from zero to one. Related features can share or offset coefficients.


``` r
gain <- read.csv("../results/application/gain.csv")
top <- head(gain, 6)
top$gain <- sprintf("%.2f%%", 100 * top$gain)
knitr::kable(top, format = "pipe", col.names = c("Application feature", "Split gain"))
```



|Application feature         |Split gain |
|:---------------------------|:----------|
|EXT_SOURCE_MEAN             |21.98%     |
|EXT_SOURCE_MIN              |9.52%      |
|ANNUITY_TO_CREDIT_RATIO     |8.65%      |
|EXT_SOURCE_MAX              |5.23%      |
|EXT2_EXT3_PRODUCT           |4.35%      |
|GOODS_PRICE_TO_CREDIT_RATIO |4.13%      |

The mean observed external score accounted for about 22% of split gain in the fixed application fit. Gain measures the improvement from splits the model actually used. Correlated variables can substitute for each other, and a high rank does not establish a causal effect.

## Return to the internship's feature-count experiment

![The original 20 validation scores by number of features](../docs/figures/feature-count.png)

With the historical feature set, the recorded score went from **0.7877 at 100** inputs to **0.7906 at 300**. These were repeated evaluations on the same split. The original experiment and the new 25-input comparison use different input sets. See the [case study](study.md) for the archived gain chart and the different report and notebook runs.

```sh
Rscript run.R demo
Rscript run.R application data/raw
```

[← Feature engineering](02-features.md) · [Run tables](../results/application/) · [Next · Tuning →](04-tuning.md)
