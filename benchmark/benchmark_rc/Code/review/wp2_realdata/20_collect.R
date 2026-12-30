# WP2, step 20: the rows of every forecast-and-score task in three long
# tables, with what each trajectory is (sub-line, lineage type, subsets).
#
#   Rscript wp2_realdata/20_collect.R
#
# Reads WP2_OUT/scores/wp2/rows/*.rds (step 15), inputs.tsv (step 10) and
# fits.tsv (step 13). Writes WP2_OUT/scores/wp2/:
#   t2.rds            T2 rows: fit x time point x karyotype set x source
#   fc.rds            T4-T6 rows: fit x descendant passage of the last passage
#   t3.rds            T3 rows: "ends" fit x passage in between
#   task_status.tsv   one row per task: status, seconds per part, peak memory,
#                     support and landscape size, start-weighted fitness
#                     (neutral spread level)
#   missing_tasks.tsv fits that ran (fits.tsv "ok") without a rows file
# Stops when a fit that ran has no rows file, unless ALLOW_MISSING=1.
suppressPackageStartupMessages(library(data.table))
source(file.path(Sys.getenv("ROUND_HOME"), "wp2_realdata", "wp2_lib.R"))
paths <- wp2_paths()
sc <- paths$scores
files <- list.files(file.path(sc, "rows"), pattern = "[.]rds$", full.names = TRUE)
parts <- lapply(files, readRDS)
task_key <- function(traj, design, method, minobs) paste(traj, design, method, minobs, sep = "|")
task_status <- rbindlist(lapply(parts, function(p) {
  s <- p$seconds
  data.table(traj = p$task$traj, design = p$task$design, method = p$task$method, minobs = p$task$minobs,
             source = p$task$source, status = paste(p$status, collapse = "; "), reps = p$task$reps,
             host = p$task$host, n_support = if (is.null(p$n_support)) NA_integer_ else p$n_support,
             n_k = if (is.null(p$n_k)) NA_integer_ else p$n_k,
             level_parent = if (is.null(p$levels$parent)) NA_real_ else p$levels$parent,
             level_first = if (is.null(p$levels$first)) NA_real_ else p$levels$first,
             start_coverage_parent = if (is.null(p$start_coverage$parent)) NA_real_ else p$start_coverage$parent,
             start_coverage_first = if (is.null(p$start_coverage$first)) NA_real_ else p$start_coverage$first,
             sec_t2 = s[["t2"]], sec_forecast = s[["forecast"]], sec_neutral = s[["neutral"]], sec_score = s[["score"]],
             sec_t3 = s[["t3"]], sec_total = s[["total"]], peak_mb = p$peak_mb)
}))
fits <- fread(file.path(sc, "fits.tsv"))
ran <- fits[status == "ok"]
lost <- ran[!task_key(traj, design, method, minobs) %in% task_status[, task_key(traj, design, method, minobs)]]
fwrite(lost, file.path(sc, "missing_tasks.tsv"), sep = "\t")
if (nrow(lost)) {
  cat(nrow(lost), "fits that ran have no rows file (missing_tasks.tsv)\n")
  if (Sys.getenv("ALLOW_MISSING") != "1") stop("rerun their tasks, or set ALLOW_MISSING=1")
}
tr <- fread(file.path(sc, "inputs.tsv"))
info <- tr[, .(traj, sample, pdx, type, passages, start_passage, sub_T2, sub_T3, sub_T4, sub_T5, sub_T6)]
bind <- function(name) {
  x <- rbindlist(lapply(parts, `[[`, name), fill = TRUE)
  if (!nrow(x)) return(x)
  merge(x, info, by = "traj", all.x = TRUE, sort = FALSE)
}
t2 <- bind("t2"); fc <- bind("fc"); t3 <- bind("t3")
saveRDS(t2, file.path(sc, "t2.rds"))
saveRDS(fc, file.path(sc, "fc.rds"))
saveRDS(t3, file.path(sc, "t3.rds"))
fwrite(task_status, file.path(sc, "task_status.tsv"), sep = "\t")
cat(sprintf("tasks %d; rows: T2 %d, T4-T6 %d, T3 %d\n", nrow(task_status), nrow(t2), nrow(fc), nrow(t3)))
print(task_status[, .N, by = .(method, design, status)][order(method, design)])
