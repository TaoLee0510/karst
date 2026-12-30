# Step 0, Salehi (descriptive; PLAN.md): PL per t1 cell of KARST's current
# rates against neutral, on the Salehi windows of the Fig. 2c chain.
# rc freeze: run as Rscript Code/patch/marginal_pl/scripts/salehi_pl.R (or through Code/hpc/rc_job.sh, RC_ARGS);
# output to RC_RESULTS/part4_rate_choice/marginal_pl/results/step01
# benchmark_rc: the windows are those the Fig. 2c chain selected from the
# seeded fits (alfak_windows/windows.tsv); their fits are read directly from
# A1: fits/salehi/<window>/ends/karst/minobs_10/karst_fit.Rds (the files that
# Code/rc/fig2c_chain/link_c7 links into the as-run folder
# upstream/outside_rank_salehi_fits). As run, the study used the outside_rank
# study's 34 of 35 windows: SA000_X6_l_6_d1_4_d2_0 was left out by name
# because its stored fit had 3 time points and lacked counts of some
# out-of-domain karyotypes. Here a window whose A1 fit has not run stops the
# step; a window whose KARST fit ran and failed, or whose PL cannot be
# computed, is kept as a row with its status and reason, not dropped; every
# fit used must have two time points.
here <- normalizePath(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), ".."))
source(file.path(here, "..", "rc_paths.R"))
source(file.path(here, "R", "common.R")); source(file.path(here, "R", "rank.R")); source(file.path(here, "R", "mpl.R"))
k <- or_local_karst()
windows_tsv <- file.path(rc_round, "analysis", "fig2c_two_timepoints", "alfak_windows", "windows.tsv")
if (!file.exists(windows_tsv)) stop("missing ", windows_tsv, ": run the Fig. 2c chain first", call. = FALSE)
windows <- utils::read.delim(windows_tsv, stringsAsFactors = FALSE)$window
if (!length(windows) || anyDuplicated(windows)) stop("windows.tsv is empty or repeats a window", call. = FALSE)
fits <- file.path(rc_round, "fits", "salehi", windows, "ends", "karst", "minobs_10", "karst_fit.Rds")
family_of <- function(w) if (grepl("^SA906", w)) "SA906" else if (grepl("^SA609|^SA000", w)) "SA609" else "other"
r <- do.call(rbind, lapply(seq_along(windows), function(i) {
  w <- windows[i]
  fit <- rc_upstream_karst(fits[i])  # stops if A1's fit has not run; NULL if it ran and failed
  if (is.null(fit)) return(data.frame(window = w, family = family_of(w), status = "karst fit failed",
                                      reason = "A1's KARST fit of the window failed", t0_karyotypes = NA_integer_,
                                      t0_in_domain = NA_integer_, share_t0_cells_in_domain = NA_real_,
                                      pl_karst = NA_real_, pl_neutral = NA_real_, stringsAsFactors = FALSE))
  if (ncol(as.matrix(fit$data$counts)) != 2L) stop("window ", w, ": not a two-time-point fit", call. = FALSE)
  res <- tryCatch({
    S <- mpl_setup(k, fit)
    data.frame(status = "ok", reason = NA_character_, t0_karyotypes = length(S$n0), t0_in_domain = sum(S$inside),
               share_t0_cells_in_domain = sum(S$n0[S$inside]) / sum(S$n0),
               pl_karst = mpl_pl_rates(S, S$self * exp(S$lb)), pl_neutral = mpl_pl_rates(S, rep(0, length(S$n0))))
  }, error = function(e) data.frame(status = "failed", reason = conditionMessage(e), t0_karyotypes = NA_integer_,
                                    t0_in_domain = NA_integer_, share_t0_cells_in_domain = NA_real_,
                                    pl_karst = NA_real_, pl_neutral = NA_real_))
  cbind(data.frame(window = w, family = family_of(w), stringsAsFactors = FALSE), res)
}))
r$karst_minus_neutral <- r$pl_karst - r$pl_neutral
if (any(r$status != "ok")) {
  cat("windows whose PL could not be computed (kept as rows, status failed):\n")
  print(r[r$status != "ok", c("window", "reason")], row.names = FALSE)
}
out_dir <- file.path(Sys.getenv("RC_RESULTS"), "part4_rate_choice", "marginal_pl", "results", "step01"); dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
utils::write.table(r, file.path(out_dir, "salehi_pl.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
ok <- r[r$status == "ok", ]
print(stats::aggregate(cbind(share_t0_cells_in_domain, karst_minus_neutral) ~ family, ok, stats::median), digits = 3, row.names = FALSE)
cat("KARST above neutral in", sum(ok$karst_minus_neutral > 0), "of", nrow(ok), "windows (", nrow(r) - nrow(ok), "failed )\n")
