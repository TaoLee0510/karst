# Report U3 condition effects while holding landscape, design and method
# fixed. The fitted rate remains a prespecified input throughout.
suppressPackageStartupMessages({ library(data.table); library(ggplot2) })
home <- Sys.getenv("ROUND_HOME", getwd())
base <- file.path(home, "scores", "sim", "landscapes")
low <- file.path(home, "scores", "wp5", "low_sim_landscapes")
tables <- file.path(home, "tables", "wp4")
fig <- file.path(home, "figures", "wp4")
dir.create(tables, recursive = TRUE, showWarnings = FALSE)
dir.create(fig, recursive = TRUE, showWarnings = FALSE)
simulators <- c(abm_karst = "KARST's ABM simulator", abm_alfak = "alfak's ABM simulator")
read_rates <- function(root) {
  paths <- file.path(root, paste0("common_", names(simulators), "_U3.tsv"))
  if (!all(file.exists(paths))) stop("missing U3 summaries under ", root)
  rbindlist(lapply(paths, fread))
}
d <- read_rates(base)
if (dir.exists(low) && all(file.exists(file.path(low, paste0("common_", names(simulators), "_U3.tsv"))))) {
  d <- rbind(d, read_rates(low), fill = TRUE)
}
d <- d[truth == "positive" & stratum %in% c("d0", "d1", "d2")]
stopifnot(!anyDuplicated(d[, .(dataset_id, method, fit_beta, stratum)]))
d[, `:=`(multiple = true_beta / 5e-5, used_multiple = fit_beta / 5e-5,
          pattern = fifelse(rate_condition %in% c("r3", "r4"), "Chromosome length", "Uniform"),
          error_ratio = fifelse(rmse_zero > 0, rmse / rmse_zero, NA_real_))]
d[, rate_rule := fifelse(fit_beta == true_beta, "Known mean",
                          fifelse(fit_beta == 5e-5, "Default mean", "Other fixed input"))]
stopifnot(!any(d$rate_rule == "Other fixed input"))
equal <- d[true_beta == 5e-5 & fit_beta == true_beta]
d <- rbind(d, copy(equal)[, rate_rule := "Default mean"])
mean_na <- function(x) if (any(is.finite(x))) mean(x[is.finite(x)]) else NA_real_
group <- c("simulator", "method", "rate_condition", "pattern", "multiple", "rate_rule", "stratum")
by_l <- d[, .(error_ratio = mean_na(error_ratio), direction = mean_na(edge_sign_accuracy),
              spearman = mean_na(spearman), windows = .N, successful = sum(fit_status == "ok")),
          by = c(group, "landscape_id")]
summary <- by_l[, .(landscapes = .N, windows = sum(windows), successful = sum(successful),
                     error_ratio = mean_na(error_ratio), direction = mean_na(direction), spearman = mean_na(spearman)),
                 by = group]
fwrite(summary, file.path(tables, "u3_rate_sensitivity.tsv"), sep = "\t", na = "NA")
keys <- c("landscape_id", "method", "simulator", "multiple", "stratum", "rate_rule")
a <- by_l[pattern == "Chromosome length", c(keys, "error_ratio", "direction", "spearman"), with = FALSE]
b <- by_l[pattern == "Uniform", c(keys, "error_ratio", "direction", "spearman"), with = FALSE]
j <- merge(a, b, by = keys, suffixes = c("_length", "_uniform"))
j[, `:=`(error_ratio_difference = error_ratio_length - error_ratio_uniform,
         direction_difference = direction_length - direction_uniform,
         spearman_difference = spearman_length - spearman_uniform)]
fwrite(j, file.path(tables, "u3_pattern_pairs.tsv"), sep = "\t", na = "NA")

method_names <- c(karst = "KARST", alfak_dev = "alfak-dev", alfak_main = "alfak-main")
plot <- summary[stratum == "d1" & method %in% names(method_names)]
plot[, `:=`(simulator = simulators[simulator], method = method_names[method])]
g <- ggplot(plot, aes(multiple, error_ratio, colour = method, linetype = rate_rule, shape = rate_rule,
                      group = interaction(method, rate_rule))) +
  geom_hline(yintercept = 1, colour = "grey50") + geom_line(linewidth = .55) + geom_point(size = 2) +
  facet_grid(pattern ~ simulator) +
  scale_x_continuous(transform = "log2", breaks = sort(unique(plot$multiple)), labels = function(x) paste0("×", x)) +
  scale_colour_manual(values = c(KARST = "#C15A34", "alfak-dev" = "#296DA1", "alfak-main" = "#2D8176")) +
  labs(title = "Landscape recovery under preset missegregation conditions",
       x = "Mean simulated rate relative to 5e-5", y = "Error ratio on one-step karyotypes",
       colour = NULL, linetype = NULL, shape = NULL) +
  theme_minimal(base_size = 11) + theme(legend.position = "bottom", panel.grid.minor = element_blank())
ggsave(file.path(fig, "u3_rate_sensitivity.pdf"), g, width = 12, height = 6.5)
ggsave(file.path(fig, "u3_rate_sensitivity.png"), g, width = 12, height = 6.5, dpi = 180)
