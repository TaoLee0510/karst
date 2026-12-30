# Roots of the patch studies (C4 forecast_rate, C6 outside_domain, C7
# marginal_pl) in the rc freeze, sourced by their scripts in place of the
# as-run paths into the karst clone and the patch folders. RC_HOME and
# RC_UPSTREAM come from Code/rc_env.sh (Code/hpc/rc_job.sh passes them in).
rc_home <- Sys.getenv("RC_HOME"); if (!nzchar(rc_home)) stop("RC_HOME is not set", call. = FALSE)
rc_up <- Sys.getenv("RC_UPSTREAM", Sys.getenv("RC_RESULTS"))
rc_round <- file.path(rc_up, "part1_paper", "round_6ae2a24")                 # was results_6ae2a24
rc_rate_grid <- file.path(rc_up, "part1_paper", "salehi_rate_grid")          # was results_6ae2a24/beta_grid
rc_fig2d_truth <- file.path(rc_up, "part4_rate_choice", "fig2d_truth")       # was results_6ae2a24/fig2d_truth
rc_fig2d_misseg <- file.path(rc_up, "part4_rate_choice", "fig2d_misseg")     # was results_6ae2a24/fig2d_misseg
rc_gate_vm <- file.path(rc_up, "part4_rate_choice", "dispersion_gate", "results", "step1", "vm")
rc_shared_parent <- file.path(rc_round, "analysis", "fig2c_two_timepoints", "shared_full_parent")  # Salehi maps, daughter angles
rc_paper_data <- Sys.getenv("PAPER_DATA", file.path(rc_home, "Data", "rc", "paper"))
rc_abm_R <- file.path(rc_home, "Code", "rc", "paper", "R", "abm.R")               # = the staged fig2d_misseg/code/R/abm.R
rc_own_code <- file.path(rc_home, "Code", "rc", "own", "benchmark", "sparse_two_timepoint")
# a task table's dataset folder: relative to RC_HOME in the freeze (e.g. data/own_benchmark_dev)
# benchmark_rc: the freeze's data/ is Data/rc
rc_resolve <- function(p) if (startsWith(p, "/")) p else file.path(rc_home, sub("^data/", "Data/rc/", p))

# benchmark_rc: an upstream fit folder (minobs_<m>/) must have run. Without
# run.Rds the upstream step has not run yet (or was killed): the task stops,
# instead of saving a "no fit" placeholder that a rerun would then keep. A fit
# that ran and failed (run.Rds status not "ok") is a result: FALSE / NULL.
rc_upstream_ran <- function(dir) {
  if (!file.exists(file.path(dir, "run.Rds"))) stop("upstream fit has not run: ", dir, call. = FALSE)
  identical(readRDS(file.path(dir, "run.Rds"))$status, "ok")
}
rc_upstream_karst <- function(karst_fit_path) {
  if (!rc_upstream_ran(dirname(karst_fit_path))) return(NULL)
  if (!file.exists(karst_fit_path)) stop("fit ran but karst_fit.Rds is missing: ", karst_fit_path, call. = FALSE)
  f <- readRDS(karst_fit_path)
  if (inherits(f, "karst_sparse_joint_fit")) f else NULL
}
