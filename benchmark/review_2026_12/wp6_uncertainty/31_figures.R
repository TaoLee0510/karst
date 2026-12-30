# Visual summaries of fit-level coverage, detection and threshold trade-offs.
# Average the available design counts within a landscape before pooling
# landscapes. Keep the export and model-draw scales explicit.
suppressPackageStartupMessages({ library(data.table); library(ggplot2) })
home <- Sys.getenv("ROUND_HOME", getwd())
out <- file.path(home, "tables", "wp6")
fig <- file.path(home, "figures", "wp6")
dir.create(fig, showWarnings = FALSE, recursive = TRUE)
d <- fread(file.path(out, "contrast_counts_by_fit.tsv"))
methods <- c(karst = "KARST", karst_pairwise = "KARST pairwise", karst_state_space = "KARST state space",
             alfak_dev = "alfak-dev", alfak_main = "alfak-main")
simulators <- c(abm_alfak = "alfak's ABM simulator", abm_karst = "KARST's ABM simulator")
stopifnot(nrow(d) > 0L, all(d$method %in% names(methods)), all(d$simulator %in% names(simulators)))
counts <- c("evaluated", "covered", "exact_zero", "false_exact", "near_zero", "false_near",
            "true_reversal", "detected", "false_reversal", "n_ge002", "called_ge002",
            "n_ge005", "called_ge005", "n_ge010", "called_ge010")
for (m in setdiff(counts, names(d))) d[, (m) := NA_real_]
sum_na <- function(x) if (all(is.na(x))) NA_real_ else sum(as.numeric(x), na.rm = TRUE)
mean_na <- function(x) if (all(is.na(x))) NA_real_ else mean(x, na.rm = TRUE)
ratio <- function(n, d) ifelse(d > 0, n / d, NA_real_)
fields <- c("set", "simulator", "method", "draw_mode", "scale", "contrast", "level", "domain")
z <- d[, lapply(.SD, sum_na), by = c(fields, "landscape_id"), .SDcols = counts]
z[, `:=`(coverage = ratio(covered, evaluated), exact_false_positive = ratio(false_exact, exact_zero),
         near_false_positive = ratio(false_near, near_zero),
         reversal_detection = ratio(detected, true_reversal), reversal_false_positive = ratio(false_reversal, evaluated - true_reversal),
         power_002 = ratio(called_ge002, n_ge002), power_005 = ratio(called_ge005, n_ge005), power_010 = ratio(called_ge010, n_ge010))]
measures <- c("coverage", "exact_false_positive", "near_false_positive", "reversal_detection", "reversal_false_positive",
              "power_002", "power_005", "power_010")
z <- z[, c(list(landscapes = .N, evaluated = sum_na(evaluated)), lapply(.SD, mean_na)), by = fields, .SDcols = measures]
z[, `:=`(method = unname(methods[method]), simulator = factor(simulators[simulator], levels = simulators),
         support = fifelse(domain, "All corners in domain", "At least one corner outside"),
         contrast = factor(contrast, c("event", "epistasis", "sign_reversal"),
                           c("One-copy event", "Four-corner epistasis", "Sign reversal")),
         scale = fifelse(draw_mode == "export", "Export · division fitness", "KARST model · net growth"))]
fwrite(z, file.path(out, "contrast_plot_data.tsv"), sep = "\t", na = "NA")

style <- theme_minimal(base_size = 11) +
  theme(legend.position = "bottom", panel.grid.minor = element_blank(),
        axis.text.x = element_text(colour = "#25394A"), plot.title = element_text(face = "bold"))
palette <- c(KARST = "#C15A34", "KARST pairwise" = "#B78A25", "KARST state space" = "#8D668F",
             "alfak-dev" = "#296DA1", "alfak-main" = "#2D8176")
x <- z[set == "U2" & is.finite(coverage)]
p <- ggplot(x, aes(level, 100 * coverage, colour = method, linetype = support,
                  group = interaction(method, support))) +
  geom_abline(intercept = 0, slope = 1, colour = "grey55") +
  geom_line(linewidth = .6) + geom_point(size = 1.6) +
  facet_grid(contrast + scale ~ simulator) + scale_colour_manual(values = palette) +
  scale_x_continuous(breaks = c(50, 80, 95)) + coord_cartesian(ylim = c(0, 100)) +
  labs(title = "Uncertainty coverage in the U2 explore split", x = "Nominal coverage (%)", y = "Observed coverage (%)",
       colour = NULL, linetype = NULL) + style

tail <- rbind(
  z[set == "U4" & level == 95L & is.finite(exact_false_positive),
    .(simulator, method, scale, contrast, support, value = exact_false_positive, metric = "Exact-zero false positives · U4")],
  z[set == "U2" & level == 95L & is.finite(power_005),
    .(simulator, method, scale, contrast, support, value = power_005, metric = "Power at 0.05 or greater · U2")],
  z[set == "U2" & level == 95L & is.finite(reversal_detection),
    .(simulator, method, scale, contrast, support, value = reversal_detection, metric = "True reversals detected · U2")])
q <- ggplot(tail, aes(100 * value, method, colour = contrast, shape = support)) +
  geom_point(position = position_dodge(.45), size = 2.2) +
  facet_grid(metric + scale ~ simulator,
             labeller = labeller(metric = label_wrap_gen(15), scale = label_wrap_gen(16))) +
  coord_cartesian(xlim = c(0, 100)) +
  scale_colour_manual(values = c("One-copy event" = "#C15A34", "Four-corner epistasis" = "#296DA1", "Sign reversal" = "#2D8176")) +
  labs(title = "Detection at the 95% threshold", x = "Share (%)", y = NULL, colour = NULL, shape = NULL) +
  style + theme(strip.text.y = element_text(size = 9))
save <- function(p, name, height) {
  ggsave(file.path(fig, paste0(name, ".pdf")), p, width = 12, height = height)
  ggsave(file.path(fig, paste0(name, ".png")), p, width = 12, height = height, dpi = 180, bg = "white")
}
save(p, "contrast_calibration", 9)
save(q, "contrast_detection", 10)
