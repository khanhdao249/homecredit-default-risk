# 02 · Build one feature row per application

[Analysis guide](README.md) · [Join and cleaning diagrams](../docs/originals/engineering.md) · [R Markdown](02-features.Rmd)



## Start with a single application

I separated the [features I could calculate for one application](../R/features.R) from the quantities I had to learn from the training set. I used a simulated applicant to test a missing external score and zero credit amount.


``` r
library(data.table)
source("../R/demo.R", local = TRUE)
source("../R/features.R", local = TRUE)
app <- demo_applications(100)
app[1, c("EXT_SOURCE_2", "EXT_SOURCE_3") := list(0.4, 0.6)]
app[1, AMT_CREDIT := 0]
x <- application_features(app)
x[1, .(Y_EMPLOYED, EXT_AVAILABLE, EXT_SOURCE_MEAN, EXT_PRODUCTS,
       ANNUITY_TO_CREDIT_RATIO)]
```

```
##    Y_EMPLOYED EXT_AVAILABLE EXT_SOURCE_MEAN EXT_PRODUCTS
##         <num>         <num>           <num>        <num>
## 1:         NA             2             0.5           NA
##    ANNUITY_TO_CREDIT_RATIO
##                      <num>
## 1:                      NA
```

The first row has the placeholder employment date and no first score. The two observed scores average to 0.5. Multiplying all three produces a missing value. A zero denominator also produces a missing ratio, so no infinity reaches the model.

| Inputs | Calculation | What it describes |
| --- | --- | --- |
| Birth, employment, registration, ID dates | Negate day offsets, divide by 365.25 or 30, round down | Completed years or approximate months |
| Employment and phone-change offsets | Within the latest 365 days | Recent changes |
| Annuity, credit, income, goods price | Annuity / credit, income / credit, goods / income, goods / credit | Relative size of the obligation and purchase |
| Three external scores | Count, mean, minimum, maximum, squares, pairwise and three-way products | Availability, level and interactions |
| Document flags | Sum observed flags | Number of documents indicated |

For a loan of 100,000 with an annuity of 5,000, income of 60,000 and goods worth 90,000, I get four different views of the obligation.

| Ratio | Value | Interpretation |
| --- | ---: | --- |
| Annuity / credit | 0.05 | The stated payment is 5% of the loan amount. |
| Income / credit | 0.60 | Reported income equals 60% of the principal. |
| Goods / income | 1.50 | The purchase costs 1.5 times reported income. |
| Goods / credit | 0.90 | The listed price is 90% of the credit amount. |

I used fractional ages and tenures in the [EDA](01-exploration.md) and completed years when training the models. I treated the employment code `365243` as missing on 55,374 rows. Leaving it in would have produced impossible tenures and a misleading recent-job flag.

## How I avoided counting the same payment twice

![application and loan relationships](../docs/originals/report/schema.png)

A loan with 12 monthly balances and 10 installments would generate 120 rows if I joined those tables directly. In the [history pipeline](../R/history.R) I aggregated both branches separately before joining by loan. I then reduced the loan records to one row per applicant.

| Branch | Group first | Summarize for each applicant |
| --- | --- | --- |
| Bureau balance → bureau | Bureau loan | Contracts, active debts and months overdue |
| Point of sale → previous application | Previous loan | Latest remaining installments, current and peak days past due |
| Installments → previous application | Scheduled installment, then loan | Counts of short or late installments, days late and delay bands |
| Credit card → previous application | Previous loan | Utilization over 3, 6, 9, 12, 18 and 24 months |
| Previous applications → application | Applicant | Approvals, refusals, amounts, terms and means of loan summaries |

Month −1 is more recent than month −12. Card utilization windows end at the most recent observed month for each account. Applicants without prior loans remain in the table. The code checks that joins preserve the number and order of applications.

### Work through a split payment


``` r
source("../R/history.R", local = TRUE)
payments <- data.table(
  SK_ID_CURR = 1L, SK_ID_PREV = 2L, NUM_INSTALMENT_VERSION = 1L,
  NUM_INSTALMENT_NUMBER = c(1L, 1L, 2L),
  DAYS_INSTALMENT = c(-60, -60, -30),
  DAYS_ENTRY_PAYMENT = c(-61, -58, -30),
  AMT_INSTALMENT = 100, AMT_PAYMENT = c(60, 40, 90)
)
installment_history(payments)[, .(INST_COUNT, INST_LATE, INST_DAYS_LATE, INST_SHORT)]
```

```
##    INST_COUNT INST_LATE INST_DAYS_LATE INST_SHORT
##         <int>     <int>          <num>      <int>
## 1:          2         1              2          1
```

The first installment was covered in full, but the last 40 arrived two days late. The next installment was paid on its due date and fell short by 10. The three payment rows describe **two installments**, with one late payment and one short payment.

