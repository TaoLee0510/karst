# kn_ua_det_checks.R -- checks V1 and V2 of DET (design/D_UA_STAGE2A_r3.md 5.4). A new file of line UA, step 2A.2 part A. No truth is read; no score is made.
# Ver2 (finding R1 of log/UA_2A.3_audit_A.md): V2 refuses unless all DET records carry one det_lib_sha256, that of V1's summary, and all ABM records one engine build. So V1 comes first.
#
#   Rscript R/kn_ua_det_checks_Ver2.R --v1            toy maps on alfakR:::run_karyotype_abm against DET (R_LIBS: lib_alfak_dev_f93b2d2 and a karst library)
#   Rscript R/kn_ua_det_checks_Ver2.R --v2 TABLE      the 40 timing data sets, maps K0 and K0m, from stored records. TABLE: dataset_id, split, rate_id, k_root, k_id, k_sha
#   Environment: KN_UA_S2A_OUT = <study>/results_hpc/ua/ua_s2a_<date> (the only write root). Writes det_checks/V1/ and det_checks/V2/; a written table is never overwritten.

# ---- V1: the rules ----------------------------------------------------------------------------------------------------------------------------

# Toy maps: values per day, start in cells (0 = on the map without a cell), beta, number of steps.
kua2_v1_toys <- function() {
  toy <- function(name, beta, steps, ...) {
    x <- list(...)
    d <- data.frame(k = names(x), f = vapply(x, function(z) z[1L], 0), x0 = vapply(x, function(z) z[2L], 0), stringsAsFactors = FALSE, row.names = NULL)
    list(name = name, beta = beta, steps = steps, nodes = d)
  }
  list(
    # a value of 0 and a negative one; a karyotype that starts with 0 cells; two errors in one chromosome that cancel (beta 0.2, 2 copies); neighbours off the map; 7.7: nothing arrives (equal counts)
    toy("zero_negative", 0.2, 1L, `2.2` = c(0.62, 2311), `3.2` = c(0, 1187), `1.2` = c(-0.35, 1043), `2.3` = c(0.41, 0), `7.7` = c(0, 1009)),
    # a dividing parent with a chromosome at one copy; a karyotype two steps from another (1.2 and 3.2)
    toy("one_copy", 0.002, 1L, `1.2` = c(0.47, 1500), `2.2` = c(0.33, 2311), `3.2` = c(0.58, 1003), `1.3` = c(0.12, 0)),
    toy("three_chromosomes", 0.2, 1L, `2.2.2` = c(0.71, 1777), `3.2.2` = c(0.28, 0), `2.3.1` = c(0.55, 1201), `1.2.2` = c(0.09, 1013), `2.2.3` = c(-0.1, 0)),
    toy("twenty_high", 0.2, 20L, `2.2` = c(0.5, 1207), `3.2` = c(0.21, 1000), `2.3` = c(-0.1, 0), `3.3` = c(0.44, 0), `4.2` = c(0, 0)),
    toy("twenty_low", 0.002, 20L, `2.2` = c(0.45, 3011), `3.2` = c(0.2, 1004), `1.2` = c(0.31, 0), `2.1` = c(-0.2, 0)))
}

