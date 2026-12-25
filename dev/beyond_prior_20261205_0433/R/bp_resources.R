# Resource estimates of step 1 (brief W1.2, part 5) and the record of actual use.
# Adapted from the driver study's R/dl_resources.R (read only there). Tao's rule of 2026-12-05 11:13: no cap,
# no approval; the estimate goes into the log before the submission, the actual use after the array.
#
#   Rscript R/bp_resources.R estimate        results/step1/resources.tsv, resources.md
#   Rscript R/bp_resources.R actual NAME     results/step1/actual/NAME.psv (fetched from the HPC, written by
#                                            hpc/actual_use.sh) -> NAME_summary.tsv, NAME_summary.md
#
# Basis of the estimate (everything is read, nothing typed in except the multipliers below):
#  - TB-D: the driver study's measured seconds of each data set's default fit (A0) and driver-known fit (A1),
#    HPC production fits (sidecars `seconds`): the same data set on the same platform.
#  - A variant's time = the base time x a multiplier (central, upper). Measured where W0.1's Mac refits give a
#    ratio (a fixed history is 0.1 to 0.25 of the six-history fit; the free initial state 0.02 to 0.24; no centring
#    1.0 to 1.1 under balance); the others are assumptions and are labelled so. E2 was dropped (Tao, 13:59).
#  - TB-O: a power law of the A0 seconds on the number of observed karyotypes from TB-D, calibrated by the timing
#    pilot of 3 TB-O data sets on the Mac (results/step1/dryrun/pilot_tbo.tsv) with the driver study's measured
#    HPC/Mac ratio 0.83 (range 0.60 to 1.26).
#  - G1: the ratio of the G1 fit to the base fit measured in the dry run (results/step1/dryrun/pilot_g1.tsv).
#  - Upper: every task takes the slowest A0 (or A1) fit of the driver study, times the upper multiplier.

bp_est_multipliers <- function() {
  m <- function(config, central, upper, basis) data.frame(variant = config, central = central, upper = upper, basis = basis, stringsAsFactors = FALSE)
  rbind(
    m("A0", 1, 1, "measured: the driver study's fits"), m("A1", 1, 1, "measured: the driver study's fits"),
    m("B1", 0.15, 0.30, "measured, W0.1 refits: history = interval, median 0.18 (def) / 0.12 (known), max 0.24"),
    m("B2", 0.15, 0.30, "as B1 (a fixed history)"),
    m("B3", 0.10, 0.30, "measured, W0.1 refits: free, median 0.07 (def) / 0.09 (known), max 0.24"),
    m("B4b", 1.1, 3, "measured: no centring under balance, def 1.05; fixed-history pairs up to 8 (hint_nc)"),
    m("B4f", 0.10, 0.30, "as B3"),
    m("B5", 0.10, 0.30, "as B3 (free initial state)"),
    m("B6", 1.0, 1.3, "assumption: the six histories as the default (W0.1's balance-SD-3 refits were fixed-history)"),
    m("B7", 1.0, 2.0, "assumption: tight priors may change convergence"),
    m("B7b", 1.0, 10, "upper x10: degenerate B7b fits took 78-102 evaluations instead of 8-9 (G1a); central unchanged"),
    m("B8", 1.0, 1.5, "assumption: the same fits as the default, then averaged predictions"),
    m("C1", 1.0, 1.5, "assumption"), m("C2", 1.0, 1.5, "assumption"),
    m("D1", 1.0, 1.5, "assumption"), m("D2", 1.0, 1.5, "assumption"),
    m("E3", 1.5, 4.0, "assumption: observed karyotypes outside the domain enter the likelihood"),
    m("F1", 1.5, 3.0, "assumption: one more scale parameter in the C++ template"),
    m("X", 1.0, 10, "A1 + B7b (+C1, D1): upper x10 as B7b"),
    m("H", 1.0, 1.3, "assumption: the default's six histories")
  )
}

