# How I compared credit risk models for loan applications

[Project](../README.md) · [Slides](../docs/slides.pdf) · [Case study](../docs/case-study.pdf) · [Code by stage](README.md) · [R Markdown](study.Rmd)

I wanted to know what a more complex model would buy me in a loan approval process. I chose a fixed workload of one review per ten applications and counted how many cases of payment difficulty each model placed in that queue. I also measured how well the scores ranked applicants across all thresholds.

## What the application data told me

Of 307,511 labeled applications, 24,825 had a payment difficulty. A model predicting no difficulty every time would achieve 91.93% accuracy while missing all 24,825. I used ROC-AUC, average precision and recall at a fixed review capacity instead.

![Payment difficulty by external score band](../docs/figures/score-bands.png)

I found a strong gradient across the three external scores. Among applicants with a mean score up to 0.1, 883 of 2,657 experienced difficulty. In the highest observed band, just 11 of 637 did. I checked the denominators because the smallest bands support less precise estimates.

Only 109,589 applicants had all three scores. I kept the available values, counted them and added missingness indicators. I replaced 55,374 employment offsets coded as `365243` with missing values before calculating tenure. I learned medians and category levels separately inside each fitting partition. The [EDA](01-exploration.md) shows the distributions and coverage behind those choices.

## What changed when I engineered the features?

I divided annuity by credit and income by credit. I also divided the price of the goods by income and by credit. For a loan of 100,000, an annuity of 5,000 represents 5% of the principal. An annuity of 8,000 represents 8%. This ratio lets me compare repayment amounts across loan sizes. It is not an interest rate.

For a separate test I added the minimum, maximum, mean and count of available external scores, their squares, three pairwise products and the product of all three. I kept the three individual scores in every fit. I removed each group before encoding so its missing-value indicators also dropped out.


``` r
groups <- read.csv("../results/application/feature_groups.csv")
ridge <- subset(groups, model == "Ridge logistic")
tree <- subset(groups, model == "LightGBM")
stopifnot(identical(ridge$group, tree$group))
knitr::kable(data.frame(Fields = tree$group, Ridge = ridge$roc_auc,
                       LightGBM = tree$roc_auc, Cases = tree$positives_in_top),
             digits = 4, format = "pipe",
             col.names = c("Fields", "Ridge AUC", "LightGBM AUC", "LightGBM cases in top 10%"))
```



|Fields                | Ridge AUC| LightGBM AUC| LightGBM cases in top 10%|
|:---------------------|---------:|------------:|-------------------------:|
|Core                  |    0.7431|       0.7590|                      2524|
|Core + ratios         |    0.7464|       0.7674|                      2563|
|Core + score features |    0.7434|       0.7596|                      2492|
|All                   |    0.7466|       0.7671|                      2558|

The ratios lifted LightGBM from 0.7590 to 0.7674 ROC-AUC. Adding score summaries and interactions as well brought it to 0.7671. The mean external score still accounted for 22% of the full model’s split gain. A tree can use a summary heavily even when it could recover much the same information from the component scores. That is why I tested whole groups of features alongside the importance ranking.

I also built [installment and balance features](02-features.md) for a separate history pipeline. I combined partial payments before measuring shortfalls and lateness. I then summarized each loan before joining it to an applicant. Otherwise, a loan with 12 monthly balances and 10 installments could contribute 120 rows.

## How I trained the models

I held out 92,253 applications and fit the models on 215,258. My [ridge logistic model](03-training.md) uses an L2 penalty of 0.01. With the other inputs fixed, a coefficient of 0.0705 for working outside the registered city corresponds to about 7.3% higher predicted odds of payment difficulty. That is an association conditional on the other inputs. Related variables can share the same signal.

XGBoost and LightGBM can learn thresholds and interactions without a separate term for each combination. The trade-off is that an overall split-gain ranking cannot explain an individual score. I trained XGBoost for 200 rounds and fixed LightGBM for 600, then ran a [nine-trial search](04-tuning.md) on an inner split of the training rows.

![Training and inner validation AUC by boosting round](../docs/figures/learning-curve.png)

My first random configuration stayed ahead of the four other random draws and four Bayesian optimization trials. It peaked at 0.7607 inner ROC-AUC in round 417. I chose a learning rate of 0.035, up to 31 leaves, depth 9 and at least 180 rows per leaf. Three folds at those settings gave ROC-AUCs from 0.7572 to 0.7664. They overlap the tuning sample, so I use them to judge stability. I refit on all 215,258 training rows.

## What the review queue would contain


``` r
fixed <- read.csv("../results/application/performance.csv")
tuned <- read.csv("../results/tuning/performance.csv")
fits <- rbind(subset(fixed, model != "LightGBM reduced"), tuned)
knitr::kable(fits[c("model", "roc_auc", "average_precision", "log_loss", "positives_in_top")],
             digits = c(0, 4, 4, 5, 0), format = "pipe",
             col.names = c("Model", "ROC-AUC", "Average precision", "Log loss", "Cases in top 10%"))
```



|Model          | ROC-AUC| Average precision| Log loss| Cases in top 10%|
|:--------------|-------:|-----------------:|--------:|----------------:|
|Ridge logistic |  0.7466|            0.2214|  0.24995|             2360|
|XGBoost        |  0.7651|            0.2477|  0.24426|             2570|
|LightGBM       |  0.7671|            0.2498|  0.24369|             2558|
|Tuned LightGBM |  0.7672|            0.2502|  0.24370|             2572|

With the same 84 inputs, tuned LightGBM found **212 more cases** than logistic regression, 14 more than fixed LightGBM and two more than XGBoost. Fixed LightGBM had a slightly lower log loss. The two-case gap gives me little reason to choose between the tree libraries on this validation sample.

![Cases captured at different review volumes](../docs/figures/capture.png)

At 10% capacity the tuned model found 2,572 of 7,447 cases. Precision was 27.88% and recall was 34.54%. Doubling capacity would require 9,225 extra reviews to find 1,436 additional cases. I would compare that workload with the cost of missed cases before setting a threshold.

I would keep ridge logistic regression as my interpretable benchmark and take the ratio-based LightGBM model forward for a time-based comparison. I reused the validation split for several comparisons. I would confirm the results on later applications and check [calibration and subgroup errors](05-validation.md) before considering deployment.

## Appendix on credit history and feature selection

I evaluated a separate LightGBM model using 387 prepared application and history inputs. It reached [0.7903 ROC-AUC](../results/replay/performance.csv) and captured 2,820 cases in the top tenth. I prepared the matrix before splitting and used the validation rows to select round 1,130. Those differences prevent me from isolating the effect of credit history. I tested the optional six-table CSV pipeline with synthetic records because the full raw histories were unavailable.

![Top sources of split gain in the credit history model](../docs/figures/gain.png)

I also varied the number of ranked predictors over [20 runs](../results/feature_sweep.csv). ROC-AUC rose from 0.7877 at 100 inputs to 0.7906 at 300 on the same split. I keep the [competition scores](../results/report.csv) separate because the inputs and tuning differ from the matched application comparison.

![Validation ROC-AUC by number of ranked predictors](../docs/figures/feature-count.png)
