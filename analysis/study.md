# HOMECREDIT Default Risk

**Dao Viet Khanh**  ·  Retail credit risk internship project  ·  March 2025

[Five chapters](README.md) · [Project overview](../README.md) · [PDF case study](../docs/case-study.pdf) · [Data and setup](../data/README.md)

How much of a model's ranking ability survives when we keep fewer predictors? I studied this question using the HOMECREDIT competition data. The outcome is `TARGET = 1`, the dataset's indicator of payment difficulty. It does not specify a monetary loss.

This case study covers the four fixed models and the historical replay. The expanded analysis includes [tuning](04-tuning.md) and [validation](05-validation.md). This notebook reads aggregate tables. It can be knitted without any applicant records. The training scripts linked below reproduce the new comparison from raw data.



## 1. What does the target measure?


``` r
profile <- result("profile")
total <- sum(profile$applications)
positive <- sum(profile$applications[profile$TARGET == 1])
prevalence <- positive / total
```

Of **307,511** applications, **24,825** had payment difficulties. A rule that assigned everyone to the majority class would be 91.93% accurate and miss every positive case. ROC-AUC measures the probability of ranking a random positive above a random negative, giving half credit for a tie. Average precision summarizes precision as recall increases.


| Target|    Rows| Mean age| Median income| Score 1| Score 2| Score 3|
|------:|-------:|--------:|-------------:|-------:|-------:|-------:|
|      0| 282,686|     44.2|       148,500|   0.511|   0.523|   0.521|
|      1|  24,825|     40.8|       135,000|   0.387|   0.411|   0.391|

The last three columns are means over observed external scores. The amount fields use the dataset's units. These group averages describe this sample and cannot establish why an individual had payment difficulties.

## 2. External scores and missing data


``` r
coverage <- result("availability")
stopifnot(sum(coverage$applications) == total, sum(coverage$positives) == positive)
show_table(transform(coverage, positive_rate = pct(positive_rate)),
           col.names = c("Scores available", "Rows", "Positives", "Positive rate"),
           format.args = list(big.mark = ","))
```



| Scores available|    Rows| Positives|Positive rate |
|----------------:|-------:|---------:|:-------------|
|                0|     172|        14|8.14%         |
|                1|  36,737|     3,645|9.92%         |
|                2| 161,013|    13,168|8.18%         |
|                3| 109,589|     7,998|7.30%         |

![Payment difficulty falls from 33.2% in the lowest band to 1.7% in the highest observed band.](../docs/figures/score-bands.png)

The three score fields have different coverage. `EXT_SOURCE_1` is missing in 56.4% of applications, compared with 0.2% for score 2 and 19.8% for score 3. Averaging the observed scores keeps applications with partial coverage. The score bands also mix different combinations of sources. The highest observed band has only 11 positive cases out of 637 applications.

[Application features](../R/features.R) include the number of sources present, the minimum, mean and maximum, squared scores, pairwise products and the three-way product. Other features include annuity divided by credit and goods price divided by income. Undefined ratios are missing. The employment field contains 55,374 instances of the placeholder `365243`, which the code removes before calculating tenure.

## 3. Keeping one row per application

Joining payment rows directly to monthly balances would multiply records. The [history module](../R/history.R) first summarizes each branch at the appropriate key.

| Source | First grouping | Examples retained |
| --- | --- | --- |
| Bureau balance | Bureau loan | Months observed and months in overdue statuses 1–5 |
| Bureau | Applicant | Contract counts, active credits, average debt |
| Point-of-sale and cash balances | Previous loan | Latest and maximum days past due, remaining installments |
| Installment payments | Scheduled installment, then loan | Late and short payments, mutually exclusive delay bands |
| Credit card balances | Previous loan | Current utilization and 3, 6, 9, 12, 18 and 24-month averages |
| Previous applications | Applicant | Approval and refusal counts, amount and term summaries |

The most recent month has the **largest** offset. Month −1 comes after month −8. For credit cards, utilization is balance divided by limit. The windows end at the most recent observed month for each account. If an installment has partial payments, the code adds them before checking for a shortfall. A loan's summary gets one vote in each applicant-level mean, regardless of its number of monthly rows.

The public history implementation selects a subset of the original aggregates. The historical replay below uses the original prepared matrix, including its original preprocessing. Their columns and results are not interchangeable.

## 4. A comparison anyone can run

