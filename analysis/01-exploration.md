# 01 · Who experienced payment difficulty?

[Analysis guide](README.md) · [Original EDA charts](../docs/originals/exploration.md) · [Original score charts](../docs/originals/scores.md) · [R Markdown](01-exploration.Rmd)



## Start with the denominator

HOMECREDIT records `TARGET = 1` when an applicant experienced payment difficulty under the competition definition. This is a binary outcome. It gives no information about the amount lost.


``` r
profile <- read.csv("../results/profile.csv")
n <- sum(profile$applications)
cases <- with(profile, sum(TARGET * applications))
knitr::kable(data.frame(applications = n, positive = cases, prevalence = cases / n,
                        accuracy_if_always_negative = 1 - cases / n),
             format = "pipe", digits = 5)
```



| applications| positive| prevalence| accuracy_if_always_negative|
|------------:|--------:|----------:|---------------------------:|
|       307511|    24825|    0.08073|                     0.91927|

Predicting zero for everybody would be right **91.93%** of the time and miss every positive case. This motivates evaluating ranking, precision and recall. The descriptive charts below use all labeled records. Model fitting has its own partitions.

## Compare distributions, then check the averages

![Age, tenure, income and children by outcome](../docs/figures/population.png)

Each curve has its own group denominator. A taller peak indicates a concentration of values in that range. The employment placeholder `365243` disappears before conversion to years. The income plot leaves out values of 500,000 and above to show the distribution's center. The tests keep the full income range.


``` r
tests <- read.csv("../results/exploration/tests.csv")
selected <- subset(tests, variable %in% c("Age", "Tenure", "Income", "Children"))
selected$p_value <- format.pval(selected$p_value, digits = 3, eps = 1e-12)
knitr::kable(selected, format = "pipe", digits = 3, row.names = FALSE,
             col.names = c("Variable", "Difference", "95% lower", "95% upper", "Welch p"))
```



|Variable | Difference|  95% lower| 95% upper|Welch p |
|:--------|----------:|----------:|---------:|:-------|
|Age      |     -3.431|     -3.581|    -3.282|<1e-12  |
|Tenure   |     -1.706|     -1.779|    -1.634|<1e-12  |
|Income   |  -3465.961| -12763.636|  5831.714|0.465   |
|Children |      0.051|      0.041|     0.061|<1e-12  |

Differences subtract the average for `TARGET = 0` from the average for `TARGET = 1`. Applicants with payment difficulties were on average **3.43 years younger** and had **1.71 fewer years of employment** among those with known tenure. The mean income difference has a wide interval spanning zero. The [group summaries](../results/exploration/summaries.csv) also show how income medians differ. These comparisons are exploratory and unadjusted.

## What changes across groups?

![Payment difficulty by education and income bracket](../docs/figures/education-income.png)

A group with few observations can have a striking rate and very little evidence behind it. The academic degree category has just three positive cases. Reconstruct the two-way table to see how much each group contributes.


``` r
groups <- read.csv("../results/exploration/categories.csv")
edu <- subset(groups, variable == "Education")
counts <- with(edu, cbind(positive = positives, negative = rows - positives))
rownames(counts) <- edu$group
knitr::kable(counts, format = "pipe")
```



|                              | positive| negative|
|:-----------------------------|--------:|--------:|
|Academic degree               |        3|      161|
|Higher education              |     4009|    70854|
|Incomplete higher             |      872|     9405|
|Secondary / secondary special |    19524|   198867|
|Lower secondary               |      417|     3399|

``` r
test <- chisq.test(counts)
c(chi_squared = unname(test$statistic), df = unname(test$parameter),
  cramers_v = sqrt(unname(test$statistic) / sum(counts)))
```

```
##  chi_squared           df    cramers_v
## 1.019213e+03 4.000000e+00 5.757079e-02
```

With two outcome classes, Cramér's V simplifies to the expression above. The large sample makes small associations detectable. These group averages cannot establish a causal effect or justify a lending rule.

![Rates by occupation, including missing occupations](../docs/figures/occupations.png)

![Rates across family, ownership, gender and contract groups](../docs/figures/household.png)

Each dot is the positive share **within** its group. The dashed line marks 8.07% overall. The code pools categories with fewer than 30 rows, then omits any residual pool below 30. Group totals can therefore fall short of the full sample.

## Explore the three external scores

![External score densities split by outcome](../docs/figures/external-scores.png)

The three measures overlap substantially across outcomes, but lower scores occur more often in the positive group. The mean uses whichever scores are available. For 172 applicants all three are missing.

![Payment difficulty rates by mean available score](../docs/figures/score-bands.png)


``` r
one <- read.csv("../results/exploration/single_scores.csv")
one$missing <- sprintf("%.2f%%", one$missing * 100)
knitr::kable(one, format = "pipe", digits = 4,
             col.names = c("Score", "Available", "Missing", "Validation", "Cases", "ROC-AUC"))
```



|Score        | Available|Missing | Validation| Cases| ROC-AUC|
|:------------|---------:|:-------|----------:|-----:|-------:|
|EXT_SOURCE_1 |    134133|56.38%  |      40240|  3016|  0.6682|
|EXT_SOURCE_2 |    306851|0.21%   |      92055|  7432|  0.6586|
|EXT_SOURCE_3 |    246546|19.83%  |      73963|  5744|  0.6832|

![Three separate logistic models based on one available score](../docs/figures/single-score-roc.png)

Each logistic model gets its own stratified 70/30 split **after** removing rows missing that particular score. Score 3 has the highest observed AUC, while score 2 covers nearly everyone. The validation populations differ. This is why the next stage retains both score values and indicators of availability.

## Run the analysis

From the repository root with [the training CSV](../data/README.md) in place, run both commands.

```sh
Rscript scripts/profile.R data/raw
Rscript scripts/explore.R data/raw
```

[Profile code](../scripts/profile.R) · [Distributions, Welch tests and logistic fits](../R/exploration.R) · [Aggregate tables](../results/exploration/) · [Next · Feature engineering →](02-features.md)
