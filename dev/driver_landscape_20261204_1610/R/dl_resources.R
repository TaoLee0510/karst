# Resource script of step 1 (brief W1.2, part C). The resource reporter (R1) runs it and writes the
# report from its output; no number is computed by hand.
#
#   Rscript R/dl_resources.R [HPC_SPEED_RATIO]
#
# HPC_SPEED_RATIO: how many times slower one task runs on the HPC than in the pilot on this Mac
# (HPC time = Mac time x ratio). The default is 1 because no measurement exists: G0 suggested 2 to 3
# and W1.5a was to measure it. The tables show the ratios 1, 2 and 3 beside the chosen one.
#
# Reads    results/step1/manifest.tsv, tasks_<fit_type>[_sens1pct].tsv, the data set files,
#          results/pilot/pilot.tsv (10 data sets, 20 fits, Mac), results/step1/dryrun/runs.tsv (local
#          dry run of the runner) and the result files of the dry run, if they exist.
# Writes   results/step1/resources.tsv (long format: one number per row, with unit and basis) and
#          results/step1/resources.md (the same, as text).
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
args <- commandArgs(TRUE)
ratio <- if (length(args)) as.numeric(args[[1L]]) else 1
stopifnot(is.finite(ratio), ratio > 0)
root <- file.path(study, "results", "step1")

# ---- Inputs ----------------------------------------------------------------
manifest <- utils::read.delim(file.path(root, "manifest.tsv"), stringsAsFactors = FALSE)
fit_types <- c("karst_default", "karst_known", "alfak")
tasks <- do.call(rbind, lapply(c("main", "sens1pct"), function(set) do.call(rbind, lapply(fit_types, function(ft) {
  f <- file.path(root, sprintf("tasks_%s%s.tsv", ft, if (set == "main") "" else "_sens1pct"))
  x <- utils::read.delim(f, stringsAsFactors = FALSE); x$set <- set; x$fit_type <- ft; x
}))))
tasks <- merge(tasks, manifest[c("dataset_id", "scored_karyotypes", "file")], by = "dataset_id", suffixes = c("", "_m"))
pilot <- utils::read.delim(file.path(study, "results", "pilot", "pilot.tsv"), stringsAsFactors = FALSE)
pilot$fit_type <- ifelse(grepl("^karst", pilot$method), "karst", "alfak")
dry_file <- file.path(root, "dryrun", "runs.tsv")
dry <- if (file.exists(dry_file)) utils::read.delim(dry_file, stringsAsFactors = FALSE) else NULL

# ---- Cost models -----------------------------------------------------------
# KARST (G0 point 5): log s = -1.70 + 1.20 log(observed karyotypes); the worst pilot residual factor
# is 7.3 (upper case). Refitted here on the pilot and on the dry run's first runs, to see whether the
# relation holds; the planned numbers use G0's relation.
karst_a <- -1.70; karst_b <- 1.20; karst_upper_factor <- 7.3
karst_time <- function(obs) exp(karst_a + karst_b * log(obs))
fit_loglog <- function(obs, s) { m <- stats::lm(log(s) ~ log(obs)); r <- stats::residuals(m)
  list(a = unname(stats::coef(m)[1]), b = unname(stats::coef(m)[2]), worst = exp(max(r)), n = length(obs)) }
pk <- pilot[pilot$fit_type == "karst", ]; pa <- pilot[pilot$fit_type == "alfak", ]
refit_pilot_karst <- fit_loglog(pk$observed_karyotypes, pk$elapsed_s)
refit_pilot_alfak <- fit_loglog(pa$observed_karyotypes, pa$elapsed_s)
# alfak: its own pilot (and the dry run, when there is one): log s = a + b log(observed).
dry1 <- if (!is.null(dry)) dry[dry$run == 1L & dry$exit == 0L, ] else NULL
fit_with_dry <- function(pilot_rows, ft_prefix) {
  obs <- pilot_rows$observed_karyotypes; s <- pilot_rows$elapsed_s
  if (!is.null(dry1)) {
    d <- dry1[grepl(ft_prefix, dry1$fit_type), ]
    if (nrow(d)) { obs <- c(obs, d$observed); s <- c(s, d$wall_s) }   # wall time of the process: an upper bound of the fit time
  }
  fit_loglog(obs, s)
}
refit_karst <- fit_with_dry(pk, "^karst")
alfak_fit <- fit_with_dry(pa, "^alfak")
alfak_time <- function(obs) exp(alfak_fit$a + alfak_fit$b * log(obs))
alfak_upper_factor <- alfak_fit$worst

