# HOMECREDIT figure archive

[Repository](../../README.md) · [Analysis guide](../../analysis/README.md) · [New figures](../figures/README.md)

For local browsing, open [the offline gallery](../gallery.html) after extracting the repository. It includes a search box, collection filters and a full-size viewer.

The archive groups the original figures by subject. Each page shows a representative plot and links to the other available exports at their original resolution. The index below also links directly to individual files. Repeated renderings stay grouped, and identical copies share a file.

## [Exploratory analysis](exploration.md)

| Figure | Source files |
| --- | --- |
| Payment difficulty by count | [Notebook 1](notebook/target.png) · [Report p. 10](report/target.png) · [Slide 12](presentation/target.png) · [Saved plot](exports/target.png) |
| Payment difficulties within each gender | [Notebook 2](notebook/gender.png) · [Report p. 11](report/gender.png) · [Slide 13](presentation/gender.png) |
| Gender composition within each outcome | [Slide 13](presentation/gender-composition.png) · [Saved plot](exports/gender-composition.png) |
| Age by payment outcome | [Notebook 3](notebook/age.png) · [Report p. 12](report/age.png) · [Slide 14](presentation/age.png) · [Saved plot](exports/age.png) · [R chunk 9](chunks/age.png) |
| Employment duration by payment outcome | [Notebook 4](notebook/tenure.png) · [Report p. 12](report/tenure.png) · [Slide 16](presentation/tenure.png) · [Saved plot](exports/tenure.png) · [R chunk 11](chunks/tenure.png) |
| Payment difficulties across five income bands | [Notebook 5](notebook/income-groups.png) |
| Income by payment outcome | [Notebook 6](notebook/income.png) · [Report p. 13](report/income.png) · [Slide 15](presentation/income.png) |
| Education | [Notebook 11](notebook/education.png) · [Report p. 14](report/education.png) · [Slide 17](presentation/education.png) · [R chunk 20](chunks/education.png) |
| Three occupation groups | [Notebook 12](notebook/occupation.png) · [Slide 18](presentation/occupation.png) · [Saved plot](exports/occupation.png) |
| Individual occupation categories | [Report p. 15](report/jobs.png) |
| Real estate ownership | [Notebook 13](notebook/property.png) · [Report p. 16](report/property.png) |
| Car ownership | [Notebook 14](notebook/car.png) · [Report p. 16](report/car.png) · [R chunk 25](chunks/car.png) |
| Family status | [Notebook 15](notebook/family.png) · [Report p. 17](report/family.png) |
| Households with and without children | [Notebook 16](notebook/has-children.png) · [R chunk 27](chunks/has-children.png) |
| Number of children | [Notebook 17](notebook/children.png) · [Report p. 17](report/children.png) · [R chunk 28](chunks/children.png) |

## [External scores](scores.md)

| Figure | Source files |
| --- | --- |
| External score 1 | [Notebook 7](notebook/score-1.png) · [Report p. 18](report/score-1.png) · [R chunk 16](chunks/score-1.png) |
| External score 2 | [Notebook 8](notebook/score-2.png) · [Report p. 18](report/score-2.png) |
| External score 3 | [Notebook 9](notebook/score-3.png) · [Report p. 18](report/score-3.png) · [R chunk 18](chunks/score-3.png) |
| Mean of available scores | [Notebook 10](notebook/score-mean.png) · [Report p. 18](report/score-mean.png) · [R chunk 19](chunks/score-mean.png) |
| Four external score densities | [Slide 19](presentation/score-panel.png) |
| ROC for external score 1 | [Notebook 18](notebook/roc-score-1.png) · [Slide 20](presentation/roc-score-1.png) · [Saved plot](exports/roc-score-1.png) |
| ROC for external score 2 | [Notebook 19](notebook/roc-score-2.png) · [Slide 20](presentation/roc-score-2.png) |
| ROC for external score 3 | [Notebook 20](notebook/roc-score-3.png) · [Slide 20](presentation/roc-score-3.png) · [Saved plot](exports/roc-score-3.png) |

## [Feature engineering](engineering.md)

| Figure | Source files |
| --- | --- |
| Application and history table relationships | [Report p. 5](report/schema.png) · [Slide 8](report/schema.png) |
| Order of loan and applicant aggregation | [Report p. 19](report/joins.png) · [Slide 24](presentation/joins.png) |
| Missing values in the original combined data | [Report p. 24](report/missing.png) · [Saved plot](exports/missing.png) |
| Infinite values in the original combined data | [Report p. 25](report/infinite.png) |

## [Training and validation](models.md)

| Figure | Source files |
| --- | --- |
| Logistic regression ROC in the report | [Report p. 27](report/logit-report.png) |
| Logistic regression ROC in the presentation | [Slide 36](presentation/logit-slides.png) |
| Largest logistic coefficients | [Slide 37](presentation/coefficients.png) · [Saved plot](exports/coefficients.png) |
| Alternative coefficient selection | [Saved plot](exports/coefficients-alt.png) |
| XGBoost ROC | [Report p. 28](report/xgb.png) · [Slide 38](presentation/xgb.png) |
| LightGBM ROC in the report | [Report p. 29](report/lgb-report.png) |
| LightGBM ROC in the presentation | [Slide 39](presentation/lgb-slides.png) · [Saved plot](exports/lgb-slides.png) |
| Top 25 LightGBM features in the report | [Report p. 30](report/gain-report.png) · [Saved plot](exports/gain-report.png) |
| LightGBM feature ranking in the presentation | [Slide 40](presentation/gain-slides.png) |
| Training and validation AUC over iterations | [Saved plot](exports/learning.png) |
| Validation and Kaggle scores in the report | [Report p. 30](report/models-report.png) |
| Validation and Kaggle scores in the presentation | [Slide 41](presentation/models-slides.png) · [Saved plot](exports/models-slides.png) |
| Comparison of the three model families | [Slide 42](presentation/model-notes.png) |

## [Background illustrations](concepts.md)

| Figure | Source files |
| --- | --- |
| Illustrative ROC curve | [Report p. 3](report/roc-example.png) |
| Definition of ROC-AUC | [Report p. 4](report/auc-equation.png) |
| Linear and logistic fits | [Slide 31](presentation/logistic-concept.png) |
| Sequential tree updates | [Slide 32](presentation/boosting.png) |
| Example of a tree prediction | [Slide 32](presentation/tree.png) |
| Example of a candidate split | [Slide 33](presentation/split-gain.png) |
| Level-wise and leaf-wise growth | [Slide 34](presentation/growth.png) |

## Scope and provenance

The display files come from the R notebook HTML, the 30-page report, the 45-slide presentation, individual saved PNGs and rendered R plot PDFs. The filenames use descriptive labels. The R chunk PDF plots were rendered to PNG for browser viewing. The other charts retain their original visual content. Historical labels, clipping and measurement choices are preserved here. The rebuilt charts use the published aggregate tables.

The archive excludes unrelated projects and software screenshots. Source code for a precision–recall curve, an importance sweep and some alternate tuning runs survived without every corresponding plot. The [validation chapter](../../analysis/05-validation.md) and [tuning chapter](../../analysis/04-tuning.md) distinguish reruns from archived results.
