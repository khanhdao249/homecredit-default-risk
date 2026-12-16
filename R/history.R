# Optional Kaggle history tables. Summarize each one-to-many relationship
# before moving up to the next key, preserving the left-hand row order.
attach_summary <- function(left, right, keys) {
  check_keys(right, keys, "Right-hand summary")
  extras <- setdiff(names(right), keys)
  if (length(intersect(extras, names(left)))) stop("Duplicate feature name in join.")
  out <- right[left, on = keys]
  stopifnot(nrow(out) == nrow(left), identical(out$SK_ID_CURR, left$SK_ID_CURR))
  setcolorder(out, c(names(left), extras))
  out
}

bureau_history <- function(dir) {
  loans <- read_table(dir, "bureau", c(
    "SK_ID_CURR", "SK_ID_BUREAU", "CREDIT_ACTIVE", "DAYS_CREDIT",
    "CREDIT_DAY_OVERDUE", "AMT_CREDIT_SUM", "AMT_CREDIT_SUM_DEBT", "CREDIT_TYPE"
  ))
  check_keys(loans, "SK_ID_BUREAU", "Bureau loans")
  monthly <- read_table(dir, "bureau_balance", c("SK_ID_BUREAU", "STATUS"))
  monthly[, overdue := as.integer(STATUS %in% as.character(1:5))]
  totals <- monthly[, .(BUR_MONTHS = .N, BUR_OVERDUE_MONTHS = sum(overdue)),
                    by = SK_ID_BUREAU]
  rm(monthly)
  loans <- attach_summary(loans, totals, "SK_ID_BUREAU")
  loans[, `:=`(active = as.integer(CREDIT_ACTIVE == "Active"),
               card = as.integer(CREDIT_TYPE == "Credit card"))]
  loans[, .(
    BUR_TOTAL_CONTRACT = .N,
    BUR_CREDIT_ACTIVE_TOTAL = sum(active, na.rm = TRUE),
    BUR_COUNT_CREDIT_TYPE_CARD = sum(card, na.rm = TRUE),
    BUR_AVG_DAYS_CREDIT = mean(DAYS_CREDIT, na.rm = TRUE),
    BUR_TOTAL_DAY_OVERDUE = sum(CREDIT_DAY_OVERDUE, na.rm = TRUE),
    BUR_TOTAL_AMT_CREDIT_SUM = sum(AMT_CREDIT_SUM, na.rm = TRUE),
    BUR_AVG_DEBT = mean(AMT_CREDIT_SUM_DEBT, na.rm = TRUE),
    BUR_AVG_MONTHS = mean(BUR_MONTHS, na.rm = TRUE),
    BUR_AVG_OVERDUE_MONTHS = mean(BUR_OVERDUE_MONTHS, na.rm = TRUE)
  ), by = SK_ID_CURR]
}

pos_history <- function(pos) {
  # Months are negative offsets. For example, -1 is newer than -12.
  setorder(pos, SK_ID_CURR, SK_ID_PREV, -MONTHS_BALANCE, na.last = TRUE)
  pos[, .(
    POS_CASH_BALANCE_DUR = .N,
    POS_CASH_FUTURE_INSTALLMENT = first(CNT_INSTALMENT_FUTURE),
    POS_CASH_MAX_DPD = max(SK_DPD, na.rm = TRUE),
    POS_CASH_CURRENT_DPD = first(SK_DPD),
    POS_CASH_AVG_DPD = mean(SK_DPD, na.rm = TRUE)
  ), by = .(SK_ID_CURR, SK_ID_PREV)]
}

installment_history <- function(payments) {
  # One installment can have multiple partial payment rows. Recombine
  # those rows before comparing the paid amount with the amount due.
  due <- payments[, .(
    amount = max(AMT_INSTALMENT, na.rm = TRUE),
    paid = sum(AMT_PAYMENT),
    last_day = max(DAYS_ENTRY_PAYMENT)
  ), by = .(SK_ID_CURR, SK_ID_PREV, NUM_INSTALMENT_VERSION, NUM_INSTALMENT_NUMBER,
            DAYS_INSTALMENT)]
  due[, delay := pmax(last_day - DAYS_INSTALMENT, 0)]
  due[, `:=`(
    late = as.integer(delay > 0),
    late_early = as.integer(delay > 0 & NUM_INSTALMENT_NUMBER <= 3),
    dpd_5 = as.integer(delay > 5 & delay <= 10),
    dpd_10 = as.integer(delay > 10 & delay <= 15),
    dpd_15 = as.integer(delay > 15 & delay <= 30),
    dpd_30 = as.integer(delay > 30 & delay <= 60),
    dpd_60 = as.integer(delay > 60 & delay <= 90),
    dpd_90 = as.integer(delay > 90),
    incomplete = as.integer(paid < amount)
  )]
  due[, .(
    INST_COUNT = .N, INST_LATE = sum(late, na.rm = TRUE),
    INST_DAYS_LATE = sum(delay, na.rm = TRUE),
    INST_DPD5 = sum(dpd_5, na.rm = TRUE), INST_DPD10 = sum(dpd_10, na.rm = TRUE),
    INST_DPD15 = sum(dpd_15, na.rm = TRUE), INST_DPD30 = sum(dpd_30, na.rm = TRUE),
    INST_DPD60 = sum(dpd_60, na.rm = TRUE), INST_DPD90 = sum(dpd_90, na.rm = TRUE),
    INST_LATE_FIRST3 = max(late_early, na.rm = TRUE),
    INST_SHORT = sum(incomplete, na.rm = TRUE)
  ), by = .(SK_ID_CURR, SK_ID_PREV)]
}