# The engine: counts after `steps` steps, no culling (maximum population 0 = none). `abm`: the engine's run_karyotype_abm.
kua2_v1_engine <- function(toy, seed, dt = KUA2$dt, abm = alfakR:::run_karyotype_abm) {
  n <- toy$nodes
  start <- stats::setNames(as.list(n$x0), n$k)[n$x0 > 0]
  # the last two arguments as predict_evo() passes them: the wrapper's own default matrix(0, 0) is an error in R
  res <- abm(start, stats::setNames(as.list(n$f), n$k), toy$beta, dt, toy$steps, 0, 1, toy$steps, seed, grf_centroids = matrix(numeric(0), nrow = 0, ncol = 0), grf_lambda = NA_real_)
  got <- res[[as.character(toy$steps)]]
  out <- stats::setNames(numeric(nrow(n)), n$k)
  out[names(got)] <- as.numeric(got)
  out
}
# DET: expected cells after `steps` steps.
kua2_v1_det <- function(det, pij, toy, dt = KUA2$dt) {
  n <- toy$nodes
  Q <- kua2_det_kernel(det, n$k, toy$beta, pij)
  run <- kua2_det_steps(det, Q, n$f, n$x0, toy$steps, dt = dt)
  stats::setNames(run$x[, 1L] * exp(run$log_scale[1L]), n$k)
}
kua2_v1_sim <- function(toy, seeds, engine = kua2_v1_engine) do.call(rbind, lapply(seeds, function(s) engine(toy, s)))

# One toy: within 3 standard errors; where every seed gives the same count, equal to it within 1e-9 relative.
kua2_v1_judge <- function(counts, det) {
  k <- names(det)
  if (!identical(colnames(counts), k)) kua2_defect("the simulation and DET are on other karyotypes")
  n <- nrow(counts)
  mean <- colMeans(counts)
  sd <- apply(counts, 2L, stats::sd)
  constant <- apply(counts, 2L, function(v) all(v == v[1L]))
  se <- sd / sqrt(n)
  pass <- ifelse(constant, abs(det - mean) <= 1e-9 * abs(mean), abs(det - mean) <= 3 * se)
  data.frame(k = k, mean = mean, se = se, det = unname(det), constant = constant, pass = unname(pass), stringsAsFactors = FALSE, row.names = NULL)
}
# All toys: first run of n1 seeds; a toy with a count outside is run once more with n2 new seeds and fails if any count of it is outside again.
kua2_v1_run <- function(toys, det_fun, engine = kua2_v1_engine, n1 = 2000L, n2 = 8000L) {
  rows <- list(); sum_rows <- list()
  for (t in toys) {
    det <- det_fun(t)
    first <- kua2_v1_judge(kua2_v1_sim(t, seq_len(n1), engine), det)
    rows[[length(rows) + 1L]] <- cbind(toy = t$name, run = 1L, seeds = n1, first, stringsAsFactors = FALSE)
    pass <- all(first$pass); second <- NA
    if (!pass) {
      again <- kua2_v1_judge(kua2_v1_sim(t, n1 + seq_len(n2), engine), det)
      rows[[length(rows) + 1L]] <- cbind(toy = t$name, run = 2L, seeds = n2, again, stringsAsFactors = FALSE)
      second <- pass <- all(again$pass)
    }
    sum_rows[[length(sum_rows) + 1L]] <- data.frame(toy = t$name, beta = t$beta, steps = t$steps, karyotypes = nrow(t$nodes), outside_first = sum(!first$pass), rerun = !is.na(second),
                                                   pass = pass, stringsAsFactors = FALSE)
  }
  list(counts = do.call(rbind, rows), summary = do.call(rbind, sum_rows))
}

# ---- V2: how well DET stands in for a mean of ABM runs ------------------------------------------------------------------------------------------

