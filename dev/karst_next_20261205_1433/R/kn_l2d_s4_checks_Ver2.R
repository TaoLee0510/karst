# Ver2 (fix round of L2D_4.3 after the audit log/L2D_4.5.md; R/kn_l2d_s4_checks.R is unchanged): fix 8 (job health exits 1 while a planned row of the scope is neither complete nor classified; new option --scope first|all),
# remark 11 (job identity always writes l2d_s4_chk_identity_nodelist.tsv, a `node` list for hpc/l2d_form_nodekinds.sh), remark 14 (R/kn_e2_plugins.R is sourced in the setup, before the guard starts). Every fix is marked `L2D-S4 fix1`.
# kn_l2d_s4_checks_Ver2.R -- the start checks of the fits of stage 4 of line L2d (step 4.3, code A).
# Specification: design/D2d_STAGE4_r2.md (sha256 9e2ca13a095b4e0ed446c351e2ed376cd534288fb700350028f664933cda8ab8), sections 4, 5.5 (T_fit) and 11.
#
#   Rscript R/kn_l2d_s4_checks_Ver2.R MODE --l2d-root DIR --run2-root DIR --s1-dir DIR --s3-dir DIR [--s3-root DIR] [--out DIR] [mode options]
#     MODE  stored | identity | carry | timing | health
#     stored    4.1: one pass over the stored default record of each of the 4,576 planned rows: l2d_s4_stored.tsv, l2d_s4_stored_hashes.tsv (and, when a hash has a second
#               value, l2d_s4_stored_hash_files.tsv); needs --s1-dir and --s3-dir (the 30 stage-3 stored records must be among the rows). Exit 1: a second value, a run record
#               that differs from its record's hashes, a seed that is not the key's, a missing record, or the 30 not found (stop S-4a).
#     identity  4.3: the 40 L2d-U0 records against the stored records (kn_l2d_identity_rows of R/kn_l2d_form_checks_Ver3.R); needs --node-kinds FILE and --stored-submit FILE.
#     carry     4.4: the 576 carry-over U2 records against stage 3's records of the same fit id (--s3-root DIR); needs --node-kinds FILE (without it every difference is a failure).
#     timing    11: l2d_s4_timing.tsv, l2d_s4_timing_cells.tsv and the estimate of the main array (l2d_s4_estimate_main.tsv) from the U2 records that exist.
#     health    4.5: the share of failed fits (l2d_s4_failed_share.tsv): the 616 rows of the first table (S-4a above 0.05), all 4,576 (S-4b above 0.05) and per (group set, arm, rate set);
#               reads the run records and, when given, --failed-dir DIR (the __rows.tsv files of job `missing`; rows with final TRUE). [--scope first|all] (default all): the scope that must be readable; the
#               job exits 1 while a planned row of that scope is neither complete nor classified (use `--scope first` after the first array, when the fit table has not run yet).
# Records and run records are read through the guard; the planned rows come from stage 1's tables or from the stage-4 task tables, both through kn_split_guard_start.
# Sourced by the tests for its functions: sourcing runs nothing. Setup order of rule 1 (PLAN_Ver5 5): kn_boot_guard first, packages and sources, kn_split_guard_start() LAST.

KL2SC <- list(
  version = "L2d stage 4 checks Ver1 (design/D2d_STAGE4_r2.md 9e2ca13a)",
  hash_fields = c("library_hash", "method_hash", "runner_hash", "code_hash"),
  carry_tol = 1e-8, min_cell_timed = 10L, max_ok_failed = 0.05,
  # the fields of the carry-over comparison (4.4): the ten of the identity, then three
  carry_fields = c("status", "convergence", "map", "domain", "prediction", "minobs", "seed", "seed_key", "as_alfak_seed", "rng", "reference", "l2d_build_sha256", "build_sha256")
)

# ---- 1. Records and what a record says --------------------------------------------------------------------------------------------------------------------
kn_l2sc_get <- function(x, ...) { for (k in c(...)) { if (!is.list(x) || is.null(x[[k, exact = TRUE]])) return(NULL); x <- x[[k, exact = TRUE]] }; x }
kn_l2sc_field <- function(rec, field) switch(field,
  status = rec$status, convergence = rec$convergence, map = rec$map, domain = rec$domain, prediction = rec$prediction, minobs = rec$minobs, seed = rec$seed, seed_key = rec$seed_key,
  as_alfak_seed = rec$extra$as_alfak_seed, rng = rec$extra$rng, reference = kn_l2sc_get(rec, "extra", "l2d", "reference"), l2d_build_sha256 = kn_l2sc_get(rec, "extra", "l2d", "build_sha256"),
  build_sha256 = kn_l2sc_get(rec, "extra", "build_sha256"), stop("unknown field ", field))
