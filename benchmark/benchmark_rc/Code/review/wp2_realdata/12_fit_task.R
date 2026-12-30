# WP2, step 12: one alfak-main fit of the first and the last passage of a
# Salehi trajectory (one array task; ALFAK=main).
#
#   Rscript wp2_realdata/12_fit_task.R TRAJECTORY MINOBS [DESIGN]
#
# benchmark_rc: DESIGN is "ends" (default; first and last passage) or "all"
# (every passage, the paper's call; 3 or more passages), into
# <trajectory>__<design>__m<m>/.
#
# Reads the trajectory's input (RC_DATA/paper/processed/salehi/alfak_inputs).
# Writes ROUND_HOME/fits/salehi/alfak_main__b5e-05/<trajectory>__ends__m<m>/:
# run.Rds and minobs_<m>/ (alfak's four files), by lib/methods.R's
# rv_fit_method() with the paper's call for the Salehi data (02_run_alfak.R:
# passage_times = min:max of the passage numbers, nboot 100, n0 1e5, nb 1e7,
# pm 5e-5). Skips a fit whose run.Rds exists. The counts' columns are the days
# of the two passages (passage number x days per passage), as alfak-dev and
# KARST read them.
args <- commandArgs(trailingOnly = TRUE)
if (!length(args) %in% 2:3) stop("expected TRAJECTORY MINOBS [DESIGN]")
traj <- args[[1L]]
minobs <- as.numeric(args[[2L]])
design <- if (length(args) == 3L) args[[3L]] else "ends"
home <- Sys.getenv("ROUND_HOME")
source(file.path(home, "lib", "methods.R"))
source(file.path(home, "wp2_realdata", "wp2_lib.R"))
paths <- wp2_paths()
out_dir <- wp2_new_fit_dir(traj, minobs, paths, design)
if (file.exists(file.path(out_dir, "run.Rds"))) {
  # RETRY_FAILED=1 (only when the user has decided on a second attempt):
  # a failed fit's folder is kept beside it as <folder>__failed_<time> and the
  # fit is made again; a fit that ran is never repeated.
  failed <- !identical(readRDS(file.path(out_dir, "run.Rds"))$status, "ok")
  if (!(failed && Sys.getenv("RETRY_FAILED") == "1")) {
    cat("exists:", out_dir, "\n")
    quit(status = 0L)
  }
  kept <- paste0(out_dir, "__failed_", format(Sys.time(), "%Y%m%dT%H%M%S"))
  if (!file.rename(out_dir, kept)) stop("could not move the failed fit aside: ", out_dir)
  cat("failed fit kept as", kept, "; fitting again\n")
}
yi <- wp2_input(traj, paths)
x <- as.matrix(yi$x)
if (!minobs %in% wp2_minobs || ncol(x) < 2L || (design == "all" && ncol(x) < 3L))
  stop("invalid new Salehi ", design, " fit: ", traj, " minobs ", minobs)
# "ends": the first and last passage, every row kept (as salehi_input(ends = TRUE))
if (design == "ends") x <- x[, c(1L, ncol(x)), drop = FALSE]
colnames(x) <- as.character(as.numeric(colnames(x)) * yi$dt)
settings <- list(n0 = wp2_n0, nb = wp2_nb, pm = wp2_pm, minobs = minobs, origin = "salehi", passage_days = yi$dt,
                 karst_args = list(min_cn = 0), dataset_id = paste0(traj, "__", design))
rv_fit_method(x, "alfak_main", settings, out_dir)
run <- readRDS(file.path(out_dir, "run.Rds"))
cat(sprintf("%s minobs %s alfak_main: %s in %.0f s, peak %.0f MB %s\n", traj, minobs, run$status, run$seconds,
            run$peak_mb, if (is.na(run$message)) "" else run$message))
