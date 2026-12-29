# Ver4 of R/kn_ua_m2_check_Ver3.R (sha256 15b6831ac9cfe321fb68c4672321a673cfabc21b067471e351659951adb3998c): repair after the technical stop of check C3 (spec r4, part 6), by the main session of line UA.
# kn_ua_m2_check_Ver4.R -- line UA, module M2: checks C1 to C6 of spec part 6, before the opening. A new file of UA_M2.3D. C7 is the tests in R/tests.
#
#   Rscript R/kn_ua_m2_check_Ver4.R C1|C2|C3|C4|C5|C6 --root ROOT [--tag uN]
#
# C1: ROOT of the test label; the others: ROOT of the main label. Each writes ROOT/checks/<check>.tsv (check, item, set, rate, n, n_bad, state, code_list) and prints states and counts only:
# no value of any reading is printed or written, neither of the default trend nor of the new form.

kum_check_row <- function(check, item, set, rate, n, n_bad, state = if (n_bad == 0L) "PASS" else "FAIL")
  data.frame(check = check, item = item, set = set, rate = rate, n = as.integer(n), n_bad = as.integer(n_bad), state = state, stringsAsFactors = FALSE)

kum_check_write <- function(study, root, check, rows) {
  rows <- do.call(rbind, rows)
  rows$code_list <- kum_code_check(study)
  f <- file.path(root, "checks", paste0(check, ".tsv"))
  kua2_assert_out(f, root)
  dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
  kn_run2_write_tsv(rows, f)
  print(rows[, c("check", "item", "set", "rate", "n", "n_bad", "state")], row.names = FALSE)
  cat(sprintf("%s: %s (%d rows, %d not passed)\n", check, if (all(rows$state == "PASS")) "PASS" else "FAIL", nrow(rows), sum(rows$state != "PASS")))
  invisible(rows)
}

# A completed record, or NULL.
kum_done <- function(f) if (file.exists(f) && file.exists(paste0(f, ".run.tsv"))) kua2_read_done(f)$rec else NULL

# The data sets of a label's forecast: one row per data set and rate with the place of its records.
kum_units_rows_of <- function(root) {
  u <- kub22_table(root, kub22_units_table("main"))
  do.call(rbind, lapply(c("true", "default"), function(r) data.frame(dataset_id = u$dataset_id, rate_id = u$rate_id, set = u$pilot_set, rate = r, stringsAsFactors = FALSE)))
}
kum_bundle_of <- function(root, rate, rate_id, d) if (rate == "true") kua2_bundle_file(root, rate_id, d) else kua22_bundle_file(root, root, "default", rate_id, d)
kum_fc_of <- function(root, arm, rate, rate_id, d) kua22_fc_file(root, arm, "abm5", rate_id, d, rate)

# ---- C1: the new driver with the default fit gives the stored route-2 bundle and forecast --------------------------------------------------------------

# Bit for bit: the bundle's values and nodes (and its draws), the forecast's digest.
kum_bundle_digest <- function(b) list(nodes = b$nodes, F = b$F, L = b$L, parent = b$parent, times = b$times, trend = b$trend, observed_level = b$observed_level, beta = b$beta,
                                      birth_rate = b$birth_rate, floor_hits = b$floor_hits, draw_seed = b$draw_seed, outcome = if (is.null(b$nodes)) b$outcome else "")
kum_fc_digest <- function(r) digest::digest(list(map = r$map, x0 = r$x0, start_share = r$start_share, q = r$q, status = r$status, replicates = r$replicates, seeds = r$seeds,
                                                 beta_forecast = r$beta_forecast, engine_build = r$engine$build$build_id), algo = "sha256")

