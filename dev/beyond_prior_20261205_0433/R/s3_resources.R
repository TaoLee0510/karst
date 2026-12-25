# Resource estimates of step 3 (W3.4m) and the record of actual use. No cap, no approval (Tao, 2026-12-05 11:13): the estimate goes into the log before
# submission; the actual use (sacct) after each array.
#   Rscript R/s3_resources.R estimate        results/step3/dev/resources.{md,tsv}, task_estimates.tsv
#   Rscript R/s3_resources.R actual NAME     <results>/actual/NAME.psv (from hpc/s3_actual_use.sh, fetched) -> NAME_summary.tsv
# Basis (nothing typed in except these):
#   * allocated CPU time per task measured in step 1 (report/tables/t18_actual_use.tsv, via NOTE_P0 7.1): TB-D default-size 116 s, TB-O 79 s, under B7b 52 s;
#     fits under B7 and A1 at 116 s. Time multipliers of the notes: K0a 1, K0b 3, K0c 10, A0s 2, K1a 1, wide 1.2; K1d 7.35 s per task (5.6 CPU-hours over the
#     2,757 TB-D tasks that carry it); upper = six times central (the plan's ratio for a form).
#   * per-task seconds for the capped scheduler (task_estimates.tsv): the data set's OWN measured step-1 fit seconds on the base configuration x the multiplier (+ K1d),
#     upper six times that. They are fit seconds, so they run below the allocated rates (a task also pays the container start and the data read).
#   * memory: the step-1 peaks (sidecar peak_memory_mb) of the base configuration, x1.2 for a form, x2.5 for K0c (four stored fits), upper x3 of that.

s3_alloc_rate <- function(config, set) {
  if (set == "TB-O") return(79)
  if (grepl("B7b", config, fixed = TRUE)) return(52)
  116
}