# Total variation of two share vectors named by karyotype.
kua2_tv <- function(a, b) {
  k <- union(names(a), names(b))
  0.5 * sum(abs(kn_e2_on(a, k) - kn_e2_on(b, k)))
}
# One data set and map: the 20-run record and the DET record. Per day: TV(mean of the first 5 runs, DET) and TV(mean of all 20, DET); NA where one of them does not exist.
kua2_v2_days <- function(abm20, det, horizons = c(11, 26, 70)) {
  if (!identical(as.character(abm20$dataset_id), as.character(det$dataset_id)) || !identical(abm20$ua_arm, det$ua_arm)) kua2_defect("V2: the two records are not of one data set and map")
  if (!identical(abm20$ua_engine, "abm20") || !identical(det$ua_engine, "det")) kua2_defect("V2: the records are not of 20 ABM runs and DET")
  one <- function(h) {
    hz <- as.character(h)
    q5 <- q20 <- NULL
    if (!is.null(abm20$replicates)) {
      if (length(abm20$replicates) != 20L) kua2_defect("V2: the 20-run record does not hold 20 runs")
      q5 <- kn_e2_replicate_mean(lapply(abm20$replicates[1:5], function(r) r[[hz]]))
      q20 <- kn_e2_replicate_mean(lapply(abm20$replicates, function(r) r[[hz]]))
      if (!identical(q20, abm20$q[[hz]])) kua2_defect("V2: the record's q is not the mean of its 20 runs")
    }
    qd <- det$q[[hz]]
    ok <- !is.null(q5) && !is.null(q20) && !is.null(qd)
    data.frame(horizon = h, tv5 = if (ok) kua2_tv(q5, qd) else NA_real_, tv20 = if (ok) kua2_tv(q20, qd) else NA_real_)
  }
  d <- do.call(rbind, lapply(horizons, one))
  d$ratio <- ifelse(d$tv5 > 0, d$tv20 / d$tv5, NA_real_)
  cbind(dataset_id = abm20$dataset_id, map = abm20$ua_arm, d, stringsAsFactors = FALSE)
}
# The table of spec 5.4. `held`: number of data sets in which TV(q20, DET) < TV(q5, DET), each averaged over the three days; `ratios`: the three median ratios. Any data set without a
# value on a day (or with TV(q5, DET) = 0) leaves the outcome open: the spec gives no rule for it.
kua2_v2_outcome <- function(held, n_complete, ratios, n_need = 40L, line = 30L) {
  if (n_complete != n_need || any(!is.finite(ratios))) return("not determined: a data set lacks a value")
  top <- max(ratios)
  if (top > 0.8) return("not passed: the code is searched for an error")
  if (held < line) return("not passed: no evidence of an error in the code")
  if (top <= 0.65) return("passed")
  "passed once the cause is explained in writing"
}
# `days`: rows of kua2_v2_days() of all data sets. One row per map.
kua2_v2_summary <- function(days, n_need = 40L, line = 30L) {
  maps <- unique(days$map)
  ds_rows <- list(); out <- list()
  for (m in maps) {
    d <- days[days$map == m, , drop = FALSE]
    ids <- unique(d$dataset_id)
    if (length(ids) != n_need || nrow(d) != 3L * n_need) kua2_defect(sprintf("V2 takes %d data sets with three days each; map %s has %d data sets and %d rows", n_need, m, length(ids), nrow(d)))
    per <- do.call(rbind, lapply(ids, function(i) {
      x <- d[d$dataset_id == i, , drop = FALSE]
      data.frame(dataset_id = i, map = m, mean_tv5 = mean(x$tv5), mean_tv20 = mean(x$tv20), closer = mean(x$tv20) < mean(x$tv5), stringsAsFactors = FALSE)
    }))
    ds_rows[[m]] <- per
    hz <- sort(unique(d$horizon))
    ratio <- vapply(hz, function(h) stats::median(d$ratio[d$horizon == h]), 0)
    closer_day <- vapply(hz, function(h) sum(d$tv20[d$horizon == h] < d$tv5[d$horizon == h], na.rm = TRUE), 0L)
    n_complete <- sum(vapply(ids, function(i) all(is.finite(d$ratio[d$dataset_id == i])), NA))
    held <- sum(per$closer, na.rm = TRUE)
    s <- data.frame(map = m, n_data_sets = length(ids), n_complete = n_complete, n_closer = held, line = line, line_held = if (n_complete == n_need) held >= line else NA, stringsAsFactors = FALSE)
    for (j in seq_along(hz)) { s[[paste0("median_ratio_day", hz[j])]] <- ratio[j]; s[[paste0("n_closer_day", hz[j])]] <- closer_day[j] }
    s$largest_median_ratio <- if (all(is.finite(ratio))) max(ratio) else NA_real_
    s$outcome <- kua2_v2_outcome(held, n_complete, ratio, n_need, line)
    out[[m]] <- s
  }
  list(datasets = do.call(rbind, ds_rows), summary = do.call(rbind, out))
}