# Memory (G0 point 5): about 300 MB plus 0.7-1.44 MB per state of the fitted domain, 1.5 to 9.2 states
# per observed karyotype, so: central 300 + 1.0 x 5.3 x obs, worst 300 + 1.44 x 9.2 x obs (MB). alfak:
# its own pilot's maximum RSS (1.15 GB at 220 observed) scaled with obs, central = the pilot's median.
karst_mem_central <- function(obs) 300 + 1.0 * 5.3 * obs
karst_mem_worst   <- function(obs) 300 + 1.44 * 9.2 * obs
alfak_mem_pilot <- function(obs) pmax(median(pa$peak_mb), max(pa$peak_mb) * obs / pa$observed_karyotypes[which.max(pa$peak_mb)])
# With the forecast list the dry run's peak is higher (the Kriging surface is predicted at ten thousand
# or more extra karyotypes): the dry run's largest peak per observed karyotype (data sets of 100 or more)
# replaces the pilot's scaling when it is larger.
dry_alfak <- if (!is.null(dry)) dry[dry$run == 1L & grepl("^alfak", dry$fit_type) & dry$observed >= 100, ] else NULL
alfak_mb_per_obs <- if (!is.null(dry_alfak) && nrow(dry_alfak)) max(dry_alfak$peak_mb / dry_alfak$observed) else 0
alfak_mem <- function(obs) pmax(alfak_mem_pilot(obs), alfak_mb_per_obs * obs)

# ---- Per fit type and set ---------------------------------------------------
proposal <- data.frame(fit_type = fit_types, mem_gb = c(8, 8, 16), limit_h = c(4, 4, 1), stringsAsFactors = FALSE)
tasks$time_central <- ifelse(tasks$fit_type == "alfak", alfak_time(tasks$observed), karst_time(tasks$observed))
tasks$time_upper <- tasks$time_central * ifelse(tasks$fit_type == "alfak", alfak_upper_factor, karst_upper_factor)
tasks$mem_central_mb <- ifelse(tasks$fit_type == "alfak", alfak_mem(tasks$observed), karst_mem_central(tasks$observed))
tasks$mem_worst_mb <- ifelse(tasks$fit_type == "alfak", alfak_mem(tasks$observed) * 1.5, karst_mem_worst(tasks$observed))

rows <- list()
add <- function(fit_type, set, quantity, value, unit, basis) {
  rows[[length(rows) + 1L]] <<- data.frame(fit_type = fit_type, set = set, quantity = quantity, value = value, unit = unit,
                                           basis = basis, stringsAsFactors = FALSE)
}
for (set in c("main", "sens1pct", "all")) for (ft in fit_types) {
  x <- tasks[tasks$fit_type == ft & (set == "all" | tasks$set == set), ]
  if (!nrow(x)) next
  add(ft, set, "tasks", nrow(x), "tasks", "task tables")
  add(ft, set, "observed karyotypes, median", stats::median(x$observed), "karyotypes", "task tables")
  add(ft, set, "observed karyotypes, maximum", max(x$observed), "karyotypes", "task tables")
  add(ft, set, "interval, maximum", max(x$interval), "days", "task tables")
  add(ft, set, "time per task, median of tasks, Mac", stats::median(x$time_central), "s", if (ft == "alfak") "alfak relation (pilot + dry run)" else "G0 relation")
  add(ft, set, "time of the largest task, central, Mac", max(x$time_central), "s", "relation at the largest data set")
  add(ft, set, "time of the largest task, upper case, Mac", max(x$time_upper), "s", sprintf("x %.1f (worst residual factor)", if (ft == "alfak") alfak_upper_factor else karst_upper_factor))
  for (r in sort(unique(c(1, 2, 3, ratio)))) {
    add(ft, set, sprintf("CPU-hours, central, HPC ratio %g", r), sum(x$time_central) * r / 3600, "CPU-h", "sum of the central times x ratio")
    add(ft, set, sprintf("CPU-hours, upper case, HPC ratio %g", r), sum(x$time_upper) * r / 3600, "CPU-h", "sum of the upper-case times x ratio (every task at its worst residual)")
  }
  add(ft, set, "peak memory, central, largest task", max(x$mem_central_mb) / 1024, "GB", "relation")
  add(ft, set, "peak memory, worst case, largest task", max(x$mem_worst_mb) / 1024, "GB", "relation, worst states per karyotype")
  p <- proposal[proposal$fit_type == ft, ]
  add(ft, set, "memory request proposed", p$mem_gb, "GB", "G0 point 5 (unchanged unless the dry run asks for more)")
  add(ft, set, "time limit proposed", p$limit_h, "h", "G0 point 5")
  add(ft, set, "tasks whose upper-case time x ratio 3 exceeds the limit", sum(x$time_upper * 3 > p$limit_h * 3600), "tasks", "upper case x the HPC ratio of G0's range (3)")
  add(ft, set, "tasks whose worst-case memory exceeds the request", sum(x$mem_worst_mb / 1024 > p$mem_gb), "tasks", "worst case of the relation")
}
resources <- do.call(rbind, rows)

