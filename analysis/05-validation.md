# 05 · Validate ranking, case capture and calibration

[Analysis guide](README.md) · [Evaluation code](../R/evaluation.R) · [Diagnostic code](../R/diagnostics.R) · [R Markdown](05-validation.Rmd)



## Did tuning change the ranking?

I compared the application models on **92,253 validation rows**, including 7,447 cases of payment difficulty. I chose the tuning settings and round count on an inner split. I reused the outer validation sample for several model and feature comparisons, so I would test the final choice on a later period.


``` r
fixed <- read.csv("../results/application/performance.csv")
tuned <- read.csv("../results/tuning/performance.csv")
all_fits <- rbind(fixed, tuned)
knitr::kable(all_fits[c("model", "roc_auc", "average_precision", "brier", "log_loss")],
  format = "pipe", digits = 5,
  col.names = c("Model", "ROC-AUC", "Avg. precision", "Brier", "Log loss"))
```



|Model            | ROC-AUC| Avg. precision|   Brier| Log loss|
|:----------------|-------:|--------------:|-------:|--------:|
|Ridge logistic   | 0.74656|        0.22140| 0.06876|  0.24995|
|XGBoost          | 0.76506|        0.24768| 0.06754|  0.24426|
|LightGBM         | 0.76709|        0.24984| 0.06743|  0.24369|
|LightGBM reduced | 0.76331|        0.24558| 0.06763|  0.24478|
|Tuned LightGBM   | 0.76718|        0.25016| 0.06742|  0.24370|

``` r
base <- subset(fixed, model == "LightGBM")
c(auc_change = tuned$roc_auc - base$roc_auc,
  extra_cases = tuned$positives_in_top - base$positives_in_top)
```

```
##   auc_change  extra_cases
## 9.242653e-05 1.400000e+01
```

I gained **212 cases over ridge logistic regression** and two over XGBoost at the same 10% review capacity. Fine-tuning contributed 14 cases over fixed LightGBM and about 0.00009 ROC-AUC. The fixed model had marginally lower log loss. The choice of model family mattered more here than tuning the number and shape of trees.

![Validation ROC-AUC of the application fits and credit history model](../docs/figures/comparison.png)

I included a [credit history model](study.md) for context. I used 387 previously prepared predictors and reused the validation split for early stopping. Its 0.7903 ROC-AUC cannot isolate the effect of adding history.

## Read the two ranking curves together

![ROC curves on validation data](../docs/figures/roc.png)

ROC-AUC summarizes how often the model ranks a randomly drawn positive above a randomly drawn negative, counting a tie as half a success. The diagonal represents random ordering. The two application LightGBM curves nearly overlap.

![Precision against recall for the same models](../docs/figures/precision-recall.png)

With only 8.07% positives, a high true-positive rate can still come with many false alarms. Average precision weights the precision at each distinct score by the increase in recall. The random-order reference is the validation prevalence. The saved graphics sample points for display. Metrics use every distinct score before sampling.

Compare individual fits, including XGBoost and reduced LightGBM, in the [six ROC panels](../docs/figures/roc-panels.png) and [six precision–recall panels](../docs/figures/pr-panels.png).

## What if only one application in ten could be reviewed?


``` r
cap <- read.csv("../results/tuning/capacity.csv")
knitr::kable(cap[c("fraction", "selected", "caught", "missed", "precision", "recall", "lift")],
             format = "pipe", digits = 4,
             col.names = c("Share", "Reviewed", "Found", "Missed", "Precision", "Recall", "Lift"))
```



| Share| Reviewed| Found| Missed| Precision| Recall|   Lift|
|-----:|--------:|-----:|------:|---------:|------:|------:|
|  0.01|      923|   429|   7018|    0.4648| 0.0576| 5.7578|
|  0.05|     4613|  1545|   5902|    0.3349| 0.2075| 4.1490|
|  0.10|     9226|  2572|   4875|    0.2788| 0.3454| 3.4535|
|  0.20|    18451|  4008|   3439|    0.2172| 0.5382| 2.6910|
|  0.50|    46127|  6202|   1245|    0.1345| 0.8328| 1.6656|
|  1.00|    92253|  7447|      0|    0.0807| 1.0000| 1.0000|

![Share of all positive cases captured as review volume increases](../docs/figures/capture.png)

The top tenth contains **2,572 of the 7,447 positive cases**. Precision is 27.88%, recall is 34.54%, and the positive rate is 3.45 times the full validation rate. Expanding to one fifth would find 1,436 additional cases and require 9,225 extra reviews.


``` r
top <- subset(cap, fraction == 0.10)
totals <- subset(cap, fraction == 1)
tab <- rbind(
  Selected = c(Positive = top$caught, Negative = top$false_positives),
  Remaining = c(Positive = top$missed,
                Negative = totals$false_positives - top$false_positives)
)
stopifnot(sum(tab) == totals$selected, sum(tab[, 1]) == totals$caught)
knitr::kable(tab, format = "pipe")
```



|          | Positive| Negative|
|:---------|--------:|--------:|
|Selected  |     2572|     6654|
|Remaining |     4875|    78152|

This cutoff illustrates limited review capacity. It rounds the target count up and includes tied scores. No operating threshold has been optimized against financial costs.

## Do probabilities match observed rates?

![Observed versus mean predicted probability in validation deciles](../docs/figures/calibration.png)


``` r
bins <- read.csv("../results/tuning/calibration.csv")
bins$gap_pp <- 100 * (bins$observed - bins$predicted)
knitr::kable(bins[c("decile", "rows", "predicted", "observed", "gap_pp")],
             format = "pipe", digits = 4,
             col.names = c("Decile", "Rows", "Mean prediction", "Observed", "Gap in points"))
```



| Decile| Rows| Mean prediction| Observed| Gap in points|
|------:|----:|---------------:|--------:|-------------:|
|      1| 9225|          0.2777|   0.2788|        0.1146|
|      2| 9225|          0.1469|   0.1557|        0.8772|
|      3| 9225|          0.1014|   0.1036|        0.2232|
|      4| 9226|          0.0759|   0.0758|       -0.0121|
|      5| 9225|          0.0588|   0.0584|       -0.0332|
|      6| 9225|          0.0462|   0.0444|       -0.1741|
|      7| 9226|          0.0363|   0.0354|       -0.0871|
|      8| 9225|          0.0279|   0.0266|       -0.1381|
|      9| 9225|          0.0205|   0.0182|       -0.2326|
|     10| 9226|          0.0121|   0.0103|       -0.1841|

``` r
p <- totals$precision
c(constant_rate_brier = p * (1 - p), model_brier = tuned$brier)
```

```
## constant_rate_brier         model_brier
##          0.07420735          0.06742272
```

Decile 1 has the highest predicted risk. Its observed and predicted rates are close. Decile 2 has a larger gap, about 0.88 percentage points. The constant-rate comparison uses the observed validation prevalence as a descriptive reference. Lower Brier scores and log loss indicate a better probability fit.

The deciles use average ranks. The first bin has 9,225 rows, while a 10% capacity rounded up includes 9,226. This explains the slight difference in observed rates.

## Limits of this validation

I would keep logistic regression as a benchmark and validate the tree models on applications from a later period. I would check errors within groups and compare the cost of missed cases with the workload of extra reviews. The target measures payment difficulty. It cannot tell me how applicants would have fared under a different approval policy.

[← Tuning](04-tuning.md) · [Aggregate results](../results/README.md) · [Figure collection](../docs/originals/README.md) · [Back to project](../README.md)