kn_l2sc_file <- function(root, rate_id, fit_id) kn_run2_out_file(root, list(kind = "fit", method = "karst", rate_id = rate_id, row_id = fit_id))
kn_l2sc_have <- function(f) file.exists(f) && file.exists(paste0(f, ".run.tsv"))
kn_l2sc_one <- function(x, d = NA) if (is.null(x) || !length(x)) d else x[[1L]]

# ---- 2. The stored records' table (4.1) ---------------------------------------------------------------------------------------------------------------------
# One row for one planned (data set, arm). `p`: a row of kn_l2s4_planned(); `rec`: the stored default record or NULL; `run`: its run record (item, value) or NULL; `bytes`: its size.
kn_l2sc_stored_row <- function(p, rec, run, bytes = NA_real_) {
  cmp <- function(item) if (is.null(run)) NA_character_ else kn_run2_record_value(run, paste0("cmp:", item))
  hv <- stats::setNames(lapply(KL2SC$hash_fields, function(h) as.character(kn_l2sc_one(rec[[h]], NA_character_))), KL2SC$hash_fields)
  eq <- if (is.null(rec) || is.null(run)) NA else all(vapply(KL2SC$hash_fields, function(h) identical(hv[[h]], cmp(h)), NA))
  data.frame(fit_id = p$fit_id, stored_fit_id = p$stored_fit_id, dataset_id = p$dataset_id, group = p$group, rate_id = p$rate_id, arm = p$arm,
             library_hash = hv$library_hash, method_hash = hv$method_hash, runner_hash = hv$runner_hash, code_hash = hv$code_hash,
             status = if (is.null(run)) NA_character_ else kn_run2_record_value(run, "status"), convergence = as.integer(kn_l2sc_one(rec$convergence, NA_integer_)),
             seconds = as.numeric(kn_l2sc_one(rec$seconds, NA_real_)), peak_memory = as.numeric(kn_l2sc_one(rec$peak_memory, NA_real_)), memory_tier = as.character(kn_l2sc_one(rec$memory_tier, NA_character_)),
             node = as.character(kn_l2sc_one(rec$node, NA_character_)), seed = as.integer(kn_l2sc_one(rec$seed, NA_integer_)), seed_key = as.character(kn_l2sc_one(rec$seed_key, NA_character_)),
             record_bytes = as.numeric(bytes), run_record_equal = eq, stringsAsFactors = FALSE)
}
# The distinct values of each hash field with their number of rows (l2d_s4_stored_hashes.tsv).
kn_l2sc_hash_table <- function(st) do.call(rbind, lapply(KL2SC$hash_fields, function(h) {
  v <- table(st[[h]], useNA = "ifany")
  data.frame(field = h, value = ifelse(is.na(names(v)), "NA", names(v)), n_rows = as.integer(v), stringsAsFactors = FALSE)
}))
# The pass of 4.1. `stage3_ids`: the fit ids of stage 3's 30 stored records (arms of its check set). Returns a table check / pass / detail.
kn_l2sc_stored_check <- function(st, stage3_stored_ids = character(0)) {
  key0 <- sprintf("fit|%s|karst|default", st$dataset_id)
  items <- list(); add <- function(name, pass, detail) items[[length(items) + 1L]] <<- data.frame(check = name, pass = isTRUE(pass), detail = detail, stringsAsFactors = FALSE)
  add("every planned row has a stored record with a completed run record", !anyNA(st$status) && all(st$status == "ok"), sprintf("%d of %d rows with status ok", sum(st$status %in% "ok"), nrow(st)))
  for (h in KL2SC$hash_fields) add(sprintf("one value of %s", h), length(unique(st[[h]])) == 1L && !anyNA(st[[h]]), sprintf("%d distinct value(s)", length(unique(st[[h]]))))
  add("run_record_equal is TRUE for every row", all(st$run_record_equal %in% TRUE), sprintf("%d of %d rows", sum(st$run_record_equal %in% TRUE), nrow(st)))
  add("every seed_key is fit|<dataset_id>|karst|default and the seed is its seed", all(st$seed_key %in% key0) && all(!is.na(st$seed_key)) && all(st$seed == kn_run2_seed(key0)),
      sprintf("%d of %d rows", sum(st$seed_key == key0 & st$seed == kn_run2_seed(key0), na.rm = TRUE), nrow(st)))
  add("the stored records of stage 3's check set are among the rows", length(stage3_stored_ids) > 0L && all(stage3_stored_ids %in% st$stored_fit_id), sprintf("%d of %d found", sum(stage3_stored_ids %in% st$stored_fit_id), length(stage3_stored_ids)))
  do.call(rbind, items)
}
# When a runner, method or code hash has a second value, the files that enter it with today's sha256 (as stage 3's source check wrote them) and the two hashes recomputed today.
# Needs R/kn_e2_plugins.R sourced (the plug-in registry); `study` is the study folder.
kn_l2sc_hash_files <- function(study) {
  plug <- kn_run2_plugin("fit", "karst")
  runner_files <- kn_run2_runner_files(study); method_files <- unique(c(kn_run2_abs("R/kn_e2_plugins.R", study), kn_run2_abs(plug$code_files, study)))
  sha <- function(f) { kn_assert_dev_path(f); digest::digest(file = f, algo = "sha256") }
  rel <- function(f) sub(paste0("^", sub("/+$", "", study), "/"), "", f)
  rows <- rbind(data.frame(hash = "runner", file = rel(runner_files), sha256 = vapply(runner_files, sha, ""), stringsAsFactors = FALSE),
                data.frame(hash = "method", file = rel(method_files), sha256 = vapply(method_files, sha, ""), stringsAsFactors = FALSE))
  rows$today_runner <- kn_run2_sha_text(vapply(runner_files, sha, "")); rows$today_method <- kn_run2_sha_text(vapply(method_files, sha, ""))
  rownames(rows) <- NULL
  rows
}

