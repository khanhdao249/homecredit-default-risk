# HOMECREDIT figure collection

[Repository](../../README.md) · [Analysis guide](../../analysis/README.md) · [Model diagnostics](../figures/README.md)

For local browsing, open [the offline gallery](../gallery.html) after extracting the repository. It includes a search box, collection filters and a full-size viewer.

I grouped my charts by the question I was investigating. Each topic links to the available versions. A shared diagram appears twice in the index, so the 95 links point to 94 distinct files.

## [Exploratory analysis](exploration.md)

| Figure | Source files |
| --- | --- |
| Payment difficulty by count | [Notebook 1](notebook/target.png) · [Study](report/target.png) · [Talk](presentation/target.png) · [Saved plot](exports/target.png) |
| Payment difficulties within each gender | [Notebook 2](notebook/gender.png) · [Study](report/gender.png) · [Talk](presentation/gender.png) |
| Gender composition within each outcome | [Talk](presentation/gender-composition.png) · [Saved plot](exports/gender-composition.png) |
| Age by payment outcome | [Notebook 3](notebook/age.png) · [Study](report/age.png) · [Talk](presentation/age.png) · [Saved plot](exports/age.png) · [R chunk 9](chunks/age.png) |
| Employment duration by payment outcome | [Notebook 4](notebook/tenure.png) · [Study](report/tenure.png) · [Talk](presentation/tenure.png) · [Saved plot](exports/tenure.png) · [R chunk 11](chunks/tenure.png) |
| Payment difficulties across five income bands | [Notebook 5](notebook/income-groups.png) |
| Income by payment outcome | [Notebook 6](notebook/income.png) · [Study](report/income.png) · [Talk](presentation/income.png) |
| Education | [Notebook 11](notebook/education.png) · [Study](report/education.png) · [Talk](presentation/education.png) · [R chunk 20](chunks/education.png) |
| Three occupation groups | [Notebook 12](notebook/occupation.png) · [Talk](presentation/occupation.png) · [Saved plot](exports/occupation.png) |
| Individual occupation categories | [Study](report/jobs.png) |
| Real estate ownership | [Notebook 13](notebook/property.png) · [Study](report/property.png) |
| Car ownership | [Notebook 14](notebook/car.png) · [Study](report/car.png) · [R chunk 25](chunks/car.png) |
| Family status | [Notebook 15](notebook/family.png) · [Study](report/family.png) |
| Households with and without children | [Notebook 16](notebook/has-children.png) · [R chunk 27](chunks/has-children.png) |
| Number of children | [Notebook 17](notebook/children.png) · [Study](report/children.png) · [R chunk 28](chunks/children.png) |

## [External scores](scores.md)

| Figure | Source files |
| --- | --- |
| External score 1 | [Notebook 7](notebook/score-1.png) · [Study](report/score-1.png) · [R chunk 16](chunks/score-1.png) |
| External score 2 | [Notebook 8](notebook/score-2.png) · [Study](report/score-2.png) |
| External score 3 | [Notebook 9](notebook/score-3.png) · [Study](report/score-3.png) · [R chunk 18](chunks/score-3.png) |
| Mean of available scores | [Notebook 10](notebook/score-mean.png) · [Study](report/score-mean.png) · [R chunk 19](chunks/score-mean.png) |
| Four external score densities | [Talk](presentation/score-panel.png) |
| ROC for external score 1 | [Notebook 18](notebook/roc-score-1.png) · [Talk](presentation/roc-score-1.png) · [Saved plot](exports/roc-score-1.png) |
| ROC for external score 2 | [Notebook 19](notebook/roc-score-2.png) · [Talk](presentation/roc-score-2.png) |
| ROC for external score 3 | [Notebook 20](notebook/roc-score-3.png) · [Talk](presentation/roc-score-3.png) · [Saved plot](exports/roc-score-3.png) |

## [Feature engineering](engineering.md)

| Figure | Source files |
| --- | --- |
| Application and history table relationships | [Study](report/schema.png) · [Talk](report/schema.png) |
| Order of loan and applicant aggregation | [Study](report/joins.png) · [Talk](presentation/joins.png) |
| Missing values in the combined data | [Study](report/missing.png) · [Saved plot](exports/missing.png) |
| Infinite values in the combined data | [Study](report/infinite.png) |

## [Training and validation](models.md)

| Figure | Source files |
| --- | --- |
| Logistic regression ROC in the Study run | [Study](report/logit-report.png) |
| Logistic regression ROC in the Talk run | [Talk](presentation/logit-slides.png) |
| Largest logistic coefficients | [Talk](presentation/coefficients.png) · [Saved plot](exports/coefficients.png) |
| Alternative coefficient selection | [Saved plot](exports/coefficients-alt.png) |
| XGBoost ROC | [Study](report/xgb.png) · [Talk](presentation/xgb.png) |
| LightGBM ROC in the Study run | [Study](report/lgb-report.png) |
| LightGBM ROC in the Talk run | [Talk](presentation/lgb-slides.png) · [Saved plot](exports/lgb-slides.png) |
| Top 25 LightGBM features in the Study run | [Study](report/gain-report.png) · [Saved plot](exports/gain-report.png) |
| LightGBM feature ranking in the Talk run | [Talk](presentation/gain-slides.png) |
| Training and validation AUC over iterations | [Saved plot](exports/learning.png) |
| Validation and Kaggle scores in the Study run | [Study](report/models-report.png) |
| Validation and Kaggle scores in the Talk run | [Talk](presentation/models-slides.png) · [Saved plot](exports/models-slides.png) |
| Comparison of the three model families | [Talk](presentation/model-notes.png) |

## [Background illustrations](concepts.md)

| Figure | Source files |
| --- | --- |
| Illustrative ROC curve | [Study](report/roc-example.png) |
| Definition of ROC-AUC | [Study](report/auc-equation.png) |
| Linear and logistic fits | [Talk](presentation/logistic-concept.png) |
| Sequential tree updates | [Talk](presentation/boosting.png) |
| Example of a tree prediction | [Talk](presentation/tree.png) |
| Example of a candidate split | [Talk](presentation/split-gain.png) |
| Level-wise and leaf-wise growth | [Talk](presentation/growth.png) |

## Scope and provenance

I use the labels “Study” and “Talk” to distinguish two sets of figures from my internship. The model runs used different inputs and settings. I also include my R notebook plots, saved images and individual R plotting outputs.

For the matched comparison, see how I [tuned LightGBM](../../analysis/04-tuning.md) and [evaluated all models](../../analysis/05-validation.md).
