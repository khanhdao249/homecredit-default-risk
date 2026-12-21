# All chart inputs are anonymous aggregates. Run from the repository root.
source("scripts/figures.R")
load_table <- function(dir, name) read.csv(file.path("results", dir, paste0(name, ".csv")))
eda <- function(name) load_table("exploration", name)
tuned <- function(name) load_table("tuning", name)
combine <- function(name) {
  scores <- do.call(rbind, lapply(c("application", "tuning", "replay"), load_table, name))
  scores$model[scores$model == "Historical replay"] <- "Credit history"
  scores
}
chart_theme <- function() {
  theme_study() + theme(
    legend.position = "top", legend.justification = "left", legend.title = element_blank(),
    legend.text = element_text(colour = ink, size = 10.5), legend.margin = margin(0,0,6,0),
    strip.text = element_text(hjust = 0, face = "bold", colour = ink, size = 12),
    panel.spacing = grid::unit(14, "pt"),
    axis.title.x = element_text(size = 11, colour = muted, margin = margin(t = 8)),
    axis.title.y = element_text(size = 11, colour = muted, margin = margin(r = 8))
  )
}
pc <- function(x) sprintf("%.0f%%", 100 * x)
aubergine <- "#39204E"
rust <- "#A33F0C"
palette <- c("Ridge logistic" = muted, "XGBoost" = aubergine, "LightGBM" = plum,
             "LightGBM reduced" = "#9672AD", "Tuned LightGBM" = orange,
             "Credit history" = rust)

# Exploratory analysis
dens <- eda("distributions")
dens$outcome <- ifelse(dens$target == 1, "Payment difficulty", "No recorded difficulty")
dens$variable <- factor(dens$variable,
  levels = c("Age","Tenure","Income","Children","Score1","Score2","Score3","ScoreMean"),
  labels = c("Age in years","Years employed","Income in thousands","Number of children",
             "External score 1","External score 2","External score 3","Mean available score"))
income <- dens$variable == "Income in thousands"
dens$value[income] <- dens$value[income] / 1000
dens$density[income] <- dens$density[income] * 1000
density_chart <- function(df, title, caption, file) {
  g <- ggplot(df, aes(value, density, colour = outcome, fill = outcome)) +
    geom_area(alpha = .09, position = "identity") + geom_line(linewidth = .95) +
    scale_colour_manual(values = c(plum, orange), aesthetics = c("colour", "fill")) +
    facet_wrap(~variable, scales = "free", ncol = 2) +
    scale_y_continuous(expand = expansion(mult = c(0, .1))) +
    labs(title = title, subtitle = "Density within each outcome group", caption = caption,
         y = NULL, x = NULL) + chart_theme()
  save_chart(g, file, 6.85)
}
density_chart(dens[as.integer(dens$variable) <= 4, ],
              "Age, employment, income and children",
              "The income panel omits values of 500,000 and above. Tenure excludes placeholder dates.",
              "population")
density_chart(dens[as.integer(dens$variable) > 4, ],
              "How the three external scores separate the groups",
              "Each panel uses the scores available for that measure. Missing values are excluded.",
              "external-scores")
cats <- eda("categories")
dot_rates <- function(d, title, file, height) {
  d$label <- ifelse(d$group %in% c("Y","N"), paste(d$variable, d$group), d$group)
  d$label <- ifelse(d$label == "Secondary / secondary special", "Secondary education", d$label)
  g <- ggplot(d, aes(rate, reorder(label, rate))) +
    geom_vline(xintercept = base_rate, colour = orange, linewidth = .65, linetype = "dashed") +
    geom_segment(aes(xend = base_rate, yend = reorder(label,rate)), colour = "#BBA6D2", linewidth = .9) +
    geom_point(colour = plum, size = 2.8) +
    geom_text(aes(label = pct(rate)), hjust = -.35, colour = ink, size = 3.2) +
    scale_x_continuous(labels = pc, expand = expansion(mult = c(.05, .2))) +
    labs(title = title, subtitle = "Share with payment difficulty   /   orange line marks the overall 8.07%",
         x = NULL, y = NULL, caption = "Rates are descriptive. Group sizes and positive counts are in categories.csv.") +
    chart_theme() + theme(axis.text.y = element_text(size = 10))
  save_chart(g, file, height)
}
dot_rates(subset(cats, variable == "Occupation"), "Payment difficulties by occupation", "occupations", 7.6)
dot_rates(subset(cats, variable %in% c("Education","Income")),
          "Education and income groups", "education-income", 5.3)
