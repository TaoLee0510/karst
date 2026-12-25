#!/usr/bin/env Rscript
# Phase 1, R4 (calling-error kernel) against base: dev/PLAN.md R4 with
# clarification 3. Reads phase1/fits/{base_cloud,r4_cloud,base_clean,r4_clean}
# and phase1/paper_abm/{base_abm_w2,r4_abm_w2}.
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
fits_dir <- file.path(dev_results, "phase1", "fits")
read_metrics <- function(method, kinds) {
  do.call(rbind, lapply(kinds, function(k) {
    files <- list.files(file.path(fits_dir, method, k), full.names = TRUE)
    do.call(rbind, lapply(files, function(f) {
      x <- readRDS(f)
      if (!identical(x$status, "ok")) return(data.frame(kind = k, dataset_id = x$dataset_id, stratum = NA, rmse = NA,
                                                        edge = NA, ok = FALSE))
      m <- x$metrics[x$metrics$stratum %in% c("d0", "d1", "d2"), ]
      data.frame(kind = k, dataset_id = x$dataset_id, stratum = m$stratum, rmse = m$rmse,
                 edge = m$edge_sign_accuracy, ok = TRUE)
    }))
  }))
}
ratio_table <- function(base, cand, kinds) {
  b <- read_metrics(base, kinds); c <- read_metrics(cand, kinds)
  cat(sprintf("%s: %d ok of %d datasets; %s: %d ok of %d\n", base, length(unique(b$dataset_id[b$ok])),
              length(unique(b$dataset_id)), cand, length(unique(c$dataset_id[c$ok])), length(unique(c$dataset_id))))
  m <- merge(b[b$ok, ], c[c$ok, ], by = c("kind", "dataset_id", "stratum"), suffixes = c("_base", "_cand"))
  m$ratio <- m$rmse_cand / m$rmse_base
  m
}
cat("== R4 on calling-error simulations ==\n")
call <- ratio_table("base_cloud", "r4_cloud", c("diverse", "diverse2", "paper3"))
call_med <- stats::aggregate(cbind(ratio, edge_base, edge_cand) ~ stratum, call, stats::median)
print(call_med, digits = 3, row.names = FALSE)
print(stats::aggregate(ratio ~ kind + stratum, call, stats::median), digits = 3, row.names = FALSE)
pass_call <- all(call_med$ratio <= 0.85) && call_med$edge_cand[call_med$stratum == "d1"] >= 0.55
cat("call criterion (median ratio <= 0.85 at d0-d2, d1 direction >= 0.55):", pass_call, "\n")

cat("\n== R4 on clean dev GRF (epsilon 0.005) ==\n")
clean <- ratio_table("base_clean", "r4_clean", "dev")
idx <- utils::read.csv(file.path(dev_inputs, "devbench", "dataset_index_dev.csv"), stringsAsFactors = FALSE)
clean <- clean[clean$dataset_id %in% idx$dataset_id[idx$scoreboard & idx$role == "core"], ]
clean_med <- stats::aggregate(ratio ~ stratum, clean, stats::median)
print(clean_med, digits = 3, row.names = FALSE)
pass_clean <- all(clean_med$ratio <= 1.02)
cat("clean criterion (median ratio <= 1.02):", pass_clean, "\n")

cat("\n== R4 on the ALFA-K ABM, w2 ends (epsilon 0.005) ==\n")
source(file.path(dev_repo, "dev", "R", "paper_abm.R"))
abm <- lapply(c("base_abm_w2", "r4_abm_w2"), function(m) {
  x <- tryCatch(dev_paper_collect(m), error = function(e) NULL)
  if (is.null(x)) return(NULL)
  x
})
names(abm) <- c("base", "r4")
for (n in names(abm)) if (!is.null(abm[[n]])) {
  x <- abm[[n]]
  cat(sprintf("%s: rows %d, ok %d, median r %.3f (minobs 5/10/20: %s)\n", n, nrow(x), sum(x$status == "ok"),
              stats::median(x$r[x$status == "ok"], na.rm = TRUE),
              paste(sprintf("%.3f", tapply(x$r[x$status == "ok"], x$minobs[x$status == "ok"], stats::median, na.rm = TRUE)),
                    collapse = "/")))
}
pass_abm <- !is.null(abm$r4) && stats::median(abm$r4$r[abm$r4$status == "ok"], na.rm = TRUE) >= 0.73
cat("ABM criterion (median landscape r >= 0.73):", pass_abm, "\n")
verdict <- c(call = pass_call, clean = pass_clean, abm = pass_abm)
cat("\nVERDICT R4:", paste(names(verdict), ifelse(verdict, "pass", "fail"), collapse = ", "), "->",
    if (all(verdict)) "R4 PASSES" else "R4 FAILS", "\n")
dev_save_rds(list(call = call_med, clean = clean_med, verdict = verdict), file.path(dev_results, "phase1", "r4_evaluation.rds"))