# ---- 3. Node kinds, identity and carry-over (4.3, 4.4) -----------------------------------------------------------------------------------------------------------
kn_l2sc_kind <- function(node, kinds) { if (is.null(kinds) || is.null(node) || is.na(node)) return(NA_character_); k <- kinds$kind[match(as.character(node), kinds$node)]; if (is.na(k) || identical(k, "unknown")) NA_character_ else k }
# n_diff and the largest absolute difference of a pair of values, the same shape as kn_l2d_identity_rows(); `same_shape`: data frames with the same dimensions, names and non-numeric values.
kn_l2sc_diff <- function(a, b) {
  same <- identical(a, b)
  if (same) return(list(identical = TRUE, n_diff = 0L, max_abs_diff = 0, same_shape = TRUE))
  nd <- NA_integer_; mx <- NA_real_; shape <- FALSE
  if (is.data.frame(a) && is.data.frame(b) && identical(dim(a), dim(b)) && identical(names(a), names(b))) {
    isn <- vapply(a, is.numeric, NA) & vapply(b, is.numeric, NA)
    dc <- vapply(names(a), function(cn) {
      x <- a[[cn]]; y <- b[[cn]]
      if (isn[[cn]]) sum(!(x == y | (is.na(x) & is.na(y)))) else sum(!(as.character(x) == as.character(y) | (is.na(x) & is.na(y))))
    }, 0L)
    nd <- sum(dc)
    dnum <- unlist(lapply(names(a)[isn], function(cn) { d <- abs(a[[cn]] - b[[cn]]); d[is.na(a[[cn]]) & is.na(b[[cn]])] <- 0; d }))
    mx <- if (length(dnum) && !anyNA(dnum)) max(c(0, dnum)) else if (length(dnum)) NA_real_ else 0
    nonnum_ok <- all(dc[!isn] == 0L)
    na_same <- all(vapply(names(a)[isn], function(cn) identical(is.na(a[[cn]]), is.na(b[[cn]])), NA))
    shape <- nonnum_ok && na_same
  } else if (is.numeric(a) && is.numeric(b) && length(a) == length(b)) {
    nd <- sum(!(a == b | (is.na(a) & is.na(b)))); d <- abs(a - b); d[is.na(a) & is.na(b)] <- 0
    mx <- if (anyNA(d)) NA_real_ else max(c(0, d)); shape <- identical(is.na(a), is.na(b))
  }
  list(identical = FALSE, n_diff = nd, max_abs_diff = mx, same_shape = shape)
}
# The comparison of 4.4 for one fit: `new` (stage 4's record), `old` (stage 3's); the kinds of the nodes they ran on (NA = unknown).
# The rule per field: map and prediction are identical on nodes of the same known kind; on another known kind the same rows, columns and non-numeric values and a largest absolute
# difference of at most 1e-8 pass (the row is listed); an unknown kind on either side means identical is required (the tight reading). Every other field must be identical.
kn_l2sc_carry_rows <- function(new, old, kind_new, kind_old, tol = KL2SC$carry_tol) {
  do.call(rbind, lapply(KL2SC$carry_fields, function(f) {
    d <- kn_l2sc_diff(kn_l2sc_field(new, f), kn_l2sc_field(old, f))
    numeric_field <- f %in% c("map", "prediction")
    rule <- if (!numeric_field) "identical" else if (is.na(kind_new) || is.na(kind_old)) "identical (a node kind is unknown)" else if (identical(kind_new, kind_old)) "identical (same kind of node)" else "within 1e-8 (another kind of node)"
    pass <- if (d$identical) TRUE else if (rule == "within 1e-8 (another kind of node)") isTRUE(d$same_shape) && is.finite(d$max_abs_diff) && d$max_abs_diff <= tol else FALSE
    data.frame(field = f, identical = d$identical, n_diff = d$n_diff, max_abs_diff = d$max_abs_diff, stored_kind = kind_old, new_kind = kind_new, rule = rule, pass = pass, stringsAsFactors = FALSE)
  }))
}
# The cores per task of the stored array, from its submit script (code, not a result): the value of --cpus-per-task.
kn_l2sc_cores <- function(submit_file) {
  if (is.null(submit_file) || !file.exists(submit_file)) return(NA_integer_)
  ln <- readLines(submit_file, warn = FALSE); m <- regmatches(ln, regexpr("--cpus-per-task=[0-9]+", ln))
  if (length(m)) as.integer(sub(".*=", "", m[[1L]])) else NA_integer_
}

