# WP4a: simulated against observed data characteristics.
#
#   Rscript wp4_robustness/20_profiles_compare.R [DEPTH]   (DEPTH 1000 by default; "full", "200")
#
# Inputs: tables/wp4/profiles_real.tsv (10_profiles_real.R),
#         scores/wp4/profiles_sim_<simulator>.tsv (11_profiles_sim.R).
# Groups: real data sets (Salehi, GBM, Ovarian, HNSC, Melanoma, Curtis own call,
# Curtis clone call); simulated design groups = simulator x set x design family
# (U0 paper P-, U0 own O-, U1 by start day, U2 by family, U3 by rate condition,
# U4), each at the same depth.
# Rules, fixed before the simulated profiles exist:
#   coverage of a characteristic for a real data set = the share of a design
#     group's datasets whose value lies within the real data set's 10-90%
#     range; a characteristic is "not covered" for that data set when no
#     design group of either simulator reaches 25%;
#   closest design groups to a real data set = smallest mean over
#     characteristics of |median_sim - median_real| / IQR_real (IQR floored at
#     0.05), listed with that distance.
# Outputs: tables/wp4/profiles_compare_<depth>.tsv (group medians and
# quantiles), tables/wp4/mismatch_<depth>.tsv, tables/wp4/closest_designs_<depth>.tsv,
# figures/wp4/profiles_<depth>.{pdf,png}.
args <- commandArgs(trailingOnly = TRUE)
depth <- if (length(args)) args[[1L]] else "1000"
home <- Sys.getenv("ROUND_HOME")
suppressPackageStartupMessages(library(ggplot2))
chars <- c(n_karyotypes = "karyotypes seen", top1_last = "largest clone (last time point)",
           singleton_kary_last = "karyotypes seen once (last)", last_on_first = "last time point's cells on karyotypes seen first",
           tv_first_last = "total-variation distance, first to last", new_cells_last = "cells on karyotypes new at the last time point",
           new_dist_prev_median = "distance of new karyotypes to the nearest seen before", domain_last = "cells in KARST's domain (last)")
real <- utils::read.delim(file.path(home, "tables", "wp4", "profiles_real.tsv"), stringsAsFactors = FALSE)
real <- real[real$depth_label == depth, ]
real$group <- real$dataset; real$source <- "observed"
sim_files <- list.files(file.path(home, "scores", "wp4"), pattern = "^profiles_sim_.*\\.tsv$", full.names = TRUE)
sim <- do.call(rbind, lapply(sim_files, utils::read.delim, stringsAsFactors = FALSE))
if (!is.null(sim) && nrow(sim)) {
  sim <- sim[sim$depth_label == depth, ]
  fam <- sub("__L.*", "", sim$landscape_id)
  simulator_name <- c(abm_alfak = "alfak's ABM simulator", abm_karst = "KARST's ABM simulator")
  sim$group <- paste(unname(simulator_name[sim$simulator]), sim$set,
                     ifelse(sim$set == "U0", substr(sim$design, 1, 1),
                     ifelse(sim$set == "U1", sub("^D-(s[0-9]+)-.*", "\\1", sim$design),
                     ifelse(sim$set == "U2", fam, ifelse(sim$set == "U3", sim$rate_condition, "flat")))), sep = " ")
  sim$source <- "simulated"
}
cols <- names(chars)
both <- rbind(real[, c("group", "source", cols)], if (!is.null(sim)) sim[, c("group", "source", cols)])
long <- do.call(rbind, lapply(cols, function(cc) data.frame(group = both$group, source = both$source,
                                                             characteristic = chars[[cc]], value = both[[cc]])))
q <- stats::aggregate(value ~ group + source + characteristic, data = long,
                      FUN = function(v) c(n = length(v), q10 = unname(stats::quantile(v, 0.1)), median = stats::median(v),
                                          q90 = unname(stats::quantile(v, 0.9))))
q <- cbind(q[, 1:3], as.data.frame(q$value))
dir.create(file.path(home, "tables", "wp4"), recursive = TRUE, showWarnings = FALSE)
utils::write.table(q, file.path(home, "tables", "wp4", sprintf("profiles_compare_%s.tsv", depth)), sep = "\t",
                   quote = FALSE, row.names = FALSE)
if (!is.null(sim) && nrow(sim)) {
  mis <- list(); close <- list()
  for (r in unique(real$group)) {
    rr <- real[real$group == r, ]
    dist <- list()
    for (cc in cols) {
      lo <- stats::quantile(rr[[cc]], 0.1, na.rm = TRUE); hi <- stats::quantile(rr[[cc]], 0.9, na.rm = TRUE)
      if (!is.finite(lo) || !is.finite(hi)) next
      cov <- tapply(sim[[cc]], sim$group, function(v) mean(v >= lo & v <= hi, na.rm = TRUE))
      cov <- cov[is.finite(cov)]
      if (!length(cov)) next
      mis[[length(mis) + 1L]] <- data.frame(real = r, characteristic = chars[[cc]], real_q10 = lo, real_q90 = hi,
                                            best_group = names(which.max(cov)), best_coverage = max(cov),
                                            covered = max(cov) >= 0.25)
      iqr <- max(stats::IQR(rr[[cc]], na.rm = TRUE), 0.05)
      dist[[cc]] <- abs(tapply(sim[[cc]], sim$group, stats::median, na.rm = TRUE) - stats::median(rr[[cc]], na.rm = TRUE)) / iqr
    }
    d <- rowMeans(do.call(cbind, dist), na.rm = TRUE)
    d <- sort(d)
    close[[r]] <- data.frame(real = r, rank = seq_along(d), group = names(d), distance = unname(d))[1:min(5, length(d)), ]
  }
  utils::write.table(do.call(rbind, mis), file.path(home, "tables", "wp4", sprintf("mismatch_%s.tsv", depth)),
                     sep = "\t", quote = FALSE, row.names = FALSE)
  utils::write.table(do.call(rbind, close), file.path(home, "tables", "wp4", sprintf("closest_designs_%s.tsv", depth)),
                     sep = "\t", quote = FALSE, row.names = FALSE)
}
long <- long[is.finite(long$value), ]
long$group <- factor(long$group, levels = c(unique(real$group), sort(setdiff(unique(long$group), unique(real$group)))))
depth_label <- if (depth == "full") "full observed depth" else paste(depth, "cells per time point")
g <- ggplot(long, aes(value, group, colour = source)) +
  geom_boxplot(outlier.size = 0.3, linewidth = 0.3) +
  facet_wrap(~characteristic, scales = "free_x", ncol = 4) +
  scale_colour_manual(values = c(observed = "#B2182B", simulated = "#2166AC")) +
  labs(x = NULL, y = NULL, colour = NULL, title = sprintf("Data characteristics at %s", depth_label)) +
  theme_minimal(base_size = 8) + theme(legend.position = "bottom")
dir.create(file.path(home, "figures", "wp4"), recursive = TRUE, showWarnings = FALSE)
h <- 2 + 0.26 * length(levels(long$group))
ggsave(file.path(home, "figures", "wp4", sprintf("profiles_%s.pdf", depth)), g, width = 13, height = h, limitsize = FALSE)
ggsave(file.path(home, "figures", "wp4", sprintf("profiles_%s.png", depth)), g, width = 13, height = h, dpi = 130, limitsize = FALSE)
cat("groups:", nlevels(long$group), "\n")
