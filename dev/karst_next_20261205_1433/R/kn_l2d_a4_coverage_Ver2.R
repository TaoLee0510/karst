# L2D_A4_1.1 fix1: Ver2 of R/kn_l2d_a4_coverage.R (unchanged; sha256 c8d4d07cc2e6ba0d88b1983f90ade5958dd9e69f21958de925817e2d380389bb) after the review log/L2D_A4_1.1r.md:
#   (1) a completed forecast whose fit is not completed is a mismatch; (2) every text in a table has tabs and line ends replaced by one space; (3) the job prints whether   # L2D_A4_1.1 fix1
#   today's library hashes equal the expected ones. Changed lines are marked `L2D_A4_1.1 fix1`.
# kn_l2d_a4_coverage.R -- line L2d, Amendment 4 step 1.1: do package E's stored alfak forecasts (builds alfak-main and alfak-dev) cover the study's own landscapes?
# (PLAN_L2d_AMENDMENT_4_r4.md 2.6 last bullet, 2.11, 3.13; brief L2D_A4_1.1). It reads records and writes counts. It runs no engine, and it never opens a score file.
#
#   Rscript R/kn_l2d_a4_coverage.R --out DIR [--l2d-s4-root DIR] [--s1-dir DIR] [--run2-root DIR] [--lib-main DIR] [--lib-dev DIR]
#                                  [--hash-main H] [--hash-dev H] [--expect ROWS,DATASETS,LEFTOUT]
#
# Frame: tasks_l2d_s4_fc_u2.tsv of stage 4 (one row per (data set, arm); checked against its manifest), development rows through the split guard.
# Left out: development rows of stage 1's l2d_datasets.tsv with `kept` not TRUE. The kept ids of the same tables must be the frame's data sets.
# Re-used, not re-written: ids (kn_run2_fit_id, kn_run2_fc_id, kl2f_arm_key), readers (kl2f_read_task_table, kl2f_read_frame, kl2f_info), identity (a) kl1f_id_a,
# identity (b) kl2f_id_b, the build id kn_e2_build_id and the runner's hash function kn_run2_code_hashes.
# Writes only under --out and overwrites nothing. No table has a `split` column.
# Tables: a4_cov_rows.tsv, a4_cov_missing.tsv, a4_cov_counts.tsv, a4_cov_outcomes.tsv, a4_cov_leftout.tsv, a4_cov_leftout_reasons.tsv, a4_cov_hashes.tsv.
# Setup order of rule 1 (PLAN_Ver5 5): kn_boot_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read.

A4 <- list(
  builds = c("alfak-main", "alfak-dev"),
  # the library hashes of package E's submission records (read by the main session): alfak-main fits; alfak-dev fits and all forecasts
  hash_main = "c17c6175eecfd6066cef84d4dcd4477a7bb2ec72bf0903aa82302b932ba21fc8",
  hash_dev = "ed866bf49fa1c7b1788fdb64e02ef77032db19dc3ec64ffc4c856c6c931caf1b",
  early_prefix = "7d8f9bd3",                                   # one early alfak-main fit submission carries this hash
  s4_root = "results_hpc/l2d/l2d_s4_20261219", s1_dir = "results_hpc/l2d/l2d_20261217b",
  lib_main = "lib_alfak_main_4ad82b0", lib_dev = "lib_alfak_dev_f93b2d2",
  expect = c(rows = 4576L, datasets = 2828L, leftout = 142L),
  limit = 0.10,
  days = c("11", "26", "70"),
  cmp = c("cmp:runner_hash", "cmp:method_hash", "cmp:library_hash"),
  # columns of stage 1's table that may say why a data set was left out (by name only; numeric columns are dropped)
  reason_re = "(^|_)(reason|why|status)($|_)|^(drop|excl)",
  files = c("a4_cov_rows.tsv", "a4_cov_missing.tsv", "a4_cov_counts.tsv", "a4_cov_outcomes.tsv", "a4_cov_leftout.tsv", "a4_cov_leftout_reasons.tsv", "a4_cov_hashes.tsv")
)

a4_say <- function(...) cat(sprintf(...), "\n", sep = "")
a4_stop <- function(...) stop(sprintf(...), call. = FALSE)

