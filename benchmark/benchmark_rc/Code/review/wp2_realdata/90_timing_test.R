# WP2, step 90: timing test of the WP2 arrays in one Slurm job (not an
# array), for the memory and time of each array before it is reported.
#
#   NO_MONITOR=1 MEM=16G TIME=00:30:00 RV_ARGS="work/wp2_timing" \
#     bash hpc/submit.sh wp2_timing wp2_realdata/90_timing_test.R
#
# Runs, one after another, each in a fresh R process (the job's ALFAK=dev;
# alfak-main's fits with ALFAK=main and its side library first):
#   10_inputs.R (all trajectories), a few alfak-main fits (12_fit_task.R),
#   13_registry.R on their trajectories, and forecast-and-score tasks
#   (15_forecast_score.R) of every method and design, cheapest first,
#   until DEADLINE seconds (default 1560, 26 minutes) have passed.
# WP2's tables of the test go to ROUND_HOME/<argument> (WP2_OUT); the
# alfak-main fits go to the round's fits/ as any fit of the array (the array
# skips them). Writes <WP2_OUT>/timing.tsv: step, arguments, exit status,
# seconds, and each task's own record (peak memory, horizon, landscape size).
# Add `fits` after the scratch path to time only at least 1% of the new
# alfak-main ends fits. This mode writes fits only to the timing directory.
args <- commandArgs(trailingOnly = TRUE)
home <- Sys.getenv("ROUND_HOME")
out <- file.path(home, args[[1L]])
fits_only <- length(args) == 2L && identical(args[[2L]], "fits")
dir.create(out, recursive = TRUE, showWarnings = FALSE)
deadline <- as.numeric(Sys.getenv("DEADLINE", "1560"))
rscript <- file.path(R.home("bin"), "Rscript")
main_lib <- file.path(home, "env", "lib", "alfak_main_4ad82b0")
started <- proc.time()[["elapsed"]]
log <- list()
run <- function(step, script, a, main = FALSE) {
  remaining <- floor(deadline - (proc.time()[["elapsed"]] - started))
  if (remaining <= 0) {
    cat("deadline reached, skipped:", step, paste(a, collapse = " "), "\n")
    return(invisible(NA))
  }
  env <- c(paste0("WP2_OUT=", out), if (main) c("ALFAK=main", paste0("R_LIBS_USER=", main_lib, ":", Sys.getenv("R_LIBS_USER"))))
  t <- proc.time()[["elapsed"]]
  status <- system2(rscript, c(rc_child_options, file.path(home, "wp2_realdata", script), a),
                    env = c(env, rc_child_env(c(script, a, if (main) "alfak=main"))), timeout = remaining)
  s <- proc.time()[["elapsed"]] - t
  cat(sprintf("TIMING %s %s exit %d %.0f s\n", step, paste(a, collapse = " "), status, s))
  log[[length(log) + 1L]] <<- data.frame(step = step, args = paste(a, collapse = " "), exit = status, seconds = s)
  invisible(status)
}
Sys.setenv(WP2_OUT = out)
if (run("inputs", "10_inputs.R", character(0)) != 0L) stop("input check failed")
if (fits_only) {
  source(file.path(home, "wp2_realdata", "wp2_lib.R"))
  Sys.setenv(WP2_FITS = file.path(out, "fits"))
  p <- wp2_paths()
  tr <- utils::read.delim(file.path(p$scores, "inputs.tsv"))
  tr <- tr[tr$analysable_ends %in% TRUE & tr$passages >= 3L, ]
  dense <- lapply(tr$traj, function(id) {
    x <- as.matrix(wp2_input(id, p)$x)
    s <- rowSums(x[, c(1L, ncol(x)), drop = FALSE])
    colSums(outer(s, wp2_minobs, `>`))
  })
  dense <- do.call(rbind, dense)
  n_per_threshold <- ceiling(nrow(tr) * 0.01)
  fits <- unlist(lapply(seq_along(wp2_minobs), function(i) {
    ordered <- order(dense[, i], tr$last_day - tr$first_day, tr$traj)
    index <- ordered[ceiling(seq(nrow(tr) / n_per_threshold, nrow(tr), length.out = n_per_threshold))]
    lapply(tr$traj[index], function(id) c(id, wp2_minobs[i]))
  }), recursive = FALSE)
} else {
  fits <- list(c("SA535_CISPLATIN_CombinedT_X7_l_3_d1_2_d2_2", "5"),
               c("SA535_CISPLATIN_CombinedT_X7_l_3_d1_2_d2_2", "10"),
               c("SA906a_X40_l_3_d1_1_d2_1", "5"))
}
for (f in fits) run("fit_alfak_main", "12_fit_task.R", f, main = TRUE)
trajs <- c("SA535_CISPLATIN_CombinedT_X7_l_3_d1_2_d2_2", "SA906a_X40_l_3_d1_1_d2_1", "SA609_X3_l_3_d1_5_d2_6",
           "SA1035U_X5_l_2_d1_1_d2_1")
