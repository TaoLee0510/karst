# W0.1: the refit-table quantities computed on the stored HPC fits (default and driver known),
# to separate "Mac refit" from "stored fit" differences. Writes w01/refits/stored__<id>__<variant>.rds
# in the refit format, then refit_tables.R can read them (prefix "stored__" kept apart).
DRV <- "/Users/4482173/Documents/GitHub/karst/dev/driver_landscape_20261204_1610"
OUTD <- "/Users/4482173/Documents/GitHub/karst/dev/beyond_prior_20261205_0433/w01/stored"
dir.create(OUTD, showWarnings = FALSE)
ids <- c("drv_L10_a_A3_T50_main", "drv_L01_a_A3_T50_main", "drv_L10_b_A3_T50_main", "drv_L01_b_A3_T50_main",
         "drv_L10_a_A2_T50_main", "drv_L05_a_A3_T50_main", "drv_L01_a_A1_T50_main",
         "drv_L10_a_A0_d1440_d1445_main", "drv_L01_b_A0_d19_d33_main")
for (id in ids) for (m in c("karst_default", "karst_known")) {
  f <- file.path(DRV, "results/step1/fits", m, paste0(id, ".rds"))
  if (!file.exists(f)) next
  s <- readRDS(f); e <- s$extract
  res <- list(dataset_id = id, variant = c(karst_default = "def", karst_known = "known")[[m]], status = "ok",
              summary = e$states, prediction = data.frame(karyotype = s$prediction$karyotype,
                                                         relative_fitness = s$prediction$fitness),
              history = e$history, convergence = e$convergence, fitted_birth_rate = e$fitted_birth_rate,
              scales = e$scales)
  saveRDS(res, file.path(OUTD, paste0(id, "__", res$variant, ".rds")))
}
