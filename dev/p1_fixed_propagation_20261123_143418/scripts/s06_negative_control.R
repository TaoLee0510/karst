# Step 06.1 (RED, one job after the lock): negative control. One forecast (the smallest main
# origin, K, AB, seed 1) is recomputed into a separate results folder that also holds a fake
# future-count file (permuted counts); its frequencies, validity and events must equal the locked
# production file's. The forecast scripts do not read future counts (scan in locks/).
#   Rscript scripts/s06_negative_control.R
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
O <- readRDS(file.path(run_results, "inventory", "origins.rds")); O <- O[O$set == "main" & O$frozen_status == "ok", ]
id <- O$traj_id[which.min(O$nE)]
alt <- file.path(Sys.getenv("TMPDIR", tempdir()), "fp_negctl"); dir.create(file.path(alt, "inventory", "frozen", "main"), recursive = TRUE, showWarnings = FALSE)
file.copy(file.path(run_results, "inventory", "frozen", "main", paste0(id, ".rds")), file.path(alt, "inventory", "frozen", "main"))
tc <- readRDS(file.path(ttr_results, "p1", "inventory", "targets.rds"))
fake <- lapply(tc, function(t) { t$counts <- rev(t$counts); t })
saveRDS(fake, file.path(alt, "targets_fake.rds"))
tf <- file.path(alt, "task.tsv"); writeLines(c("set\ttraj_id\tmethod\tarm\tseed", paste("main", id, "K", "AB", "1", sep = "\t")), tf)
st <- system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", file.path(run_code, "scripts", "s04_random.R"), tf, "1"),
              env = c(paste0("RUN_RESULTS=", alt), paste0("RUN_CODE=", run_code), paste0("RUN_LIB=", run_lib)), stdout = TRUE, stderr = TRUE)
a <- readRDS(file.path(alt, "predictions", "AB", "main", id, "K", "seed_01.rds"))
b <- readRDS(file.path(run_results, "predictions", "AB", "main", id, "K", "seed_01.rds"))
res <- data.frame(item = c("origin", "freq identical", "valid identical", "events identical", "fake targets present"),
                  value = c(id, identical(a$freq, b$freq), identical(a$valid, b$valid), identical(a$events, b$events), file.exists(file.path(alt, "targets_fake.rds"))))
run_save_rds(res, file.path(run_results, "locks", "negative_control.rds")); print(res)
