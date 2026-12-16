# Artificial values exercise the interfaces without distributing competition rows.
demo_applications <- function(n = 3000L) {
  set.seed(2025)
  draw <- function(values) sample(values, n, replace = TRUE)
  a <- runif(n)
  b <- runif(n)
  c <- runif(n)
  credit <- round(runif(n, 2e4, 8e5))
  df <- data.table::data.table(
    SK_ID_CURR = seq_len(n), TARGET = rbinom(n, 1, plogis(0.7 - 3 * b - 4 * c)),
    EXT_SOURCE_1 = a, EXT_SOURCE_2 = b, EXT_SOURCE_3 = c,
    AMT_CREDIT = credit, AMT_GOODS_PRICE = round(credit * runif(n, 0.6, 1)),
    AMT_INCOME_TOTAL = round(runif(n, 5e4, 5e5)), AMT_ANNUITY = credit * runif(n, .03, .15),
    DAYS_BIRTH = -draw(8000:22000), DAYS_EMPLOYED = -draw(1:5000),
    DAYS_REGISTRATION = -draw(1:4000), DAYS_ID_PUBLISH = -draw(1:3000),
    DAYS_LAST_PHONE_CHANGE = -draw(1:2000), NAME_CONTRACT_TYPE = draw(c("Term", "Revolving")),
    NAME_EDUCATION_TYPE = draw(c("A", "B", "C")), NAME_INCOME_TYPE = draw(c("A", "B")),
    FLAG_OWN_CAR = draw(c("Y", "N")), FLAG_OWN_REALTY = draw(c("Y", "N")),
    CNT_CHILDREN = draw(0:3), CNT_FAM_MEMBERS = draw(1:5), FLAG_DOCUMENT_2 = draw(0:1),
    REGION_POPULATION_RELATIVE = runif(n), REGION_RATING_CLIENT_W_CITY = draw(1:3),
    REG_CITY_NOT_WORK_CITY = draw(0:1), HOUR_APPR_PROCESS_START = draw(0:23),
    DEF_30_CNT_SOCIAL_CIRCLE = draw(0:5), DEF_60_CNT_SOCIAL_CIRCLE = draw(0:4),
    AMT_REQ_CREDIT_BUREAU_YEAR = draw(0:6)
  )
  df[seq(1, n, 3), EXT_SOURCE_1 := NA_real_]
  df[seq(1, n, 7), DAYS_EMPLOYED := 365243L]
  df
}