## Learn preprocessing from fitting rows


``` r
fit <- seq_len(nrow(x)) <= 80
x[!fit, NAME_INCOME_TYPE := "Unseen"]
matrix_x <- design_matrix(x, fit)
stopifnot(all(is.finite(matrix_x)),
          !any(grepl("Unseen", colnames(matrix_x))),
          !any(c("TARGET", "SK_ID_CURR") %in% colnames(matrix_x)))
matrix_x[1, c("EXT_SOURCE_1_NA", "EXT_SOURCE_MEAN", "EXT_AVAILABLE")]
```

```
## EXT_SOURCE_1_NA EXT_SOURCE_MEAN   EXT_AVAILABLE
##             1.0             0.5             2.0
```

1. I learned category levels from fitting rows. Unknown and missing categories have zeros across the corresponding indicators.
2. I flagged missing numeric values when the training column had gaps, filled them with the training median and skipped columns with no finite training values.
3. I removed constant columns and applied the same layout to the validation rows. I repeated these steps in each tuning split and fold.

![Training missingness before imputation](../docs/figures/feature-missingness.png)

## Audit the real application matrix


``` r
raw <- read.csv("../results/exploration/features.csv")
encoded <- read.csv("../results/exploration/design.csv")
pairs <- read.csv("../results/exploration/correlated_pairs.csv")
c(fields = nrow(raw), predictors = nrow(encoded), correlated_pairs = nrow(pairs))
```

```
##           fields       predictors correlated_pairs
##               44               84               27
```

``` r
knitr::kable(head(pairs, 5), format = "pipe", digits = 3)
```



|first                         |second                             | correlation|
|:-----------------------------|:----------------------------------|-----------:|
|AMT_CREDIT                    |AMT_GOODS_PRICE                    |       0.987|
|NAME_CONTRACT_TYPE_Cash.loans |NAME_CONTRACT_TYPE_Revolving.loans |      -1.000|
|FLAG_OWN_CAR_N                |FLAG_OWN_CAR_Y                     |      -1.000|
|FLAG_OWN_REALTY_N             |FLAG_OWN_REALTY_Y                  |      -1.000|
|DEF_30_CNT_SOCIAL_CIRCLE_NA   |DEF_60_CNT_SOCIAL_CIRCLE_NA        |       1.000|

I encoded 44 fields into 84 model inputs. I checked for pairs with an absolute training correlation of at least 0.90. Some indicators represent opposite answers to the same question. Others flag the same missing measurement. I kept these columns for the main comparison and interpreted the coefficients in light of that overlap.

## Did the loan ratios or score features help more?

I fit ridge logistic regression and LightGBM four times each. I kept all three individual scores, date transformations and raw monetary amounts in the core. I then tested the four ratios and eleven score features separately and together. I dropped each group before encoding so the corresponding missingness flags came out too. I held the split, penalty and boosting settings fixed.


``` r
experiment <- read.csv("../results/application/feature_groups.csv")
experiment$extra_cases <- with(experiment, positives_in_top -
  ave(positives_in_top, model, FUN = function(v) v[1]))
knitr::kable(experiment[c("group", "model", "roc_auc", "positives_in_top", "extra_cases")],
             format = "pipe", digits = 4,
             col.names = c("Fields", "Model", "ROC-AUC", "Cases in top 10%", "Change vs core"))
```



|Fields                |Model          | ROC-AUC| Cases in top 10%| Change vs core|
|:---------------------|:--------------|-------:|----------------:|--------------:|
|Core                  |Ridge logistic |  0.7431|             2309|              0|
|Core                  |LightGBM       |  0.7590|             2524|              0|
|Core + ratios         |Ridge logistic |  0.7464|             2346|             37|
|Core + ratios         |LightGBM       |  0.7674|             2563|             39|
|Core + score features |Ridge logistic |  0.7434|             2317|              8|
|Core + score features |LightGBM       |  0.7596|             2492|            -32|
|All                   |Ridge logistic |  0.7466|             2360|             51|
|All                   |LightGBM       |  0.7671|             2558|             34|

The ratios alone brought **37 more cases** into the ridge queue and **39 more** into the LightGBM queue. Adding score features on top of the ratios gained 14 cases for ridge and lost five for LightGBM. The best group depended on the model. In particular, the most important feature in the full tree model contributed little extra information as part of the score group.

I used [eight application fits](../scripts/feature_groups.R) for this comparison. I tested the optional history joins, training and prediction export on synthetic records. My [separate credit history experiment](study.md) used a prepared matrix with 387 predictors.

[← Exploration](01-exploration.md) · [Field audit](../results/exploration/features.csv) · [Encoded columns](../results/exploration/design.csv) · [Next · Model training →](03-training.md)
