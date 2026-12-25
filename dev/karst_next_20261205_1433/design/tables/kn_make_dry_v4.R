# The tables of the local dry run of version 4.1 (design/tables/dry_v4/), in the PRODUCTION format: the columns of populations.tsv and datasets.tsv, built by the production
# functions (kt_populations_v4, the same data-set rows as kn_make_tables.R). One landscape (MG-J4-P2-s, calibration seed 160501, T0 = 30) at the literature level lit4, the level
# that is hardest on time and memory: one ABM-Karst and one ABM-alfak population, short intervals (5, 10, 15 days) so that END = 115 (grid to 120) and all 11 designs
# are exercised in a few minutes. Not evidence: a test of the machinery (the runner, the data-set task, the stems, the two-condition validity rule).
#   Rscript design/tables/kn_make_dry_v4.R        (cwd: the study folder)
Sys.setenv(KN_STUDY = normalizePath(".")); source(file.path(normalizePath("."), "R", "kn_boot_guard.R"))
study <- normalizePath("."); source(file.path(study, "R", "kn_tables_lib.R")); source(file.path(study, "R", "kn_tables_v4.R"))
dry <- file.path(study, "design", "tables", "dry_v4")
I <- c(5, 10, 15); D <- c(50, 200, 500); T0 <- 30L; S <- 160501L; cid <- "MG-J4-P2-s"
cond <- utils::read.delim(file.path(study, "design", "tables", "conditions.tsv"), stringsAsFactors = FALSE, colClasses = c(scale_value = "character"))
stopifnot(cid %in% cond$condition_id, !cond$extra_rates[cond$condition_id == cid])    # no r1 control in this dry run
par <- list(mode = "dry", I = I, D = D)
des <- kt_designs(par); kt_write_tsv(des, file.path(dry, "observation_designs.tsv"))
rd <- kt_record_days(T0, I)
kt_write_tsv(data.frame(days_id = paste0("S", S), base_seed = S, t0 = T0, end_day = kt_end_day(T0, I), n_days = length(rd),
                        record_days = paste(format(rd, scientific = FALSE, trim = TRUE), collapse = ";")), file.path(dry, "record_days.tsv"))
ls_rows <- data.frame(landscape_id = kt_landscape_id(cid, S), condition_id = cid, set = cond$set[cond$condition_id == cid], block_id = cond$block_id[cond$condition_id == cid],
                      slot = NA_integer_, replicate = NA_integer_, split = "calibration", base_seed = S, t0 = T0, alfak = TRUE, rate_id = "lit4", stringsAsFactors = FALSE)
p <- kt_populations_v4(ls_rows, cond, stats::setNames(kt_end_day(T0, I), paste0("S", S)))
stopifnot(nrow(p) == 2L, all(p$rate_id == "lit4"), identical(sort(p$generator), c("abm_alfak", "abm_karst")))
kt_write_tsv(p, file.path(dry, "populations.tsv"))
ds <- do.call(rbind, lapply(seq_len(nrow(des)), function(j) {
  off <- kt_num(des$offsets[j]); tgt <- kt_num(des$targets_offsets[j])
  data.frame(population_id = p$population_id, design_id = des$design_id[j],
             train_days = vapply(p$t0, function(t) paste(t + off, collapse = ";"), ""), target_days = vapply(p$t0, function(t) paste(t + tgt, collapse = ";"), ""), stringsAsFactors = FALSE)
}))
ds <- merge(ds, p[, c("task", "population_id", "generator", "condition_id", "set", "split", "base_seed", "rate_id", "t0")], by = "population_id", sort = FALSE)
ds <- merge(ds, des[, c("design_id", "n_tp", "interval_days", "depth", "cutoff_offset")], by = "design_id", sort = FALSE)
ds$dataset_id <- kt_dataset_id(ds$population_id, ds$design_id); ds$cutoff_day <- ds$t0 + ds$cutoff_offset; ds$depth_max <- max(D)
ds <- ds[order(ds$task, match(ds$design_id, des$design_id)), ]; ds$dataset_task <- seq_len(nrow(ds)); names(ds)[names(ds) == "task"] <- "population_task"
ds <- ds[, c("dataset_task", "dataset_id", "population_id", "population_task", "design_id", "generator", "condition_id", "set", "split", "base_seed", "rate_id", "t0", "n_tp",
             "interval_days", "depth", "depth_max", "cutoff_day", "train_days", "target_days")]
kt_write_tsv(ds, file.path(dry, "datasets.tsv"))
stopifnot(identical(names(p), names(utils::read.delim(file.path(study, "design", "tables", "populations.tsv"), nrows = 1))),
          identical(names(ds), names(utils::read.delim(file.path(study, "design", "tables", "datasets.tsv"), nrows = 1))))
cat(sprintf("dry_v4: %d populations (lit4: ABM-Karst and ABM-alfak), %d data sets, END %g, %d record days; columns equal the production tables'\n", nrow(p), nrow(ds), kt_end_day(T0, I), length(rd)))