The [training entry point](../run.R) uses a stratified 70/30 split with seed 69. The application-only comparison fits all four models on the same rows. It learns medians, missingness flags, category levels and constant-column removal on the training partition. Applicant IDs never enter the design matrix.


|Partition  | Applications| Positive cases|
|:----------|------------:|--------------:|
|train      |      215,258|         17,378|
|validation |       92,253|          7,447|

The ridge model uses a penalty of 0.01. XGBoost runs for 200 rounds, and both LightGBM fits run for 600. The reduced fit keeps the 25 predictors with the largest training gain in the first LightGBM fit. The validation labels play no role in this ranking.


``` r
models <- result("application/metrics")
show_table(models[c("model", "features", "roc_auc", "average_precision", "positives_in_top")],
           digits = c(0, 0, 4, 4, 0),
           col.names = c("Model", "Inputs", "ROC-AUC", "Average precision", "Cases in top 10%"))
```



|Model            | Inputs| ROC-AUC| Average precision| Cases in top 10%|
|:----------------|------:|-------:|-----------------:|----------------:|
|Ridge logistic   |     84|  0.7466|            0.2214|             2360|
|XGBoost          |     84|  0.7651|            0.2477|             2570|
|LightGBM         |     84|  0.7671|            0.2498|             2558|
|LightGBM reduced |     25|  0.7633|            0.2456|             2543|

LightGBM had the best overall ranking. XGBoost captured 2,570 positive cases among the highest-scored 9,226 applications, compared with 2,558 for LightGBM. The models differ by just 12 cases at that cutoff. A model's ranking across all thresholds can differ from its ranking at one cutoff.

## 5. Replaying the historical LightGBM model


``` r
replay <- result("replay/metrics")
stopifnot(identical(split, result("replay/split")))
precision <- replay$positives_in_top / replay$top_scored
baseline <- split$positives[2] / split$rows[2]
lift <- precision / baseline
```

With 387 prepared predictors, the [replay](../scripts/replay.R) selected round **1130**. Validation ROC-AUC reached **0.7903** and average precision reached **0.2833**. Of the 9,226 highest-scored applications, 2,820 were positive. That corresponds to **30.57% precision**, **37.87% recall** and **3.79 times** the validation prevalence.

![The maximum and mean external scores account for the two largest shares of LightGBM split gain.](../docs/figures/gain.png)

The [top 30 features](../docs/figures/gain-30.png) include bureau summaries and previous payment records. The three leading predictors all use external scores. Together they contribute 21.25% of split gain. Correlated inputs can substitute for each other, so their individual ranks may change across fits. The original matrix was prepared before splitting, and the same validation split determined when to stop training. The difference from the application-only fit cannot be attributed solely to loan history.

## 6. How much does feature selection cost?

![The original 20-run experiment reaches 0.7877 ROC-AUC at 100 features and 0.7906 at 300.](../docs/figures/feature-count.png)


``` r
sweep <- result("feature_sweep")
best <- sweep[which.max(sweep$validation_auc), ]
gap <- best$validation_auc - sweep$validation_auc[sweep$features == 100]
```

The best recorded validation score used **300 inputs**. Using 100 cost **0.0029 ROC-AUC**. Repeating the comparison on the same split makes this an exploratory choice. The last point retains the notebook's label of 388, while the saved matrix contains 387 predictors after excluding the ID and target. The original labels are preserved in the [sweep table](../results/feature_sweep.csv).

### Separate results from the internship report


|Model                   | Validation ROC-AUC| Reported Kaggle ROC-AUC|
|:-----------------------|------------------:|-----------------------:|
|Logistic regression     |             0.6895|                 0.70044|
|XGBoost                 |             0.7839|                 0.78040|
|LightGBM                |             0.7891|                 0.78621|
|LightGBM (125 features) |             0.7886|                 0.78507|

The report compared a different set of runs. Its reduced LightGBM lost 0.0005 validation ROC-AUC and 0.00114 Kaggle ROC-AUC. The Kaggle values are historical submission scores. The competition test labels were unavailable for local verification.

## 7. What remains uncertain?

Repeated selection on one validation split can make small improvements look more reliable than they are. A follow-up experiment would repeat feature selection inside each training fold, reserve an untouched evaluation sample, and check calibration and subgroup errors. The model ranks competition records. This analysis does not establish that its scores are suitable for lending decisions.