s3_est_estimate <- function(study) {
  tasks <- utils::read.delim(file.path(s3_dev_root(study), "tasks.tsv"), stringsAsFactors = FALSE, na.strings = "NA",
                             colClasses = c(extra_hex = "character", step1_output = "character", base = "character"))
  t1 <- utils::read.delim(file.path(study, "results", "step1", "tasks.tsv"), stringsAsFactors = FALSE, na.strings = "NA")
  defs <- s3_config_defs()
  base_cfg <- defs$base_config[match(tasks$config, defs$config)]
  src <- t1$output[match(paste(tasks$dataset_id, base_cfg), paste(t1$dataset_id, t1$config))]
  stopifnot(!anyNA(src))
  read_prov <- function(o, field) vapply(o, function(x) { f <- file.path(study, sub("\\.rds$", ".prov.rds", x)); if (file.exists(f)) { v <- readRDS(f)[[field]]; if (is.null(v)) NA_real_ else as.numeric(v) } else NA_real_ }, 0, USE.NAMES = FALSE)
  tasks$base_seconds <- read_prov(src, "seconds"); tasks$base_peak_mb <- read_prov(src, "peak_memory_mb")
  tasks$mult <- vapply(tasks$config, s3_time_multiplier, 0)
  tasks$k1d <- nzchar(tasks$extra_hex) & !is.na(tasks$extra_hex)
  tasks$alloc_s <- mapply(s3_alloc_rate, tasks$config, tasks$set, USE.NAMES = FALSE) * tasks$mult + 7.35 * tasks$k1d
  missing_base <- sum(!is.finite(tasks$base_seconds))
  tasks$sec_c <- tasks$base_seconds * tasks$mult + 7.35 * tasks$k1d
  tasks$sec_c[!is.finite(tasks$sec_c)] <- stats::median(tasks$sec_c, na.rm = TRUE)
  tasks$sec_u <- 6 * tasks$sec_c
  form <- sub("\\.(B7b|B7|A1)$", "", tasks$config)
  pm <- ifelse(form == "K0c", 2.5, 1.2)
  tasks$peak_c_mb <- tasks$base_peak_mb * pm; tasks$peak_u_mb <- 3 * tasks$peak_c_mb
  res <- s3_array_resources()
  arr <- do.call(rbind, lapply(s3_arrays(), function(a) {
    t <- tasks[tasks$array == a, ]
    r <- res[res$array == a, ]
    lim_h <- as.numeric(strsplit(r$time_limit, ":")[[1L]][1L])
    first_gb <- as.numeric(sub("G", "", r$first_memory))
    data.frame(array = a, tasks = nrow(t), fits = round(sum(ifelse(grepl("^K0c", t$config), 10, ifelse(t$config == "A0s", 2, 1)))),
               first_memory = r$first_memory, time_limit = r$time_limit,
               cpu_h_central = sum(t$alloc_s) / 3600, cpu_h_upper = 6 * sum(t$alloc_s) / 3600,
               cpu_h_fit_seconds = sum(t$sec_c) / 3600,
               longest_task_h_central = max(t$sec_c) / 3600, longest_task_h_upper = max(t$sec_u) / 3600,
               median_task_s = stats::median(t$sec_c),
               tasks_over_limit_central = sum(t$sec_c / 3600 > lim_h), tasks_over_limit_upper = sum(t$sec_u / 3600 > lim_h),
               peak_gb_central_max = max(t$peak_c_mb, na.rm = TRUE) / 1024, peak_gb_upper_max = max(t$peak_u_mb, na.rm = TRUE) / 1024,
               first_tier_over_upper_peak = first_gb / (max(t$peak_u_mb, na.rm = TRUE) / 1024), stringsAsFactors = FALSE)
  }))
  tot <- data.frame(array = "TOTAL", tasks = sum(arr$tasks), fits = sum(arr$fits), first_memory = NA, time_limit = NA, cpu_h_central = sum(arr$cpu_h_central),
                    cpu_h_upper = sum(arr$cpu_h_upper), cpu_h_fit_seconds = sum(arr$cpu_h_fit_seconds), longest_task_h_central = max(arr$longest_task_h_central),
                    longest_task_h_upper = max(arr$longest_task_h_upper), median_task_s = NA, tasks_over_limit_central = sum(arr$tasks_over_limit_central),
                    tasks_over_limit_upper = sum(arr$tasks_over_limit_upper), peak_gb_central_max = max(arr$peak_gb_central_max), peak_gb_upper_max = max(arr$peak_gb_upper_max),
                    first_tier_over_upper_peak = NA, stringsAsFactors = FALSE)
  per_config <- stats::aggregate(cbind(tasks = 1, cpu_h_central = alloc_s / 3600, cpu_h_fit_seconds = sec_c / 3600) ~ array + set + config, data = tasks, FUN = sum)
  per_config <- per_config[order(match(per_config$array, s3_arrays()), per_config$config, per_config$set), ]
  est <- data.frame(table = tasks$table, row = tasks$row, task_id = tasks$task_id, est_c = round(tasks$sec_c, 1), est_u = round(tasks$sec_u, 1))
  list(arrays = rbind(arr, tot), per_config = per_config, task_estimates = est, missing_base = missing_base, tasks = tasks)
}

