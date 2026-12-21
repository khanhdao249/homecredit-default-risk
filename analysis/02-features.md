# 02 · Build one feature row per application

[Analysis guide](README.md) · [Original join and cleaning diagrams](../docs/originals/engineering.md) · [R Markdown](02-features.Rmd)



## Start with a single application

The [application builder](../R/features.R) separates quantities calculated within a row from quantities learned across rows. The example uses simulated applications, so you can change the inputs without downloading competition data.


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

The [EDA](01-exploration.md) uses fractional ages and tenures to preserve detail in its plots. The training columns use whole years.

## Keep the grain of the loan histories

![Original application and loan relationships](../docs/originals/report/schema.png)

Suppose a loan has 12 monthly balances and 10 installments. Joining both histories directly by loan would create 120 rows. The [history code](../R/history.R) reduces each history to a unique key before joining it. This prevents a month or an installment from being counted repeatedly.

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

1. Extract category levels from fitting rows. Unknown and missing categories have zeros across the corresponding indicators.
2. For each numeric variable with missing training values, create a flag. Impute non-finite entries with the training median. Skip fields that have no finite training values.
3. Drop columns that are constant on the fitting rows. Apply the same column layout to evaluation rows. Repeat this procedure inside each tuning split and fold.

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

The data contain **44 fields** after row-level engineering, expanding to **84 model inputs**. Some indicator pairs encode opposite answers to the same question. Others mark the same missing measurements. The audit flags absolute Pearson correlations of at least 0.90. The main comparison keeps these columns and uses a separate training-gain experiment to reduce the feature count. Correlated variables complicate the interpretation of individual coefficients and ranks.

The six-table history path is optional. Its joins, model fits, tuning and test export were exercised with synthetic records. The [historical matrix](study.md) comes from an earlier preparation process and contains 387 predictors.

[← Exploration](01-exploration.md) · [Field audit](../results/exploration/features.csv) · [Encoded columns](../results/exploration/design.csv) · [Next · Model training →](03-training.md)