a4_args <- function(a) {
  keys <- c("--out", "--l2d-s4-root", "--s1-dir", "--run2-root", "--lib-main", "--lib-dev", "--hash-main", "--hash-dev", "--expect")
  if (length(a) %% 2L != 0L || !all(a[seq(1L, max(1L, length(a)), by = 2L)] %in% keys)) a4_stop("usage: kn_l2d_a4_coverage.R --out DIR [%s VALUE ...]", paste(keys[-1L], collapse = "|"))
  opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
  e <- opt("--expect")
  list(out = opt("--out"), s4 = opt("--l2d-s4-root", A4$s4_root), s1 = opt("--s1-dir", A4$s1_dir), run2 = opt("--run2-root"),
       lib_main = opt("--lib-main", A4$lib_main), lib_dev = opt("--lib-dev", A4$lib_dev), hash_main = opt("--hash-main", A4$hash_main), hash_dev = opt("--hash-dev", A4$hash_dev),
       expect = if (is.null(e)) A4$expect else stats::setNames(as.integer(strsplit(e, ",", fixed = TRUE)[[1L]]), names(A4$expect)))
}

# ---- the builds: expected build id, the files of the library hash, today's code hashes -------------------------------------------

a4_build <- function(method, lib, study) {
  if (!dir.exists(file.path(lib, "alfakR"))) a4_stop("the library folder of %s holds no alfakR: %s", method, lib)
  old <- .libPaths(); on.exit(.libPaths(old))
  .libPaths(c(lib, old))
  if (!identical(normalizePath(dirname(system.file(package = "alfakR"))), normalizePath(lib))) a4_stop("alfakR of %s does not resolve to %s", method, lib)
  fit <- kn_e2_fit_plugin(method)
  h <- kn_run2_code_hashes(fit, "R/kn_e2_plugins.R", study)
  hf <- kn_run2_code_hashes(kn_e2_forecast_fit_plugin(method), "R/kn_e2_plugins.R", study)
  files <- do.call(rbind, lapply(fit$packages, function(p) {
    d <- system.file("DESCRIPTION", package = p); f <- c(d, system.file("R", paste0(p, ".rdb"), package = p)); f <- f[nzchar(f)]
    data.frame(file = paste0(p, "/", c("DESCRIPTION", paste0("R/", p, ".rdb"))[seq_along(f)]), sha256 = vapply(f, function(x) digest::digest(file = x, algo = "sha256"), ""),
               from = dirname(dirname(f[1L])), stringsAsFactors = FALSE)
  }))
  list(build_id = kn_e2_build_id("alfakR"), files = files, fit = h, forecast = hf)
}

# ---- readers -------------------------------------------------------------------------------------------------------------------

# A fit record of any method (the shape of kl2f_fit_info, which is karst only). `completed`: the result and a completed run record.
a4_fit_info <- function(root, method, rate_id, fit_id) {
  kn_run2_assert_guard()
  f <- kn_run2_out_file(root, list(kind = "fit", method = method, rate_id = rate_id, row_id = fit_id))
  rf <- paste0(f, ".run.tsv")
  run <- if (file.exists(rf)) kn_run2_read_record(rf) else NULL
  st <- kl2f_rv(run, "status")
  done <- file.exists(f) && !is.na(st)
  sha <- if (file.exists(f)) kn_run2_sha256(f) else NA_character_
  list(id = fit_id, file = f, run = run, status = st, completed = done, sha_now = sha, result_sha = kl2f_rv(run, "result_sha256"),
       rec = if (done) readRDS(f) else NULL)
}

# kl2f_info, with its defect (the record differs from its run record) returned instead of raised.
a4_fc_info <- function(root, method, rate_id, fc_id) {
  tryCatch(kl2f_info(root, method, rate_id, fc_id), kl2f_defect = function(e) e)
}

a4_score_present <- function(run2, method, rate_id, fc_id) file.exists(file.path(run2, "scores", method, rate_id, paste0(fc_id, "__score.rds")))   # existence only

# every text written to a table is one line without tabs (the runner's own cleaner; NA stays NA)   # L2D_A4_1.1 fix1
a4_clean <- function(x) { for (n in names(x)) if (is.character(x[[n]])) x[[n]] <- kn_run2_clean(x[[n]]); x }   # L2D_A4_1.1 fix1

# ---- one (data set, arm, build) ------------------------------------------------------------------------------------------------

