# WP4a: data characteristics (lib/profile.R) of every simulated dataset of one
# simulator, at full depth and at 200 and 1,000 cells per time point, with the
# dataset's measured dynamics (sim/30_datasets.R). Sealed U2 datasets are left
# out. Run on the HPC as one job per simulator:
#
#   Rscript wp4_robustness/11_profiles_sim.R abm_alfak|abm_karst
#
# Output: scores/wp4/profiles_sim_<simulator>.tsv
args <- commandArgs(trailingOnly = TRUE)
sim <- args[[1L]]
home <- Sys.getenv("ROUND_HOME")
source(file.path(home, "lib", "profile.R"))
ds <- utils::read.delim(file.path(home, "data", "sim", "design", "datasets.tsv"), stringsAsFactors = FALSE)
ds <- ds[ds$simulator == sim & ds$split != "sealed", ]
rows <- list()
for (i in seq_len(nrow(ds))) {
  f <- file.path(home, "data", "sim", sim, "datasets", ds$set[i], paste0(ds$dataset_id[i], ".rds"))
  if (!file.exists(f)) next
  d <- readRDS(f)
  for (depth in list(NULL, 200L, 1000L)) {
    p <- tryCatch(rv_profile(d$counts, depth = depth, seed = d$seed), error = function(e) NULL)
    if (is.null(p)) next
    rows[[length(rows) + 1L]] <- cbind(
      data.frame(dataset_id = d$dataset_id, pair_id = d$pair_id, simulator = sim, set = d$set, design = d$design,
                 landscape_id = d$landscape_id, rate_condition = d$rate_condition,
                 depth_label = if (is.null(depth)) "full" else as.character(depth)),
      p, stats::setNames(d$dynamics, paste0("dyn_", names(d$dynamics))))
  }
}
res <- do.call(rbind, rows)
dir.create(file.path(home, "scores", "wp4"), recursive = TRUE, showWarnings = FALSE)
utils::write.table(res, file.path(home, "scores", "wp4", sprintf("profiles_sim_%s.tsv", sim)), sep = "\t",
                   quote = FALSE, row.names = FALSE)
cat(sim, nrow(res), "rows\n")
