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
Rscript run.R application data/raw
Rscript scripts/tune.R application data/raw
```

The first two commands create profiles, category rates, distribution summaries, tests, single-score curves and a feature audit. The next command compares four fixed models on a stratified split. The last runs nine LightGBM trials, checks the selected settings across three folds and evaluates the refit. The code checks that `SK_ID_CURR` is unique. It excludes this identifier and `TARGET` from the predictors. Indicators for categories seen in training are zero for an unseen category.

### Application data and loan history

```sh
Rscript run.R history data/raw
Rscript scripts/tune.R history data/raw
```

The six additional CSVs are large. The script selects the fields it needs and aggregates each branch before joining it. It keeps applicants without previous loans. This is a curated implementation of the original feature families. It does not construct an exact copy of the archived 387-column model matrix.

### Optional prediction file

```sh
Rscript run.R application data/raw --predict
Rscript run.R history data/raw --predict
```

Choose the command matching your input files. After validation, the script learns preprocessing again on all labeled rows, fits the fixed 600-round LightGBM model and writes `artifacts/<mode>/submission.csv` with `SK_ID_CURR,TARGET` in test-file order. It sends nothing to Kaggle.

### Replaying the original prepared data

This optional path is for someone who already has the original local R objects. Use only a trusted directory containing `application_train_no_na.rds` and, for prediction, `application_test_no_na.rds`. Kaggle supplies CSVs. The prepared objects are omitted from this repository.

```sh
Rscript scripts/replay.R "path/to/prepared/files"
Rscript scripts/replay.R "path/to/prepared/files" --predict
```

The replay uses the notebook's seed, split, learning rate, depth, leaf settings and early stopping rule. When requested, the final fit uses the best validation round and takes IDs from the same test table it scores. The earlier notebook used a fixed round count for submission.

### Local output

Rerunning a command updates the corresponding subdirectory under `artifacts/`. Training saves split counts, metrics, diagnostic curves, LightGBM gain and R session details. Tuning also saves every candidate and boosting round. The tune command evaluates the selected fit locally and has no submission step. An existing submission is replaced only when `--predict` is supplied. The checked-in files under [results](../results/) remain unchanged.
