# Step 08A.5 (local): the (trajectory, target) rows of this run's 08A queue that the
# historical paired table did not have, and the reverse, each with its reason.
# History = validation/sparse_joint/salehi_horizon round 6ae2a24, analyse_all.R
# section 2 (all:anchored - ends:anchored = +0.5075, gain_common). That table keeps a
# (trajectory, minobs, target) row only when all five arms all:anchored,
# all:state_space, all:alfak, ends:anchored and ends:alfak have a finite gain_common
# (trajectories with >= 3 passages, minobs 5, 10, 20).
#   Rscript scripts/s08_history_diff.R [HIST_ROWS]        (after s08_score.R)
# HIST_ROWS: the historical per-task rows (rows_all/, rows/) of the trajectories
# concerned; default external/salehi_horizon_6ae2a24_rows, a read-only copy of
# RED /share/lab_crd/taoli/Project/karst/validation/sparse_joint/salehi_horizon/results/6ae2a24.
# Output p1/multitime/history_diff.tsv
args <- commandArgs(TRUE)
hist_rows <- if (length(args)) args[[1]] else "external/salehi_horizon_6ae2a24_rows"
repo <- normalizePath(file.path(getwd(), "..", ".."))
H <- readRDS(file.path(repo, "validation/sparse_joint/salehi_horizon/results/6ae2a24/report_all/rows.Rds"))$all_vs_ends
r <- utils::read.delim("p1/multitime/rows.tsv", stringsAsFactors = FALSE)
pu <- utils::read.delim("p1/multitime/paths_used.tsv", stringsAsFactors = FALSE)
hk <- unique(paste(H$id, H$uid, sep = "|"))
ours <- unique(r$key)
new <- setdiff(ours, hk); lost <- setdiff(hk, ours)
arms <- c("all:anchored" = "all__karst", "all:state_space" = "all__karst_state_space", "all:alfak" = "all__alfak",
          "ends:anchored" = "ends__karst", "ends:alfak" = "ends__alfak")
hist_arm <- function(id, uid) {
  vapply(names(arms), function(a) {
    m <- vapply(c(5, 10, 20), function(mo) {
      d <- if (startsWith(arms[[a]], "all")) "rows_all" else "rows"
      f <- file.path(hist_rows, d, sprintf("%s__%s__m%d.Rds", id, arms[[a]], mo))
      if (!file.exists(f)) return(sprintf("m%d:no file", mo))
      p <- readRDS(f)
      if (!identical(p$status, "ok")) return(sprintf("m%d:%s", mo, p$status))
      x <- p$rows
      if (is.null(x) || is.null(x$ll_fc_s_e2)) return(sprintf("m%d:no rows", mo))
      x <- x[x$uid == uid, ]
      if (!nrow(x)) return(sprintf("m%d:no target row", mo))
      if (!any(is.finite(x$ll_fc_s_e2 - x$ll_p0_s_e2))) return(sprintf("m%d:not finite", mo))
      sprintf("m%d:ok", mo)
    }, character(1))
    paste(m, collapse = ",")
  }, character(1))
}
rows <- list()
for (k in c(new, lost)) {
  id <- sub("[|].*$", "", k); uid <- as.integer(sub("^.*[|]", "", k))
  rr <- r[r$key == k, ][1, ]
  st <- pu[pu$traj_id == id, ]
  this_fits <- paste(paste0(st$requested_series, ":", st$status), collapse = ";")
  scored <- c("K", "multi_anchored", "multi_pairwise", "multi_state_space")
  scored <- scored[is.finite(unlist(rr[paste0("S_", scored)]))]
  ha <- hist_arm(id, uid)
  miss <- names(ha)[!grepl("^m5:ok,m10:ok,m20:ok$", ha)]
  why <- if (all(grepl("no target row", ha[!grepl("^(m[0-9]+:no fit,?)+$", ha)])) && any(grepl("no target row", ha))) {
    "history fits existed but had no scored row for this target"
  } else if (!any(grepl(":ok", ha))) {
    "history had no usable fit in any arm"
  } else if (!any(grepl(":ok", ha[c("all:anchored", "ends:anchored")]))) {
    "history KARST anchored fits failed (no fit); other arms scored"
  } else "history missed at least one arm (see detail)"
  reason <- if (k %in% lost) "in history only" else
    paste0(if (id %in% H$id) "target" else "trajectory", " absent from history: ", why)
  rows[[length(rows) + 1L]] <- data.frame(key = k, traj_id = id, target_uid = uid, days = rr$days, window = rr$window,
    in_history = k %in% hk, in_this_run = k %in% ours, trajectory_in_history = id %in% H$id, reason = reason,
    history_arms_missing = paste(miss, collapse = ";"), history_detail = paste(paste0(names(ha), "=", ha), collapse = " | "),
    this_run_fits = this_fits, this_run_scored = paste(scored, collapse = ";"), stringsAsFactors = FALSE)
}
out <- do.call(rbind, rows)
utils::write.table(out, "p1/multitime/history_diff.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
cat("history pairs", length(hk), " this run", length(ours), " common", length(intersect(hk, ours)),
    " new", length(new), " lost", length(lost), "\n")
print(table(out$reason, out$window))
print(table(out$history_arms_missing))
print(table(out$this_run_scored))