kum_check_c1 <- function(study, root, n = KUM$c1_total) {
  x <- kum_units_rows_of(root)
  stored <- kum_stored_table(root)
  rows <- list()
  rows[[1L]] <- kum_check_row("C1", "data sets of the check", "all", "-", length(unique(x$dataset_id)), abs(length(unique(x$dataset_id)) - as.integer(n)))
  for (i in seq_len(nrow(x))) {
    d <- x$dataset_id[i]; rate <- x$rate[i]; rid <- x$rate_id[i]
    s <- stored[stored$dataset_id == d & stored$ua_fit == rate, , drop = FALSE]
    of <- function(kind) { y <- s[s$kind == kind, , drop = FALSE]; if (nrow(y) != 1L) return(NULL); f <- file.path(study, y$file); z <- kua2_read_done(f); if (!identical(z$sha, y$sha256)) kum_stop(paste("a stored record changed:", d)); z$rec }
    new_b <- kum_done(kum_bundle_of(root, rate, rid, d)); old_b <- of("bundle")
    bad_b <- is.null(new_b) || is.null(old_b) || !identical(kum_bundle_digest(new_b), kum_bundle_digest(old_b))
    rows[[length(rows) + 1L]] <- kum_check_row("C1", "bundle bit for bit", paste(x$set[i], d), rate, 1L, as.integer(bad_b))
    new_f <- kum_done(kum_fc_of(root, KUM$arm, rate, rid, d)); old_f <- of("fc")
    bad_f <- is.null(new_f) || is.null(old_f) || !identical(kum_fc_digest(new_f), kum_fc_digest(old_f))
    rows[[length(rows) + 1L]] <- kum_check_row("C1", "forecast digest", paste(x$set[i], d), rate, 1L, as.integer(bad_f))
  }
  kum_check_write(study, root, "C1", rows)
}

# ---- C2: every G3 bundle passes the checks of kua2_bundle() (check (a) on the names of the map) -----------------------------------------------------

kum_check_c2 <- function(study, root) {
  x <- kum_units_rows_of(root)
  x$state <- vapply(seq_len(nrow(x)), function(i) {
    b <- kum_done(kum_bundle_of(root, x$rate[i], x$rate_id[i], x$dataset_id[i]))
    if (is.null(b)) return("missing")
    if (!identical(b$form, "G3")) return("not a G3 bundle")
    if (is.null(b$nodes)) return("outcome")
    ck <- b$checks
    if (!("a_map_names" %in% ck$check) || any(ck$pass %in% FALSE)) "check failed" else "ok"
  }, "")
  rows <- list()
  for (s in KUM$sets) for (r in c("true", "default")) {
    y <- x[x$set == s & x$rate == r, , drop = FALSE]
    if (!nrow(y)) next
    rows[[length(rows) + 1L]] <- kum_check_row("C2", "bundles with every check passed", s, r, nrow(y), sum(!(y$state %in% c("ok", "outcome"))))
    rows[[length(rows) + 1L]] <- kum_check_row("C2", "recorded outcomes (no bundle nodes), counted", s, r, nrow(y), sum(y$state == "outcome"), "PASS")
  }
  kum_check_write(study, root, "C2", rows)
}

# ---- C3: the default trend's shares under the rule of stage 1 equal those of stage 1 ---------------------------------------------------------------------

# The rows of item 3 as kax_tables() makes them, from the stage-1-rule counts of the map records. `C`: counts joined to set, base, rate_id.
kum_stage1_rows <- function(C) {
  C <- C[C$rule == "stage1", , drop = FALSE]
  out <- list()
  for (set in KAX$sets) {
    rd <- kax_readings(set); rd <- rd[rd$arm != "both", , drop = FALSE]
    for (i in seq_len(nrow(rd))) {
      x <- C[C$set == set & C$arm == rd$arm[i] & C$rate_id %in% kax_rate_ids(rd$rates[i]), , drop = FALSE]
      if (!nrow(x)) next
      cells <- if (set %in% KUM$bg_sets) "onesided" else c("event", "onesided")
      for (nodes in c("study", "bench")) for (cell in cells) for (q in c("wrongly_low", "wrong_sign")) {
        y <- x[x$nodes == nodes & x$cell == cell, , drop = FALSE]
        y$den <- if (q == "wrongly_low") y$n_low_den else y$n_sign_den; y$num <- if (q == "wrongly_low") y$n_low else y$n_sign
        b <- kax_pooled(y[, c("base", "den", "num"), drop = FALSE])
        out[[length(out) + 1L]] <- kax_row(set, 3L, cell, nodes, rd$arm[i], rd$rates[i], q, b$base, b$value, n_units = sum(b$den), n_datasets = sum(b$n_ds), role = "-")
      }
    }
  }
  do.call(rbind, out)
}

