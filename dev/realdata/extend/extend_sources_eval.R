#!/usr/bin/env Rscript
# Tables of extend_sources.R (report only), local.
#   Rscript dev/realdata/extend/extend_sources_eval.R
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
x <- readRDS(file.path(dev_results, "realdata", "extend", "sources.rds"))
x$group <- ifelse(x$line %in% c("SA609", "SA039"), "dev", "confirm")
cat("trajectories with a KARST fit:", nrow(x), " predict() check failures:", sum(!x$check), "\n")
pct <- function(a, b) round(100 * a / b, 2)
tab <- function(y, label) {
  ko <- sum(y$k_domain_orig + y$k_level_orig + y$k_trend_orig); kn <- sum(y$k_domain_new + y$k_level_new + y$k_trend_new)
  cells <- sum(y$cells_domain + y$cells_level + y$cells_trend + y$cells_outside)
  data.frame(set = label, trajectories = nrow(y), karyotypes_E = sum(y$n_E),
             E_domain = pct(sum(y$k_domain_orig + y$k_domain_new), ko + kn), E_level = pct(sum(y$k_level_orig + y$k_level_new), ko + kn),
             E_trend = pct(sum(y$k_trend_orig + y$k_trend_new), ko + kn),
             orig_domain = pct(sum(y$k_domain_orig), ko), orig_level = pct(sum(y$k_level_orig), ko), orig_trend = pct(sum(y$k_trend_orig), ko),
             new_domain = pct(sum(y$k_domain_new), kn), new_level = pct(sum(y$k_level_new), kn), new_trend = pct(sum(y$k_trend_new), kn),
             later_cells = cells, cells_domain = pct(sum(y$cells_domain), cells), cells_level = pct(sum(y$cells_level), cells),
             cells_trend = pct(sum(y$cells_trend), cells), cells_outside_E = pct(sum(y$cells_outside), cells))
}
out <- rbind(tab(x[x$group == "confirm", ], "confirm"), tab(x[x$group == "dev", ], "dev"),
             do.call(rbind, lapply(sort(unique(x$line)), function(l) tab(x[x$line == l, ], l))))
print(out[, c("set", "trajectories", "karyotypes_E", "E_domain", "E_level", "E_trend")], row.names = FALSE)
cat("\noriginal list (alfak's) and the new part of E, share of karyotypes:\n")
print(out[, c("set", "orig_domain", "orig_level", "orig_trend", "new_domain", "new_level", "new_trend")], row.names = FALSE)
cat("\ncells of the later passages (within 60 days), share by source:\n")
print(out[, c("set", "later_cells", "cells_domain", "cells_level", "cells_trend", "cells_outside_E")], row.names = FALSE)
# per-trajectory: share of later cells on trend-predicted karyotypes vs the domain coverage of the fit
x$cells_total <- x$cells_domain + x$cells_level + x$cells_trend + x$cells_outside
x$trend_share <- x$cells_trend / x$cells_total; x$domain_share <- x$cells_domain / x$cells_total
cat("\nper trajectory, median [IQR] share of later cells in the domain / on the trend:\n")
print(do.call(rbind, lapply(split(x, x$group), function(y) data.frame(group = y$group[1],
  domain = paste(round(stats::quantile(y$domain_share, c(.5, .25, .75), na.rm = TRUE), 3), collapse = " "),
  trend = paste(round(stats::quantile(y$trend_share, c(.5, .25, .75), na.rm = TRUE), 3), collapse = " "),
  fit_coverage_min = paste(round(stats::quantile(y$coverage_min, c(.5, .25, .75)), 3), collapse = " ")))), row.names = FALSE)
dev_save_rds(list(table = out, per_trajectory = x), file.path(dev_results, "realdata", "extend", "sources_eval.rds"))
