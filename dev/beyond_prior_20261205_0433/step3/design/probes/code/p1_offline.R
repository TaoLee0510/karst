# W3.1, exploratory, no fit: what the stored step-1 fits (HPC, read only) and the truth of TB-D say about the
# P1 forms: the majors unseen at the first time point, their true and fitted initial abundances, and the
# weights of the candidate histories under B8.
#   Rscript step3/design/probes/code/p1_offline.R > step3/design/probes/out/p1_offline.txt
# Writes step3/design/probes/out/p1_majors.tsv (one row per major of every TB-D A0 fit) and p1_b8_weights.tsv.
study <- normalizePath("."); out_dir <- file.path(study, "step3", "design", "probes", "out")
drv <- normalizePath(file.path(study, "..", "driver_landscape_20261204_1610"))
ds <- utils::read.delim(file.path(study, "results/step1/analysis/all/datasets.tsv"), stringsAsFactors = FALSE)
tbd <- ds[ds$set == "TB-D", ]
rows <- list()
for (i in seq_len(nrow(tbd))) {
  id <- tbd$dataset_id[[i]]
  d <- readRDS(file.path(drv, "results/step1/datasets", paste0(id, ".rds")))
  x <- readRDS(file.path(study, "results/step1/fits/tbd_base/A0", paste0(id, ".rds")))
  st <- x$extract$states
  m <- st[st$major, c("karyotype", "count_t0", "count_t1", "expected_t0", "expected_t1", "relative_fitness")]
  depth0 <- sum(d$counts[, 1L]); n0 <- sum(st$count_t0); n1 <- sum(st$count_t1)
  f0 <- d$truth$frequency_t0[m$karyotype]; f0[is.na(f0)] <- 0
  u <- if (length(d$driver$chr)) d$driver$dir[[1L]] * (as.integer(vapply(strsplit(m$karyotype, ".", fixed = TRUE), `[`, "", d$driver$chr[[1L]])) - d$driver$ref[[1L]]) else NA
  rows[[i]] <- data.frame(dataset_id = id, timing = tbd$timing[[i]], role = tbd$role[[i]], effect = tbd$effect[[i]], test = tbd$test[[i]],
                          timepoint = tbd$timepoint_label[[i]], interval = tbd$interval[[i]], depth0 = depth0, n0 = n0, n1 = n1,
                          convergence = x$extract$convergence, history = x$extract$history, m, favoured = u >= 1,
                          true_freq_t0 = unname(f0), true_zeta = ifelse(f0 > 0, log(f0 * depth0), NA_real_),
                          fitted_zeta = log(m$expected_t0), stringsAsFactors = FALSE)
}
maj <- do.call(rbind, rows)
maj$unseen <- maj$count_t0 == 0
maj$prior_centre <- ifelse(maj$unseen, log(maj$count_t1 * maj$n0 / maj$n1), log(pmax(maj$count_t0, 1)))
maj$never_level <- log(maj$n0) + log(1e-5)
utils::write.table(maj, file.path(out_dir, "p1_majors.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
q <- function(x) paste(format(round(stats::quantile(x, c(0.05, 0.25, 0.5, 0.75, 0.95), na.rm = TRUE, names = FALSE), 2), nsmall = 2), collapse = " ")
cat("quantiles: 5% 25% 50% 75% 95%\n")
cat("\n== 1. Majors unseen at the first time point (count_t0 = 0), TB-D, A0 fits\n")
per <- do.call(rbind, lapply(split(maj, maj$dataset_id), function(s) data.frame(dataset_id = s$dataset_id[[1L]], timing = s$timing[[1L]], role = s$role[[1L]],
  n_major = nrow(s), n_unseen = sum(s$unseen), n_unseen_fav = sum(s$unseen & s$favoured %in% TRUE), n_low = sum(s$count_t0 %in% 1:2))))
for (ro in c("driver", "control")) for (ti in c("a", "b")) {
  s <- per[per$role == ro & per$timing == ti, ]
  cat(sprintf("%-7s %s n=%3d data sets | with an unseen major: %.2f | number of unseen majors: 0: %d, 1: %d, 2: %d, 3+: %d | majors per data set median %.0f | unseen share of majors %.2f\n",
              ro, ti, nrow(s), mean(s$n_unseen > 0), sum(s$n_unseen == 0), sum(s$n_unseen == 1), sum(s$n_unseen == 2), sum(s$n_unseen >= 3), stats::median(s$n_major), sum(s$n_unseen) / sum(s$n_major)))
}
cat("\n== 2. Unseen majors: truth at the first time point\n")
un <- maj[maj$unseen, ]
for (ro in c("driver", "control")) for (ti in c("a", "b")) {
  s <- un[un$role == ro & un$timing == ti, ]
  if (!nrow(s)) next
  cat(sprintf("%-7s %s n=%4d unseen majors | absent from the true population: %.2f | of the present: true log expected count: %s | fitted (A0): %s | prior centre now: %s | never-seen level: %s | t1 cells: %s\n",
              ro, ti, nrow(s), mean(s$true_freq_t0 == 0), q(s$true_zeta), q(s$fitted_zeta), q(s$prior_centre), q(s$never_level), q(s$count_t1)))
  cat(sprintf("            present ones: fitted - true: %s | share of present with true expected count >= 0.5: %.2f, >= 0.1: %.2f, < 0.01: %.2f\n",
              q(s$fitted_zeta - s$true_zeta), mean(exp(s$true_zeta) >= 0.5, na.rm = TRUE), mean(exp(s$true_zeta) >= 0.1, na.rm = TRUE), mean(exp(s$true_zeta) < 0.01, na.rm = TRUE)))
}
cat("\n   favoured unseen majors of driver data sets only:\n")
for (ti in c("a", "b")) { s <- un[un$role == "driver" & un$timing == ti & un$favoured %in% TRUE, ]
  cat(sprintf("   %s n=%4d | absent: %.2f | present: true log expected count %s | fitted %s\n", ti, nrow(s), mean(s$true_freq_t0 == 0), q(s$true_zeta), q(s$fitted_zeta))) }
cat("\n== 3. Majors seen at the first time point with 1 or 2 cells: fitted minus true log expected count\n")
lo <- maj[maj$count_t0 %in% 1:2, ]
for (ro in c("driver", "control")) for (ti in c("a", "b")) { s <- lo[lo$role == ro & lo$timing == ti, ]
  cat(sprintf("%-7s %s n=%4d | fitted - true: %s | fitted - log(count): %s | favoured only (n=%d): fitted - true %s\n", ro, ti, nrow(s), q(s$fitted_zeta - s$true_zeta), q(s$fitted_zeta - log(s$count_t0)),
              sum(s$favoured %in% TRUE), q((s$fitted_zeta - s$true_zeta)[s$favoured %in% TRUE]))) }
cat("\n== 4. All majors seen at the first time point with 3 or more cells: fitted minus true\n")
hi <- maj[maj$count_t0 >= 3, ]
for (ro in c("driver", "control")) for (ti in c("a", "b")) { s <- hi[hi$role == ro & hi$timing == ti, ]
  cat(sprintf("%-7s %s n=%4d | fitted - true: %s\n", ro, ti, nrow(s), q(s$fitted_zeta - s$true_zeta))) }

cat("\n== 5. B8: weight of the chosen history (exp(-objective) weights), stored B8 fits\n")
w <- list()
for (arr in c("tbd_var_A0/B8.A0", "tbd_var_A1/B8.A1", "tbo/B8.A0")) {
  files <- list.files(file.path(study, "results/step1/fits", arr), pattern = "[^v]\\.rds$", full.names = TRUE)
  files <- files[!grepl("\\.prov\\.rds$", files)]
  for (f in files) { x <- readRDS(f); hp <- x$extract$history_profile
    if (is.null(hp) || is.null(hp$weight)) next
    ok <- is.finite(hp$posterior_objective)
    w[[length(w) + 1L]] <- data.frame(array = arr, dataset_id = sub("\\.rds$", "", basename(f)), n_candidates = sum(ok), max_weight = max(hp$weight),
                                      second_gap = if (sum(ok) > 1) diff(sort(hp$posterior_objective[ok])[1:2]) else NA_real_) }
}
w <- do.call(rbind, w)
utils::write.table(w, file.path(out_dir, "p1_b8_weights.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
for (a in unique(w$array)) { s <- w[w$array == a, ]
  cat(sprintf("%-18s n=%3d | chosen history's weight: %s | share with weight > 0.99: %.3f, > 0.9: %.3f, < 0.6: %.3f | gap to the second candidate (nats): %s\n",
              a, nrow(s), q(s$max_weight), mean(s$max_weight > 0.99), mean(s$max_weight > 0.9), mean(s$max_weight < 0.6), q(s$second_gap))) }