# ---- 4. States, failed share and timing (4.5, 11) ----------------------------------------------------------------------------------------------------------------
# `P`: planned fits with fit_id, table, group, rate_id, arm. file_state: ok / error / started / absent from the run record; a row listed with final TRUE by job `missing` and not ok/error is failed_final.
kn_l2sc_states <- function(P, root, failed_final_ids = character(0)) {
  st <- vapply(seq_len(nrow(P)), function(i) kn_run2_row_state(kn_l2sc_file(root, P$rate_id[i], P$fit_id[i])), "")
  st[st %in% c("started", "absent") & P$fit_id %in% failed_final_ids] <- "failed_final"
  st
}
kn_l2sc_failed_ids <- function(failed_dir) {
  fs <- if (is.null(failed_dir) || !dir.exists(failed_dir)) character(0) else list.files(failed_dir, pattern = "^tasks_l2d_s4_.*__rows\\.tsv$", full.names = TRUE)
  ids <- unlist(lapply(fs, function(f) { x <- kn_l2s4_read_tsv(f, c("row_id", "final")); x$row_id[x$final %in% c("TRUE", "true", "T")] }))
  unique(as.character(ids))
}
# One row per scope (first / all) and cell. share = (error + failed_final) / planned (4.5: A 3.3's count, not the runner's 5% rule).
kn_l2sc_failed_share <- function(P) {
  one <- function(x, scope, gs, arm, rs) {
    n <- nrow(x); ne <- sum(x$file_state == "error"); nf <- sum(x$file_state == "failed_final")
    data.frame(scope = scope, group_set = gs, arm = arm, rate_set = rs, n_planned = n, n_ok = sum(x$file_state == "ok"), n_error = ne, n_failed_final = nf,
               n_not_complete = sum(x$file_state %in% c("started", "absent")), share_failed = if (n) (ne + nf) / n else NA_real_, above_5pct = n > 0L && (ne + nf) / n > KL2S4$tol_failed, stringsAsFactors = FALSE)
  }
  out <- list()
  for (scope in c("first", "all")) {
    Q <- if (scope == "first") P[P$table == "first", , drop = FALSE] else P
    out[[length(out) + 1L]] <- one(Q, scope, "all5", "all", "all")
    for (gs in names(KL2S4$group_sets)) for (ar in KL2S4$arm_rates) {
      x <- Q[Q$group %in% KL2S4$group_sets[[gs]] & Q$arm == ar$arm & Q$rate_id %in% ar$rates, , drop = FALSE]
      if (nrow(x)) out[[length(out) + 1L]] <- one(x, scope, gs, ar$arm, ar$rate_set)
    }
  }
  do.call(rbind, out)
}
# Timing of one fit (5.5: T_fit = seconds - seconds_post - seconds_checks; stage 4 runs no check inside a fit, so the last term is 0).
kn_l2sc_timing_row <- function(p, rec, stored_row, bytes, kinds = NULL) {
  l2d <- rec$extra$l2d; post <- as.numeric(kn_l2sc_one(l2d$seconds_post, 0)); chk <- as.numeric(kn_l2sc_one(l2d$seconds_checks, 0))
  tf <- as.numeric(rec$seconds) - post - chk
  data.frame(fit_id = p$fit_id, group = p$group, rate_id = p$rate_id, arm = p$arm, table = p$table, t_fit = tf, stored_seconds = stored_row$seconds, ratio = tf / stored_row$seconds,
             seconds_post = post, peak_memory = as.numeric(rec$peak_memory), stored_peak_memory = stored_row$peak_memory, peak_ratio = as.numeric(rec$peak_memory) / stored_row$peak_memory,
             record_bytes = as.numeric(bytes), node = as.character(rec$node), node_kind = kn_l2sc_kind(rec$node, kinds), stringsAsFactors = FALSE)
}
kn_l2sc_timing_cells <- function(tm) {
  key <- paste(tm$group, tm$rate_id, tm$arm, sep = "\r")
  do.call(rbind, lapply(sort(unique(key), method = "radix"), function(k) {
    x <- tm[key == k, , drop = FALSE]; f <- x[is.finite(x$ratio), , drop = FALSE]
    data.frame(group = x$group[1L], rate_set = x$rate_id[1L], arm = x$arm[1L], n_timed = nrow(f), median_ratio = if (nrow(f)) stats::median(f$ratio) else NA_real_,
               median_seconds_post = if (nrow(f)) stats::median(f$seconds_post, na.rm = TRUE) else NA_real_, max_peak_ratio = if (any(is.finite(x$peak_ratio))) max(x$peak_ratio[is.finite(x$peak_ratio)]) else NA_real_,
               median_record_bytes = stats::median(x$record_bytes, na.rm = TRUE), max_record_bytes = max(x$record_bytes, na.rm = TRUE), stringsAsFactors = FALSE)
  }))
}
# The estimate of the main array (11): per row stored seconds x r + p; r and p are the cell's own medians when the cell has at least 10 timed rows, else the medians over all timed U2 rows.
# `main`: the rows of the fit table with group, rate_id, arm, stored_seconds. Returns list(rows, total_cpu_h, cells_pooled, disk_bytes).
kn_l2sc_estimate_main <- function(main, tm, cells) {
  f <- tm[is.finite(tm$ratio), , drop = FALSE]
  r_all <- stats::median(f$ratio); p_all <- stats::median(f$seconds_post, na.rm = TRUE)
  ck <- paste(cells$group, cells$rate_set, cells$arm, sep = "\r"); mk <- paste(main$group, main$rate_id, main$arm, sep = "\r")
  i <- match(mk, ck); own <- !is.na(i) & cells$n_timed[i] >= KL2SC$min_cell_timed
  r <- ifelse(own, cells$median_ratio[i], r_all); p <- ifelse(own, cells$median_seconds_post[i], p_all)
  rows <- data.frame(fit_id = main$fit_id, group = main$group, rate_id = main$rate_id, arm = main$arm, stored_seconds = main$stored_seconds, r = r, p = p, est_seconds = main$stored_seconds * r + p,
                     basis = ifelse(own, "cell", "pooled"), stringsAsFactors = FALSE)
  list(rows = rows, total_cpu_h = sum(rows$est_seconds, na.rm = TRUE) / 3600, cells_pooled = sort(unique(mk[!own]), method = "radix"), disk_bytes = stats::median(tm$record_bytes, na.rm = TRUE) * nrow(main))
}