# The stored table of stage 1, checked against the manifest of its scoring.
kum_stage1_item3 <- function(study) {
  dir <- file.path(study, "results_hpc", "ua", KUM$s1, "score", "axis1")
  m <- kl2g_read_plain(file.path(dir, "ua_manifest.tsv"))
  f <- file.path(dir, "ua_item3.tsv")
  k <- which(basename(m$file) == basename(f))            # that manifest has the columns file and sha256 only
  if (length(k) != 1L || !identical(kn_run2_sha256(f), m$sha256[k])) kum_stop("refused: ua_item3.tsv of stage 1 differs from its manifest")
  kl2g_read_plain(f)
}

# Equal within `tol`, NA matching NA.
kum_near <- function(a, b, tol) { a <- suppressWarnings(as.numeric(a)); b <- suppressWarnings(as.numeric(b)); (is.na(a) & is.na(b)) | (!is.na(a) & !is.na(b) & abs(a - b) <= tol) }

kum_compare_item3 <- function(new, old, tol = 1e-9) {
  key <- function(x) paste(x$set, x$cell, x$nodes, x$arm, x$rates, x$quantity, sep = "|")
  new <- new[new$set %in% old$set, , drop = FALSE]
  o <- old[as.character(old$item) == "3" & old$arm %in% c("oracle", "default") & old$rates %in% c("lit1-3", KAX$lit, "lit2") & old$cell %in% c("event", "onesided"), , drop = FALSE]
  j <- match(key(new), key(o))
  cols <- c("n_datasets", "n_units", "n_bases", "median", "mean", "lo", "hi")
  bad <- is.na(j)
  for (n in cols) bad <- bad | !kum_near(new[[n]], o[[n]][j], tol)
  list(new = new, bad = bad, not_in_new = sum(!(key(o) %in% key(new))))
}

kum_check_c3 <- function(study, root, tag, old = kum_stage1_item3(study)) {
  M <- kum_map_gather(study, root, tag)
  C <- M$counts
  new <- kum_stage1_rows(C)
  r <- kum_compare_item3(new, old)
  rows <- list(kum_check_row("C3", "stored rows without a row of this run", "all", "-", nrow(r$new) + r$not_in_new, r$not_in_new))
  for (s in unique(r$new$set)) for (a in c("oracle", "default")) {
    k <- r$new$set == s & r$new$arm == a
    rows[[length(rows) + 1L]] <- kum_check_row("C3", "rows equal to stage 1", s, a, sum(k), sum(r$bad[k]))
  }
  rows[[length(rows) + 1L]] <- kum_check_row("C3", "sets of this run without a stored row in stage 1, counted", "all", "-", length(unique(new$set)), length(setdiff(new$set, old$set)), "PASS")
  # stage 1 holds coupled rows (cell "onesided"): none compared would be a silent pass
  for (a in c("oracle", "default")) {
    m <- sum(r$new$set == "cpl_old15" & r$new$arm == a & r$new$cell == "onesided")
    rows[[length(rows) + 1L]] <- kum_check_row("C3", "coupled rows of stage 1 compared (cell onesided)", "cpl_old15", a, m, as.integer(m == 0L))
  }
  # what the four-set rule removes, by number: pairs of the node set "study", one-sided cell, under each rule
  x <- C[C$nodes == "study" & C$cell == "onesided" & C$form == "U0", , drop = FALSE]
  for (s in KUM$sets) for (a in c("oracle", "default")) {
    y <- x[x$set == s & x$arm == a, , drop = FALSE]
    n1 <- sum(y$n_low_den[y$rule == "stage1"]); n4 <- sum(y$n_low_den[y$rule == "four"])
    rows[[length(rows) + 1L]] <- kum_check_row("C3", "pairs under the stage-1 rule; removed by the four-set rule", s, a, n1, n1 - n4, "PASS")
    m <- M$meta[M$meta$set == s & M$meta$status == "ok", , drop = FALSE]
    rows[[length(rows) + 1L]] <- kum_check_row("C3", "data sets with valid truth; without all four fits", s, a, nrow(m), sum(!m$four), "PASS")
  }
  kum_check_write(study, root, "C3", rows)
}

# ---- C4: package D's scores equal the stored tables of line L2d --------------------------------------------------------------------------------------------

KUM_L2D_DSCORES <- c(s6 = "results_hpc/l2d/l2d_s6_20261220/tables/l2d_s6_dscores.tsv.gz", cpl = "results_hpc/l2d/l2d_cpl_20261220/tables/l2d_cpl_dscores.tsv.gz")
KUM_N_STAGE6 <- 476L

