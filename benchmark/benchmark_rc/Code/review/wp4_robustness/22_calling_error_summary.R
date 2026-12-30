# Compare injected copy-number calling errors with their matched clean counts.
# Rscript wp4_robustness/22_calling_error_summary.R
suppressPackageStartupMessages({ library(data.table); library(ggplot2) })
home <- Sys.getenv("ROUND_HOME")
tables <- file.path(home, "tables", "wp4")
figures <- file.path(home, "figures", "wp4")
simulators <- c(abm_alfak = "alfak's ABM simulator", abm_karst = "KARST's ABM simulator")
features <- c(n_karyotypes = "karyotypes seen", top1_last = "largest clone (last time point)",
              singleton_kary_last = "karyotypes seen once (last)",
              last_on_first = "last time point's cells on karyotypes seen first",
              tv_first_last = "total-variation distance, first to last",
              new_cells_last = "cells on karyotypes new at the last time point",
              new_dist_prev_median = "distance of new karyotypes to the nearest seen before",
              domain_last = "cells in KARST's domain (last)")
files <- file.path(home, "scores", "wp4", "calling_error", paste0("profiles_", names(simulators), ".tsv"))
profiles <- rbindlist(lapply(files, fread))
rates <- c(0, .001, .005, .01)
stopifnot(nrow(profiles) == 1440L, setequal(profiles$error_rate, rates),
          all(profiles[, .N, by = .(simulator, depth, error_rate, design)]$N == 30L),
          !anyDuplicated(profiles[, .(dataset_id, depth, error_rate)]))
profiles[, start_day := as.integer(sub("^D-s([0-9]+)-N2$", "\\1", design))]
stopifnot(setequal(profiles$start_day, c(60L, 480L, 1440L)))
id <- c("simulator", "dataset_id", "landscape_id", "start_day", "depth")
measure <- names(features)
profiles[, (measure) := lapply(.SD, as.numeric), .SDcols = measure]
long <- melt(profiles, id.vars = c(id, "error_rate"), measure.vars = measure,
             variable.name = "feature", variable.factor = FALSE)
key <- c(id, "feature")
baseline <- long[error_rate == 0, c(key, "value"), with = FALSE]
setnames(baseline, "value", "clean_value")
paired <- merge(long, baseline, by = key, sort = FALSE)
stopifnot(nrow(paired) == nrow(long))
paired <- paired[is.finite(value) & is.finite(clean_value)]
paired[, difference := value - clean_value]

summarise <- function(z, group) {
  z[, .(landscapes = .N, median_change = median(difference),
        lower_change = unname(quantile(difference, .1)),
        upper_change = unname(quantile(difference, .9))), by = group]
}
group <- c("simulator", "depth", "error_rate", "feature")
by_start <- summarise(paired, c(group, "start_day"))
averaged <- paired[, .(difference = mean(difference)), by = c(group, "landscape_id")]
pooled <- summarise(averaged, group)[, start_day := NA_integer_]
stats <- rbind(by_start, pooled)
stats[, characteristic := unname(features[feature])]
setorderv(stats, c(group, "start_day"))
fwrite(stats, file.path(tables, "calling_error_profile_differences.tsv"), sep = "\t", na = "NA")

references <- rbindlist(lapply(c(200L, 1000L), function(depth) {
  z <- fread(file.path(tables, paste0("mismatch_", depth, ".tsv")))
  z[, .(depth, real, characteristic, real_q10, real_q90, original_profiles_covered = covered)]
}))
stopifnot(!anyDuplicated(references[, .(depth, real, characteristic)]))
paired[, characteristic := unname(features[feature])]
compared <- merge(paired, references, by = c("depth", "characteristic"), allow.cartesian = TRUE, sort = FALSE)
coverage <- compared[, .(paired_landscapes = .N,
                        clean_coverage = mean(between(clean_value, real_q10, real_q90)),
                        calling_error_coverage = mean(between(value, real_q10, real_q90))),
                    by = .(real, characteristic, simulator, depth, start_day, error_rate, real_q10, real_q90,
                           original_profiles_covered)]
coverage[, `:=`(change = calling_error_coverage - clean_coverage,
                 clean_covered = clean_coverage >= .25, error_covered = calling_error_coverage >= .25)]
stopifnot(nrow(coverage) > 0L, all(coverage$paired_landscapes <= 30L))
setorder(coverage, real, characteristic, simulator, depth, start_day, error_rate)
fwrite(coverage, file.path(tables, "calling_error_mismatch_coverage.tsv"), sep = "\t", na = "NA")

plot <- stats[is.na(start_day)]
plot[, `:=`(simulator = unname(simulators[simulator]),
            depth = factor(depth, levels = c(200, 1000), labels = c("200 cells", "1,000 cells")))]
p <- ggplot(plot, aes(100 * error_rate, median_change, colour = simulator, linetype = depth)) +
  geom_hline(yintercept = 0, colour = "grey65") + geom_line(linewidth = .7) + geom_point(size = 1.9) +
  facet_wrap(~characteristic, scales = "free_y", ncol = 4, labeller = label_wrap_gen(29)) +
  scale_x_continuous(breaks = 100 * rates) +
  scale_colour_manual(values = c("alfak's ABM simulator" = "#B34A32", "KARST's ABM simulator" = "#2766A8")) +
  labs(x = "Copy-number calling-error probability per cell and chromosome (%)", y = "Median paired change",
       colour = NULL, linetype = NULL,
       caption = "Paired with error-free counts. Each landscape is averaged over the three start days before taking the median.") +
  theme_minimal(base_size = 10.5) +
  theme(legend.position = "bottom", panel.grid.minor = element_blank(), plot.caption = element_text(hjust = 0))
ggsave(file.path(figures, "calling_error_profiles.pdf"), p, width = 13.5, height = 6.2)
ggsave(file.path(figures, "calling_error_profiles.png"), p, width = 13.5, height = 6.2, dpi = 150, bg = "white")
cat(nrow(stats), "paired profile groups and", nrow(coverage), "matched-depth coverage groups\n")