if (!fits_only && run("registry", "13_registry.R", trajs) != 0L) stop("registry check failed")
tasks <- list(
  c("SA1035U_X5_l_2_d1_1_d2_1", "ends", "karst", "10"),
  c("SA1035U_X5_l_2_d1_1_d2_1", "ends", "alfak_dev", "10"),
  c("SA1035U_X5_l_2_d1_1_d2_1", "ends", "alfak_main", "10"),
  c("SA535_CISPLATIN_CombinedT_X7_l_3_d1_2_d2_2", "ends", "karst", "5"),
  c("SA535_CISPLATIN_CombinedT_X7_l_3_d1_2_d2_2", "all", "karst_state_space", "5"),
  c("SA535_CISPLATIN_CombinedT_X7_l_3_d1_2_d2_2", "ends", "alfak_main", "5"),
  c("SA535_CISPLATIN_CombinedT_X7_l_3_d1_2_d2_2", "all", "alfak_main", "5"),
  c("SA535_CISPLATIN_CombinedT_X7_l_3_d1_2_d2_2", "ends", "alfak_dev", "5"),
  c("SA906a_X40_l_3_d1_1_d2_1", "ends", "karst", "5"),
  c("SA906a_X40_l_3_d1_1_d2_1", "ends", "alfak_dev", "5"),
  c("SA609_X3_l_3_d1_5_d2_6", "all", "karst", "5"),
  c("SA609_X3_l_3_d1_5_d2_6", "all", "alfak_dev", "5"))
if (!fits_only) for (a in tasks) run("forecast", "15_forecast_score.R", a)
lg <- do.call(rbind, log)
# each task's own record
rec <- do.call(rbind, lapply(seq_len(nrow(lg)), function(i) {
  a <- strsplit(lg$args[i], " ")[[1L]]
  if (lg$step[i] == "forecast") {
    f <- file.path(out, "scores", "wp2", "rows", sprintf("%s__%s__%s__m%s.rds", a[1], a[2], a[3], a[4]))
    if (!file.exists(f)) return(data.frame(peak_mb = NA, status = "no file", n_k = NA, n_support = NA, horizon = NA))
    r <- readRDS(f)
    h <- if (is.null(r$fc)) NA else max(r$fc$days)
    return(data.frame(peak_mb = r$peak_mb, status = paste(r$status, collapse = "; "), n_k = r$n_k, n_support = r$n_support,
                      horizon = h))
  }
  if (lg$step[i] == "fit_alfak_main") {
    source(file.path(home, "wp2_realdata", "wp2_lib.R"), local = TRUE)
    f <- file.path(wp2_new_fit_dir(a[1], a[2]), "run.Rds")
    if (!file.exists(f)) return(data.frame(peak_mb = NA, status = "no run.Rds", n_k = NA, n_support = NA, horizon = NA))
    r <- readRDS(f)
    return(data.frame(peak_mb = r$peak_mb, status = r$status, n_k = NA, n_support = NA, horizon = NA))
  }
  data.frame(peak_mb = NA, status = NA, n_k = NA, n_support = NA, horizon = NA)
}))
utils::write.table(cbind(lg, rec), file.path(out, "timing.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(cbind(lg, rec), row.names = FALSE)
if (any(lg$exit != 0L) || (fits_only && sum(lg$step == "fit_alfak_main") != length(fits))) {
  stop("incomplete timing test; see timing.tsv")
}