# Compares the rows of forms U0 and U3 of a stored table with the rows of this run (same data set, arm, form), on every numeric column that both hold (names of the measures). Stored rows at a
# rate that the map frame does not hold (r1 is not run, spec part 2) are left out and counted. n_data_sets: every data set of the stored table (stage 6: 476).
kum_compare_dscores <- function(D, S, tol = 1e-9) {
  n_all <- length(unique(S$dataset_id))
  other <- if ("rate_id" %in% names(S)) !(S$rate_id %in% KAX$lit) else rep(FALSE, nrow(S))
  n_other <- length(unique(S$dataset_id[other]))
  S <- S[!other & S$form %in% c("U0", "U3") & S$arm %in% c("oracle", "default") & S$status %in% "ok", , drop = FALSE]
  key <- function(x) paste(x$dataset_id, x$arm, x$form, sep = "\r")
  j <- match(key(S), key(D))
  inside <- S$dataset_id %in% D$dataset_id
  cols <- setdiff(intersect(names(S), names(D)), c("dataset_id", "base_id", "base", "set", "arm", "form", "fit_id", "status", "truth_valid", "group", "rate_id", "interval"))
  bad <- is.na(j)
  for (n in cols) bad <- bad | !kum_near(S[[n]], D[[n]][j], tol)
  list(n = nrow(S), n_data_sets = n_all, n_other_rate = n_other, inside = sum(inside), bad_inside = sum(bad & inside), missing_outside = sum(!inside), columns = length(cols))
}

kum_check_c4 <- function(study, root, tag, stored = KUM_L2D_DSCORES, n_stage6 = KUM_N_STAGE6) {
  M <- kum_map_gather(study, root, tag)
  rows <- list()
  for (k in names(stored)) {
    S <- kl2g_read_plain(file.path(study, stored[[k]]))
    r <- kum_compare_dscores(M$dscores, S)
    rows[[length(rows) + 1L]] <- kum_check_row("C4", paste("rows equal to the stored table", k), k, "-", r$inside, r$bad_inside)
    rows[[length(rows) + 1L]] <- kum_check_row("C4", paste("stored rows of a data set not in the map records", k), k, "-", r$n, r$missing_outside)
    rows[[length(rows) + 1L]] <- kum_check_row("C4", paste("measure columns compared", k), k, "-", r$columns, as.integer(r$columns == 0L))
    rows[[length(rows) + 1L]] <- kum_check_row("C4", paste("stored data sets at a rate outside the map frame, counted", k), k, "-", r$n_data_sets, r$n_other_rate, "PASS")
    if (k == "s6") rows[[length(rows) + 1L]] <- kum_check_row("C4", "data sets of stage 6", k, "-", r$n_data_sets, abs(r$n_data_sets - n_stage6))
    # more than 0 stored rows are compared for each form and rate (spec C4): other codes in the stored table would leave nothing to compare
    S2 <- S[(if ("rate_id" %in% names(S)) S$rate_id %in% KAX$lit else rep(TRUE, nrow(S))) & S$status %in% "ok", , drop = FALSE]
    for (fo in c("U0", "U3")) for (a in c("oracle", "default")) {
      m <- sum(S2$form == fo & S2$arm == a & S2$dataset_id %in% M$dscores$dataset_id)
      rows[[length(rows) + 1L]] <- kum_check_row("C4", paste("stored rows of the form compared", k, fo), k, a, m, as.integer(m == 0L))
    }
    rows[[length(rows) + 1L]] <- kum_check_row("C4", paste("sha256 of the stored table", k, kum_sha(file.path(study, stored[[k]]))), k, "-", 1L, 0L)
  }
  kum_check_write(study, root, "C4", rows)
}

# ---- C5: the unit scores of F1b-m, K0, N, T made new here equal the stored ones of 2A and 2B ------------------------------------------------------------

# The unit records of a finished stage, as the manifest of its scoring names them: data frame (mode, dataset_id, file, sha256).
kum_stored_units <- function(study, label) {
  root <- file.path(study, "results_hpc", "ua", label)
  mans <- if (label == KUM$s2b) "score_s2b" else c("score_main", "score_default")
  do.call(rbind, lapply(mans, function(s) {
    m <- kl2g_read_plain(file.path(root, s, "ua_manifest.tsv"))
    m <- m[m$role == "unit_record", , drop = FALSE]
    data.frame(mode = ifelse(grepl("^units_u[0-9]+_default/", m$file), "default", "main"), dataset_id = sub("__ua_s2a2_units\\.rds$", "", basename(m$file)),
               file = file.path(root, m$file), sha256 = m$sha256, stringsAsFactors = FALSE)
  }))
}