# ---- Disk --------------------------------------------------------------------
mb <- function(bytes) bytes / 1024^2
data_files <- file.path(study, tasks$file[!duplicated(tasks$dataset_id)])
data_bytes <- sum(file.size(data_files)); sens_bytes <- sum(file.size(file.path(study, manifest$file[manifest$set == "sens1pct"])))
add("all", "all", "disk: data sets (main + sens1pct)", mb(data_bytes), "MB", "file sizes")
add("all", "all", "disk: data sets of sens1pct", mb(sens_bytes), "MB", "file sizes")
fit_bytes_per_node <- NULL
fits_root <- file.path(root, "dryrun", "results", "step1", "fits")
est <- lapply(fit_types, function(ft) {
  f <- list.files(file.path(fits_root, ft), pattern = "\\.rds$", full.names = TRUE)
  f <- f[!grepl("\\.prov\\.rds$", f)]
  if (length(f)) {
    id <- sub("\\.rds$", "", basename(f))
    nodes <- tasks$observed[match(id, tasks$dataset_id)]
    return(sum(file.size(f)) / sum(nodes))
  }
  if (ft == "alfak") return(sum(file.size(list.files(file.path(study, "results", "pilot", "fits"), pattern = "alfak.*\\.rds$", full.names = TRUE))) /
                              sum(pilot$observed_karyotypes[pilot$fit_type == "alfak"]))
  NA_real_
})
names(est) <- fit_types
fit_total <- 0
for (ft in fit_types) {
  if (is.na(est[[ft]])) { add(ft, "all", "disk: fits", NA_real_, "MB", "no dry-run result file yet"); next }
  nodes <- sum(tasks$observed[tasks$fit_type == ft])
  bytes <- est[[ft]] * nodes + 20000 * sum(tasks$fit_type == ft)   # + the sidecar (about 20 kB, an allowance)
  fit_total <- fit_total + bytes
  add(ft, "all", "disk: fits and sidecars (estimate)", mb(bytes), "MB",
      sprintf("%.0f bytes per observed karyotype from the %s, x observed karyotypes, + 20 kB sidecar per task", est[[ft]],
              if (ft == "alfak" && !length(list.files(file.path(fits_root, ft)))) "pilot" else "dry run"))
}
add("all", "all", "disk: fits and sidecars, all fit types (estimate)", mb(fit_total), "MB", "sum of the above (the KARST fit extract is included only where the dry run has one)")
resources <- do.call(rbind, rows)

# ---- Schedule -----------------------------------------------------------------
# Everything submitted at once, no throttle: the end is set by the slowest task, plus the queue. With a
# limited number of free slots the tasks queue: longest-first scheduling on k slots (central times).
maintenance <- as.POSIXct("2026-12-09 06:00:00", tz = "America/New_York")
now <- Sys.time()
lpt <- function(times, k) { load <- numeric(k); for (t in sort(times, decreasing = TRUE)) { i <- which.min(load); load[i] <- load[i] + t }; max(load) }
main_tasks <- tasks[tasks$set == "main", ]
all_central <- main_tasks$time_central * ratio
all_upper <- main_tasks$time_upper * ratio
add("all", "main", "slowest task, central (HPC ratio chosen)", max(all_central) / 3600, "h", "all fit types")
add("all", "main", "slowest task, upper case (HPC ratio chosen)", max(all_upper) / 3600, "h", "all fit types")
add("all", "main", "latest start that ends before the maintenance, upper case",
    as.numeric(format(maintenance - max(all_upper), "%s")), "epoch s", "maintenance 2026-12-09 06:00 minus the slowest task (upper case)")
