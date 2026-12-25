#!/usr/bin/env Rscript
# Phase 3, R7 (history = recorded population age) against base: dev/PLAN.md,
# clarification 4.
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "R", "paper_abm.R"))
fits <- file.path(dev_results, "phase1", "fits")
metrics <- function(method, kind) {
  do.call(rbind, lapply(list.files(file.path(fits, method, kind), full.names = TRUE), function(f) {
    x <- readRDS(f)
    if (!identical(x$status, "ok")) return(NULL)
    cbind(dataset_id = x$dataset_id, scenario = if (is.null(x$meta$scenario)) NA else x$meta$scenario,
          x$metrics[c("stratum", "rmse", "skill")])
  }))
}
cat("== ALFA-K ABM, w2_ends ==\n")
abm <- lapply(c(base = "base_abm_w2", r7 = "r7_abm_w2"), function(m) tryCatch(dev_paper_collect(m), error = function(e) NULL))
for (n in names(abm)) if (!is.null(abm[[n]])) {
  x <- abm[[n]][abm[[n]]$status == "ok", ]
  cat(sprintf("%s: %d rows; median r %.3f; median r_heldout_true %.3f\n", n, nrow(x), stats::median(x$r, na.rm = TRUE),
              stats::median(x$r_heldout_true, na.rm = TRUE)))
}
x <- abm$r7[abm$r7$status == "ok", ]
pass_abm <- !is.null(x) && stats::median(x$r, na.rm = TRUE) >= 0.75 && stats::median(x$r_heldout_true, na.rm = TRUE) >= 0.66

cat("\n== patient regrowth (s0020, s0200) ==\n")
b <- metrics("base_regrowth", "regrowth"); r <- metrics("r7_regrowth", "regrowth")
m <- merge(b, r, by = c("dataset_id", "scenario", "stratum"), suffixes = c("_base", "_r7"))
tab <- stats::aggregate(cbind(skill_base, skill_r7) ~ scenario + stratum, m, stats::median)
print(tab[tab$stratum %in% c("d0_ge5", "d1", "d2"), ], digits = 3, row.names = FALSE)
far <- tab[tab$stratum %in% c("d1", "d2"), ]
near <- tab[tab$stratum == "d0_ge5", ]
pass_regrowth <- all(far$skill_r7 >= far$skill_base + 0.05) && all(near$skill_r7 >= near$skill_base - 0.02)

cat("\n== dev GRF core ==\n")
idx <- utils::read.csv(file.path(dev_inputs, "devbench", "dataset_index_dev.csv"), stringsAsFactors = FALSE)
core <- idx$dataset_id[idx$scoreboard & idx$role == "core"]
b <- metrics("base_clean", "dev"); r <- metrics("r7_dev", "dev")
m <- merge(b[b$dataset_id %in% core, ], r, by = c("dataset_id", "scenario", "stratum"), suffixes = c("_base", "_r7"))
m <- m[m$stratum %in% c("d0", "d1", "d2"), ]
m$ratio <- m$rmse_r7 / m$rmse_base
dev_med <- stats::aggregate(ratio ~ stratum, m, stats::median)
print(dev_med, digits = 3, row.names = FALSE)
pass_dev <- all(dev_med$ratio <= 1.02)
verdict <- c(abm = pass_abm, regrowth = pass_regrowth, dev = pass_dev)
cat("\nVERDICT R7:", paste(names(verdict), ifelse(verdict, "pass", "fail"), collapse = ", "), "->",
    if (all(verdict)) "R7 PASSES" else "R7 FAILS", "\n")
dev_save_rds(list(regrowth = tab, dev = dev_med, verdict = verdict), file.path(dev_results, "phase3", "r7_evaluation.rds"))