# The rows of the arms of F1b-m, K0, N, T of a unit record against those of the stored one. `majors`: compare the error at frequent karyotypes.
kum_compare_members <- function(new, old, majors = TRUE, tol = 1e-12) {
  arms <- c("F1b-m", "K0", "N", "T"); arms <- c(arms, paste0(arms, "+default"))
  pick <- function(m) m[m$arm %in% arms & m$engine == "abm5", , drop = FALSE]
  a <- pick(new); b <- pick(old)
  key <- function(m) paste(m$arm, m$horizon, sep = "\r")
  j <- match(key(a), key(b))
  if (anyNA(j) || nrow(a) != nrow(b)) return(max(nrow(a), nrow(b)))
  b <- b[j, , drop = FALSE]
  bad <- rep(FALSE, nrow(a))
  for (n in c("scored", "status", "fm_ok", "d_error")) bad <- bad | !mapply(identical, as.character(a[[n]]), as.character(b[[n]]))
  for (n in c("log_score", "start_share", "lost", "n_live", "n_draw", "d_true", "d_all", "d_own", "d_still", "d_true_own", "d_score", if (majors) "per_major")) bad <- bad | !kum_near(a[[n]], b[[n]], tol)
  sum(bad)
}

kum_check_c5 <- function(study, root, tag) {
  allowed <- kl2g_read_plain(file.path(root, "tables", "ua_m2_allowed.tsv"))
  old <- lapply(stats::setNames(unique(allowed$stored_label), unique(allowed$stored_label)), function(l) kum_stored_units(study, l))
  rows <- list()
  for (mode in c("main", "default")) {
    u <- kub22_table(root, kub22_units_table(mode))
    res <- lapply(seq_len(nrow(u)), function(i) {
      d <- u$dataset_id[i]
      new <- kum_done(kub22_units_file(root, tag, u$rate_id[i], d, mode))
      o <- old[[allowed$stored_label[allowed$dataset_id == d]]]
      o <- o[o$mode == mode & o$dataset_id == d, , drop = FALSE]
      if (is.null(new) || nrow(o) != 1L) return(data.frame(set = u$pilot_set[i], n = 1L, bad = 1L, no_major = 0L))
      stored <- kua2_read_done(o$file)
      if (!identical(stored$sha, o$sha256)) kum_stop(paste("a stored unit record differs from the manifest of its scoring:", d))
      majors <- !(new$n_major == 0L && stored$rec$n_major > 0L)          # a G3 bundle without nodes: no frequent karyotypes are named in this run
      data.frame(set = u$pilot_set[i], n = 1L, bad = as.integer(kum_compare_members(new$members, stored$rec$members, majors) > 0L), no_major = as.integer(!majors))
    })
    res <- do.call(rbind, res)
    for (s in unique(res$set)) {
      k <- res$set == s
      rows[[length(rows) + 1L]] <- kum_check_row("C5", "data sets whose unit scores equal the stored ones", s, if (mode == "main") "true" else "default", sum(res$n[k]), sum(res$bad[k]))
      rows[[length(rows) + 1L]] <- kum_check_row("C5", "error at frequent karyotypes not compared (G3 bundle without nodes), counted", s, if (mode == "main") "true" else "default",
                                                 sum(res$n[k]), sum(res$no_major[k]), "PASS")
    }
  }
  kum_check_write(study, root, "C5", rows)
}

# ---- C6: not more than 5% failed records of one arm or one array -----------------------------------------------------------------------------------------

