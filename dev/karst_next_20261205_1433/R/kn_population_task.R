# kn_population_task.R -- one true population per task (package C5b; DESIGN.md sections 5, 9, 10, 11).
#
#   Rscript R/kn_population_task.R TABLE ROW [--replay]
#
#   TABLE  a population task table of the study, relative to the study folder:
#          design/tables/populations.tsv (production), design/tables/pilot_populations.tsv (the pilot),
#          design/tables/dry/populations.tsv (the dry run). ROW is its `task` number (SLURM_ARRAY_TASK_ID).
#   --replay  rerun a finished population into <KN_OUT>/<stem>_replay/ (an existing replica is an error);
#          R/kn_replay.R picks the populations and compares replicas with production.
#
# The task is keyed by the population id of the table row. Everything random is seeded from the table's
# pop_seed (SHA-256 of "karst_next|pop|<base seed>|<generator>|<rate>", DESIGN.md 6.2) and the landscape's own
# keys. The guard is installed first (R/kn_task_common.R, strict). Output, atomically written:
#   <KN_OUT>/<stem>/<generator>/<population_id>.rds  and  .rds.run.tsv  (the record of a COMPLETED task). An attempt
#   writes <file>.run.tsv.started first. A result with a completed record is kept ("EXISTS, not rerun", status 0) only if
#   its code hash, code files, inputs, T0, END and record days equal the current ones, else the task stops naming the items
#   (KN_SUPERSEDE=1, hpc/submit.sh --supersede: the old files are renamed .superseded.<time> and the task reruns). Any other
#   leftover (a started record, a record or a result alone) is an earlier attempt that died: it is moved aside to
#   <file>.died.<job id> and the task runs again (out-of-memory tier reruns, requeues, retries).
# Contents of the .rds: row, landscape (the object), landscape_info, snapshots (named cell counts by record day),
#   timeline (per record day: cells, clones, dominant and founder share, mean fitness, mean true rate, speed
#   ratio s, phi_1pct, phi_all, share_phi_gt1, clones at 1%, steps from the founder, share f <= 0, dominant components, passages),
#   first_invalid_day (first record day with phi_1pct > 1 or share_phi_gt1 >= 0.01, DESIGN.md 11 Part 1, version 4.1), passages, missing_days, digests, settings,
#   seconds, peak memory. No outcome of a sealed population goes to the log.
args <- commandArgs(trailingOnly = TRUE)
replay <- "--replay" %in% args
args <- setdiff(args, "--replay")
if (length(args) != 2L) stop("usage: kn_population_task.R TABLE ROW [--replay]", call. = FALSE)
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_task_common.R"))
table_rel <- args[[1L]]; row_n <- as.integer(args[[2L]])
table_file <- file.path(KN_STUDY, table_rel)
if (!file.exists(table_file)) stop("no such task table: ", table_rel, call. = FALSE)
tab_dir <- dirname(table_file)
tasks <- utils::read.delim(table_file, stringsAsFactors = FALSE, colClasses = c(population_id = "character"))
if (is.na(row_n) || !(row_n %in% tasks$task)) stop("no task ", args[[2L]], " in ", table_rel, call. = FALSE)
t <- tasks[tasks$task == row_n, ]
stem <- sub("[.]tsv$", "", basename(table_file))
stem <- paste0(kt_dry_prefix(tab_dir), stem)
root <- file.path(KN_OUT, if (replay) paste0(stem, "_replay") else stem)
out <- file.path(root, t$generator, paste0(t$population_id, ".rds"))
# ---- inputs of the row ----
conditions <- utils::read.delim(file.path(KN_STUDY, "design", "tables", "conditions.tsv"), stringsAsFactors = FALSE, colClasses = c(scale_value = "character"))
crow <- conditions[conditions$condition_id == t$condition_id, ]
if (nrow(crow) != 1L) stop("unknown condition ", t$condition_id, call. = FALSE)
stopifnot(identical(t$population_id, kt_population_id(t$generator, t$landscape_id, t$rate_id)),
          identical(t$landscape_id, kt_landscape_id(t$condition_id, t$base_seed)),
          identical(as.integer(t$pop_seed), kt_pop_seed(t$base_seed, t$generator, t$rate_id)),
          t$generator %in% KT$generators, isTRUE(all.equal(t$beta, kt_beta(t$rate_id))))
