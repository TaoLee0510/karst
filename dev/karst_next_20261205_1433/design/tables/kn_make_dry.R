# The tables of the local dry run (design/tables/dry/): three populations of the pilot's J = 4 condition
# (two ABM-Karst, one ABM-alfak), T0 = 30 and short intervals so that the runner and the data-set task are
# exercised on all 11 designs in a few minutes. Not evidence: a test of the machinery only.
#   Rscript design/tables/kn_make_dry.R        (cwd: the study folder)
Sys.setenv(KN_STUDY = normalizePath(".")); source(file.path(normalizePath("."), "R", "kn_boot_guard.R"))
study <- normalizePath("."); source(file.path(study, "R", "kn_tables_lib.R"))
dry <- file.path(study, "design", "tables", "dry")
I <- c(10, 20, 30); D <- c(50, 200, 500); T0 <- 30
par <- list(mode = "dry", I = I, D = D)
des <- kt_designs(par); kt_write_tsv(des, file.path(dry, "observation_designs.tsv"))
rd <- kt_record_days(T0, I)
kt_write_tsv(data.frame(days_id = "dry", base_seed = NA, t0 = T0, end_day = kt_end_day(T0, I), n_days = length(rd),
                        record_days = paste(rd, collapse = ";")), file.path(dry, "record_days.tsv"))
p <- data.frame(condition_id = "MG-J4-P2-s", base_seed = c(160501L, 160502L, 160501L), generator = c("abm_karst", "abm_karst", "abm_alfak"),
                rate_id = "r1", stringsAsFactors = FALSE)
p$landscape_id <- kt_landscape_id(p$condition_id, p$base_seed); p$population_id <- kt_population_id(p$generator, p$landscape_id, p$rate_id)
p$beta <- unname(KT$rates[p$rate_id]); p$pop_seed <- kt_pop_seed(p$base_seed, p$generator, p$rate_id)
p$set <- "M-G patchy"; p$block_id <- "J4P2"; p$slot <- NA_integer_; p$replicate <- NA_integer_; p$split <- "calibration"; p$t0 <- T0
p$end_day <- kt_end_day(T0, I); p$days_id <- "dry"; p$task <- seq_len(nrow(p))
kt_write_tsv(p[, c("task", "population_id", "generator", "landscape_id", "condition_id", "set", "block_id", "slot", "replicate", "split", "base_seed",
                   "rate_id", "beta", "pop_seed", "t0", "end_day", "days_id")], file.path(dry, "populations.tsv"))
ds <- do.call(rbind, lapply(seq_len(nrow(des)), function(j) {
  off <- kt_num(des$offsets[j]); tgt <- kt_num(des$targets_offsets[j])
  data.frame(design_id = des$design_id[j], population_id = p$population_id, population_task = p$task, generator = p$generator,
             condition_id = p$condition_id, set = p$set, split = p$split, base_seed = p$base_seed, rate_id = p$rate_id, t0 = T0,
             n_tp = des$n_tp[j], interval_days = des$interval_days[j], depth = des$depth[j], depth_max = max(D),
             cutoff_day = T0 + des$cutoff_offset[j], train_days = paste(T0 + off, collapse = ";"), target_days = paste(T0 + tgt, collapse = ";"),
             stringsAsFactors = FALSE)
}))
ds$dataset_id <- kt_dataset_id(ds$population_id, ds$design_id)
ds <- ds[order(ds$population_task, match(ds$design_id, des$design_id)), ]
ds$dataset_task <- seq_len(nrow(ds))
kt_write_tsv(ds[, c("dataset_task", "dataset_id", "population_id", "population_task", "design_id", "generator", "condition_id", "set", "split", "base_seed",
                    "rate_id", "t0", "n_tp", "interval_days", "depth", "depth_max", "cutoff_day", "train_days", "target_days")], file.path(dry, "datasets.tsv"))
cat(sprintf("dry run: %d populations, %d data sets, END %g, %d record days\n", nrow(p), nrow(ds), kt_end_day(T0, I), length(rd)))
