# WP4b and WP4c: within-landscape design comparisons and family robustness.
# All input score files are compact results collected from RED.
# Use `u1_only` to write the complete U1 results before the other sets finish.
# Use `u0_u2` to also report the U0 bridge and U2 explore results before U4.
suppressPackageStartupMessages({ library(data.table); library(ggplot2) })
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 0L || (length(args) == 1L && args %in% c("u1_only", "u0_u2")))
home <- Sys.getenv("ROUND_HOME")
score_dir <- file.path(home, "scores", "sim", "landscapes")
tables <- file.path(home, "tables", "wp4")
figures <- file.path(home, "figures", "wp4")
dir.create(tables, recursive = TRUE, showWarnings = FALSE)
dir.create(figures, recursive = TRUE, showWarnings = FALSE)
one <- function(set_name, view = "common") {
  files <- file.path(score_dir, sprintf("%s_%s_%s.tsv", view, c("abm_alfak", "abm_karst"), set_name))
  if (!all(file.exists(files))) stop("missing compact ", set_name, " score table")
  z <- rbindlist(lapply(files, fread), fill = TRUE)
  if (view == "common") {
    z <- z[truth == "positive" & stratum %in% paste0("d", 0:2)]
    z[, error_ratio := fifelse(rmse_zero > 0, rmse / rmse_zero, NA_real_)]
  }
  z
}
num_mean <- function(x) if (any(is.finite(x))) mean(x[is.finite(x)]) else NA_real_
ci <- function(x) {
  x <- x[is.finite(x)]
  if (length(x) < 2L) return(c(NA_real_, NA_real_))
  set.seed(20261201L)
  a <- replicate(2000L, mean(x[sample.int(length(x), replace = TRUE)]))
  stats::quantile(a, c(0.025, 0.975), names = FALSE)
}
methods <- c(karst = "KARST", alfak_dev = "alfak-dev", alfak_main = "alfak-main")
simulator_name <- c(abm_alfak = "alfak's ABM simulator", abm_karst = "KARST's ABM simulator")
prepare <- function(x) {
  x <- x[method %in% names(methods) & stratum == "d1"]
  x[, `:=`(method = unname(methods[method]), simulator = unname(simulator_name[simulator]))]
  x
}
palette <- c(KARST = "#257de0", `alfak-dev` = "#ca542c", `alfak-main` = "#008b74")
style <- theme_minimal(base_size = 11) + theme(legend.position = "top", panel.grid.minor = element_blank())
pd <- position_dodge(width = 0.6)
save <- function(p, name, w, h) {
  ggsave(file.path(figures, paste0(name, ".pdf")), p, width = w, height = h)
  ggsave(file.path(figures, paste0(name, ".png")), p, width = w, height = h, dpi = 150, bg = "white")
}

u <- one("U1")
u[, `:=`(start = sub("^D-(s[0-9]+)-.*$", "\\1", design), variant = sub("^D-s[0-9]+-", "", design))]
keys <- c("simulator", "landscape_id", "method", "stratum", "start")
plans <- data.table(
  question = c(rep("Time points over 126 days", 2L), rep("Span at 18-day spacing", 2L), "Spacing across four time points",
               rep("200 vs 1,000 cells per time point", 3L), rep("2,000 cells spread across time points", 2L)),
  first = c("N4", "N8", "S4", "N8", "P4long", "C2", "C4", "C8", "T4", "T8"),
  second = c("N2", "N2", "S2", "S2", "P4short", "N2", "N4", "N8", "N2", "N2"),
  label = c("4 vs 2 time points", "8 vs 2 time points", "54 vs 18 days", "126 vs 18 days", "60 vs 6 days apart",
            "2 time points", "4 time points", "8 time points", "4 vs 2 time points", "8 vs 2 time points"))
paired <- rbindlist(lapply(seq_len(nrow(plans)), function(i) {
  a <- u[variant == plans$first[i], c(keys, "error_ratio", "spearman", "fit_status"), with = FALSE]
  b <- u[variant == plans$second[i], c(keys, "error_ratio", "spearman", "fit_status"), with = FALSE]
  stopifnot(!anyDuplicated(a[, ..keys]), !anyDuplicated(b[, ..keys]))
  m <- merge(a, b, by = keys, suffixes = c("_first", "_second"))
  if (!nrow(m)) return(NULL)
  m[, `:=`(question = plans$question[i], first = plans$first[i], second = plans$second[i],
            delta_error_ratio = error_ratio_first - error_ratio_second, delta_spearman = spearman_first - spearman_second)]
  m
}))
fwrite(paired, file.path(tables, "u1_design_pairs.tsv"), sep = "\t", na = "NA")
effect <- paired[, .(paired_windows = .N, delta = num_mean(delta_error_ratio), delta_spearman = num_mean(delta_spearman)),
                 by = .(simulator, landscape_id, method, stratum, question, first, second)]
effect <- effect[, { h <- ci(delta); .(landscapes = .N, with_error = sum(is.finite(delta)), paired_windows = sum(paired_windows),
                                      mean_delta = num_mean(delta), low = h[1L], high = h[2L], spearman_delta = num_mean(delta_spearman)) },
                 by = .(simulator, method, stratum, question, first, second)]
fwrite(effect, file.path(tables, "u1_design_effects.tsv"), sep = "\t", na = "NA")

win <- fread(file.path(tables, "sim_windows.tsv"))[set == "U1", .(dataset_id, turnover_per_30d)]
u <- win[u, on = "dataset_id"]
dynamics <- u[, .(rows = .N, landscapes = uniqueN(landscape_id), error_ratio = num_mean(error_ratio),
                  spearman = num_mean(spearman), turnover_per_30d = num_mean(turnover_per_30d), fits_ok = sum(fit_status == "ok")),
              by = .(simulator, start, variant, method, stratum)]
