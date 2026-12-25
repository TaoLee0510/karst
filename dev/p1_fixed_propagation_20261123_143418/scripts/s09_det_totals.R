# Step 09 (RED, forecast outputs only, no future count): total cells of every deterministic
# variant at each target day, K and N, and the number of common-schedule events.
# A total below one cell means the mean trajectory describes a population that a finite
# population would have lost; such rows are flagged in the report.
#   Rscript scripts/s09_det_totals.R      -> RUN_RESULTS/qa/det_totals.rds
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
out <- list()
for (set in c("main", "panel")) for (f in list.files(file.path(run_results, "predictions", "det", set), pattern = "\\.rds$", full.names = TRUE)) {
  d <- readRDS(f); rec <- d$record_steps
  for (v in names(d$runs)) for (me in c("K", "N")) { x <- d$runs[[v]][[me]]$total; if (is.null(x)) next
    out[[length(out) + 1L]] <- data.frame(set = set, traj_id = d$traj_id, variant = v, method = me, day = d$days, step = rec,
                                          total = x[pmin(rec + 1L, length(x))], min_total_to_day = vapply(rec, function(s) min(x[seq_len(s + 1L)]), 0),
                                          events = nrow(d$runs[[v]][[me]]$events), schedule_events = nrow(d$schedule)) }
}
o <- do.call(rbind, out)
run_save_rds(o, file.path(run_results, "qa", "det_totals.rds"))
cat("rows", nrow(o), "; main DF N target days below one cell:", sum(o$set == "main" & o$variant == "DF" & o$method == "N" & o$total < 1), "\n")