dot_rates(subset(cats, variable %in% c("Family","Gender","Property","Car","Children","Contract")),
          "Household, ownership and contract groups", "household", 6.1)

singles <- eda("single_curves")
summary_scores <- eda("single_scores")
names_for_scores <- with(summary_scores, setNames(sprintf("Score %d   %.4f", 1:3, auc), source))
g <- ggplot(singles, aes(fpr, recall, colour = model)) +
  geom_abline(slope = 1, intercept = 0, linetype = 2, colour = muted) +
  geom_line(linewidth = 1) + scale_colour_manual(values = c(plum, orange, rust), labels = names_for_scores) +
  scale_x_continuous(labels = pc) + scale_y_continuous(labels = pc) +
  labs(title = "Single-score logistic regression",
       subtitle = "ROC curves and validation AUC for each available external score",
       x = "False positive rate", y = "True positive rate",
       caption = "Each model uses a separate complete-case sample. The curves describe different populations.") +
  chart_theme()
save_chart(g, "single-score-roc", 5.7)

# Feature diagnostics
missing <- subset(eda("features"), missing_share > .001)
g <- ggplot(missing, aes(missing_share, reorder(feature,missing_share))) +
  geom_col(width = .6, fill = plum) +
  geom_text(aes(label = pct(missing_share)), hjust = -.15, colour = ink, size = 3.3) +
  scale_x_continuous(labels = pc, expand = expansion(mult = c(0, .15))) +
  labs(title = "Score products have the most missing values",
       subtitle = "Missing share by application feature before imputation   /   training partition",
       caption = "Only fields above 0.1% missing are shown. Availability indicators accompany median imputation.",
       x = NULL, y = NULL) + chart_theme() + theme(axis.text.y = element_text(size = 9))
save_chart(g, "feature-missingness", 6.3)

b <- load_table("application", "coefficients")
b <- head(b[order(-abs(b$per_sd)), ], 16)
g <- ggplot(b, aes(per_sd, reorder(feature,per_sd))) +
  geom_vline(xintercept = 0, colour = muted) +
  geom_col(aes(fill = per_sd > 0), width = .64, show.legend = FALSE) +
  scale_fill_manual(values = c(plum, orange)) +
  labs(title = "Ridge logistic regression coefficients",
       subtitle = "Largest absolute effects per training standard deviation   /   log-odds scale",
       caption = "Orange indicates a positive coefficient. Correlated predictors complicate individual interpretation.",
       x = NULL, y = NULL) + chart_theme() + theme(axis.text.y = element_text(size = 9))
save_chart(g, "ridge-coefficients", 6.55)

# Tuning
trials <- tuned("trials")
winner <- trials[which.max(trials$auc), ]
trace <- subset(tuned("learning"), trial == winner$trial)
g <- ggplot(trials, aes(trial,auc)) +
  geom_step(aes(y = cummax(auc)), colour = "#BBA6D2", linewidth = .9) +
  geom_point(aes(colour = method, shape = method), size = 4) +
  geom_text(aes(label = sprintf("%.4f",auc)), vjust = -1.2, size = 3.7, colour = ink) +
  scale_colour_manual(values = c("Expected improvement" = orange, Initial = plum)) +
  scale_x_continuous(breaks = trials$trial) +
  scale_y_continuous(expand = expansion(mult = c(.1,.2))) +
  labs(title = "Which settings improved the inner score?",
       subtitle = "Best validation ROC-AUC in each LightGBM trial   /   training rows only",
       x = "Trial", y = NULL, caption = "The line tracks the running best. Trials appear in the order they ran.") +
  chart_theme()