# ---- the script -------------------------------------------------------------------------------------------------------------------------------

kua2_write_new <- function(x, f, root) {
  kua2_assert_out(f, root)
  if (file.exists(f)) kua2_defect(paste("a written table is not overwritten:", f))
  dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
  kn_run2_write_tsv(x, f)
}

kua2_v1_task <- function(study, root, det_dir = file.path(study, "build", "ua_det"), n1 = 2000L, n2 = 8000L) {
  dir <- file.path(root, "det_checks", "V1")
  kua2_need(c(`DET library manifest` = kua2_det_paths(det_dir)[["man"]], `DET source` = file.path(study, "src", "kn_ua_det.cpp")))
  if (file.exists(file.path(dir, "v1_summary.tsv"))) kua2_defect("V1 is already written; it is not run again")
  det <- kua2_det_load(det_dir, file.path(study, "src", "kn_ua_det.cpp"))
  r <- kua2_v1_run(kua2_v1_toys(), function(t) kua2_v1_det(det, kua2_pij(), t), n1 = n1, n2 = n2)
  r$summary$engine_build <- kn_e2_build_id("alfakR"); r$summary$det_lib_sha256 <- det$lib_sha256
  kua2_write_new(r$counts, file.path(dir, "v1_counts.tsv"), root)
  kua2_write_new(r$summary, file.path(dir, "v1_summary.tsv"), root)
  cat(sprintf("V1: %d of %d toys pass%s\n", sum(r$summary$pass), nrow(r$summary), if (all(r$summary$pass)) "" else paste0("; failing: ", paste(r$summary$toy[!r$summary$pass], collapse = ", "))))
  invisible(all(r$summary$pass))
}

