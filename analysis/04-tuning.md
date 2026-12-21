# 04 · Tune LightGBM inside the training split

[Analysis guide](README.md) · [Search implementation](../R/tuning.R) · [Original training charts](../docs/originals/models.md) · [R Markdown](04-tuning.Rmd)



## Keep model selection separate from evaluation

The original R work explored Bayesian optimization. Its complete trial history was unavailable. This chapter documents a **new nine-trial search** on the application table. The code saves each candidate, every evaluation round and all three fold scores.

| Partition | Applications | Positive cases | Use |
| --- | ---: | ---: | --- |
| Inner fit | 172,206 | 13,902 | Learn the preprocessing and fit each trial |
| Inner validation | 43,052 | 3,476 | Select settings and the boosting round |
| Outer validation | 92,253 | 7,447 | Evaluate the refit after selection |

The inner 80/20 split uses seed 42 on the 215,258 outer training rows. The [entry point](../scripts/tune.R) passes only those rows to the search. Candidate fits rebuild their LightGBM datasets so a change to minimum leaf size takes effect.

## Define the search space


``` r
source("../R/tuning.R", local = TRUE)
grid <- candidates()
nrow(grid)
```

```
## [1] 192
```

``` r
sapply(grid, function(x) paste(sort(unique(x)), collapse = ", "))
```

```
##         learning_rate            num_leaves             max_depth
## "0.035, 0.065, 0.095"          "15, 31, 63"             "5, 7, 9"
##      min_data_in_leaf      feature_fraction      bagging_fraction
##             "60, 180"           "0.55, 0.8"              "0.7, 1"
```

The grid excludes leaf counts above `2^max_depth`. A bagging frequency of one activates row sampling whenever the fraction falls below one. Each trial can train for up to 450 rounds, with early stopping after 40 rounds without improvement on inner validation AUC.

## Reproduce the first adaptive choice

Five random configurations initialize the search. For each of the next four choices a Gaussian process estimates the possible improvement over the best inner AUC seen so far. A candidate can look attractive because it has a high estimated score or because the estimate is uncertain.


``` r
trials <- read.csv("../results/tuning/trials.csv")
first <- trials[1:5, ]
ei <- expected_improvement(grid, first$candidate, first$auc)
chosen <- which.max(ei)
stopifnot(chosen == trials$candidate[6])
c(candidate_for_trial_6 = unname(chosen))
```

```
## candidate_for_trial_6
##                    37
```

This calculation uses only the first five scores. It reproduces candidate 37 directly from the published logs. The candidate number indexes the filtered grid in its original row order.

![Inner validation AUC of the nine trials in search order](../docs/figures/search.png)


``` r
knitr::kable(trials[c("trial", "candidate", "method", "best_round", "evaluated", "auc")],
             format = "pipe", digits = 6,
             col.names = c("Trial", "Grid row", "Method", "Best round", "Rounds run", "Inner AUC"))
```



| Trial| Grid row|Method               | Best round| Rounds run| Inner AUC|
|-----:|--------:|:--------------------|----------:|----------:|---------:|
|     1|       43|Initial              |        417|        450|  0.760691|
|     2|      188|Initial              |        242|        282|  0.758634|
|     3|       90|Initial              |        151|        191|  0.757241|
|     4|      181|Initial              |        395|        435|  0.760139|
|     5|       93|Initial              |        150|        190|  0.757583|
|     6|       37|Expected improvement |        381|        421|  0.760446|
|     7|      142|Expected improvement |        285|        325|  0.759485|
|     8|       34|Expected improvement |        424|        450|  0.760532|
|     9|       19|Expected improvement |        419|        450|  0.759855|

The very first draw remained the best. Trials 6 and 8 came close. Nine evaluations cover only a small fraction of 192 possibilities. Calling the selected settings optimal would overstate what this search establishes.

## Choose a round as well as a configuration


``` r
winner <- trials[which.max(trials$auc), ]
knitr::kable(data.frame(parameter = names(grid),
                         value = as.numeric(unlist(winner[names(grid)]))), format = "pipe")
```



|parameter        |   value|
|:----------------|-------:|
|learning_rate    |   0.035|
|num_leaves       |  31.000|
|max_depth        |   9.000|
|min_data_in_leaf | 180.000|
|feature_fraction |   0.550|
|bagging_fraction |   0.700|

``` r
log <- read.csv("../results/tuning/learning.csv")
subset(log, trial == winner$trial & round %in% c(winner$best_round, winner$evaluated))
```

```
##     trial round train_auc inner_auc
## 417     1   417 0.8218761 0.7606907
## 450     1   450 0.8258924 0.7606393
```

![Training and inner validation AUC at every round of the selected trial](../docs/figures/learning-curve.png)

Training AUC continued to rise after round 417. The validation curve flattened near 0.7607. The winning trial reached the 450-round cap, with its highest validation score at **417**. The refit uses that earlier round.

## Check stability at the selected settings


``` r
folds <- read.csv("../results/tuning/folds.csv")
knitr::kable(folds[c("fold", "rows", "positives", "roc_auc", "average_precision")],
             format = "pipe", digits = 4)
```



| fold|  rows| positives| roc_auc| average_precision|
|----:|-----:|---------:|-------:|-----------------:|
|    1| 71753|      5793|  0.7622|            0.2459|
|    2| 71753|      5793|  0.7664|            0.2493|
|    3| 71752|      5792|  0.7572|            0.2431|

``` r
c(mean_auc = mean(folds$roc_auc), sd_auc = sd(folds$roc_auc))
```

```
##    mean_auc      sd_auc
## 0.761932064 0.004621501
```

Each fold relearns the design matrix from its fitting rows. The AUC range, roughly 0.7572 to 0.7664, gives context for tiny differences between settings. The folds overlap the data used to choose the settings, so this is a stability check. A nested estimate would require repeating the entire search within each fold.

Finally, the script relearns preprocessing on all 215,258 training examples and fits a 417-round model before scoring the outer validation rows.

```sh
Rscript scripts/tune.R demo
Rscript scripts/tune.R application data/raw
```

![Gain shares of the fixed and tuned LightGBM models](../docs/figures/gain-comparison.png)

The demo uses five short synthetic trials. Application mode produces the full set of logs in `artifacts/tuning-application/`.

[← Training](03-training.md) · [Trial parameters](../results/tuning/trials.csv) · [Learning curves](../results/tuning/learning.csv) · [Next · Validation →](05-validation.md)
