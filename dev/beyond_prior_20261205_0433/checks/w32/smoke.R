# W3.2 smoke test (not a check of record): lib_s3, the small control, the default and each option once.
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "common.R"))
options(warn = 1)
s3_setup("s3", wrapper = TRUE)
id <- "drv_L10_b_A0_d12_d23_main"
d <- s3_dataset(id)
ref <- readRDS(file.path(s3_study, "checks/w11/out/i1/bp_unset", paste0(id, ".rds")))
res <- dl_karst_fit(d, method = dl_karst_method(), keep_fit = TRUE)
cat("default identical to lib_bp:", identical(s3_without_seconds(res$fit), s3_without_seconds(ref$fit)), "\n")
for (opt in list(list(coefficient_prior = "student"), list(coefficient_scales = "chromosome", control = list(eval.max = 1000, iter.max = 500)),
                 list(driver_screen = list(threshold = Inf, keep_path = TRUE)), list(scale_search = "two_starts"),
                 list(initial_pool = "majors"), list(initial_pool = "later"), list(unseen_range = TRUE))) {
  t0 <- proc.time()[[3]]
  f <- tryCatch(s3_call(d, opt), error = function(e) e)
  if (inherits(f, "error")) { cat(names(opt)[1], "ERROR:", conditionMessage(f), "\n"); next }
  rb <- karst:::sparse_joint_rebuild(f)
  cat(names(opt)[1], ": conv", f$diagnostics$convergence, " V", f$diagnostics$posterior_objective,
      " grad", signif(rb$solver$gradient, 3), " secs", round(proc.time()[[3]] - t0, 1), "\n")
}
