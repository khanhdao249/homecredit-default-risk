# 03 · Train the models on the same applications

[Analysis guide](README.md) · [Model charts](../docs/originals/models.md) · [R Markdown](03-training.Rmd)



## Fix the split and training budgets

I split `application_train.csv` by outcome with seed 69. The training and validation samples each contain about 8.07% positive cases. I used the same rows for each model and fit the preprocessing and feature selection steps only on the training partition.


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
| LightGBM | 600 rounds, depth 6, rate 0.0270331, up to 86 leaves, minimum 188 rows per leaf | How does leaf-wise boosting rank the same applications? |
| Reduced LightGBM | Same settings, 25 inputs with the highest split gain in the preceding fit | How much performance survives feature selection? |

I limited the depth of the fixed LightGBM trees to six and sampled 53.8% of the columns per tree. A bagging frequency of zero disabled row sampling.

## Run the training code on synthetic data

I tested the pipeline with four shorter fits on simulated records. The performance tables below use the full application CSV.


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

For the full run, [run.R](../run.R) reads the application table and passes `demo = FALSE` to the same [comparison function](../R/compare.R). The fixed fits use no validation-based stopping. The [LightGBM helpers](../R/lightgbm.R) also support early stopping in the separate credit history experiment.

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

Fixed LightGBM had the highest ROC-AUC among the four fits. XGBoost identified 12 more cases in the top tenth. When I kept only the 25 inputs with the highest split gain, LightGBM lost 0.0038 ROC-AUC and 15 cases. My choice of evaluation metric matters even with identical validation rows.

## Inspect the fitted relationships

![Ridge logistic coefficients scaled by one training standard deviation](../docs/figures/ridge-coefficients.png)

I can trace how each term contributes to a logistic prediction. For example, the unscaled coefficient of `REG_CITY_NOT_WORK_CITY` is 0.0705. Holding the other predictors fixed, changing the indicator from 0 to 1 multiplies the predicted odds by exp(0.0705), about 1.073. The chart scales coefficients by one training standard deviation, which is a smaller change for a binary indicator.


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

## What I can explain with each model

The logistic coefficients make the direction and size of each contribution visible. I have to specify terms for curvature and interactions, and related features can make the individual weights hard to interpret. Trees learn thresholds automatically. A payment ratio can send two applicants down different branches depending on their external scores. Explaining one prediction requires tracing the contributions across all trees.

I tested that distinction by [refitting without the score summaries and interactions](02-features.md). The full LightGBM relied heavily on the mean score, yet it ranked cases just as well with the individual scores and ratios alone.

[← Feature engineering](02-features.md) · [Run tables](../results/application/) · [Next · Tuning →](04-tuning.md)
