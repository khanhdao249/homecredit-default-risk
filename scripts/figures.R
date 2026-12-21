# Rebuild the three charts from aggregate results alone.
suppressPackageStartupMessages(library(ggplot2))
ink <- "#231C36"
plum <- "#5E2D86"
orange <- "#E46E22"
muted <- "#615972"
grid <- "#E4DEEB"
paper <- "#FFFFFF"

theme_study <- function() {
  theme_minimal(base_size = 13, base_family = "sans") +
    theme(plot.background = element_rect(fill = paper, colour = NA),
          plot.title.position = "plot", plot.caption.position = "plot",
          plot.margin = margin(20, 32, 18, 24),
          plot.title = element_text(size = 20, face = "bold", colour = plum,
                                    margin = margin(b = 6)),
          plot.subtitle = element_text(colour = muted, size = 12, margin = margin(b = 17)),
          plot.caption = element_text(hjust = 0, size = 10.5, colour = muted,
                                      margin = margin(t = 14)),
          panel.grid.minor = element_blank(), panel.grid.major.x = element_blank(),
          panel.grid.major.y = element_line(colour = grid, linewidth = .45),
          axis.title = element_blank(), axis.text = element_text(colour = muted, size = 11),
          axis.text.x = element_text(margin = margin(t = 6)),
          axis.text.y = element_text(margin = margin(r = 5)))
}

save_chart <- function(p, name, height) {
  ggsave(file.path("docs", "figures", paste0(name, ".png")), p, width = 10.6,
         height = height, device = ragg::agg_png, dpi = 170)
}

sweep <- read.csv("results/feature_sweep.csv")
focus <- subset(sweep, features %in% c(10, 100, 300))
p <- ggplot(sweep, aes(features, validation_auc)) +
  geom_line(colour = plum, linewidth = 1.15) +
  geom_point(shape = 21, size = 2.5, stroke = 1, fill = paper, colour = plum) +
  geom_point(data = focus, shape = 21, size = 4, stroke = 1.2, fill = orange, colour = paper) +
  geom_text(data = focus, aes(label = sprintf("%.4f", validation_auc)),
            vjust = c(2.05, 2.05, -1.2), colour = ink, fontface = "bold", size = 4) +
  scale_x_log10(breaks = c(1, 3, 5, 10, 25, 50, 100, 200, 300, 388),
                expand = expansion(mult = c(.02, .035))) +
  scale_y_continuous(breaks = seq(.68, .80, .02), limits = c(.68, .805),
                     expand = expansion(0)) +
  labs(title = "Most of the gain came from the first 100 features",
       subtitle = "LightGBM validation ROC-AUC by number of ranked features",
       caption = "I evaluated 20 feature sets on the same split. The horizontal axis uses a log scale.") +
  theme_study()
save_chart(p, "feature-count", 4.85)

bands <- read.csv("results/bands.csv")
profile <- read.csv("results/profile.csv")
base_rate <- profile$applications[profile$TARGET == 1] / sum(profile$applications)
pct <- function(x) sprintf("%.1f%%", x * 100)
p <- ggplot(bands, aes(band, positive_rate)) +
  geom_col(width = .69, fill = plum) +
  geom_text(aes(label = pct(positive_rate)), vjust = -.55, colour = ink,
            size = 3.8, fontface = "bold") +
  geom_hline(yintercept = base_rate, colour = orange, linewidth = .7, linetype = "dashed") +
  annotate("text", x = 9.4, y = base_rate + .022, hjust = 1, label = "8.07% overall",
           size = 4, fontface = "bold", colour = "#AD420F") +
  scale_x_continuous(breaks = bands$band, labels = sprintf("%.1f", bands$band / 10),
                     expand = expansion(add = .55)) +
  scale_y_continuous(breaks = seq(0, .35, .1), limits = c(0, .38), expand = expansion(0),
                     labels = function(x) sprintf("%.0f%%", x * 100)) +
  labs(title = "Payment difficulties were rarer at higher external scores",
       subtitle = "Share with TARGET = 1 by mean external score  /  307,339 applications with at least one score",
       caption = "Each label is the upper limit of a 0.1-wide band. The last band contains only 637 applications.") +
  theme_study()
save_chart(p, "score-bands", 4.9)

gain <- head(read.csv("results/replay/gain.csv"), 10)
gain$label <- rev(c("Loan annuity", "Mean credit start offset", "Age in years",
                    "Goods price / credit", "External score 2", "External score 3",
                    "Annuity / credit", "External scores 2 × 3", "Mean external score",
                    "Highest external score"))
stopifnot(gain$feature[1] == "EXT_SOURCE_MAX", gain$feature[10] == "AMT_ANNUITY")
p <- ggplot(gain, aes(gain, reorder(label, gain))) +
  geom_col(width = .6, fill = plum) +
  geom_text(aes(label = pct(gain)), hjust = -.22, size = 3.8, colour = ink, fontface = "bold") +
  scale_x_continuous(expand = expansion(mult = c(0, .14))) +
  labs(title = "External scores led the LightGBM ranking",
       subtitle = "Ten largest shares of total split gain  /  credit history model",
       caption = "Gain measures a feature’s contribution to the fitted trees. Correlated features can share that gain.") +
  theme_study() + theme(panel.grid = element_blank(), axis.text.x = element_blank())
save_chart(p, "gain", 5.3)