a4_row <- function(p, method, build, k0, run2, hash_fit, hash_fc) {
  d <- p$dataset_id; rate <- p$rate_id; arm <- p$arm
  ak <- kl2f_arm_key(arm, rate, method)
  fit <- a4_fit_info(run2, method, rate, kn_run2_fit_id(d, method, ak, "default"))
  fc_id <- kn_run2_fc_id(d, method, ak, "none")
  fc <- a4_fc_info(run2, method, rate, fc_id)
  fc_bad <- inherits(fc, "kl2f_defect")
  fc_done <- fc_bad || kl1f_done(fc)
  bad <- character(0); note <- character(0)
  runs <- list()
  # 1. the fit record
  fit_status <- NA_character_; fit_map <- NA; build_ok <- NA; lib_ok <- NA; outside <- NA_integer_
  if (fit$completed) {
    r <- fit$rec; fit_status <- as.character(r$status); fit_map <- !is.null(r$map)
    if (!identical(fit$sha_now, fit$result_sha)) bad <- c(bad, "fit file differs from its run record's sha256")
    lib_ok <- identical(kl2f_rv(fit$run, "cmp:library_hash"), hash_fit) && identical(as.character(r$library_hash), hash_fit)
    if (!lib_ok) bad <- c(bad, "fit library_hash is not the build's")
    b <- r$extra$build$build_id
    if (!is.null(b)) { build_ok <- identical(as.character(b), build$build_id); if (!build_ok) bad <- c(bad, "fit build_id is not the build's") }
    else if (identical(fit_status, "ok")) { build_ok <- FALSE; bad <- c(bad, "fit has status ok and no build_id") }
    else note <- c(note, "recorded method error: no build_id in the record")
    if (fit_map) {
      o <- r$extra$map_outside_Rd
      outside <- if (is.null(o)) NA_integer_ else as.integer(o)
      if (!identical(outside, 0L)) bad <- c(bad, "map_outside_Rd is not 0")
    }
    runs$fit <- fit$run
  } else note <- c(note, if (file.exists(fit$file) || !is.null(fit$run)) "fit not completed (file without a completed run record, or the reverse)" else "no fit record")
  if (fc_done && !fit$completed) bad <- c(bad, "a: forecast completed, fit not completed")   # L2D_A4_1.1 fix1
  # 2. the forecast record
  days <- stats::setNames(rep(NA_character_, length(A4$days)), A4$days)
  run_status <- NA_character_
  if (fc_bad) bad <- c(bad, "forecast record differs from its run record's sha256")
  else if (fc_done) {
    days[] <- unname(fc$rec$status[A4$days]); run_status <- fc$status
    if (anyNA(days)) bad <- c(bad, "forecast status lacks a day")
    runs$forecast <- fc$run
  } else note <- c(note, if (file.exists(fc$file)) "forecast not completed (file without a completed run record)" else "no forecast record")
  # 3. and 4. identity (a) and (b): where both records are completed (a) needs the fit; (b) needs K0
  id_a <- NA; id_b <- NA; id_b_why <- "not evaluated"
  if (!fc_bad && fc_done) {
    if (fit$completed) {
      a <- kl1f_id_a(fc, list(id = fit$id, sha_now = fit$sha_now, result_sha = fit$result_sha))
      id_a <- a$ok; if (!a$ok) bad <- c(bad, a$reason)
    }
    if (inherits(k0, "kl2f_defect") || !kl1f_done(k0)) { bad <- c(bad, "K0 is not a completed record"); id_b_why <- "K0 is not a completed record" }
    else {
      b <- kl2f_id_b(fc$rec, k0$rec, d, kl2f_beta_row(arm, p$beta_own), fc$parent_sha, k0$parent_sha, NA_character_, T_done = FALSE)
      id_b <- b$ok; id_b_why <- if (is.na(b$ok)) "not comparable: one side has no engine run" else b$reason
      if (isFALSE(b$ok)) bad <- c(bad, paste("(b)", b$reason))
    }
  }
  need_fit <- !fit$completed
  need_fc <- need_fit || !fc_done
  state <- if (length(bad)) "mismatch" else if (need_fit) "missing_fit" else if (need_fc) "missing_forecast" else "ok"
  row <- data.frame(dataset_id = d, group = p$group, rate_id = rate, arm = arm, method = method, fit_completed = fit$completed, fit_status = fit_status, fit_map = fit_map,
                    fit_build_ok = build_ok, fit_library_ok = lib_ok, map_outside_Rd = outside, fc_completed = fc_done, fc_run_status = run_status,
                    fc_status_11 = days[["11"]], fc_status_26 = days[["26"]], fc_status_70 = days[["70"]], id_a = id_a, id_b = id_b, id_b_reason = id_b_why,
                    score_present = a4_score_present(run2, method, rate, fc_id), need_fit = need_fit, need_forecast = need_fc, state = state,
                    reason = paste(c(bad, note), collapse = "; "), stringsAsFactors = FALSE)
  list(row = row, runs = runs)
}

