# Resource estimate of the combination array s3_C1 (W3.6m). No cap, no approval (Tao, 2026-12-05 11:13): the estimate goes into the log before submission; the actual use after.
#   Rscript R/s3_resources_84.R        writes results/step3/dev/task_estimates_84.tsv (table, row, task_id, est_c, est_u; read by hpc/s3_lib_batch.sh beside task_estimates.tsv),
#                                      resources_84.tsv, resources_84.md. Reads tasks_s3_C1_b1.tsv and the HPC sidecars (results/step3/dev/hpc/fits) of the data set's own K0c,
#                                      K1a_wide and A0 records (seconds, peak memory); writes nothing else.
# Basis:
#   * a C1 fit is a K0c screen (F(empty) and 3 stages x 3 candidate fits = 10 fits) in which every fit uses the wide pool, so the data set's own K0c fit seconds on the HPC are the base.
#   * the pool factor rho = sum over the 780 data sets of K1a_wide fit seconds / sum of A0 fit seconds (both HPC, same CPU model): the wide pool did not slow the fit in aggregate;
#     the central estimate uses max(1, rho) so a task is never estimated below its K0c time. Per-data-set ratios (0.2 to 6.7) are not used (single-fit noise).
#   * central = K0c seconds x max(1, rho); upper = six times central (the plan's ratio for a form); memory central = the data set's own K0c peak (MaxRSS), upper = 3x.
#   * allocated CPU-h = fit CPU-h x the allocated / fit-seconds ratio K0c showed on the HPC (sacct 226.3 CPU-h over 221.3 CPU-h of fit seconds: 1.0226).
s3_c1_estimate <- function(study) {
  dev <- file.path(study, "results", "step3", "dev")
  t <- utils::read.delim(file.path(dev, "tasks_s3_C1_b1.tsv"), stringsAsFactors = FALSE, na.strings = "NA", colClasses = c(args_hex = "character", extra_hex = "character", base = "character", variant = "character", level = "character", oracle = "character", oracle_file = "character", oracle_sha256 = "character", step1_output = "character"))
  rd <- function(arr, cfg, id, f) { p <- file.path(dev, "hpc", "fits", arr, cfg, paste0(id, ".prov.rds")); if (file.exists(p)) as.numeric(readRDS(p)[[f]]) else NA_real_ }
  k0c <- function(id, f) { v <- rd("s3_K0c", "K0c", id, f); if (is.na(v)) v <- rd("s3_cal", "K0c", id, f); v }
  t$k0c_s <- vapply(t$dataset_id, k0c, 0, f = "seconds"); t$k0c_mb <- vapply(t$dataset_id, k0c, 0, f = "peak_memory_mb")
  t$wide_s <- vapply(t$dataset_id, function(i) rd("s3_K1a_wide", "K1a_wide", i, "seconds"), 0)
  t$a0_s <- vapply(t$dataset_id, function(i) rd("s3_comp", "A0", i, "seconds"), 0)
  stopifnot(!anyNA(t$k0c_s), !anyNA(t$wide_s), !anyNA(t$a0_s), !anyNA(t$k0c_mb))
  rho <- sum(t$wide_s) / sum(t$a0_s); rho_used <- max(1, rho)
  t$est_c <- t$k0c_s * rho_used; t$est_u <- 6 * t$est_c
  t$peak_c_mb <- t$k0c_mb; t$peak_u_mb <- 3 * t$k0c_mb
  alloc_ratio <- 226.3 / 221.3
  list(tasks = t, rho = rho, rho_used = rho_used, alloc_ratio = alloc_ratio,
       sensitivity_per_dataset = sum(t$k0c_s * t$wide_s / t$a0_s) / 3600)
}

