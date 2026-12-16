# Run from the repository root with Rscript tests/checks.R.
suppressPackageStartupMessages(library(data.table))
source("R/features.R")
source("R/demo.R")
source("R/evaluation.R")
source("R/history.R")
source("R/lightgbm.R")
setDTthreads(2L)

fails <- function(expr) inherits(try(force(expr), silent = TRUE), "try-error")
y <- rep(c(0, 1), 10)
stopifnot(identical(training_rows(y), training_rows(y)), sum(training_rows(y)) == 14,
          fails(training_rows(rep(0, 10))), fails(training_rows(c(y, NA))))
stopifnot(evaluate(y, y)$roc_auc == 1, evaluate(y, 1 - y)$roc_auc == 0,
          evaluate(y, rep(.5, 20))$roc_auc == .5, evaluate(y, rep(.5, 20))$average_precision == .5,
          evaluate(y, rep(.5, 20))$top_scored == 20, fails(evaluate(y, c(1, NA))))

# A holdout-only category, value and outlier cannot change the training matrix.
tiny <- data.table(SK_ID_CURR = 1:4, TARGET = 0:1, amount = c(1, NA, 3, 900),
                   category = c("A", "B", "A", "C"), constant = c(0, 0, 0, 1))
mat <- design_matrix(tiny, c(TRUE, TRUE, TRUE, FALSE))
stopifnot(identical(colnames(mat), c("amount_NA", "amount", "category_A", "category_B")),
          mat[2, "amount"] == 2, sum(mat[4, 3:4]) == 0)
stopifnot(fails(check_keys(rbind(tiny, tiny), "SK_ID_CURR", "toy")))

app <- demo_applications(50)
app[1, `:=`(AMT_CREDIT = 0, EXT_SOURCE_2 = NA_real_, EXT_SOURCE_3 = NA_real_)]
x <- application_features(app)
stopifnot(is.na(x$Y_EMPLOYED[1]), is.na(x$ANNUITY_TO_CREDIT_RATIO[1]),
          is.na(x$EXT_SOURCE_MEAN[1]), x$EXT_AVAILABLE[1] == 0,
          all(is.finite(design_matrix(x, training_rows(app$TARGET)))))

# Unordered months, partial payments against one due date and sparse histories.
fixture <- tempfile("history-")
dir.create(fixture)
write_table <- function(x, name) fwrite(x, file.path(fixture, paste0(name, ".csv")))
write_table(data.table(SK_ID_CURR = c(2, 1, 1), SK_ID_BUREAU = 1:3,
                       CREDIT_ACTIVE = c("Active", "Active", "Closed"),
                       DAYS_CREDIT = -1:-3, CREDIT_DAY_OVERDUE = 0:2, AMT_CREDIT_SUM = 10:12,
                       AMT_CREDIT_SUM_DEBT = 3:5, CREDIT_TYPE = "Credit card"), "bureau")
write_table(data.table(SK_ID_BUREAU = c(2, 2, 3), STATUS = c("1", "C", "0")), "bureau_balance")
write_table(data.table(SK_ID_CURR = c(1, 1, 2), SK_ID_PREV = 1:3,
                       NAME_CONTRACT_STATUS = c("Approved", "Refused", "Approved"),
                       AMT_CREDIT = 100:102, AMT_ANNUITY = 12:14, AMT_DOWN_PAYMENT = 1:3,
                       DAYS_DECISION = -1:-3, DAYS_LAST_DUE = c(365243, -10, -20),
                       CNT_PAYMENT = 3:5), "previous_application")
pos <- data.table(SK_ID_CURR = 1L, SK_ID_PREV = 1L, MONTHS_BALANCE = c(-8, -1, -3),
                  CNT_INSTALMENT_FUTURE = 3:1, SK_DPD = c(11, 0, 6))
write_table(pos, "POS_CASH_balance")
write_table(data.table(SK_ID_CURR = 1L, SK_ID_PREV = 1L, NUM_INSTALMENT_VERSION = 1,
                       NUM_INSTALMENT_NUMBER = c(1, 1, 2), DAYS_INSTALMENT = c(-90, -90, -45),
                       DAYS_ENTRY_PAYMENT = c(-90, -80, -14), AMT_INSTALMENT = 100,
                       AMT_PAYMENT = c(25, 75, 50)), "installments_payments")
write_table(data.table(SK_ID_CURR = 1L, SK_ID_PREV = 1L, MONTHS_BALANCE = c(-9, -1, -2),
                       AMT_BALANCE = c(0, 80, 20), AMT_CREDIT_LIMIT_ACTUAL = 100,
                       AMT_DRAWINGS_CURRENT = 1:3, SK_DPD = 0), "credit_card_balance")
enriched <- add_history(x, fixture)
stopifnot(identical(enriched$SK_ID_CURR, x$SK_ID_CURR),
          enriched$BUR_TOTAL_CONTRACT[1] == 2, enriched$BUR_AVG_OVERDUE_MONTHS[1] == .5,
          enriched$PREV_AVG_LAST_DUE[1] == -10, enriched$PREV_APPROVED[1] == 1,
          enriched$PREV_AVG_POS_CASH_CURRENT_DPD[1] == 0,
          enriched$PREV_AVG_POS_CASH_MAX_DPD[1] == 11,
          enriched$PREV_AVG_INST_COUNT[1] == 2, enriched$PREV_AVG_INST_SHORT[1] == 1,
          enriched$PREV_AVG_INST_DPD5[1] == 1, enriched$PREV_AVG_INST_DPD30[1] == 1,
          enriched$PREV_AVG_INST_DPD10[1] == 0,
          enriched$PREV_AVG_CARD_UTIL_CURRENT[1] == .8, enriched$PREV_AVG_CARD_UTIL_3M[1] == .5,
          is.na(enriched$PREV_APPLICATIONS[3]), is.na(enriched$BUR_TOTAL_CONTRACT[3]),
          fails(attach_summary(x, data.table(SK_ID_CURR = c(1L, 1L)), "SK_ID_CURR")))
save_scores(c(5, 1), c(.1, .2), fixture)
stopifnot(identical(fread(file.path(fixture, "submission.csv"))$SK_ID_CURR, c(5L, 1L)))
unlink(fixture, recursive = TRUE)
message("All checks passed.")