slots <- c(50, 100, 200, 500, length(all_central))
for (k in slots) {
  add("all", "main", sprintf("wall time on %d slots, central", k), lpt(all_central, k) / 3600, "h", "longest-first, all fit types (main set)")
  add("all", "main", sprintf("wall time on %d slots, upper case", k), lpt(all_upper, k) / 3600, "h", "longest-first, all fit types (main set)")
}
resources <- do.call(rbind, rows)
# epoch seconds are exact (S6): no rounding of significant digits for them
keep <- resources$unit == "epoch s"
resources$value[!keep] <- signif(resources$value[!keep], 5)
add("all", "all", "arrays (one monitor each)", length(unique(paste(tasks$fit_type, tasks$set))), "jobs", "fit types x sets")
add("all", "all", "build jobs", 1, "jobs", "hpc/build_libs.sh")
add("all", "all", "latest submission of a 3-day monitor that ends before the maintenance", as.numeric(format(maintenance - 3 * 86400, "%s")), "epoch s", "maintenance minus 3 days")
resources <- do.call(rbind, rows)
keep <- resources$unit == "epoch s"
resources$value[!keep] <- signif(resources$value[!keep], 5)
utils::write.table(resources, file.path(root, "resources.tsv"), sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")

# ---- Text -----------------------------------------------------------------------
fmt_h <- function(h) sprintf("%.1f h", h)
get <- function(ft, set, q) { v <- resources$value[resources$fit_type == ft & resources$set == set & resources$quantity == q]; if (length(v)) v[[1L]] else NA_real_ }
md <- character()
w <- function(...) md <<- c(md, sprintf(...))
w("# Resources of step 1")
w("")
w("Written by `R/dl_resources.R` at %s. No number below is computed by hand.", format(now, "%Y-%m-%d %H:%M %Z"))
w("")
w("## Assumptions")
w("")
w("- **HPC speed ratio used for the headline numbers: %g** (HPC time = Mac time x ratio). %s", ratio,
  if (ratio == 1) "No measurement of the HPC exists, so the ratio is 1; the tables also give ratios 2 and 3 (G0's guess for the HPC; W1.5a was to measure it)." else "Chosen by the caller; the tables also give ratios 1, 2 and 3.")
w("- **KARST time:** G0's relation log s = %.2f + %.2f log(observed karyotypes) (observed karyotypes = rows of the count matrix), upper case x %.1f (worst pilot residual).", karst_a, karst_b, karst_upper_factor)
w("  Refitted on the pilot alone: log s = %.2f + %.2f log(obs), worst residual factor %.1f (%d fits). %s",
  refit_pilot_karst$a, refit_pilot_karst$b, refit_pilot_karst$worst, refit_pilot_karst$n,
  if (is.null(dry1) || !any(grepl("^karst", dry1$fit_type))) "No dry-run points yet." else sprintf("Refitted on the pilot and the dry run (process wall times): log s = %.2f + %.2f log(obs), worst residual factor %.1f (%d points).", refit_karst$a, refit_karst$b, refit_karst$worst, refit_karst$n))
w("- **alfak time:** its own pilot%s: log s = %.2f + %.2f log(obs), upper case x %.1f (worst residual), %d points.",
  if (is.null(dry1) || !any(grepl("^alfak", dry1$fit_type))) "" else " and dry run (process wall times)", alfak_fit$a, alfak_fit$b, alfak_fit$worst, alfak_fit$n)
w("- **Memory:** KARST 300 MB + 1.0 MB x 5.3 states per observed karyotype (central) or 1.44 MB x 9.2 (worst), from G0 point 5; alfak from its pilot (median %.0f MB, maximum %.0f MB), and from the dry run with the forecast list (%.1f MB per observed karyotype at 100 or more, worst case x 1.5 of the larger).", stats::median(pa$peak_mb), max(pa$peak_mb), alfak_mb_per_obs)
w("- **alfak also predicts the forecast list** (`dl_forecast_list()`, for M5) in the same call, through extra rows of the nodes table; its time and memory are in the dry run's numbers, not in the pilot relation (the pilot fitted the scored nodes only), so the alfak relation here is refitted with the dry run's wall times when they exist and is a lower bound otherwise.")
w("- **Pilot:** 10 data sets (observed karyotypes 24 to 244), Mac, one process at a time, loaded machine. The tasks here reach %d observed karyotypes, so the relations are extrapolated; the dry run checks the largest.", max(tasks$observed))
w("")
w("## Tasks and CPU-hours")
w("")
w("| Fit type | Set | Tasks | Observed karyotypes, median (max) | Largest task, central / upper (h, Mac) | CPU-h central, ratio 1 / 2 / 3 | CPU-h upper case, ratio 1 / 2 / 3 |")
w("|---|---|---:|---|---|---|---|")
for (set in c("main", "sens1pct", "all")) for (ft in fit_types) {
  if (is.na(get(ft, set, "tasks"))) next
  w("| %s | %s | %d | %.0f (%.0f) | %.2f / %.2f | %.1f / %.1f / %.1f | %.1f / %.1f / %.1f |", ft, set, get(ft, set, "tasks"),
    get(ft, set, "observed karyotypes, median"), get(ft, set, "observed karyotypes, maximum"),
    get(ft, set, "time of the largest task, central, Mac") / 3600, get(ft, set, "time of the largest task, upper case, Mac") / 3600,
    get(ft, set, "CPU-hours, central, HPC ratio 1"), get(ft, set, "CPU-hours, central, HPC ratio 2"), get(ft, set, "CPU-hours, central, HPC ratio 3"),
    get(ft, set, "CPU-hours, upper case, HPC ratio 1"), get(ft, set, "CPU-hours, upper case, HPC ratio 2"), get(ft, set, "CPU-hours, upper case, HPC ratio 3"))
}
tot <- function(set, q) sum(vapply(fit_types, function(ft) { v <- get(ft, set, q); if (is.na(v)) 0 else v }, numeric(1)))
w("")
w("All fit types, main set: %.1f CPU-h central and %.1f CPU-h upper case at ratio 1; %.1f and %.1f at ratio 3. With the sensitivity set: %.1f and %.1f at ratio 1.",
  tot("main", "CPU-hours, central, HPC ratio 1"), tot("main", "CPU-hours, upper case, HPC ratio 1"),
  tot("main", "CPU-hours, central, HPC ratio 3"), tot("main", "CPU-hours, upper case, HPC ratio 3"),
  tot("all", "CPU-hours, central, HPC ratio 1"), tot("all", "CPU-hours, upper case, HPC ratio 1"))
w("")
w("## Request per task")
w("")
w("| Fit type | Memory request | Time limit | Worst-case memory, largest task | Tasks over the memory request (worst case) | Tasks over the limit (upper case x 3) |")
w("|---|---|---|---|---:|---:|")
for (ft in fit_types) {
  p <- proposal[proposal$fit_type == ft, ]
  w("| %s | %g G | %02d:00:00 | %.1f GB | %d | %d |", ft, p$mem_gb, p$limit_h, get(ft, "all", "peak memory, worst case, largest task"),
    get(ft, "all", "tasks whose worst-case memory exceeds the request"), get(ft, "all", "tasks whose upper-case time x ratio 3 exceeds the limit"))
}
w("")
w("The proposal is G0's (KARST 8G and 04:00:00, alfak 16G and 01:00:00). The add-hours monitor extends running jobs; a task that runs out of memory fails without a file and is rerun at the next tier (128G, 256G, 512G, 1000G).")
w("")
if (!is.null(dry)) {
  w("## Dry run (this Mac, one process at a time)")
  w("")
  w("| Fit type | Data set | Observed | Interval (d) | Run | Wall (s) | Peak memory (MB) | Exit | Result file unchanged by the run |")
  w("|---|---|---:|---:|---:|---:|---:|---:|---|")
  for (i in seq_len(nrow(dry))) w("| %s | %s | %d | %s | %d | %d | %.0f | %d | %s |", dry$fit_type[i], dry$dataset_id[i], dry$observed[i], dry$interval[i],
                                    dry$run[i], dry$wall_s[i], dry$peak_mb[i], dry$exit[i],
                                    if (dry$run[i] == 1L) "-" else if (identical(dry$result_sha256_before[i], dry$result_sha256_after[i]) && dry$result_sha256_before[i] != "none") "yes" else "NO")
  kd <- dry[dry$run == 1L & grepl("^karst", dry$fit_type), ]
  ad <- dry[dry$run == 1L & grepl("^alfak", dry$fit_type), ]
  if (nrow(kd)) w("\nKARST: largest peak memory %.0f MB, longest process %d s; the relation's central time at these data sets: %s s.", max(kd$peak_mb), max(kd$wall_s),
                  paste(sprintf("%.0f", karst_time(kd$observed)), collapse = ", "))
  if (nrow(ad)) w("alfak: largest peak memory %.0f MB, longest process %d s.", max(ad$peak_mb), max(ad$wall_s))
  w("")
}
w("## Disk")
w("")
w("- Data sets (main + sens1pct): %.0f MB; the sensitivity set %.0f MB of that.", get("all", "all", "disk: data sets (main + sens1pct)"), get("all", "all", "disk: data sets of sens1pct"))
w("- Fits and sidecars (estimate): %.0f MB (%s).", get("all", "all", "disk: fits and sidecars, all fit types (estimate)"),
  paste(vapply(fit_types, function(ft) sprintf("%s %s MB", ft, format(round(get(ft, "all", "disk: fits and sidecars (estimate)")), big.mark = ",")), ""), collapse = ", "))
w("")
w("## When it ends")
w("")
w("Maintenance: 2026-12-09 06:00. Now: %s. All tasks of the main set submitted at once (no throttle):", format(now, "%Y-%m-%d %H:%M"))
w("")
w("- Slowest task (HPC ratio %g): %s central, %s upper case. So, if every task starts at once, the run ends that long after the start.", ratio,
  fmt_h(get("all", "main", "slowest task, central (HPC ratio chosen)")), fmt_h(get("all", "main", "slowest task, upper case (HPC ratio chosen)")))
w("- Latest start that still ends before the maintenance, upper case: %s.", format(as.POSIXct(get("all", "main", "latest start that ends before the maintenance, upper case"), origin = "1970-01-01", tz = "America/New_York"), "%Y-%m-%d %H:%M %Z"))
w("- If only some slots are free, the wall time of the main set (longest task first, ratio %g):", ratio)
w("")
w("| Slots | Central (h) | Upper case (h) | Ends before maintenance if started now (upper case) |")
w("|---:|---:|---:|---|")
for (k in slots) {
  up <- get("all", "main", sprintf("wall time on %d slots, upper case", k))
  w("| %d%s | %.1f | %.1f | %s |", k, if (k == length(all_central)) " (one per task)" else "", get("all", "main", sprintf("wall time on %d slots, central", k)), up,
    if (now + up * 3600 < maintenance) "yes" else "NO")
}
w("")
w("## Jobs besides the fits")
w("")
n_arrays <- length(unique(paste(tasks$fit_type, tasks$set)))
monitor_end <- now + 3 * 86400
latest_monitor <- maintenance - 3 * 86400
w("- **Build job:** 1 (`hpc/build_libs.sh`: lib_base and lib_known; qos xxlarge, 1 CPU, 8G, 1 h), submitted once before the first array.")
w("- **Arrays:** %d (%s), each submitted by `hpc/submit.sh` with qos xxlarge, 1 CPU, no throttle.", n_arrays,
  paste(unique(paste(tasks$fit_type, tasks$set)), collapse = "; "))
w("- **Add-hours monitors:** %d, one per array (qos small, 3 days, 1 CPU, 1G, `THRESHOLD_HOURS=3`).", n_arrays)
w("- A monitor submitted now (%s) runs until %s; the maintenance starts %s, so it **%s** the maintenance.",
  format(now, "%Y-%m-%d %H:%M"), format(monitor_end, "%Y-%m-%d %H:%M"), format(maintenance, "%Y-%m-%d %H:%M"),
  if (monitor_end > maintenance) "extends past" else "ends before")
w("- Latest submission time for which a 3-day monitor ends before the maintenance: %s. If the maintenance is a Slurm reservation, a monitor that would run into it stays pending and its array has no monitor; check `squeue` after each submission.",
  format(latest_monitor, "%Y-%m-%d %H:%M %Z"))
w("")
w("The queue time before a task starts is not predicted. The plan's bound is about 1,200 CPU-h.")
w("")
w("Files: `resources.tsv` (every number, with unit and basis), the task tables, `manifest.tsv`.")
writeLines(md, file.path(root, "resources.md"))
cat(md, sep = "\n")
