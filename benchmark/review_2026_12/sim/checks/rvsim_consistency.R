# The prebuilt simulators (rvsim, RVSIM_LIB) against a trajectory simulated
# with the same sources compiled by sourceCpp: identical populations at every
# record day, passage records and passage log.
#
#   Rscript sim/checks/rvsim_consistency.R TRAJECTORY_ID [TRAJECTORY_ID ...]
args <- commandArgs(trailingOnly = TRUE)
home <- Sys.getenv("ROUND_HOME")
stopifnot(nzchar(Sys.getenv("RVSIM_LIB")))
source(file.path(home, "sim", "sim_api.R"))
rv_load_simulators()
design <- file.path(home, "data", "sim", "design")
traj <- utils::read.delim(file.path(design, "trajectories.tsv"), stringsAsFactors = FALSE)
days <- as.numeric(readLines(file.path(design, "record_days.txt")))
sorted <- function(x) x[order(names(x))]
ok_all <- TRUE
for (id in args) {
  t <- traj[traj$trajectory_id == id, ]
  stored <- readRDS(file.path(home, "data", "sim", t$simulator, "truth", paste0(id, ".rds")))
  beta_chr <- if (nzchar(t$beta_chr)) as.numeric(strsplit(t$beta_chr, ";")[[1]]) else NULL
  run <- rv_sim_run(t$simulator, stored$landscape, stats::setNames(5e4, paste(rep(2L, 22), collapse = ".")),
                    beta = t$beta, seed = t$abm_seed, record_days = days, passages_until = t$passages_until,
                    end_day = t$end_day, beta_chr = beta_chr)
  same <- identical(names(run$snapshots), names(stored$snapshots)) &&
    all(mapply(function(a, b) identical(sorted(a), sorted(b)), run$snapshots, stored$snapshots)) &&
    all(mapply(function(a, b) identical(sorted(a), sorted(b)), run$passage_snapshots, stored$passage_snapshots)) &&
    isTRUE(all.equal(run$passages, stored$passages))
  cat(id, if (same) "IDENTICAL" else "DIFFERENT", "\n")
  ok_all <- ok_all && same
}
if (!ok_all) quit(status = 1L)