# ---- 5. The jobs (run as a script) --------------------------------------------------------------------------------------------------------------------------------------
kn_l2sc_args <- function(a) {   # fix 8: --scope
  opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
  list(mode = a[1L], l2d = opt("--l2d-root"), run2 = opt("--run2-root"), s1 = opt("--s1-dir"), s3 = opt("--s3-dir"), s3_root = opt("--s3-root"), out = opt("--out"), node_kinds = opt("--node-kinds"),
       stored_submit = opt("--stored-submit"), failed_dir = opt("--failed-dir"), stored = opt("--stored"), scope = opt("--scope", "all"))   # L2D-S4 fix1
}
kn_l2sc_write <- function(x, f) { kn_run2_write_tsv(x, f); invisible(f) }
# The planned rows (U2 fits) from the two stage-4 task tables, through the guard: fit_id, dataset_id, table, group, rate_id, arm.
kn_l2sc_planned_tables <- function(tables_dir) {
  rd <- function(nm) { f <- file.path(tables_dir, KL2S4$tables[[nm]]); if (!file.exists(f)) return(NULL); t <- kn_split_guard_start(f); data.frame(fit_id = t$row_id, dataset_id = t$dataset_id, table = nm, group = l2d_group_label(t$condition_id), rate_id = t$rate_id, arm = t$arm, stringsAsFactors = FALSE) }
  x <- do.call(rbind, Filter(Negate(is.null), list(rd("first"), rd("fit"))))
  if (is.null(x)) stop("no stage-4 U2 task table under ", tables_dir, call. = FALSE)
  x
}