fwrite(dynamics, file.path(tables, "u1_dynamics.tsv"), sep = "\t", na = "NA")

e <- prepare(effect)
labels <- setNames(plans$label, paste(plans$first, plans$second))
e[, `:=`(contrast = factor(labels[paste(first, second)], levels = rev(unique(plans$label))),
         question = factor(question, levels = unique(plans$question)))]
p1 <- ggplot(e, aes(mean_delta, contrast, colour = method, shape = method)) +
  geom_vline(xintercept = 0, colour = "grey55") +
  geom_errorbar(aes(xmin = low, xmax = high), orientation = "y", width = 0.08, position = pd) +
  geom_point(position = pd, size = 2) +
  facet_grid(question ~ simulator, scales = "free_y", space = "free_y", labeller = labeller(question = label_wrap_gen(16))) +
  scale_x_continuous(transform = scales::pseudo_log_trans(sigma = .05, base = 10),
                     breaks = c(-3, -1, -.1, 0, .1, 1, 10, 100), labels = function(x) as.character(round(x, 1L))) +
  scale_colour_manual(values = palette) +
  labs(x = "Change in error ratio for one-step karyotypes (symmetric log scale)",
       y = NULL, colour = NULL, shape = NULL) + style +
  theme(strip.text.y = element_text(angle = 0, hjust = 0))
save(p1, "u1_design_effects", 11.5, 9)
if (identical(args, "u1_only")) quit(save = "no")

families <- one("U2")
families[, family_level := sub("__L.*$", "", landscape_id)]
f <- families[, .(designs = .N, successful = sum(fit_status == "ok"), error_ratio = num_mean(error_ratio),
                  spearman = num_mean(spearman), direction = num_mean(edge_sign_accuracy)),
              by = .(simulator, landscape_id, family_level, method, stratum)]
f <- f[, { h <- ci(error_ratio); .(landscapes = .N, fits = sum(designs), successful = sum(successful),
                                   error_ratio = num_mean(error_ratio), low = h[1L], high = h[2L],
                                   spearman = num_mean(spearman), direction = num_mean(direction)) },
       by = .(simulator, family_level, method, stratum)]
fwrite(f, file.path(tables, "u2_family_summary.tsv"), sep = "\t", na = "NA")
cl <- prepare(f)
p2 <- ggplot(cl, aes(family_level, error_ratio, colour = method, shape = method)) +
  geom_hline(yintercept = 1, colour = "grey55") + geom_errorbar(aes(ymin = low, ymax = high), width = 0.08, position = pd) +
  geom_point(position = pd, size = 2.4) + facet_wrap(~simulator, nrow = 1) + scale_colour_manual(values = palette) +
  scale_y_log10(breaks = c(.25, .5, 1, 2, 5, 10, 25, 50, 100), labels = scales::label_number()) +
  labs(x = "Landscape family and level", y = "One-step error ratio (log scale)", colour = NULL, shape = NULL) + style
save(p2, "u2_landscape_family", 11.5, 5)

bridge <- one("U0")
pair <- c("pair_id", "landscape_id", "design", "method", "stratum")
b <- merge(bridge[simulator == "abm_alfak"], bridge[simulator == "abm_karst"], by = pair, suffixes = c("_alfak", "_karst"))
b[, `:=`(delta_error_ratio = error_ratio_alfak - error_ratio_karst, delta_spearman = spearman_alfak - spearman_karst)]
fwrite(b[, c(pair, "fit_status_alfak", "fit_status_karst", "delta_error_ratio", "delta_spearman"), with = FALSE],
       file.path(tables, "u0_simulator_bridge.tsv"), sep = "\t", na = "NA")
if (identical(args, "u0_u2")) quit(save = "no")

# Match profile clusters to recovery at the original depths of their fits.
recovery <- rbindlist(list(bridge, u, families, one("U3"), one("U4")), fill = TRUE)
recovery <- recovery[stratum == "d1" & method %in% names(methods)]
recovery[, family := sub("__L.*$", "", landscape_id)]
recovery[, group := paste(unname(simulator_name[simulator]), set,
  fcase(set == "U0", substr(design, 1L, 1L),
        set == "U1", sub("^D-(s[0-9]+)-.*$", "\\1", design),
        set == "U2", family, set == "U3", rate_condition, default = "flat"))]
recovery[, rate_arm := fcase(fit_beta == true_beta, "true mean rate",
                            fit_beta == 5e-5, "default rate", default = "other preset rate")]
by_land <- recovery[, .(datasets = uniqueN(dataset_id), fits_ok = sum(fit_status == "ok"),
                        error_ratio = num_mean(error_ratio), spearman = num_mean(spearman),
                        direction = num_mean(edge_sign_accuracy)),
                    by = .(group, method, rate_arm, landscape_id)]
by_group <- by_land[, .(landscapes = .N, datasets = sum(datasets), fits_ok = sum(fits_ok),
                        error_ratio = num_mean(error_ratio), spearman = num_mean(spearman),
                        direction = num_mean(direction)), by = .(group, method, rate_arm)]
closest <- rbindlist(lapply(c("full", "200", "1000"), function(depth) {
  z <- fread(file.path(tables, paste0("closest_designs_", depth, ".tsv")))
  z[, profile_depth := depth]
  z
}))
stopifnot(all(closest$group %in% by_group$group))
closest <- merge(closest, by_group, by = "group", allow.cartesian = TRUE)
setorder(closest, real, profile_depth, rank, method, rate_arm)
fwrite(closest, file.path(tables, "closest_design_recovery.tsv"), sep = "\t", na = "NA")