# ---- tables --------------------------------------------------------------------------------------------------------------------

a4_group_apply <- function(x, by, f) {
  key <- do.call(paste, c(x[by], sep = "\r"))
  out <- do.call(rbind, lapply(sort(unique(key), method = "radix"), function(k) { s <- x[key == k, , drop = FALSE]; cbind(s[1L, by, drop = FALSE], f(s)) }))
  rownames(out) <- NULL
  out
}
a4_counts <- function(rows) {
  f <- function(s) data.frame(rows = nrow(s), ok = sum(s$state == "ok"), missing_fit = sum(s$state == "missing_fit"), missing_forecast = sum(s$state == "missing_forecast"),
                              mismatch = sum(s$state == "mismatch"), need_run = sum(s$need_fit | s$need_forecast), share_missing = mean(s$need_fit | s$need_forecast),
                              id_b_not_comparable = sum(s$id_b_reason == "not comparable: one side has no engine run"), score_present = sum(s$score_present), stringsAsFactors = FALSE)
  all <- a4_group_apply(rows, "method", f)
  all <- cbind(all["method"], group = "all", rate_id = "all", arm = "all", all[setdiff(names(all), "method")])
  x <- rbind(all, a4_group_apply(rows, c("method", "group", "rate_id", "arm"), f))
  x$over_limit <- x$share_missing > A4$limit
  x
}
a4_outcomes <- function(rows) {
  rows$o_fit_status <- ifelse(is.na(rows$fit_status), "no completed fit", rows$fit_status)
  rows$o_map <- ifelse(is.na(rows$fit_map), "no completed fit", ifelse(rows$fit_map, "map", "no map"))
  rows$o_fc_run_status <- ifelse(is.na(rows$fc_run_status), "no readable forecast", rows$fc_run_status)
  for (d in A4$days) { v <- rows[[paste0("fc_status_", d)]]; rows[[paste0("o_fc_day_", d)]] <- ifelse(is.na(v), "no readable forecast", kl1f_status_class(ifelse(is.na(v), "", v))) }
  what <- c("fit_status", "map", "fc_run_status", paste0("fc_day_", A4$days))
  x <- do.call(rbind, lapply(what, function(w) data.frame(rows[, c("method", "group", "rate_id", "arm")], what = w, value = rows[[paste0("o_", w)]], stringsAsFactors = FALSE)))
  a4_group_apply(x, c("method", "group", "rate_id", "arm", "what", "value"), function(s) data.frame(n = nrow(s)))
}

# The rows left out of the frame, with the candidate reason columns (all text).
a4_leftout <- function(s1_dir) {
  want <- c("dataset_id", "split", "base_id", "group", "rate_id", "kept")
  out <- list(); reason_cols <- character(0)
  for (g in KL2F$groups) {
    f <- file.path(s1_dir, g, "l2d_datasets.tsv")
    if (!file.exists(f)) a4_stop("stage 1's table is missing: %s", f)
    kn_run2_assert_guard()
    hd <- strsplit(readLines(f, n = 1L, warn = FALSE), "\t", fixed = TRUE)[[1L]]
    rc <- setdiff(grep(A4$reason_re, hd, value = TRUE), want)
    cc <- rep("NULL", length(hd)); names(cc) <- hd; cc[c(want, rc)] <- "character"
    x <- kn_dev_rows(utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = cc, na.strings = "NA"))
    out[[g]] <- x[!(x$kept %in% c(TRUE, "TRUE")), , drop = FALSE]
    reason_cols <- union(reason_cols, rc)
  }
  x <- do.call(rbind, lapply(out, function(z) { for (c1 in setdiff(reason_cols, names(z))) z[[c1]] <- rep(NA_character_, nrow(z)); z[, c(want, reason_cols), drop = FALSE] }))
  rownames(x) <- NULL
  if (anyDuplicated(x$dataset_id)) a4_stop("stage 1 lists a left-out data set twice")
  # a column that holds numbers only is a measure, not a reason: it is not printed
  numeric_only <- vapply(reason_cols, function(c1) { v <- x[[c1]][!is.na(x[[c1]]) & nzchar(x[[c1]])]; length(v) > 0L && !anyNA(suppressWarnings(as.numeric(v))) }, NA)
  list(x = x, reason_cols = reason_cols[!numeric_only])
}

