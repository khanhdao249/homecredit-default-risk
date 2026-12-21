# Data setup

Download the [HOMECREDIT Default Risk competition files](https://www.kaggle.com/competitions/home-credit-default-risk/data) from Kaggle using your own account. Follow the terms shown there. Extract the CSV files without changing the names. The project reads local files and never asks for account credentials.

All paths below are relative to the repository root. Create `data/raw/` for your own files, or pass an existing directory to the scripts.

| File | When used |
| --- | --- |
| `application_train.csv` | All real-data training and profiling |
| `application_test.csv` | Only when exporting predictions with `--predict` |
| `bureau.csv` | History mode |
| `bureau_balance.csv` | History mode |
| `previous_application.csv` | History mode |
| `POS_CASH_balance.csv` | History mode |
| `credit_card_balance.csv` | History mode |
| `installments_payments.csv` | History mode |

### Application data

```sh
Rscript scripts/profile.R data/raw
Rscript scripts/explore.R data/raw
Rscript scripts/feature_groups.R data/raw
Rscript run.R application data/raw
Rscript scripts/tune.R application data/raw
```

The first two commands create profiles, category rates, distribution summaries, tests, single-score curves and a feature audit. I use `feature_groups.R` to compare four sets of engineered variables with two models. The next command compares four fixed models on a stratified split. The last runs nine LightGBM trials, checks the selected settings across three folds and evaluates the refit. The code checks that `SK_ID_CURR` is unique. It excludes this identifier and `TARGET` from the predictors. Indicators for categories seen in training are zero for an unseen category.

### Application data and loan history

```sh
Rscript run.R history data/raw
Rscript scripts/tune.R history data/raw
```

The six additional CSVs are large. The script selects the fields it needs and aggregates each branch before joining it. It keeps applicants without previous loans. I tested this path with synthetic data. The separate 387-input comparison uses a prepared matrix with different preprocessing.

### Optional prediction file

```sh
Rscript run.R application data/raw --predict
Rscript run.R history data/raw --predict
```

Choose the command matching your input files. After validation, the script learns preprocessing again on all labeled rows, fits the fixed 600-round LightGBM model and writes `artifacts/<mode>/submission.csv` with `SK_ID_CURR,TARGET` in test-file order. It sends nothing to Kaggle.

### Credit history model with prepared inputs

I used a prepared matrix for a separate experiment. This optional command requires a trusted local directory with `application_train_no_na.rds` and, for predictions, `application_test_no_na.rds`. Kaggle supplies CSVs. I exclude these prepared objects from Git.

```sh
Rscript scripts/replay.R "path/to/prepared/files"
Rscript scripts/replay.R "path/to/prepared/files" --predict
```

I used the validation data for early stopping in this experiment. With `--predict` I refit at the selected round and take the IDs from the same test table I score.

### Local output

Rerunning a command updates the corresponding subdirectory under `artifacts/`. Training saves split counts, metrics, diagnostic curves, LightGBM gain and R session details. Tuning also saves every candidate and boosting round. The tune command evaluates the selected fit locally and has no submission step. An existing submission is replaced only when `--predict` is supplied. The checked-in files under [results](../results/) remain unchanged.