rd_files <- file.path(tab_dir, c("record_days.tsv", "record_days_pilot.tsv"))
rd_files <- rd_files[file.exists(rd_files)]
rd <- do.call(rbind, lapply(rd_files, utils::read.delim, stringsAsFactors = FALSE))
rrow <- rd[rd$days_id == t$days_id, ]
if (nrow(rrow) != 1L) stop("no record days for ", t$days_id, call. = FALSE)
days <- as.numeric(strsplit(rrow$record_days, ";", fixed = TRUE)[[1L]])
if (max(days) < t$end_day) stop("record days end before END", call. = FALSE)
end_day <- max(days)    # the 30-day grid runs to the next multiple of 30 after END (DESIGN 9): simulate to the last record day

info <- kn_run_info(t$population_id, t$pop_seed, script = file.path(KN_STUDY, "R", "kn_population_task.R"),
                    inputs = character(0),   # whole-file hashes would invalidate every result when one row changes (widening): the row's own content is compared
                    extra = list(row_md5 = digest::digest(paste(unlist(t), collapse = "|"), algo = "md5", serialize = FALSE),
                                 condition_md5 = digest::digest(paste(unlist(crow), collapse = "|"), algo = "md5", serialize = FALSE),
                                 t0 = t$t0, end_day = end_day, n_record_days = length(days),
                                 record_days_md5 = digest::digest(rrow$record_days, algo = "md5", serialize = FALSE)))
info <- rbind(info, data.frame(item = c("table", "row", "replay"), value = c(table_rel, row_n, replay)))
if (kn_run_begin(out, info, fresh = replay) == "exists") { cat(sprintf("EXISTS, not rerun (record matches): %s\n", t$population_id)); quit(status = 0L) }

# ---- landscape and run ----
startup_seconds <- proc.time()[["elapsed"]]   # elapsed since the process started: R, the library, the guard, the table reads
started <- startup_seconds
landscape <- kn_build_landscape(crow, t$base_seed, conditions)
linfo <- kn_landscape_info(landscape)
style <- rv_grf_style(t$generator)
founder <- stats::setNames(5e4, paste(rep(2L, 22), collapse = "."))
run <- rv_sim_run(t$generator, landscape, founder, beta = t$beta, seed = t$pop_seed, record_days = days, passages_until = 0, end_day = end_day)
seconds <- proc.time()[["elapsed"]] - started
# pilot only (DESIGN 10: "time per 100 simulated days by age"; M8): the same population again to a quarter and a half of the
# end day. The simulator's stream does not depend on the end day, so the snapshots on the shared days must be identical;
# this also records the identity check of DESIGN 8.3 / 10.
age_timing <- data.frame(end_day = end_day, seconds = seconds, snapshots_identical = NA)
if (identical(t$split, "calibration") && !replay) for (fr in c(0.25, 0.5)) {
  if (!any(days <= fr * end_day)) next   # a run too short to have a record day at this fraction
  e <- max(days[days <= fr * end_day]); d2 <- days[days <= e]
  t1 <- proc.time()[["elapsed"]]
  r2 <- rv_sim_run(t$generator, landscape, founder, beta = t$beta, seed = t$pop_seed, record_days = d2, passages_until = 0, end_day = e)
  age_timing <- rbind(age_timing, data.frame(end_day = e, seconds = proc.time()[["elapsed"]] - t1,
                                              snapshots_identical = identical(r2$snapshots, run$snapshots[names(r2$snapshots)])))
}
age_timing <- age_timing[order(age_timing$end_day), ]

