# Step 09 (local, after the RED index/collect are pulled): the delivery tables that do not
# need future counts, plus the time-shift and fork summaries.
#   Rscript scripts/s08_tables.R
# Output predictions/index.tsv, bottleneck/{events,forks,time_shifts}.tsv,
# qa/{native_replay,kernel_convergence,calendar,negative_control,resources}.tsv
dir.create("predictions", showWarnings = FALSE); dir.create("bottleneck", showWarnings = FALSE); dir.create("qa", showWarnings = FALSE)
ix <- readRDS("results/index/predictions.rds"); ev <- readRDS("results/index/events.rds"); rp <- readRDS("results/index/native_replay.rds")
dr <- readRDS("results/index/det_runs.rds"); cal <- readRDS("results/index/calendar.rds"); O <- readRDS("results/inventory/origins.rds")
utils::write.table(ix, "predictions/index.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
## events: per origin x method x arm (seeds pooled), what actually happened
ev$day <- ev$step / 10
es <- stats::aggregate(cbind(n = 1, total_before = ev$total_before, fraction = ev$fraction, types_before = ev$types_before, types_after = ev$types_after,
                             types_exp_lt1 = ev$types_exp_lt1, lost_exp_lt1 = ev$lost_exp_lt1, types_exp_1_10 = ev$types_exp_1_10, lost_exp_1_10 = ev$lost_exp_1_10,
                             types_exp_gt10 = ev$types_exp_gt10, lost_exp_gt10 = ev$lost_exp_gt10, trim = ev$trim) ~ set + traj_id + method + arm, ev, sum)
first <- stats::aggregate(day ~ set + traj_id + method + arm + seed, ev, min); fd <- stats::aggregate(day ~ set + traj_id + method + arm, first, mean)
cnt <- stats::aggregate(step ~ set + traj_id + method + arm + seed, ev, length); cn <- stats::aggregate(step ~ set + traj_id + method + arm, cnt, function(v) paste(range(v), collapse = "-"))
es <- merge(merge(es, fd, by = c("set", "traj_id", "method", "arm")), cn, by = c("set", "traj_id", "method", "arm"))
names(es)[names(es) == "day"] <- "mean_first_event_day"; names(es)[names(es) == "step"] <- "events_per_seed_range"
es$share_lost_exp_lt1 <- es$lost_exp_lt1 / pmax(es$types_exp_lt1, 1); es$share_lost_exp_1_10 <- es$lost_exp_1_10 / pmax(es$types_exp_1_10, 1)
es$share_lost_exp_gt10 <- es$lost_exp_gt10 / pmax(es$types_exp_gt10, 1)
utils::write.table(es, "bottleneck/events.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
## native replay
rpt <- data.frame(check = c("AB seeds 1-10 records compared with OLD (rows)", "max |freq new - OLD| over every label, day, seed",
                            "records with max diff > 1e-10", "seed-1 runs identical to the image's run_karyotype_abm"),
                  value = c(nrow(rp), max(rp$max_abs_diff, na.rm = TRUE), sum(rp$max_abs_diff > 1e-10, na.rm = TRUE),
                            paste(sum(rp$native_identical %in% TRUE), "of", sum(!is.na(rp$native_identical)))))
rpt <- rbind(rpt, data.frame(check = "OLD days not found", value = sum(!rp$found)))
utils::write.table(rpt, "qa/native_replay.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
## deterministic precision: kernel m 2 vs m 1, closure 1 vs 0, tail bound, boundary loss
kc <- do.call(rbind, lapply(split(dr, dr$variant), function(d) data.frame(variant = d$variant[1], runs = nrow(d), max_tv_to_main = max(d$max_tv_to_main_variant),
  median_tv_to_main = stats::median(d$max_tv_to_main_variant), max_tail_share = max(d$tail_share), max_boundary_share = max(d$boundary_share),
  max_sub1_div_share = max(d$sub1_div_share), any_negative = any(d$negative_mass), max_mass_below_1e16 = max(d$max_mass_below_1e16))))
utils::write.table(kc, "qa/kernel_convergence.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(dr, "qa/det_runs.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(cal, "qa/calendar.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
## negative control and lock
nc <- tryCatch(readRDS("results/locks/negative_control.rds"), error = function(e) data.frame(item = "negative control", value = "missing"))
lk <- tryCatch(readLines("results/locks/lock_batch1.txt"), error = function(e) "missing")
utils::write.table(rbind(nc, data.frame(item = "lock", value = paste(lk, collapse = " | "))), "qa/negative_control.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
## resources by arm and by E size
ix2 <- merge(ix, O[, c("set", "traj_id", "nE")], by = c("set", "traj_id"))
ix2$E_class <- cut(ix2$nE, c(0, 1e5, 3e5, Inf), labels = c("< 100k", "100k-300k", ">= 300k"))
res <- stats::aggregate(cbind(cpu_hours = ix2$seconds / 3600) ~ arm + E_class, ix2, sum)
res$median_seconds <- stats::aggregate(seconds ~ arm + E_class, ix2, stats::median)$seconds
res$max_seconds <- stats::aggregate(seconds ~ arm + E_class, ix2, max)$seconds
res$max_peak_mb <- stats::aggregate(peak_mb ~ arm + E_class, ix2, max)$peak_mb
res$max_cells <- stats::aggregate(max_total_after_growth ~ arm + E_class, ix2, max)$max_total_after_growth
utils::write.table(res, "qa/resources.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
## forks
fk <- list(); fc <- list()
for (f in list.files("results/bottleneck/forks", pattern = "\\.rds$", recursive = TRUE, full.names = TRUE)) { x <- readRDS(f)
  if (!identical(x$status, "ok")) { fk[[length(fk) + 1L]] <- data.frame(traj_id = sub("\\.rds$", "", basename(f)), method = NA, status = x$status); next }
  for (me in names(x$forks)) { y <- x$forks[[me]]; if (!identical(y$status, "ok")) next
    a <- stats::aggregate(cbind(total, dev_from_rT, tv_to_pre, major_abs_err, lost_lt1, lost_1_10, lost_gt10) ~ strategy, y$instant, mean)
    a$traj_id <- x$traj_id; a$method <- me; a$status <- "ok"; a$step <- y$step; a$r <- y$r; a$total_pre <- y$total_pre; a$types_pre <- y$types_pre
    a$types_lt1 <- y$types_by_bin[["lt1"]]; a$types_1_10 <- y$types_by_bin[["1_10"]]; a$types_gt10 <- y$types_by_bin[["gt10"]]
    a$expected_lost_binomial_lt1 <- y$expected_lost_binomial[["lt1"]]; a$expected_lost_binomial_1_10 <- y$expected_lost_binomial[["1_10"]]
    a$expected_lost_binomial_gt10 <- y$expected_lost_binomial[["gt10"]]; a$L_steps <- y$L_steps
    a$cont_tv_binomial_lowvar <- if (length(y$continuation_mixture_tv) > 1) y$continuation_mixture_tv[["binomial_vs_lowvar"]] else NA
    a$cont_tv_binomial_none <- if (length(y$continuation_mixture_tv) > 1) y$continuation_mixture_tv[["binomial_vs_none"]] else NA
    a$cont_tv_lowvar_none <- if (length(y$continuation_mixture_tv) > 1) y$continuation_mixture_tv[["lowvar_vs_none"]] else NA
    fk[[length(fk) + 1L]] <- a
    if (!is.null(y$continuation)) fc[[length(fc) + 1L]] <- cbind(traj_id = x$traj_id, y$continuation) } }
allk <- unique(unlist(lapply(fk, names)))
utils::write.table(do.call(rbind, lapply(fk, function(z) { for (k in setdiff(allk, names(z))) z[[k]] <- NA; z[, allk] })),
                   "bottleneck/forks.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
if (length(fc)) utils::write.table(do.call(rbind, fc), "bottleneck/forks_continuation.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
## time shifts: actual moves per origin (deterministic calendar)
ts <- cal[, c("set", "traj_id", "common_events", "common_steps", "events_before_last_day", "early_shift_steps", "late_shift_steps")]
ts$any_early_move <- vapply(strsplit(ts$early_shift_steps, ","), function(v) any(as.numeric(v) > 0), TRUE)
ts$any_late_move <- vapply(strsplit(ts$late_shift_steps, ","), function(v) any(as.numeric(v) > 0), TRUE)
utils::write.table(ts, "bottleneck/time_shifts.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
print(rpt); print(kc); print(utils::head(res, 30))
cat("origins with a common event before the last target day:", sum(cal$set == "main" & cal$events_before_last_day > 0), "of", sum(cal$set == "main"), "\n")