s3_c1_write <- function(e, study) {
  dev <- file.path(study, "results", "step3", "dev"); t <- e$tasks
  files <- file.path(dev, c("task_estimates_84.tsv", "resources_84.tsv", "resources_84.md"))
  if (any(file.exists(files))) stop("An estimate file exists (never overwritten): ", paste(files[file.exists(files)], collapse = ", "), call. = FALSE)
  est <- data.frame(table = t$table, row = t$row, task_id = t$task_id, est_c = round(t$est_c, 1), est_u = round(t$est_u, 1))
  utils::write.table(est, files[1L], sep = "\t", quote = FALSE, row.names = FALSE)
  cpu_c <- sum(t$est_c) / 3600; cpu_u <- sum(t$est_u) / 3600
  by <- do.call(rbind, lapply(split(t, t$set), function(d) data.frame(set = d$set[[1L]], tasks = nrow(d), cpu_h_central = sum(d$est_c) / 3600, cpu_h_upper = sum(d$est_u) / 3600)))
  res <- data.frame(array = "s3_C1", tasks = nrow(t), fits = 10L * nrow(t), first_memory = "16G", time_limit = "12:00:00", cpu_h_central_fit_seconds = cpu_c,
                    cpu_h_central_allocated = cpu_c * e$alloc_ratio, cpu_h_upper_fit_seconds = cpu_u, cpu_h_upper_allocated = cpu_u * e$alloc_ratio,
                    longest_task_h_central = max(t$est_c) / 3600, longest_task_h_upper = max(t$est_u) / 3600, median_task_s = stats::median(t$est_c),
                    tasks_over_12h_central = sum(t$est_c > 43200), tasks_over_12h_upper = sum(t$est_u > 43200),
                    peak_gb_central_max = max(t$peak_c_mb) / 1024, peak_gb_upper_max = max(t$peak_u_mb) / 1024, rho = e$rho, rho_used = e$rho_used)
  utils::write.table(res, files[2L], sep = "\t", quote = FALSE, row.names = FALSE)
  f <- function(x, d = 1) formatC(x, format = "f", digits = d, big.mark = ",")
  md <- c("# Resource estimate of the combination array s3_C1 (W3.6m)", "",
          "Written by `Rscript R/s3_resources_84.R`. An estimate only: no cap and no approval (Tao, 2026-12-05 11:13); the actual use (sacct) is recorded after the array.", "",
          "| Array | Tasks | Fits | First memory | `--time` | CPU-h central (fit s) | CPU-h central (allocated) | CPU-h upper (fit s) | CPU-h upper (allocated) | Longest task central (h) | upper (h) | Tasks over 12 h, central | upper | Peak GB central (max) | upper (max) |",
          "|---|---:|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|",
          sprintf("| s3_C1 | %d | %d | 16G | 12:00:00 | %s | %s | %s | %s | %s | %s | %d | %d | %s | %s |", nrow(t), 10L * nrow(t), f(cpu_c), f(cpu_c * e$alloc_ratio), f(cpu_u), f(cpu_u * e$alloc_ratio),
                  f(max(t$est_c) / 3600, 2), f(max(t$est_u) / 3600, 2), sum(t$est_c > 43200), sum(t$est_u > 43200), f(max(t$peak_c_mb) / 1024, 2), f(max(t$peak_u_mb) / 1024, 2)),
          "", "## Basis", "",
          "- A C1 task is one K0c screen (10 fits: F(empty) and 3 stages of 3 candidate fits) with the wide pool in every fit. Central = the data set's own K0c fit seconds on the HPC (`results/step3/dev/hpc/fits/s3_K0c`, `s3_cal` for the 96 calibration data sets) x max(1, rho).",
          sprintf("- rho = sum of the 780 data sets' K1a_wide fit seconds / sum of their A0 fit seconds (HPC): %.3f (%.1f CPU-h over %.1f CPU-h); used: max(1, rho) = %.3f, so a task is never estimated below its own K0c time. Sensitivity: with each data set's own K1a_wide / A0 ratio the central would be %.1f CPU-h (single-fit ratios run from 0.2 to 6.7, so they are not used).", e$rho, sum(t$wide_s) / 3600, sum(t$a0_s) / 3600, e$rho_used, e$sensitivity_per_dataset),
          sprintf("- Upper = six times central (the plan's ratio for a form). Allocated CPU-h = fit CPU-h x %.4f (K0c on the HPC: sacct 226.3 CPU-h over 221.3 CPU-h of fit seconds).", e$alloc_ratio),
          "- Memory: central = the data set's own K0c MaxRSS (HPC sidecar `peak_memory_mb`), upper = 3 x that; first tier 16G (as s3_K0c; the largest K0c peak was 1.7 GB of 16G).",
          "- `--time` 12:00:00 (as s3_K0c; batch-1 rule: min(12:00:00, cap - now - 30 min), the script sets it). The add-hours monitor extends running tasks.",
          "- Per-task seconds for the capped scheduler: `task_estimates_84.tsv` (est_c, est_u), read by `hpc/s3_lib_batch.sh` beside `task_estimates.tsv`.", "",
          "## By set", "", "| Set | Tasks | CPU-h central (fit s) | CPU-h upper (fit s) |", "|---|---:|---:|---:|",
          sprintf("| %s | %d | %s | %s |", by$set, by$tasks, f(by$cpu_h_central), f(by$cpu_h_upper)), "")
  writeLines(md, files[3L])
  invisible(res)
}

if (sys.nframe() == 0L && any(grepl("^--file=.*s3_resources_84\\.R$", commandArgs(FALSE)))) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  study <- normalizePath(file.path(dirname(script), ".."))
  e <- s3_c1_estimate(study); print(s3_c1_write(e, study))
}