# ---- statistics per record day (DESIGN.md section 10) ----
# The fitness of a list of karyotype labels, straight from the simulator library, with no cache (audit C6-V4b F2): the earlier cache (an R environment holding a name per
# clone) cost more than the fitness itself at lit3 and lit4 (millions of labels); rv_fitness() on every snapshot gives identical values and is faster.
fit_of <- function(labels) if (!length(labels)) numeric(0) else rv_fitness(landscape, labels, style)
rate_of <- function(f) {
  b <- if (t$generator == "abm_alfak") 1 - t$beta else 1
  ifelse(f > 0, log(1 + KT$dt * f * b) / KT$dt, 0)
}
f0 <- fit_of(names(founder))
r0 <- rate_of(f0)
labels_cn <- function(l) rv_parse_karyotypes(l)
is_mix <- landscape$family %in% c("M") || (identical(landscape$family, "V") && identical(landscape$background$family, "M"))
snaps <- run$snapshots
day_names <- names(snaps)
timeline <- do.call(rbind, lapply(seq_along(snaps), function(i) {
  pop <- snaps[[i]]; day <- as.numeric(day_names[i])
  if (!length(pop) || sum(pop) <= 0) return(data.frame(day = day, cells = 0, clones = 0, dominant_share = NA_real_, founder_share = NA_real_, mean_fitness = NA_real_,
                                                       mean_rate = NA_real_, speed_ratio = NA_real_, n_ge1pct = NA_integer_,
                                                       steps_largest = NA_real_, steps_mean = NA_real_, share_f_le0 = NA_real_, dominant_components = NA_character_,
                                                       passages_so_far = sum(run$passages$day <= day)))
  lab <- names(pop); p <- pop / sum(pop)
  f <- fit_of(lab); r <- rate_of(f)
  big <- lab[p >= 0.01]
  cn <- labels_cn(lab)
  steps <- rowSums(abs(cn - 2L))
  top <- which.max(p)
  dom <- NA_character_
  if (is_mix && length(big)) {
    pr <- rv_landscape_parts(landscape, big, style)
    sh <- tapply(p[match(big, lab)], pr$dominant, sum)
    dom <- paste(sprintf("%s:%.3f", names(sh), sh), collapse = ";")
  }
  data.frame(day = day, cells = sum(pop), clones = length(pop), dominant_share = max(p),
             founder_share = if (names(founder) %in% lab) p[match(names(founder), lab)] else 0,
             mean_fitness = sum(p * f), mean_rate = sum(p * r), speed_ratio = sum(p * r) / r0,
             n_ge1pct = length(big), steps_largest = steps[top], steps_mean = sum(p * steps),
             share_f_le0 = sum(p[f <= 0]), dominant_components = dom,
             passages_so_far = sum(run$passages$day <= day), stringsAsFactors = FALSE)
}))
rownames(timeline) <- NULL
# DESIGN 11, Part 1 (version 4.1): phi_1pct, phi_all and share_phi_gt1 per record day; the first truth-invalid day by the two-condition rule
vcols <- kn_validity_columns(snaps, fit_of)
stopifnot(nrow(vcols) == nrow(timeline))
timeline <- cbind(timeline, vcols)
first_invalid <- kn_first_invalid_day(timeline)
digest_of <- function(pop) if (!length(pop)) "empty" else { o <- order(names(pop)); digest::digest(paste(names(pop)[o], format(unname(pop)[o], scientific = FALSE, trim = TRUE), collapse = "\n"), algo = "md5", serialize = FALSE) }
res <- list(row = t, landscape = landscape, landscape_info = linfo, snapshots = snaps, timeline = timeline,
            first_invalid_day = first_invalid, passages = run$passages, missing_days = run$missing_days,
            digests = data.frame(day = as.numeric(day_names), md5 = vapply(snaps, digest_of, ""), stringsAsFactors = FALSE),
            record_days = days, settings = run$settings, seconds = seconds, startup_seconds = startup_seconds, peak_memory_mb = kn_peak_memory_mb(),
            code_hash = kn_code_hash(file.path(KN_STUDY, "R", "kn_population_task.R")), rvsim_lib = Sys.getenv("RVSIM_LIB"))
res$age_timing <- age_timing
res$cond_sealed_only <- isTRUE(as.logical(crow$sealed_only))
kn_atomic_rds(res, out)
kn_run_complete(out)
if (t$split == "sealed") {
  cat(sprintf("%s: written (sealed; no outcome logged)\n", t$population_id))
} else if (isTRUE(as.logical(crow$sealed_only))) {   # sealed-only families in the pilot: time, memory and validity only (DESIGN 10)
  cat(sprintf("%s: %.0f s, %.0f MB, truth valid through END: %s\n", t$population_id, seconds, res$peak_memory_mb, is.na(first_invalid)))
} else {
  cat(sprintf("%s: %.0f s, %.0f MB, %d snapshots, %d thinnings, %d extinct days, first invalid day %s\n", t$population_id, seconds,
              res$peak_memory_mb, length(snaps), nrow(run$passages), length(run$missing_days), format(first_invalid)))
}