kum_check_c6 <- function(study, root, tag) {
  m <- kub22_manifest(root, "main")
  tabs <- m$file[m$role == "output" & grepl("^tasks_ua_(m2_bundle|m2_fc|s2a2_units)", m$file)]
  rows <- list()
  row_of <- function(item, set, rate, n, n_bad) kum_check_row("C6", item, set, rate, n, n_bad, if (100 * n_bad <= KUM$max_fail_percent * n) "PASS" else "FAIL")
  arm_bad <- list()
  for (t in tabs) {
    u <- kub22_table(root, t)
    bad <- vapply(seq_len(nrow(u)), function(i) {
      r <- as.list(u[i, ])
      if (r$kind == "bundle") { b <- kum_done(kum_bundle_of(root, r$ua_fit, r$rate_id, r$dataset_id)); is.null(b) || is.null(b$nodes) }
      else if (r$kind == "forecast") { f <- kum_done(kum_fc_of(root, r$ua_arm, r$ua_fit, r$rate_id, r$dataset_id)); is.null(f) || !(f$run_status %in% c("ok", "partial")) }
      else is.null(kum_done(kub22_units_file(root, tag, r$rate_id, r$dataset_id, r$unit_mode)))
    }, NA)
    rows[[length(rows) + 1L]] <- row_of(paste("array", sub("\\.tsv$", "", t)), "all", "-", nrow(u), sum(bad))
    k <- u$kind[1L]
    if (k != "units") { key <- paste(k, u$ua_fit[1L]); arm_bad[[key]] <- rbind(arm_bad[[key]], data.frame(n = nrow(u), bad = sum(bad))) }
  }
  for (key in names(arm_bad)) rows[[length(rows) + 1L]] <- row_of(paste("arm G3,", key), "all", sub("^\\S+ ", "", key), sum(arm_bad[[key]]$n), sum(arm_bad[[key]]$bad))
  M <- kum_map_gather(study, root, tag)
  for (s in KUM$sets) for (a in c("oracle", "default")) {
    h <- M$health[M$health$set == s & M$health$arm == a & M$health$form == "U3", , drop = FALSE]
    if (nrow(h)) rows[[length(rows) + 1L]] <- row_of("arm G3, U3 fit records of the map frame", s, a, nrow(h), sum(h$status != "ok"))
  }
  kum_check_write(study, root, "C6", rows)
}

kum_check <- function(study, root, check, tag = NULL) {
  root <- kua2b_root(study, root)
  run <- kum_start(study, root)
  if (!identical(run, if (check == "C1") "test" else "main")) kum_stop("refused: C1 is made on the test label, C2 to C6 on the main label")
  A <- kum_allowed(root)
  if (!identical(A$mode, run)) kum_stop("refused: the tables of this label were made in another mode")
  if (check %in% c("C3", "C4", "C5", "C6") && (is.null(tag) || !grepl("^u[0-9]+$", tag))) kum_stop("--tag must be u followed by digits")
  switch(check, C1 = kum_check_c1(study, root), C2 = kum_check_c2(study, root), C3 = kum_check_c3(study, root, tag), C4 = kum_check_c4(study, root, tag),
         C5 = kum_check_c5(study, root, tag), C6 = kum_check_c6(study, root, tag), kum_stop("unknown check"))
}

if (identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_ua_m2_check_Ver4.R")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  suppressPackageStartupMessages(library(digest))
  if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
  source(file.path(KN_STUDY, "R", "kn_ua_m2_lib_Ver4.R"))
  kum_load(KN_STUDY)
  for (f in c("R/kn_ua_m2_run_Ver4.R", "R/kn_ua_m2_score_Ver4.R")) sys.source(file.path(KN_STUDY, f), globalenv())
  args <- commandArgs(trailingOnly = TRUE)
  opt <- function(k, need = TRUE) { i <- match(k, args); if (is.na(i)) { if (need) stop("missing option ", k, call. = FALSE); return(NULL) }; if (i == length(args)) stop("option ", k, " needs a value", call. = FALSE); args[[i + 1L]] }
  if (!length(args) || !(args[[1L]] %in% paste0("C", 1:6))) stop("usage: kn_ua_m2_check_Ver4.R C1|C2|C3|C4|C5|C6 --root ROOT [--tag uN]", call. = FALSE)
  if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a label is never overwritten", call. = FALSE)
  r <- tryCatch({
    root <- kua2b_root(KN_STUDY, opt("--root"))
    kub22_guard_on(KN_STUDY)
    kn_split_guard_start()
    x <- kum_check(KN_STUDY, root, args[[1L]], opt("--tag", FALSE))
    if (any(x$state != "PASS")) 1L else 0L
  }, error = function(e) e)
  if (inherits(r, "error")) {
    code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else if (!is.null(r$exit)) r$exit else 1L
    message("kn_ua_m2_check: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
    quit(status = code)
  }
  quit(status = r)
}