a4_leftout_row <- function(p, method, run2) {
  ak <- kl2f_arm_key(p$arm, p$rate_id, method)
  fit <- a4_fit_info(run2, method, p$rate_id, kn_run2_fit_id(p$dataset_id, method, ak, "default"))
  fc <- a4_fc_info(run2, method, p$rate_id, kn_run2_fc_id(p$dataset_id, method, ak, "none"))
  bad <- inherits(fc, "kl2f_defect")
  done <- !bad && kl1f_done(fc)
  list(row = data.frame(dataset_id = p$dataset_id, group = p$group, rate_id = p$rate_id, arm = p$arm, method = method, fit_completed = fit$completed,
                        fit_with_map = fit$completed && !is.null(fit$rec$map), fc_completed = bad || done, fc_engine_result = done && any(fc$rec$status == "ok"),
                        record_differs = bad || (fit$completed && !identical(fit$sha_now, fit$result_sha)), stringsAsFactors = FALSE),
       runs = list(fit = if (fit$completed) fit$run, forecast = if (done) fc$run))
}

a4_leftout_counts <- function(rows) {
  f <- function(s) data.frame(datasets = length(unique(s$dataset_id)), rows = nrow(s), fit_completed = sum(s$fit_completed), fit_with_map = sum(s$fit_with_map),
                              fc_completed = sum(s$fc_completed), fc_engine_result = sum(s$fc_engine_result), record_differs = sum(s$record_differs), stringsAsFactors = FALSE)
  all <- a4_group_apply(rows, c("method", "arm"), f)
  all <- cbind(all["method"], group = "all", rate_id = "all", all[setdiff(names(all), "method")])
  rbind(all, a4_group_apply(rows, c("method", "group", "rate_id", "arm"), f))
}

# ---- the run -------------------------------------------------------------------------------------------------------------------