s3_est_write <- function(est, study) {
  root <- s3_dev_root(study)
  utils::write.table(est$arrays, file.path(root, "resources.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  utils::write.table(est$task_estimates, file.path(root, "task_estimates.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  utils::write.table(est$per_config, file.path(root, "resources_by_config.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  a <- est$arrays
  f <- function(x, d = 1) ifelse(is.na(x), "", formatC(x, format = "f", digits = d, big.mark = ","))
  md <- c("# Resource estimate of step 3, development arrays (W3.4m)", "",
          "Written by `Rscript R/s3_resources.R estimate`. An estimate only: no cap and no approval (Tao, 2026-12-05 11:13); the actual use is recorded after each array.", "",
          "| Array | Tasks | Fits | First memory | Time limit | CPU-h central | CPU-h upper | CPU-h (own measured fit seconds) | Longest task central (h) | Longest task upper (h) | Tasks over limit, central | upper | Peak GB central (max) | upper (max) | First tier / upper peak |",
          "|---|---:|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|",
          sprintf("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |", a$array, f(a$tasks, 0), f(a$fits, 0), ifelse(is.na(a$first_memory), "", a$first_memory),
                  ifelse(is.na(a$time_limit), "", a$time_limit), f(a$cpu_h_central), f(a$cpu_h_upper), f(a$cpu_h_fit_seconds), f(a$longest_task_h_central, 2), f(a$longest_task_h_upper, 2),
                  f(a$tasks_over_limit_central, 0), f(a$tasks_over_limit_upper, 0), f(a$peak_gb_central_max, 2), f(a$peak_gb_upper_max, 2), f(a$first_tier_over_upper_peak, 1)),
          "", "## Basis", "",
          "- CPU-h central: allocated CPU time per task as step 1 measured it (TB-D default-size 116 s, TB-O 79 s, under B7b 52 s; B7 and A1 at 116 s) x the notes' multipliers (K0a 1, K0b 3, K0c 10, A0s 2, K1a 1, K1a-wide 1.2), plus 7.35 s for each task that carries K1d (7.35 s each, 5.6 CPU-h over its 2,757 tasks). Upper = six times central.",
          "- \"Own measured fit seconds\": each data set's own step-1 fit seconds on the base configuration x the multiplier (+ K1d); this is what the capped scheduler reads (`task_estimates.tsv`: est_c, est_u = 6 x est_c). Fit seconds omit the container start and the data read, so this column is lower than CPU-h central.",
          "- Memory: step-1 peak of the base configuration x 1.2 (a form) or x 2.5 (K0c keeps four fits), upper x3 of that; the first tier is the array's first memory tier.",
          sprintf("- Tasks without a step-1 base time (median used): %d.", est$missing_base), "",
          "## Per configuration", "", "| Array | Set | Configuration | Tasks | CPU-h central | CPU-h (own measured fit seconds) |", "|---|---|---|---:|---:|---:|",
          sprintf("| %s | %s | %s | %d | %s | %s |", est$per_config$array, est$per_config$set, est$per_config$config, est$per_config$tasks, f(est$per_config$cpu_h_central, 2), f(est$per_config$cpu_h_fit_seconds, 2)), "")
  writeLines(md, file.path(root, "resources.md"))
  invisible(md)
}

if (sys.nframe() == 0L && length(commandArgs(TRUE))) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  study <- normalizePath(file.path(dirname(script), ".."))
  for (f in c("s3_variants.R", "s3_tasks.R")) source(file.path(study, "R", f))
  mode <- commandArgs(TRUE)[[1L]]
  if (mode == "estimate") {
    est <- s3_est_estimate(study); s3_est_write(est, study); print(est$arrays, digits = 4)
  } else if (mode == "actual") {
    source(file.path(study, "R", "bp_resources.R"))
    name <- commandArgs(TRUE)[[2L]]
    dir <- Sys.getenv("S3_ACTUAL_DIR", file.path(s3_dev_root(study), "actual"))
    a <- bp_est_actual(file.path(dir, paste0(name, ".psv")))
    out <- data.frame(name = name, jobs = a$jobs, completed = sum(a$states[names(a$states) == "COMPLETED"]), failed = a$failed, timeouts = a$timeouts, node_fail = a$node_fail,
                      out_of_memory = a$out_of_memory, cpu_hours_total_cpu = a$cpu_hours_total_cpu, cpu_hours_allocated = a$cpu_hours_allocated, wall_hours = a$wall_hours,
                      longest_task_hours = a$longest_task_hours, max_rss_mb = a$max_rss_mb)
    mf <- file.path(dir, paste0(name, ".missing.tsv"))
    if (file.exists(mf)) { m <- utils::read.delim(mf, stringsAsFactors = FALSE); out$tasks <- m$tasks; out$rows_without_result <- m$rows_without_result; out$share_without_result <- m$share
      out$over_5pct <- max(a$failed / m$tasks, m$share) > 0.05 }
    f <- file.path(dir, paste0(name, "_summary.tsv"))
    if (file.exists(f)) stop(f, " exists (never overwritten)", call. = FALSE)
    utils::write.table(out, f, sep = "\t", quote = FALSE, row.names = FALSE); print(out)
  } else stop("usage: s3_resources.R estimate | actual NAME")
}