kn_l2sc_main <- function(argv) {
  kn_l2s4_refuse_args(argv); kn_l2s4_refuse_supersede()
  A <- kn_l2sc_args(argv)
  if (is.na(A$mode) || !(A$mode %in% c("stored", "identity", "carry", "timing", "health"))) stop("usage: kn_l2d_s4_checks_Ver2.R stored|identity|carry|timing|health ...", call. = FALSE)
  if (is.null(A$l2d) || is.null(A$run2)) stop("--l2d-root and --run2-root are required", call. = FALSE)
  label <- kn_l2s4_label_of_root(A$l2d)
  out <- if (is.null(A$out)) file.path(A$l2d, "tables") else A$out
  say <- kn_l2s4_say
  kn_run2_assert_guard()
  say("L2d stage 4 checks %s (%s), label %s", A$mode, KL2SC$version, label)
  kinds <- if (!is.null(A$node_kinds)) kn_l2s4_read_tsv(A$node_kinds, c("node", "kind")) else NULL
  stored_tab <- function() kn_l2s4_read_tsv(if (is.null(A$stored)) file.path(out, "l2d_s4_stored.tsv") else A$stored)

  if (A$mode == "stored") {
    if (is.null(A$s1) || is.null(A$s3)) stop("--s1-dir and --s3-dir are required", call. = FALSE)
    P <- kn_l2s4_planned(kn_l2s4_read_frame(A$s1))
    sel <- kn_l2s4_read_tsv(file.path(A$s3, "l2d_s3_select.tsv"), c("stratum", "dataset_id", "arms"))
    ck <- sel[sel$stratum == "check", , drop = FALSE]
    s3_ids <- unlist(lapply(seq_len(nrow(ck)), function(i) kn_run2_fit_id(ck$dataset_id[i], "karst", strsplit(ck$arms[i], ",", fixed = TRUE)[[1L]], "default")))
    rows <- lapply(seq_len(nrow(P)), function(i) {
      p <- P[i, , drop = FALSE]; f <- kn_l2sc_file(A$run2, p$rate_id, p$stored_fit_id)
      if (!kn_l2sc_have(f)) return(kn_l2sc_stored_row(p, NULL, NULL))
      kn_l2sc_stored_row(p, l2d_read_rds(f), kn_run2_read_record(paste0(f, ".run.tsv")), file.info(f)$size)
    })
    st <- do.call(rbind, rows)
    kn_l2sc_write(st, file.path(out, "l2d_s4_stored.tsv")); kn_l2sc_write(kn_l2sc_hash_table(st), file.path(out, "l2d_s4_stored_hashes.tsv"))
    res <- kn_l2sc_stored_check(st, s3_ids); print(res)
    second <- any(vapply(c("runner_hash", "method_hash", "code_hash"), function(h) length(unique(st[[h]])) > 1L, NA))
    if (second && inherits(tryCatch(kn_run2_plugin("fit", "karst"), error = function(e) e), "error")) stop("the plug-in registry is not loaded (R/kn_e2_plugins.R is sourced in the setup of mode stored)", call. = FALSE)   # L2D-S4 fix1 (remark 14)
    if (second) { kn_l2sc_write(kn_l2sc_hash_files(Sys.getenv("KN_STUDY")), file.path(out, "l2d_s4_stored_hash_files.tsv")) }
    if (!all(res$pass)) { say("STOP S-4a: %d check(s) of 4.1 failed: %s", sum(!res$pass), paste(res$check[!res$pass], collapse = "; ")); return(invisible(1L)) }
    return(invisible(0L))
  }
  if (A$mode == "identity") {
    if (is.null(A$stored_submit)) stop("--stored-submit FILE (the stored array's submit script) is required", call. = FALSE)
    ids <- kn_l2s4_read_tsv(file.path(out, "l2d_s4_identity_set.tsv"), c("dataset_id", "rate_id", "arms"))
    pairs <- do.call(rbind, lapply(seq_len(nrow(ids)), function(i) data.frame(dataset_id = ids$dataset_id[i], rate_id = ids$rate_id[i], arm = strsplit(ids$arms[i], ",", fixed = TRUE)[[1L]], stringsAsFactors = FALSE)))
    # r1 rows of the identity set carry rate_id r1; the file folder of a record is its data set's rate id
    cores <- kn_l2sc_cores(A$stored_submit); tab <- list(); nt <- list()
    for (i in seq_len(nrow(pairs))) {
      g <- pairs[i, ]; fid <- kn_run2_fit_id(g$dataset_id, "karst", g$arm, "L2d-U0"); sid <- kn_run2_fit_id(g$dataset_id, "karst", g$arm, "default")
      nw <- l2d_read_rds(kn_l2sc_file(A$l2d, g$rate_id, fid)); sd <- l2d_read_rds(kn_l2sc_file(A$run2, g$rate_id, sid))
      tab[[i]] <- cbind(data.frame(fit_id = fid, dataset_id = g$dataset_id, arm = g$arm, stringsAsFactors = FALSE), kn_l2d_identity_rows(nw, sd))
      ko <- kn_l2sc_kind(sd$node, kinds); kn <- kn_l2sc_kind(nw$node, kinds)
      nt[[i]] <- data.frame(fit_id = fid, stored_node = as.character(sd$node), new_node = as.character(nw$node), stored_kind = ko, new_kind = kn, kind_equal = !is.na(ko) && !is.na(kn) && identical(ko, kn),
                            stored_cores_per_task = cores, cores_ok = is.finite(cores) && cores == 1L, structure_ok = isTRUE(kn_l2sc_get(nw, "extra", "l2d", "structure_ok")), stringsAsFactors = FALSE)
    }
    tab <- do.call(rbind, tab); nt <- do.call(rbind, nt)
    kn_l2sc_write(tab, file.path(out, "l2d_s4_chk_identity.tsv")); kn_l2sc_write(nt, file.path(out, "l2d_s4_chk_identity_nodes.tsv"))
    kn_l2sc_write(data.frame(node = sort(unique(c(nt$stored_node, nt$new_node)))), file.path(out, "l2d_s4_chk_identity_nodelist.tsv"))   # L2D-S4 fix1 (remark 11): the `node` list for hpc/l2d_form_nodekinds.sh, written whether or not the kinds are known
    n_ok <- sum(tapply(tab$identical, tab$fit_id, all)); n <- length(unique(tab$fit_id))
    say("identity: %d of %d fits equal in every field", n_ok, n)
    if (is.null(kinds)) say("STOP S-4a: no --node-kinds file: the node kinds cannot be compared")
    if (!all(nt$kind_equal)) say("STOP S-4a: %d identity fit(s) ran on a node of another kind than the stored fit (or a kind is unknown)", sum(!nt$kind_equal))
    if (!all(nt$cores_ok)) say("STOP S-4a: the stored array's cores per task is %s, not 1", if (is.finite(cores)) cores else "unknown")
    if (!all(nt$structure_ok)) say("STOP S-4a: %d identity fit(s) failed the structure check", sum(!nt$structure_ok))
    return(invisible(if (n_ok == n && n == nrow(pairs) && all(nt$kind_equal) && all(nt$cores_ok) && all(nt$structure_ok)) 0L else 1L))
  }
  if (A$mode == "carry") {
    if (is.null(A$s3_root) || is.null(A$s3) || is.null(A$s1)) stop("--s3-root, --s3-dir and --s1-dir are required", call. = FALSE)
    fr <- kn_l2s4_read_frame(A$s1)
    s3 <- kn_l2s4_read_tsv(file.path(A$s3, "l2d_s3_fits.tsv"), c("fit_id", "dataset_id", "arm", "variant")); s3 <- s3[s3$variant == "L2d-U2", , drop = FALSE]
    s3$rate_id <- fr$rate_id[match(s3$dataset_id, fr$dataset_id)]
    rows <- list(); nodes <- character(0)
    for (i in seq_len(nrow(s3))) {
      g <- s3[i, ]
      nw <- l2d_read_rds(kn_l2sc_file(A$l2d, g$rate_id, g$fit_id)); old <- l2d_read_rds(kn_l2sc_file(A$s3_root, g$rate_id, g$fit_id))
      r <- kn_l2sc_carry_rows(nw, old, kn_l2sc_kind(nw$node, kinds), kn_l2sc_kind(old$node, kinds))
      rows[[i]] <- cbind(data.frame(fit_id = g$fit_id, stringsAsFactors = FALSE), r, stored_node = as.character(old$node), new_node = as.character(nw$node))
      nodes <- c(nodes, as.character(old$node), as.character(nw$node))
    }
    tab <- do.call(rbind, rows)
    kn_l2sc_write(tab, file.path(out, "l2d_s4_chk_carry.tsv")); kn_l2sc_write(data.frame(node = sort(unique(nodes))), file.path(out, "l2d_s4_chk_carry_nodes.tsv"))
    say("carry-over: %d fits, %d field rows, %d listed within 1e-8 on another kind of node, %d failed", length(unique(tab$fit_id)), nrow(tab), sum(grepl("within", tab$rule) & !tab$identical & tab$pass), sum(!tab$pass))
    if (any(!tab$pass)) { say("STOP S-4a: %d field(s) differ: see l2d_s4_chk_carry.tsv", sum(!tab$pass)); return(invisible(1L)) }
    return(invisible(0L))
  }
  if (A$mode == "timing") {
    P <- kn_l2sc_planned_tables(out); st <- stored_tab()
    tm <- list()
    for (i in seq_len(nrow(P))) {
      f <- kn_l2sc_file(A$l2d, P$rate_id[i], P$fit_id[i]); if (!kn_l2sc_have(f)) next
      sr <- st[match(P$fit_id[i], st$fit_id), , drop = FALSE]
      tm[[length(tm) + 1L]] <- kn_l2sc_timing_row(P[i, , drop = FALSE], l2d_read_rds(f), data.frame(seconds = as.numeric(sr$seconds), peak_memory = as.numeric(sr$peak_memory)), file.info(f)$size, kinds)
    }
    if (!length(tm)) { say("no U2 record exists yet: nothing to time"); return(invisible(1L)) }
    tm <- do.call(rbind, tm); cells <- kn_l2sc_timing_cells(tm)
    kn_l2sc_write(tm, file.path(out, "l2d_s4_timing.tsv")); kn_l2sc_write(cells, file.path(out, "l2d_s4_timing_cells.tsv"))
    say("timed %d fit(s); median T_fit / stored seconds %.3f; median record size %.1f MB", nrow(tm), stats::median(tm$ratio, na.rm = TRUE), stats::median(tm$record_bytes) / 1e6)
    main <- P[P$table == "fit", , drop = FALSE]
    if (nrow(main)) {
      main$stored_seconds <- as.numeric(st$seconds[match(main$fit_id, st$fit_id)])
      est <- kn_l2sc_estimate_main(main, tm, cells)
      kn_l2sc_write(est$rows, file.path(out, "l2d_s4_estimate_main.tsv"))
      say("estimate of the main array: %d rows, %.1f CPU hours; cells that use the pooled medians (fewer than %d timed rows): %s; disk for all records: %.1f GB", nrow(main), est$total_cpu_h, KL2SC$min_cell_timed,
          if (length(est$cells_pooled)) paste(gsub("\r", "/", est$cells_pooled), collapse = ", ") else "none", est$disk_bytes / 1e9)
    }
    return(invisible(0L))
  }
  # health
  scope <- A$scope   # L2D-S4 fix1 (fix 8)
  if (!(scope %in% c("first", "all"))) stop("--scope must be first or all", call. = FALSE)   # L2D-S4 fix1
  P <- kn_l2sc_planned_tables(out)
  P$file_state <- kn_l2sc_states(P, A$l2d, kn_l2sc_failed_ids(A$failed_dir))
  fs <- kn_l2sc_failed_share(P)
  kn_l2sc_write(fs, file.path(out, "l2d_s4_failed_share.tsv"))
  tot <- fs[fs$arm == "all" & fs$rate_set == "all", , drop = FALSE]; print(tot)
  judged <- if (scope == "first") tot[tot$scope == "first", , drop = FALSE] else tot   # L2D-S4 fix1: only the scope asked for is judged
  bad <- judged[judged$above_5pct, , drop = FALSE]
  for (i in seq_len(nrow(bad))) say("STOP %s: the share of failed fits of the %s set is %.3f, above 0.05 (a defect may be at work; row `fail` is not removed by the stop)", if (bad$scope[i] == "first") "S-4a" else "S-4b", bad$scope[i], bad$share_failed[i])
  nc <- judged[judged$n_not_complete > 0L, , drop = FALSE]   # L2D-S4 fix1
  for (i in seq_len(nrow(nc))) say("NOT READABLE: %d planned fit(s) of the %s set are neither complete nor classified as final failures (give --failed-dir with the lists of job missing, or wait)", nc$n_not_complete[i], nc$scope[i])   # L2D-S4 fix1
  invisible(if (nrow(bad) || nrow(nc)) 1L else 0L)   # L2D-S4 fix1: a scope with a pending row is not readable, as the scorer's order 0
}

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_s4_checks_Ver2.R")) {
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_d4_score_lib.R", "kn_d4_table_lib.R", "kn_d4b_score_lib.R", "kn_l1e_lib_Ver3.R", "kn_l2d_lib_Ver3.R",
                "kn_l2d_form_checks_Ver3.R", "kn_l2d_s4_tasks.R"))
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    if (length(commandArgs(trailingOnly = TRUE)) && commandArgs(trailingOnly = TRUE)[[1L]] == "stored") source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_e2_plugins.R"))   # L2D-S4 fix1 (remark 14): the plug-in registry in the setup, before the guard
    argv <- commandArgs(trailingOnly = TRUE)
    if (!length(argv) || !(argv[[1L]] %in% c("stored", "identity", "carry", "timing", "health"))) stop("usage: kn_l2d_s4_checks_Ver2.R stored|identity|carry|timing|health ...", call. = FALSE)
    kn_split_guard_start()                                                             # (3) the guard, LAST
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    quit(status = kn_l2sc_main(argv))
  }
})
