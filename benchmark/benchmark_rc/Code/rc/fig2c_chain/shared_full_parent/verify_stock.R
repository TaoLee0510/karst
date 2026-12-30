# Step `sfp_verify`: an independent check of all three rate maps against the
# unmodified simulator of the image (alfakR dev2 f93b2d2, through
# align_abm_forecast() of Code/rc/paper/R/align.R) on the smallest window,
# seed 1. score.R compares the result with simulate.R's replicate. Ported from
# the old verify_stock.R; every window's audit of the task table must exist.
#
#   Rscript shared_full_parent/verify_stock.R -
#
# Writes shared_full_parent/stock_check.rds.

chain_dir <- dirname(dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1]))))
source(file.path(chain_dir, "R", "common.R"))
source(file.path(F2C$code, "paper", "R", "align.R"), local = TRUE)
step <- "sfp_verify"
inputs <- f2c_need(file.path(F2C$tasks, "sfp_windows.tsv"))
outputs <- file.path(F2C$sfp, "stock_check.rds")
f2c_skip_if_done(step)

windows <- f2c_read_tsv(inputs[1])
audit <- do.call(rbind, lapply(windows$index, function(i)
  readRDS(f2c_need(F2C$sfp, "window_audits", sprintf("window_%02d.rds", i)))))
stopifnot(identical(audit$window, windows$window))
i <- windows$index[which.min(audit$keys)]
map_path <- f2c_need(F2C$sfp, "maps", sprintf("map_%02d.rds", i))
z <- readRDS(map_path)
policies <- c("alfak", "karst_export", "karst_native")
seed <- 1L
rc_set_seed(sprintf("simulate/seed_%d", seed))
result <- lapply(setNames(policies, policies), function(m) {
  f <- align_abm_forecast(z$keys, z[[m]], z$parent_counts / sum(z$parent_counts), seq(0, z$day), F2C_ABM$pm,
                          F2C_ABM$pop_size, F2C_ABM$delta_t, F2C_ABM$max_pop, F2C_ABM$culling,
                          F2C_ABM$record_interval, seed)
  f$freq[[match(z$day, f$time)]]
})
f2c_save_rds(list(i = i, window = z$window, seed = seed, freq = result), outputs)
f2c_mark_done(step, c(inputs, map_path), outputs)
cat("stock check on", z$window, "(", length(z$keys), "states )\n")