save_chart(g, "search", 5.1)
g <- ggplot(trace, aes(round)) +
  geom_line(aes(y = train_auc, colour = "Training"), linewidth = 1) +
  geom_line(aes(y = inner_auc, colour = "Inner validation"), linewidth = 1) +
  geom_vline(xintercept = winner$best_round, linetype = 2, colour = muted) +
  scale_colour_manual(values = c("Training" = plum, "Inner validation" = orange)) +
  labs(title = "Training and validation over boosting rounds",
       subtitle = sprintf("Trial %d   /   the highest inner ROC-AUC was %.4f at round %d",
                          winner$trial, winner$auc, winner$best_round),
       x = "Boosting round", y = "ROC-AUC",
       caption = "The dotted line marks the round used for the refit. The outer validation split was reserved.") +
  chart_theme()
save_chart(g, "learning-curve", 5.5)

# Model comparison and validation
metrics <- combine("performance")
curves <- combine("curves")
cal <- combine("calibration")
models <- names(palette)
g <- ggplot(metrics, aes(roc_auc, reorder(model, roc_auc))) +
  geom_segment(aes(x = .73, xend = roc_auc, yend = reorder(model,roc_auc)), linewidth = 1, colour = grid) +
  geom_point(aes(colour = model), size = 4, show.legend = FALSE) + scale_colour_manual(values = palette) +
  geom_text(aes(label = sprintf("%.4f",roc_auc)), hjust = -.35, colour = ink, size = 4) +
  scale_x_continuous(limits = c(.73, .8)) + labs(
    title = "Ranking performance across six fits",
    subtitle = "Validation ROC-AUC   /   92,253 applications",
    x = NULL, y = NULL, caption = "I used a separate matrix and validation-based early stopping for the credit history model.") +
  chart_theme()
save_chart(g, "comparison", 4.65)

focus_models <- c("Ridge logistic", "LightGBM", "Tuned LightGBM", "Credit history")
validation_plot <- function(metric, title, sub, x_title, y_title, file) {
  d <- curves[curves$model %in% focus_models, ]
  d$x <- switch(metric, roc = d$fpr, pr = d$recall, capture = d$share)
  d$y <- if (metric == "pr") d$precision else d$recall
  if (metric == "pr") d <- d[d$share > 0, ]
  total <- subset(tuned("split"), split == "validation")
  ref <- if (metric == "pr") geom_hline(yintercept = total$positives / total$rows, colour = muted, linetype = 2) else
    geom_abline(intercept = 0, slope = 1, colour = muted, linetype = 2)
  g <- ggplot(d, aes(x, y, colour = model, linetype = model)) + ref +
    geom_path(linewidth = .92) + scale_colour_manual(values = palette) +
    scale_linetype_manual(values = c("solid", "solid", "dashed", "dotdash")) +
    scale_x_continuous(labels = pc, limits = c(0,1)) + scale_y_continuous(labels = pc, limits = c(0,1)) +
    labs(title = title, subtitle = sub, x = x_title, y = y_title,
         caption = "Lines use sampled curve points. Metrics are computed from all distinct scores.") +
    chart_theme()
  save_chart(g,file,5.75)
}
validation_plot("roc", "Receiver operating characteristic", "Dashed diagonal shows random ranking",
                "False positive rate", "True positive rate", "roc")
validation_plot("pr", "Precision and recall", "The horizontal reference is the validation prevalence",
                "Share of all positive cases found", "Positive share among selected applications", "precision-recall")
validation_plot("capture", "How many cases are concentrated at the top?",
                "Applications ordered from highest to lowest score",
                "Share of applications selected", "Share of all positive cases found", "capture")
g <- ggplot(subset(cal, model %in% focus_models), aes(predicted,observed,colour = model)) +
  geom_abline(intercept = 0, slope = 1, colour = muted, linetype = 2) +
  geom_line(linewidth = .85) + geom_point(size = 2) + scale_colour_manual(values = palette) +
  scale_x_continuous(labels = pc) + scale_y_continuous(labels = pc) +
  labs(title = "Do the scores match observed rates?", subtitle = "Each point represents one validation score decile",
       x = "Mean model score", y = "Observed payment difficulty rate",
       caption = "Points above the reference line indicate underprediction within that decile.") +
  chart_theme()