a4_main <- function(argv) {
  A <- a4_args(argv)
  study <- Sys.getenv("KN_STUDY")
  abs_of <- function(f) if (grepl("^/", f)) f else file.path(study, f)
  if (is.null(A$out)) a4_stop("--out is required")
  out <- abs_of(A$out)
  have <- A4$files[file.exists(file.path(out, A4$files))]
  if (length(have)) a4_stop("refused: %s already holds %s (nothing is overwritten)", out, paste(have, collapse = ", "))
  s4 <- abs_of(A$s4); s1 <- abs_of(A$s1)
  run2 <- if (is.null(A$run2)) Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2")) else abs_of(A$run2)
  if (!dir.exists(run2)) a4_stop("package E's run2 folder is missing: %s", run2)

  # the frame: stage 4's u2 table, its sha256 as stage 4's manifest records it
  u2_file <- file.path(s4, "tables", KL2F$tables[["u2"]])
  mani <- kl2f_read_plain_tsv(file.path(s4, "tables", KL2F$manifest), c("role", "file", "sha256"))
  want_sha <- mani$sha256[mani$role == "output" & basename(mani$file) == KL2F$tables[["u2"]]]
  if (length(want_sha) != 1L || !identical(kn_run2_sha256(u2_file), want_sha)) a4_stop("the u2 table's sha256 is not the one of stage 4's manifest")
  u2 <- kl2f_read_task_table(u2_file)
  if (anyDuplicated(paste(u2$dataset_id, u2$arm))) a4_stop("the frame lists a (data set, arm) twice")
  if (nrow(u2) != A$expect[["rows"]] || length(unique(u2$dataset_id)) != A$expect[["datasets"]]) a4_stop("the frame has %d rows on %d data sets, expected %d on %d", nrow(u2), length(unique(u2$dataset_id)), A$expect[["rows"]], A$expect[["datasets"]])
  kept <- kl2f_read_frame(s1)
  if (!setequal(kept$dataset_id, u2$dataset_id)) a4_stop("stage 1's kept data sets (%d) are not the frame's data sets: %s is not the frame's stage-1 folder", nrow(kept), A$s1)
  lo <- a4_leftout(s1)
  if (nrow(lo$x) != A$expect[["leftout"]]) a4_stop("%d data sets are left out, expected %d", nrow(lo$x), A$expect[["leftout"]])
  if (length(intersect(lo$x$dataset_id, u2$dataset_id))) a4_stop("a left-out data set is in the frame")
  u2 <- u2[order(u2$dataset_id, u2$arm, method = "radix"), c("dataset_id", "group", "rate_id", "arm", "beta_own"), drop = FALSE]

  libs <- list(`alfak-main` = abs_of(A$lib_main), `alfak-dev` = abs_of(A$lib_dev))
  builds <- lapply(stats::setNames(A4$builds, A4$builds), function(m) a4_build(m, libs[[m]], study))
  hash_fit <- c(`alfak-main` = A$hash_main, `alfak-dev` = A$hash_dev)
  a4_say("coverage: %d frame rows on %d data sets; %d left out; run2 %s", nrow(u2), length(unique(u2$dataset_id)), nrow(lo$x), run2)

  hashes <- new.env(hash = TRUE); n_early <- 0L
  count_runs <- function(scope, method, runs) for (kind in names(runs)) if (!is.null(runs[[kind]])) for (it in A4$cmp) {
    v <- kl2f_rv(runs[[kind]], it)
    if (it == "cmp:library_hash" && !is.na(v) && startsWith(v, A4$early_prefix)) n_early <<- n_early + 1L
    key <- paste(scope, method, kind, it, v, sep = "\t"); assign(key, get0(key, envir = hashes, ifnotfound = 0L) + 1L, envir = hashes)
  }

  rows <- vector("list", 2L * nrow(u2)); n <- 0L
  for (i in seq_len(nrow(u2))) {
    p <- u2[i, ]
    k0 <- a4_fc_info(run2, "karst", p$rate_id, kl2f_e_fc_id(p$dataset_id, p$arm, p$rate_id, "K0"))
    for (m in A4$builds) {
      r <- a4_row(p, m, builds[[m]], k0, run2, hash_fit[[m]], A$hash_dev)
      n <- n + 1L; rows[[n]] <- r$row
      count_runs("frame", m, r$runs)
    }
    if (i %% 500L == 0L) a4_say("frame rows done: %d of %d", i, nrow(u2))
  }
  rows <- a4_clean(do.call(rbind, rows))   # L2D_A4_1.1 fix1

  lp <- do.call(rbind, lapply(seq_len(nrow(lo$x)), function(i) data.frame(dataset_id = lo$x$dataset_id[i], group = lo$x$group[i], rate_id = lo$x$rate_id[i], arm = kl2f_arms_of(lo$x$rate_id[i]), stringsAsFactors = FALSE)))
  lrows <- list()
  if (!is.null(lp)) for (i in seq_len(nrow(lp))) for (m in A4$builds) {
    r <- a4_leftout_row(lp[i, ], m, run2); lrows[[length(lrows) + 1L]] <- r$row
    count_runs("leftout", m, r$runs)
  }
  lrows <- do.call(rbind, lrows)
  reasons <- do.call(rbind, lapply(lo$reason_cols, function(c1) a4_group_apply(data.frame(column = c1, value = ifelse(is.na(lo$x[[c1]]), "NA", gsub("[\t\r\n]+", " ", lo$x[[c1]])), group = lo$x$group, rate_id = lo$x$rate_id, stringsAsFactors = FALSE),
                                                                              c("column", "value", "group", "rate_id"), function(s) data.frame(datasets = nrow(s)))))
  if (is.null(reasons)) reasons <- data.frame(column = "no reason column found by name in stage 1's table", value = "NA", a4_group_apply(lo$x, c("group", "rate_id"), function(s) data.frame(datasets = nrow(s))), stringsAsFactors = FALSE)

  # item 6: the cmp: items of the run records, today's code hashes, the files of the library hashes
  keys <- sort(ls(hashes), method = "radix")
  h <- do.call(rbind, lapply(keys, function(k) { p <- strsplit(k, "\t", fixed = TRUE)[[1L]]
    data.frame(scope = p[1L], build = p[2L], kind = p[3L], item = p[4L], value = p[5L], n = get(k, envir = hashes), stringsAsFactors = FALSE) }))
  today <- do.call(rbind, lapply(A4$builds, function(m) do.call(rbind, lapply(c("fit", "forecast"), function(k) {
    z <- builds[[m]][[k]]
    # forecasts of both builds ran with the alfak-dev library: today's forecast library hash is taken from it
    if (k == "forecast") z$library <- builds[["alfak-dev"]][[k]]$library
    data.frame(scope = "today", build = m, kind = k, item = A4$cmp, value = c(z$runner, z$method, z$library), n = NA_integer_, stringsAsFactors = FALSE) }))))
  files <- do.call(rbind, lapply(A4$builds, function(m) { z <- builds[[m]]$files
    data.frame(scope = "library_file", build = m, kind = "fit", item = z$file, value = z$sha256, n = NA_integer_, stringsAsFactors = FALSE) }))
  h <- rbind(h, today, files)
  h$expected <- NA
  for (i in which(h$item == "cmp:library_hash")) h$expected[i] <- identical(h$value[i], if (h$kind[i] == "fit") hash_fit[[h$build[i]]] else A$hash_dev)
  for (i in which(h$item %in% c("cmp:runner_hash", "cmp:method_hash") & h$scope != "today")) h$expected[i] <- identical(h$value[i], h$value[h$scope == "today" & h$build == h$build[i] & h$kind == h$kind[i] & h$item == h$item[i]])

  miss <- rows[rows$need_fit | rows$need_forecast, c("dataset_id", "group", "rate_id", "arm", "method", "need_fit", "need_forecast"), drop = FALSE]
  counts <- a4_counts(rows)
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  tabs <- list(rows, miss, counts, a4_outcomes(rows), a4_leftout_counts(lrows), reasons, h)
  for (i in seq_along(tabs)) kn_run2_write_tsv(a4_clean(tabs[[i]]), file.path(out, A4$files[i]))   # L2D_A4_1.1 fix1

  for (i in which(counts$group == "all")) a4_say("%s: %d rows; ok %d, missing_fit %d, missing_forecast %d, mismatch %d; share to run %.4f (limit %.2f: %s); (b) not comparable %d; score files present %d",
    counts$method[i], counts$rows[i], counts$ok[i], counts$missing_fit[i], counts$missing_forecast[i], counts$mismatch[i], counts$share_missing[i], A4$limit, if (counts$over_limit[i]) "OVER" else "within",
    counts$id_b_not_comparable[i], counts$score_present[i])
  a4_say("run records with library hash %s...: %d", A4$early_prefix, n_early)
  a4_say("run record hashes (frame) that are not the expected or today's value: %d distinct", sum(h$expected %in% FALSE & h$scope == "frame"))
  for (i in which(h$scope == "today" & h$item == "cmp:library_hash")) a4_say("today's library hash of %s (%s) equals the expected one: %s", h$build[i], h$kind[i], if (h$expected[i]) "yes" else "NO")   # L2D_A4_1.1 fix1
  a4_say("reason column(s) of the left-out data sets: %s", if (length(lo$reason_cols)) paste(lo$reason_cols, collapse = ", ") else "none found by name")
  a4_say("tables written under %s", out)
  invisible(0L)
}

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_a4_coverage_Ver2.R")) {   # L2D_A4_1.1 fix1
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_e2_fit.R", "kn_e2_forecast.R",
                "kn_l2d_fc_lib_Ver2.R", "kn_l2d_fc_units_Ver3.R", "kn_l2d_fc_make_tasks_Ver2.R"))
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    argv <- commandArgs(trailingOnly = TRUE)
    kn_guard_install(sealed = file.path(Sys.getenv("KN_STUDY"), "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
    kn_split_guard_start()                                                             # (3) the guard, LAST
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    st <- tryCatch(a4_main(argv), error = function(e) e)
    if (inherits(st, "error")) {
      code <- if (inherits(st, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else 1L
      message("kn_l2d_a4_coverage_Ver2: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(st))   # L2D_A4_1.1 fix1
      quit(status = code)
    }
    quit(status = st)
  }
})
