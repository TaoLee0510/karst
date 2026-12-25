# Step 04.2 (local): the alfak development panel, fixed from read-only inputs and
# time / lineage eligibility only (no score, no fit). Native two-point origins
# (TTR origins.tsv n_timepoints == 2) with at least one eligible main-window
# target; stratified by biological source (`source` column); within a source
# ordered by A -> C days, C readable cells, then traj_id (all ascending); the
# positions unique(round(seq(1, m, length.out = min(4, m)))) are taken. Every
# eligible main and long target of a chosen origin enters. Failures stay in the
# denominator; nothing is replaced.
#   Rscript scripts/p1a_panel.R
# Output p1_alfak/panel.tsv (all candidates, chosen or not, order and rule),
# tasks/p1a_fit.tsv, tasks/p1a_forecast.tsv, p1_alfak/panel_sha256.txt
TTR <- "../two_timepoint_reliability_20261122_152133"
inv <- file.path(TTR, "p1", "inventory")
o <- utils::read.delim(file.path(inv, "origins.tsv"), stringsAsFactors = FALSE)
ft <- utils::read.delim(file.path(inv, "future_targets.tsv"), stringsAsFactors = FALSE)
m <- ft[ft$window == "main" & ft$target_status == "ok", ]
cand <- o[o$n_timepoints == 2L & o$traj_id %in% m$traj_id, ]
stopifnot(!any(duplicated(cand$instance_key)), !any(duplicated(paste(cand$A_uid, cand$C_uid))))
cand <- cand[order(cand$source, cand$interval_days, cand$cells_C, cand$traj_id), ]
out <- list()
for (s in sort(unique(cand$source))) {
  d <- cand[cand$source == s, ]; n <- nrow(d)
  pos <- unique(round(seq(1, n, length.out = min(4, n))))
  d$rank_in_source <- seq_len(n); d$n_in_source <- n; d$chosen <- d$rank_in_source %in% pos
  out[[s]] <- d
}
P <- do.call(rbind, out); rownames(P) <- NULL
P$n_main_targets <- vapply(P$traj_id, function(i) sum(m$traj_id == i), integer(1))
P$n_long_targets <- vapply(P$traj_id, function(i) sum(ft$traj_id == i & ft$window == "long" & ft$target_status == "ok"), integer(1))
P$rule <- "source strata; order interval_days, cells_C, traj_id ascending; positions unique(round(seq(1, m, length.out = min(4, m))))"
dir.create("p1_alfak", showWarnings = FALSE)
keep <- c("traj_id", "source", "datasetname", "A_uid", "C_uid", "interval_days", "cells_A", "cells_C", "input_hash",
          "n_in_source", "rank_in_source", "chosen", "n_main_targets", "n_long_targets", "rule")
utils::write.table(P[, keep], "p1_alfak/panel.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
ch <- P[P$chosen, ]
cat("chosen", nrow(ch), "of", nrow(P), "\n"); print(table(ch$source))
utils::write.table(data.frame(traj_id = rep(ch$traj_id, each = 2), method = rep(c("K", "ALFAK"), nrow(ch))),
                   "tasks/p1a_fit.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
fc <- expand.grid(seed = 1:10, method = c("K", "N", "ALFAK"), traj_id = ch$traj_id, stringsAsFactors = FALSE)[, c("traj_id", "method", "seed")]
utils::write.table(fc, "tasks/p1a_forecast.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
writeLines(c(paste(unname(tools::md5sum("p1_alfak/panel.tsv")), "p1_alfak/panel.tsv (md5)"),
             paste("chosen ids:", paste(ch$traj_id, collapse = ","))), "p1_alfak/panel_hash.txt")