save_chart(g, "calibration", 5.65)

# Separate panels make nearly identical curves legible.
panels <- function(pr = FALSE) {
  d <- curves
  metric <- if (pr) metrics$average_precision else metrics$roc_auc
  prefix <- if (pr) "AP" else "AUC"
  order <- c("Ridge logistic", "XGBoost", "LightGBM", "LightGBM reduced",
             "Tuned LightGBM", "Credit history")
  labels <- setNames(sprintf("%s   /   %s %.4f", metrics$model, prefix, metric), metrics$model)
  d$panel <- factor(d$model, levels = order, labels = labels[order])
  total <- subset(tuned("split"), split == "validation")
  if (pr) {
    d <- subset(d, share > 0)
    d$x <- d$recall
    d$y <- d$precision
    ref <- geom_hline(yintercept = total$positives / total$rows, colour = muted, linetype = 2)
  } else {
    d$x <- d$fpr
    d$y <- d$recall
    ref <- geom_abline(intercept = 0, slope = 1, colour = muted, linetype = 2)
  }
  g <- ggplot(d, aes(x, y, colour = model)) + ref +
    geom_path(linewidth = .95, show.legend = FALSE) +
    scale_colour_manual(values = palette) +
    scale_x_continuous(labels = pc, limits = c(0, 1)) +
    scale_y_continuous(labels = pc, limits = c(0, 1)) +
    facet_wrap(~panel, ncol = 2) +
    labs(title = if (pr) "Precision and recall by model" else "ROC curves by model",
         subtitle = if (pr) "AP is average precision. The dashed line marks prevalence." else
           "Area under the ROC curve shown above each panel   /   dashed diagonal marks chance",
         x = if (pr) "Recall" else "False positive rate",
         y = if (pr) "Precision" else "True positive rate",
         caption = "I used a separate matrix and validation-based early stopping for the credit history model.") +
    chart_theme() + theme(strip.text = element_text(size = 11))
  save_chart(g, if (pr) "pr-panels" else "roc-panels", 9.4)
}
panels()
panels(TRUE)

gain30 <- head(load_table("replay", "gain"), 30)
g <- ggplot(gain30, aes(gain, reorder(feature, gain))) +
  geom_col(width = .66, fill = plum) +
  geom_text(aes(label = sprintf("%.2f%%", 100 * gain)), colour = ink, hjust = -.22, size = 3.15) +
  scale_x_continuous(labels = pc, expand = expansion(mult = c(0, .2))) +
  labs(title = "The 30 largest shares of split gain",
       subtitle = "Credit history model with 387 predictors",
       caption = "Gain measures a feature's contribution to the fitted trees. Correlated features can share gain.",
       x = NULL, y = NULL) + chart_theme() + theme(axis.text.y = element_text(size = 8.6))
save_chart(g, "gain-30", 10.1)

fixed <- load_table("application", "gain")
selected <- merge(fixed, tuned("gain"), by = "feature", all = TRUE, suffixes = c("_fixed", "_tuned"))
selected[is.na(selected)] <- 0
selected$average <- (selected$gain_fixed + selected$gain_tuned) / 2
selected <- head(selected[order(-selected$average), ], 12)
g <- ggplot(selected, aes(y = reorder(feature, average))) +
  geom_segment(aes(x = gain_fixed, xend = gain_tuned, yend = reorder(feature, average)),
               colour = "#BBA6D2", linewidth = .9) +
  geom_point(data = rbind(transform(selected, share = gain_fixed, setting = "Fixed"),
                          transform(selected, share = gain_tuned, setting = "Tuned")),
             aes(x = share, colour = setting, shape = setting), size = 3.5) +
  scale_colour_manual(values = c(Fixed = plum, Tuned = orange)) +
  scale_x_continuous(labels = pc) +
  labs(title = "Which features led the application models?",
       subtitle = "Top 12 by mean share of split gain across two LightGBM fits",
       caption = "Both fits used 84 inputs. The shape and color identify the training settings.",
       x = NULL, y = NULL) + chart_theme() + theme(axis.text.y = element_text(size = 9))
save_chart(g, "gain-comparison", 5.85)