kua2_v2_task <- function(study, root, table_file, n_need = 40L, line = 30L) {
  table_file <- kl2g_abs(table_file, study)
  kua2_need(c(`V2 table` = table_file))
  tab <- kl2g_read_table(table_file)
  want <- c("dataset_id", "rate_id", "k_root", "k_id", "k_sha")
  if (!all(want %in% names(tab))) kua2_defect("the V2 table lacks a column")
  ds <- unique(tab[, want])
  if (nrow(ds) != n_need || anyDuplicated(ds$dataset_id)) kua2_defect(sprintf("V2 takes %d data sets, one K0 record each; the table has %d", n_need, nrow(ds)))
  dir <- file.path(root, "det_checks", "V2")
  if (file.exists(file.path(dir, "v2_summary.tsv"))) kua2_defect("V2 is already written; it is not run again")
  # every input of every data set must be there before the first record is read
  files <- character(0)
  for (i in seq_len(nrow(ds))) {
    r <- ds[i, ]
    for (a in c("K0", "K0m")) for (e in c("abm20", "det")) files[[paste(r$dataset_id, a, e)]] <- kua2_fc_file(root, a, e, r$rate_id, r$dataset_id)
    files[[paste(r$dataset_id, "stored K0")]] <- kua2_record_file(study, r$k_root, "forecast", "karst", r$rate_id, r$k_id)
  }
  v1f <- file.path(root, "det_checks", "V1", "v1_summary.tsv")
  kua2_need(c(kua2_with_run(files), `V1 summary` = v1f))
  v1 <- kl2g_read_plain(v1f)
  v1lib <- if ("det_lib_sha256" %in% names(v1)) unique(as.character(v1$det_lib_sha256)) else character(0)
  if (length(v1lib) != 1L || is.na(v1lib)) kua2_defect("the V1 summary names no single DET library")
  det_seen <- character(0); abm_seen <- character(0)
  days <- list()
  for (i in seq_len(nrow(ds))) {
    r <- ds[i, ]
    K <- kl2g_read_record(r$k_root, study, "karst", r$rate_id, r$k_id, r$dataset_id, r$k_sha)$rec
    for (a in c("K0", "K0m")) {
      x20 <- kua2_read_done(kua2_fc_file(root, a, "abm20", r$rate_id, r$dataset_id))$rec
      xd <- kua2_read_done(kua2_fc_file(root, a, "det", r$rate_id, r$dataset_id))$rec
      det_seen <- union(det_seen, as.character(xd$engine$build$det_lib_sha256))
      abm_seen <- union(abm_seen, as.character(x20$engine$build$build_id))
      if (a == "K0" && !is.null(K$replicates) && !identical(x20$replicates[seq_along(K$replicates)], K$replicates))
        kua2_defect(paste(r$dataset_id, ": the first five of the 20 runs of K0 are not the stored record"))
      f5 <- kua2_fc_file(root, a, "abm5", r$rate_id, r$dataset_id)
      if (a == "K0m" && file.exists(f5)) {
        x5 <- kua2_read_done(f5)$rec
        abm_seen <- union(abm_seen, as.character(x5$engine$build$build_id))
        if (!is.null(x5$replicates) && !identical(x20$replicates[1:5], x5$replicates)) kua2_defect(paste(r$dataset_id, ": the first five of the 20 runs of K0m are not the 5-run record"))
      }
      days[[length(days) + 1L]] <- kua2_v2_days(x20, xd)
    }
  }
  if (length(det_seen) && !identical(det_seen, v1lib)) kua2_defect("V2: the DET records were not all made with the DET library that V1 judged")
  if (length(abm_seen) > 1L) kua2_defect("V2: the ABM records were made with more than one engine build")
  days <- do.call(rbind, days)
  s <- kua2_v2_summary(days, n_need, line)
  kua2_write_new(days, file.path(dir, "v2_days.tsv"), root)
  kua2_write_new(s$datasets, file.path(dir, "v2_datasets.tsv"), root)
  kua2_write_new(s$summary, file.path(dir, "v2_summary.tsv"), root)
  for (i in seq_len(nrow(s$summary))) cat(sprintf("V2 %s: closer in %d of %d, %s\n", s$summary$map[i], s$summary$n_closer[i], s$summary$n_data_sets[i], s$summary$outcome[i]))
  invisible(s)
}

if (identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_ua_det_checks_Ver2.R")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  suppressPackageStartupMessages(library(digest))
  for (f in c("kn_ua_s1_io.R", "kn_ua_s2a_lib.R")) source(file.path(KN_STUDY, "R", f))
  kua2_source(KN_STUDY, "fc")
  source(file.path(KN_STUDY, "R", "kn_ua_det.R"))
  args <- commandArgs(trailingOnly = TRUE)
  mode <- if (identical(args, "--v1")) "v1" else if (length(args) == 2L && args[[1L]] == "--v2") "v2" else stop("usage: kn_ua_det_checks_Ver2.R --v1 | --v2 TABLE", call. = FALSE)
  for (p in c("karst", "alfakR")) suppressPackageStartupMessages(loadNamespace(p))
  r <- tryCatch({
    root <- kua2_out_root(KN_STUDY, Sys.getenv("KN_UA_S2A_OUT", ""))
    kua2_guard_on(KN_STUDY); kn_split_guard_start()          # the split guard is the last setup step
    if (mode == "v1") kua2_v1_task(KN_STUDY, root) else kua2_v2_task(KN_STUDY, root, args[[2L]])
  }, error = function(e) e)
  if (inherits(r, "error")) {
    code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else
            if (grepl(KR2$resource_error, conditionMessage(r), ignore.case = TRUE)) KR2$exit_memory else
            if (!is.null(r$exit)) r$exit else 1L
    message("kn_ua_det_checks: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
    quit(status = code)
  }
  if (mode == "v1" && !isTRUE(r)) quit(status = 1L)
}