bp_est_variant_of <- function(config) {
  v <- sub("\\.A[01]$", "", config)
  v[grepl("^B5_", v)] <- "B5"
  v[grepl("^X[0-9]$", v)] <- "X"
  v[grepl("^H[0-9][ab]$", v)] <- "H"
  v
}

# Seconds of the driver study's HPC fits of each data set, from the sidecars.
bp_est_drv_seconds <- function(drv, fit_type) {
  dir <- file.path(drv, "results", "step1", "fits", fit_type)
  f <- list.files(dir, pattern = "\\.prov\\.rds$", full.names = TRUE)
  out <- data.frame(dataset_id = sub("\\.prov\\.rds$", "", basename(f)), seconds = NA_real_, stringsAsFactors = FALSE)
  out$seconds <- vapply(f, function(x) { p <- readRDS(x); if (is.null(p$seconds)) NA_real_ else p$seconds }, 0)
  out
}

bp_est_estimate <- function(study) {
  drv <- normalizePath(file.path(study, "..", "driver_landscape_20261204_1610"))
  root <- file.path(study, "results", "step1")
  tasks <- utils::read.delim(file.path(root, "tasks.tsv"), stringsAsFactors = FALSE)
  mult <- bp_est_multipliers()
  s0 <- bp_est_drv_seconds(drv, "karst_default"); s1 <- bp_est_drv_seconds(drv, "karst_known")
  max0 <- max(s0$seconds, na.rm = TRUE); max1 <- max(s1$seconds, na.rm = TRUE)
  notes <- character()
  # base seconds per task
  tasks$base_kind <- ifelse(tasks$fit_base == "A1", "A1", "A0")
  base_id <- ifelse(tasks$set_key == "g1", sub("_depth100$", "", tasks$dataset_id), tasks$dataset_id)
  tasks$base_seconds <- ifelse(tasks$base_kind == "A1", s1$seconds[match(base_id, s1$dataset_id)], s0$seconds[match(base_id, s0$dataset_id)])
  # TB-O: power law on observed karyotypes from TB-D A0, calibrated by the pilot
  tbd <- tasks[tasks$set_key == "tbd" & tasks$config == "A0", ]
  fit <- stats::lm(log(base_seconds) ~ log(observed), data = tbd[is.finite(tbd$base_seconds) & tbd$base_seconds > 0, ])
  pilot_file <- file.path(root, "dryrun", "pilot_tbo.tsv")
  calib <- 1
  if (file.exists(pilot_file)) {
    p <- utils::read.delim(pilot_file, stringsAsFactors = FALSE)
    obs <- tasks$observed[match(p$dataset_id, tasks$dataset_id)]
    pred <- exp(stats::predict(fit, data.frame(observed = obs)))
    hpc_equiv <- p$mac_seconds * 0.83
    calib <- stats::median(hpc_equiv / pred)
    notes <- c(notes, sprintf("TB-O pilot: %d data sets, Mac seconds %s; power law (exponent %.2f) x calibration %.2f", nrow(p),
                              paste(round(p$mac_seconds, 1), collapse = ", "), stats::coef(fit)[[2L]], calib))
  } else notes <- c(notes, "TB-O pilot file missing: the power law of TB-D is used uncalibrated")
  is_tbo <- tasks$set_key == "tbo"
  tasks$base_seconds[is_tbo] <- exp(stats::predict(fit, data.frame(observed = tasks$observed[is_tbo]))) * calib
  upper_base_tbo <- max(max0, max(tasks$base_seconds[is_tbo], na.rm = TRUE) * 3)
  # G1 ratio
  g1_file <- file.path(root, "dryrun", "pilot_g1.tsv")
  g1_ratio <- 3; g1_ratio_upper <- 10
  if (file.exists(g1_file)) {
    p <- utils::read.delim(g1_file, stringsAsFactors = FALSE)
    g1_ratio <- stats::median(p$g1_mac_seconds / p$base_mac_seconds)
    g1_ratio_upper <- max(g1_ratio * 3, max(p$g1_mac_seconds / p$base_mac_seconds) * 2)
    notes <- c(notes, sprintf("G1 pilot: %d data sets, G1/base seconds %s", nrow(p), paste(round(p$g1_mac_seconds / p$base_mac_seconds, 2), collapse = ", ")))
  } else notes <- c(notes, "G1 pilot file missing: ratio 3 (central) and 10 (upper) assumed")
  vk <- bp_est_variant_of(tasks$config)
  tasks$mult_c <- mult$central[match(vk, mult$variant)]; tasks$mult_u <- mult$upper[match(vk, mult$variant)]
  stopifnot(!anyNA(tasks$mult_c))
  tasks$mult_c[tasks$set_key == "g1"] <- tasks$mult_c[tasks$set_key == "g1"] * g1_ratio
  tasks$mult_u[tasks$set_key == "g1"] <- tasks$mult_u[tasks$set_key == "g1"] * g1_ratio_upper
  tasks$sec_c <- tasks$base_seconds * tasks$mult_c
  upper_base <- ifelse(tasks$set_key == "tbo", upper_base_tbo, ifelse(tasks$base_kind == "A1", max1, max0))
  tasks$sec_u <- upper_base * tasks$mult_u
  missing_base <- sum(!is.finite(tasks$sec_c))
  if (missing_base) { notes <- c(notes, sprintf("%d tasks have no base time (no stored driver-study fit): the array's median is used", missing_base))
    for (a in unique(tasks$array)) { i <- tasks$array == a & !is.finite(tasks$sec_c); tasks$sec_c[i] <- stats::median(tasks$sec_c[tasks$array == a], na.rm = TRUE) } }
  # E2 at two values of max_states (coordinator, W1.1: about 1,000 states per major): 5,000 (the default; a major beyond
  # about 5 is lost) and 25,000 (no major lost; the fit time grows about with the number of states: GUESS x5 on top).
  e2 <- tasks[grepl("^E2\\.", tasks$config), ]
  if (nrow(e2)) notes <- c(notes, sprintf("E2 (%d tasks): max_states 5,000 -> %.1f CPU-h central, %.1f upper; max_states 25,000 -> %.1f central, %.1f upper (x5 of the 5,000 case: GUESS until W1.1's timing)",
                                          nrow(e2), sum(e2$sec_c) / 3600, sum(e2$sec_u) / 3600, 5 * sum(e2$sec_c) / 3600, 5 * sum(e2$sec_u) / 3600))
  if (nrow(e2)) notes <- c(notes, sprintf("All arrays without E2: %.1f CPU-h central, %.1f upper (%d tasks)", (sum(tasks$sec_c) - sum(e2$sec_c)) / 3600,
                                          (sum(tasks$sec_u) - sum(e2$sec_u)) / 3600, nrow(tasks) - nrow(e2)))
  mem_first <- c(tbd_base = 8, tbd_var_A0 = 8, tbd_var_A1 = 8, tbd_B7b = 8, tbd_X = 8, tbd_H = 8, tbo = 8, g1 = 16)
  time_limit <- c(tbd_base = 4, tbd_var_A0 = 8, tbd_var_A1 = 8, tbd_B7b = 8, tbd_X = 8, tbd_H = 8, tbo = 8, g1 = 12)
  arr <- do.call(rbind, lapply(unique(tasks$array), function(a) {
    t <- tasks[tasks$array == a, ]
    data.frame(array = a, tasks = nrow(t), first_memory_gb = mem_first[[a]], time_limit_h = time_limit[[a]],
               cpu_h_central = sum(t$sec_c) / 3600, cpu_h_upper = sum(t$sec_u) / 3600,
               longest_task_h_central = max(t$sec_c) / 3600, longest_task_h_upper = max(t$sec_u) / 3600,
               median_task_s = stats::median(t$sec_c), tasks_over_limit_central = sum(t$sec_c / 3600 > time_limit[[a]]),
               tasks_over_limit_upper = sum(t$sec_u / 3600 > time_limit[[a]]), stringsAsFactors = FALSE)
  }))
  arr <- arr[order(match(arr$array, bp_arrays_est())), ]
  tot <- data.frame(array = "TOTAL", tasks = sum(arr$tasks), first_memory_gb = NA, time_limit_h = NA, cpu_h_central = sum(arr$cpu_h_central),
                    cpu_h_upper = sum(arr$cpu_h_upper), longest_task_h_central = max(arr$longest_task_h_central),
                    longest_task_h_upper = max(arr$longest_task_h_upper), median_task_s = NA, tasks_over_limit_central = sum(arr$tasks_over_limit_central),
                    tasks_over_limit_upper = sum(arr$tasks_over_limit_upper))
  per_config <- stats::aggregate(cbind(tasks = 1, cpu_h_central = sec_c / 3600, cpu_h_upper = sec_u / 3600) ~ array + batch + set + config, data = tasks, FUN = sum)
  by_batch <- do.call(rbind, lapply(split(tasks, paste(tasks$array, tasks$batch)), function(t) data.frame(
    array = t$array[[1L]], batch = t$batch[[1L]], tasks = nrow(t), cpu_h_central = sum(t$sec_c) / 3600, cpu_h_upper = sum(t$sec_u) / 3600,
    longest_task_h_central = max(t$sec_c) / 3600, longest_task_h_upper = max(t$sec_u) / 3600, median_task_s = stats::median(t$sec_c),
    p95_task_s_central = unname(stats::quantile(t$sec_c, 0.95)))))
  by_batch <- by_batch[order(by_batch$batch, match(by_batch$array, bp_arrays_est())), ]
  list(arrays = rbind(arr, tot), per_config = per_config, by_batch = by_batch,
       task_estimates = data.frame(table = tasks$table, row = tasks$row, task_id = tasks$task_id, est_c = round(tasks$sec_c, 1), est_u = round(tasks$sec_u, 1)), notes = notes, multipliers = mult,
       drv = c(median_a0 = stats::median(s0$seconds, na.rm = TRUE), max_a0 = max0, median_a1 = stats::median(s1$seconds, na.rm = TRUE), max_a1 = max1,
               n_a0 = sum(is.finite(s0$seconds)), n_a1 = sum(is.finite(s1$seconds))))
}

