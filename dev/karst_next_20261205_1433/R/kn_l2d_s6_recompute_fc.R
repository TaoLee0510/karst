# L2D_6.14b driver: forecast half of the independent re-computation. Run from the study folder: Rscript R/kn_l2d_s6_recompute_fc.R
# Inputs: results_hpc/l2d/l2d_s6_20261220/fc_score/fc_s6_v1 (units, pairs, facts, stored tables), the fit half's tables, and copies in
# results_local/l2d_s6_recompute/input/ (xb dscores and fits; the units table for the M6 part). One heavy R process at a time (lock).
lock <- "results_local/l2d_mac_r_lock"
while (!dir.create(lock, showWarnings = FALSE)) Sys.sleep(120)
dir.create("results_local/l2d_s6_recompute/parts", showWarnings = FALSE, recursive = TRUE)
for (p in c("fc1", "fc2", "fc3", "fc4", "fc5", "fc6", "fc7", "fc8")) {
  t0 <- Sys.time()
  st <- system2("Rscript", file.path("R", paste0("kn_l2d_s6_recompute_", p, ".R")), stdout = file.path("results_local/l2d_s6_recompute/parts", paste0(p, ".out")), stderr = file.path("results_local/l2d_s6_recompute/parts", paste0(p, ".err")))
  cat(p, "exit", st, "after", format(round(difftime(Sys.time(), t0, units = "mins"), 1)), "\n")
  if (st != 0) { unlink(lock, recursive = TRUE); stop("part failed: ", p) }
}
unlink(lock, recursive = TRUE)