card_history <- function(cards) {
  setorder(cards, SK_ID_CURR, SK_ID_PREV, -MONTHS_BALANCE, na.last = TRUE)
  cards[, utilization := safe_ratio(AMT_BALANCE, AMT_CREDIT_LIMIT_ACTUAL)]
  cards[, lag_month := first(MONTHS_BALANCE) - MONTHS_BALANCE,
        by = .(SK_ID_CURR, SK_ID_PREV)]
  for (months in c(3, 6, 9, 12, 18, 24)) {
    field <- paste0("CARD_UTIL_", months, "M")
    cards[, (field) := fifelse(lag_month < months, utilization, NA_real_)]
  }
  keys <- c("SK_ID_CURR", "SK_ID_PREV")
  current <- cards[, .(CARD_UTIL_CURRENT = first(utilization),
                       CARD_MAX_DPD = max(SK_DPD, na.rm = TRUE),
                       CARD_AVG_DRAWINGS = mean(AMT_DRAWINGS_CURRENT, na.rm = TRUE)),
                   by = keys]
  windows <- cards[, lapply(.SD, mean, na.rm = TRUE), by = keys,
                   .SDcols = patterns("^CARD_UTIL_")]
  attach_summary(current, windows, keys)
}

prior_history <- function(dir) {
  prior <- read_table(dir, "previous_application", c(
    "SK_ID_CURR", "SK_ID_PREV", "NAME_CONTRACT_STATUS", "AMT_CREDIT", "AMT_ANNUITY",
    "AMT_DOWN_PAYMENT", "DAYS_DECISION", "DAYS_LAST_DUE", "CNT_PAYMENT"
  ))
  check_keys(prior, "SK_ID_PREV", "Previous applications")
  prior[DAYS_LAST_DUE == 365243, DAYS_LAST_DUE := NA]
  prior[, `:=`(approved = as.integer(NAME_CONTRACT_STATUS == "Approved"),
               refused = as.integer(NAME_CONTRACT_STATUS == "Refused"))]
  keys <- c("SK_ID_CURR", "SK_ID_PREV")
  pos <- pos_history(read_table(dir, "POS_CASH_balance",
                                c(keys, "MONTHS_BALANCE", "CNT_INSTALMENT_FUTURE", "SK_DPD")))
  prior <- attach_summary(prior, pos, keys)
  rm(pos)
  inst <- installment_history(read_table(dir, "installments_payments", c(
    keys, "NUM_INSTALMENT_VERSION", "NUM_INSTALMENT_NUMBER", "DAYS_INSTALMENT",
    "DAYS_ENTRY_PAYMENT", "AMT_INSTALMENT", "AMT_PAYMENT"
  )))
  prior <- attach_summary(prior, inst, keys)
  rm(inst)
  cards <- card_history(read_table(dir, "credit_card_balance", c(
    keys, "MONTHS_BALANCE", "AMT_BALANCE", "AMT_CREDIT_LIMIT_ACTUAL",
    "AMT_DRAWINGS_CURRENT", "SK_DPD"
  )))
  prior <- attach_summary(prior, cards, keys)
  basic <- prior[, .(
    PREV_APPLICATIONS = .N, PREV_APPROVED = sum(approved), PREV_REFUSED = sum(refused),
    PREV_AVG_CREDIT = mean(AMT_CREDIT, na.rm = TRUE),
    PREV_MAX_CREDIT = max(AMT_CREDIT, na.rm = TRUE),
    PREV_AVG_ANNUITY = mean(AMT_ANNUITY, na.rm = TRUE),
    PREV_AVG_DOWN_PAYMENT = mean(AMT_DOWN_PAYMENT, na.rm = TRUE),
    PREV_AVG_CNT_PAYMENT = mean(CNT_PAYMENT, na.rm = TRUE),
    PREV_LATEST_DECISION = max(DAYS_DECISION, na.rm = TRUE),
    PREV_AVG_LAST_DUE = mean(DAYS_LAST_DUE, na.rm = TRUE)
  ), by = SK_ID_CURR]
  means <- prior[, lapply(.SD, mean, na.rm = TRUE), by = SK_ID_CURR,
                 .SDcols = patterns("^(CARD_|POS_|INST_)")]
  fields <- setdiff(names(means), "SK_ID_CURR")
  setnames(means, fields, paste0("PREV_AVG_", fields))
  attach_summary(basic, means, "SK_ID_CURR")
}

add_history <- function(x, dir) {
  x <- attach_summary(x, bureau_history(dir), "SK_ID_CURR")
  attach_summary(x, prior_history(dir), "SK_ID_CURR")
}