bp_arrays_est <- function() c("tbd_base", "tbd_var_A0", "tbd_var_A1", "tbd_B7b", "tbd_X", "tbd_H", "tbo", "g1")

bp_est_write <- function(est, study) {
  root <- file.path(study, "results", "step1")
  long <- do.call(rbind, lapply(seq_len(nrow(est$arrays)), function(i) {
    a <- est$arrays[i, ]
    data.frame(array = a$array, quantity = setdiff(names(a), "array"), value = as.numeric(unlist(a[setdiff(names(a), "array")])), stringsAsFactors = FALSE)
  }))
  utils::write.table(long, file.path(root, "resources.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  utils::write.table(est$task_estimates, file.path(root, "task_estimates.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  utils::write.table(est$by_batch, file.path(root, "resources_by_batch.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  utils::write.table(est$per_config, file.path(root, "resources_by_config.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  a <- est$arrays
  fmt <- function(x, d = 1) ifelse(is.na(x), "", formatC(x, format = "f", digits = d, big.mark = ","))
  md <- c("# Resource estimate of step 1 (W1.2)", "",
          "Written by `Rscript R/bp_resources.R estimate`. No cap and no approval (Tao, 2026-12-05 11:13): the estimate goes into the log before submission; the actual use is recorded after each array (`actual` mode).", "",
          "| Array | Tasks | First memory (GB) | Time limit (h) | CPU-h central | CPU-h upper | Longest task central (h) | Longest task upper (h) | Tasks over limit, central | upper |",
          "|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|",
          sprintf("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |", a$array, fmt(a$tasks, 0), fmt(a$first_memory_gb, 0), fmt(a$time_limit_h, 0),
                  fmt(a$cpu_h_central), fmt(a$cpu_h_upper), fmt(a$longest_task_h_central, 2), fmt(a$longest_task_h_upper, 2),
                  fmt(a$tasks_over_limit_central, 0), fmt(a$tasks_over_limit_upper, 0)),
          "", "## Basis", "",
          sprintf("- Driver study HPC fits: A0 %d fits (median %.0f s, max %.0f s), A1 %d fits (median %.0f s, max %.0f s).",
                  est$drv[["n_a0"]], est$drv[["median_a0"]], est$drv[["max_a0"]], est$drv[["n_a1"]], est$drv[["median_a1"]], est$drv[["max_a1"]]),
          paste0("- ", est$notes), "",
          "## Multipliers on the base time (central, upper)", "",
          "| Variant | Central | Upper | Basis |", "|---|---:|---:|---|",
          sprintf("| %s | %s | %s | %s |", est$multipliers$variant, est$multipliers$central, est$multipliers$upper, est$multipliers$basis), "",
          "## By batch (batch 1 = every task; batch 2 = the leftovers of batch 1, no table)", "", "| Array | Batch | Tasks | CPU-h central | CPU-h upper | Longest central (h) | 95th percentile task central (s) |", "|---|---:|---:|---:|---:|---:|---:|",
          sprintf("| %s | %d | %d | %s | %s | %s | %s |", est$by_batch$array, est$by_batch$batch, est$by_batch$tasks, fmt(est$by_batch$cpu_h_central), fmt(est$by_batch$cpu_h_upper), fmt(est$by_batch$longest_task_h_central, 2), fmt(est$by_batch$p95_task_s_central, 0)), "",
          "## Per configuration", "", "| Array | Set | Configuration | Tasks | CPU-h central | CPU-h upper |", "|---|---|---|---:|---:|---:|",
          sprintf("| %s | %s | %s | %d | %s | %s |", est$per_config$array, est$per_config$set, est$per_config$config, est$per_config$tasks,
                  fmt(est$per_config$cpu_h_central, 2), fmt(est$per_config$cpu_h_upper, 2)), "")
  writeLines(md, file.path(root, "resources.md"))
  invisible(md)
}

# ---- actual use ----------------------------------------------------------------------

# "[D-]HH:MM:SS[.mmm]" or "MM:SS.mmm" to seconds.
bp_parse_slurm_time <- function(x) {
  vapply(x, function(s) {
    if (is.na(s) || !nzchar(s)) return(NA_real_)
    d <- 0
    if (grepl("-", s, fixed = TRUE)) { d <- as.numeric(sub("-.*", "", s)); s <- sub("^[0-9]+-", "", s) }
    p <- as.numeric(strsplit(s, ":", fixed = TRUE)[[1L]])
    d * 86400 + sum(p * 60^(rev(seq_along(p)) - 1L))
  }, 0, USE.NAMES = FALSE)
}

# "123K", "1.5G", "800M" (sacct MaxRSS) to MB.
bp_parse_slurm_mem <- function(x) {
  vapply(x, function(s) {
    if (is.na(s) || !nzchar(s)) return(NA_real_)
    u <- sub("^[0-9.]+", "", s); v <- as.numeric(sub("[A-Za-z]+$", "", s))
    v * switch(toupper(u), K = 1 / 1024, M = 1, G = 1024, T = 1024^2, 1 / 1024 / 1024)
  }, 0, USE.NAMES = FALSE)
}

# Summary of a sacct -P file: tasks by state, CPU-hours (TotalCPU of the job lines; allocated CPU time as a
# second figure), wall time (first start to last end), the largest MaxRSS of the batch steps, failures.
bp_est_actual <- function(psv) {
  x <- utils::read.delim(psv, sep = "|", stringsAsFactors = FALSE, na.strings = "")
  main <- x[!grepl("\\.", x$JobID), , drop = FALSE]                  # the job lines (no .batch, .extern, .0 steps)
  main <- main[grepl("_", main$JobID) | !grepl("\\[", main$JobID), , drop = FALSE]
  steps <- x[grepl("\\.batch$", x$JobID), , drop = FALSE]
  state <- sub(" .*", "", main$State)
  start <- as.POSIXct(main$Start, format = "%Y-%m-%dT%H:%M:%S", tz = "UTC"); end <- as.POSIXct(main$End, format = "%Y-%m-%dT%H:%M:%S", tz = "UTC")
  tot_cpu <- bp_parse_slurm_time(main$TotalCPU)
  list(jobs = nrow(main), states = table(state), cpu_hours_total_cpu = sum(tot_cpu, na.rm = TRUE) / 3600,
       cpu_hours_allocated = sum(as.numeric(main$CPUTimeRAW), na.rm = TRUE) / 3600,
       elapsed_hours_sum = sum(as.numeric(main$ElapsedRaw), na.rm = TRUE) / 3600,
       wall_hours = if (all(is.na(start))) NA_real_ else as.numeric(difftime(max(end, na.rm = TRUE), min(start, na.rm = TRUE), units = "hours")),
       longest_task_hours = max(as.numeric(main$ElapsedRaw), na.rm = TRUE) / 3600,
       max_rss_mb = suppressWarnings(max(bp_parse_slurm_mem(steps$MaxRSS), na.rm = TRUE)),
       failed = sum(!(state %in% c("COMPLETED"))), timeouts = sum(state == "TIMEOUT"), node_fail = sum(state == "NODE_FAIL"),
       out_of_memory = sum(state == "OUT_OF_MEMORY"))
}

if (sys.nframe() == 0L && length(commandArgs(TRUE))) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  study <- normalizePath(file.path(dirname(script), ".."))
  mode <- commandArgs(TRUE)[[1L]]
  if (mode == "estimate") {
    source(file.path(study, "R", "bp_variants.R"))
    est <- bp_est_estimate(study)
    bp_est_write(est, study)
    print(est$arrays, digits = 4)
    cat(est$notes, sep = "\n")
  } else if (mode == "actual") {
    name <- commandArgs(TRUE)[[2L]]
    psv <- file.path(study, "results", "step1", "actual", paste0(name, ".psv"))
    a <- bp_est_actual(psv)
    out <- data.frame(name = name, jobs = a$jobs, completed = sum(a$states[names(a$states) == "COMPLETED"]), failed = a$failed,
                      timeouts = a$timeouts, node_fail = a$node_fail, out_of_memory = a$out_of_memory,
                      cpu_hours_total_cpu = a$cpu_hours_total_cpu, cpu_hours_allocated = a$cpu_hours_allocated,
                      wall_hours = a$wall_hours, longest_task_hours = a$longest_task_hours, max_rss_mb = a$max_rss_mb)
    mf <- file.path(study, "results", "step1", "actual", paste0(name, ".missing.tsv"))
    if (file.exists(mf)) {      # rows without a result beside the sacct states (AU-17): the 5% stop rule sees them
      m <- utils::read.delim(mf, stringsAsFactors = FALSE)
      out$tasks <- m$tasks; out$rows_without_result <- m$rows_without_result; out$share_without_result <- m$share
      out$over_5pct <- max(a$failed / m$tasks, m$share) > 0.05
    }
    f <- file.path(study, "results", "step1", "actual", paste0(name, "_summary.tsv"))
    if (file.exists(f)) stop(f, " exists (never overwritten)", call. = FALSE)
    utils::write.table(out, f, sep = "\t", quote = FALSE, row.names = FALSE)
    print(out); print(a$states)
  } else stop("usage: bp_resources.R estimate | actual NAME")
}
