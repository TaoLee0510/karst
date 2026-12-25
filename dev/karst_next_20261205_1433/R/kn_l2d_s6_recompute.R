# L2D_6.14a: independent re-computation of stage 6's fit results (rows U and everything beside).
# Run from the study folder:  Rscript R/kn_l2d_s6_recompute.R
# Reads l2d_s6_later, _fits, _dscores (Mac mirror) and l2d_s6_units.tsv.gz (copy in results_local/l2d_s6_recompute/input/).
# One heavy R process at a time: the lock results_local/l2d_mac_r_lock is taken with mkdir (retry every 2 minutes) and removed at the end.
# Every part is a separate R process; its output goes to results_local/l2d_s6_recompute/parts/<part>.out.
lock <- "results_local/l2d_mac_r_lock"
while (!dir.create(lock, showWarnings = FALSE)) Sys.sleep(120)
dir.create("results_local/l2d_s6_recompute/parts", showWarnings = FALSE, recursive = TRUE)
parts <- c("part1", "part1b", "part2", "part2b", "part3", "part4", "part5", "part6", "part7", "part8", "part9", "part10", "part11", "part12", "part13", "part14", "part15")
for (p in parts) {
  f <- file.path("R", paste0("kn_l2d_s6_recompute_", p, ".R"))
  t0 <- Sys.time()
  st <- system2("Rscript", f, stdout = file.path("results_local/l2d_s6_recompute/parts", paste0(p, ".out")), stderr = file.path("results_local/l2d_s6_recompute/parts", paste0(p, ".err")))
  cat(p, "exit", st, "after", format(round(difftime(Sys.time(), t0, units = "mins"), 1)), "\n")
  if (st != 0) { unlink(lock, recursive = TRUE); stop("part failed: ", p) }
}
unlink(lock, recursive = TRUE)
