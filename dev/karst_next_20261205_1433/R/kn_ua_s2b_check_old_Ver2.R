# kn_ua_s2b_check_old_Ver2.R -- made from R/kn_ua_s2b_check_old.R (sha256 e035bedc9b1bd0277a60efc276b293dcf2c95736f5e2ee3295ea6390d8d30874) by UA_2B.1f (briefs/UA_2B.1f_fix.md). Changed: M-2 (sources the scorer); S-2 fixed list of tables for each scoring, every table printed; tables built as 2A-2 built them under the old keys.
# kn_ua_s2b_check_old_Ver2.R -- check A2 (and the pilot run of A5) of stage 2B: the new scorer functions on the stored unit records of 2A-2 (338 pilot data sets, arms of part 1, abm5). A new file.
# Reads records of 2A-1 and 2A-2 (main runs it; only the comparing programs and the table step read there).
#
#   Rscript R/kn_ua_s2b_check_old_Ver2.R --s2a-root DIR --s2a2-root DIR --tag uN --keys old|new --out DIR
#     --tag: the unit tag of the 2A-2 records that its scoring used.
#     --keys old: old key words, pilot set names, stored distances of 2A-1 as 2A-2 did; compared with score_main and score_default of 2A-2 (A2).
#     --keys new: the key word 2B, seeded distances, no T at the default rate; the tables only, for the second program (A5).
# OUT: a new folder under <study>/results_hpc/ua/ua_s2b_20260101.

KUA2B_KEY_COLS <- c("set", "engine", "arm", "ref", "kind", "reading", "units", "horizon", "rate_id", "design_id", "bin", "version", "nodes", "C", "branch")

# The tables that each scoring of 2A-2 must be compared on. A table of the list that is absent on a side, that gives no compared row, or that holds rows of part 1 arms on abm5 on the side of 2A-2
# only, fails. ua_default of 2A-2 is compared with ua_diff. Every other table that both sides have is compared too (a differing row fails).
# In the trial on the real pilot records every table of score_main had rows; in score_default only ua_sel and ua_sel_by_day had none, so they are not on the list of score_default.
KUA2B_A2_TABLES <- list(
  score_main = c("ua_ls", "ua_w1", "ua_start_share", "ua_sel", "ua_sel_by_day", "ua_beside_design", "ua_beside_bins", "ua_diff", "ua_diff_by_day", "ua_w1_diff", "ua_per_major", "ua_by_rate",
                 "ua_fig2d", "ua_fig2d_by_day", "ua_sel_rate", "ua_d_i", "ua_guard52", "ua_counts", "ua_failures", "ua_close_pairs", "ua_no_distance", "kh/ua_kh"),
  score_default = c("ua_ls", "ua_w1", "ua_start_share", "ua_default", "ua_counts", "ua_failures", "ua_close_pairs", "ua_no_distance", "kh/ua_kh"))

# A row of 2A-2 of the arms of part 1 on abm5.
kua2b_part1 <- function(t) {
  ok <- function(a) a %in% c("-", NA) | (sub("\\+default$", "", a) %in% KUB2B$arms)
  arm <- if ("arm" %in% names(t)) t$arm else if ("C" %in% names(t)) t$C else rep(NA, nrow(t))
  ok(arm) & (if ("ref" %in% names(t)) ok(t$ref) else TRUE) & (if ("engine" %in% names(t)) t$engine %in% "abm5" else TRUE)
}
# Rows of `mine` against rows of `theirs`, matched by their key columns.
kua2b_compare_table <- function(mine, theirs, extra_key = character(0)) {
  if (identical(names(mine), "empty") || identical(names(theirs), "empty")) {
    only <- if (identical(names(theirs), "empty")) 0L else sum(kua2b_part1(theirs))
    return(list(n = 0L, differ = 0L, largest = 0, only_mine = 0L, only_theirs = only, both_empty = identical(names(mine), "empty") && identical(names(theirs), "empty")))
  }
  cols <- intersect(names(mine), names(theirs))
  keys <- intersect(c(KUA2B_KEY_COLS, extra_key), cols)
  k <- function(x) do.call(paste, c(x[keys], sep = "\r"))
  i <- match(k(mine), k(theirs))
  both <- !is.na(i)
  n <- sum(both); differ <- logical(n); largest <- 0
  a <- mine[both, , drop = FALSE]; b <- theirs[i[both], , drop = FALSE]
  for (col in setdiff(cols, keys)) {
    x <- as.character(a[[col]]); y <- as.character(b[[col]])
    nx <- suppressWarnings(as.numeric(x)); ny <- suppressWarnings(as.numeric(y))
    num <- !is.na(nx) & !is.na(ny)
    d <- ifelse(num, abs(nx - ny), 0)
    if (any(num)) largest <- max(largest, d[num])
    bad <- ifelse(is.na(x) | is.na(y), is.na(x) != is.na(y), ifelse(num, d > 1e-12, x != y))
    differ <- differ | bad
  }
  lost <- !(k(theirs) %in% k(mine))
  list(n = n, differ = sum(differ), largest = largest, only_mine = sum(!both), only_theirs = sum(lost & kua2b_part1(theirs)), both_empty = FALSE)
}

# Every table of one scoring of 2A-2 against mine. Returns one row per table, with its state.
kua2b_compare_scoring <- function(out, s2a2_root, sc, made) {
  read <- function(f) kl2g_read_plain(f)
  theirs_dir <- file.path(s2a2_root, sc)
  names_all <- union(KUA2B_A2_TABLES[[sc]], c(made, sub("\\.tsv$", "", c(list.files(theirs_dir, "\\.tsv$"), file.path("kh", list.files(file.path(theirs_dir, "kh"), "\\.tsv$"))))))
  names_all <- setdiff(names_all, c("ua_guardrails", "ua_decision", "ua_by_landscape", "ua_controls_by_half", "ua_alfak", "ua_repro", "ua_manifest", "kh/"))
  do.call(rbind, lapply(names_all, function(n) {
    listed <- n %in% KUA2B_A2_TABLES[[sc]]
    mine <- file.path(out, paste0(if (n == "ua_default") "ua_diff" else n, ".tsv")); their <- file.path(theirs_dir, paste0(n, ".tsv"))
    row <- function(state, r = NULL) data.frame(scoring = sc, table = n, listed = listed, rows_compared = if (is.null(r)) 0L else r$n, rows_differing = if (is.null(r)) 0L else r$differ,
      largest_difference = if (is.null(r)) 0 else r$largest, only_mine = if (is.null(r)) 0L else r$only_mine, only_theirs_part1 = if (is.null(r)) 0L else r$only_theirs, state = state, stringsAsFactors = FALSE)
    if (!file.exists(mine) || !file.exists(their)) return(row(if (listed) "FAIL absent" else "skipped: not on both sides"))
    r <- kua2b_compare_table(read(mine), read(their), extra_key = if (n == "ua_counts") c("status", "message") else character(0))
    state <- if (r$differ > 0) "FAIL differs" else if (!listed) "not listed" else if (r$only_theirs > 0) "FAIL rows of 2A-2 only" else if (r$n == 0 && (listed || !r$both_empty)) "FAIL nothing compared" else if (r$both_empty) "ok, empty on both" else "ok"
    row(state, r)
  }))
}

# The unit records of one mode of 2A-2, cut to the arms of part 1 on abm5.
kua2b_old_records <- function(s2a2_root, tag, mode) {
  u <- kl2g_read_table(file.path(s2a2_root, "tables", kub22_units_table_old(mode)))
  recs <- lapply(seq_len(nrow(u)), function(i) kua2_read_done(kub22_units_file(s2a2_root, tag, u$rate_id[i], u$dataset_id[i], mode))$rec)
  cut <- function(r) {
    base <- function(a) sub("\\+.*$", "", a)
    ok <- function(x) x$engine == "abm5" & base(x$arm) %in% KUB2B$arms & (x$fit %in% c("true", "default"))
    r$members <- r$members[ok(r$members), , drop = FALSE]
    r$state <- r$state[ok(r$state), , drop = FALSE]
    if (!is.null(r$kh)) r$kh <- r$kh[base(r$kh$arm) %in% KUB2B$arms & !grepl("balance_free|initial_free", r$kh$arm), , drop = FALSE]
    r
  }
  list(units = u, recs = lapply(recs, cut))
}
kub22_units_table_old <- function(mode) paste0("tasks_ua_s2a2_units", if (mode == "main") "" else paste0("_", mode), ".tsv")

kua2b_check_old <- function(study, s2a_root, s2a2_root, tag, keys, out, n_boot = KUS$n_boot, cells_file = NULL) {
  if (!(keys %in% c("old", "new"))) kua2b_stop("--keys is old or new")
  root <- file.path(study, "results_hpc", "ua", KUB2B$test_label)
  if (!startsWith(out, paste0(root, "/")) || file.exists(out)) kua2b_stop("refused: --out is a new folder under the test label")
  kua2b_keys(if (keys == "old") "old" else "2B", "test")
  kua2b_sets("pilot")
  on.exit({ kua2b_keys("2B"); kua2b_sets("2B") })
  t0 <- proc.time()[["elapsed"]]
  M <- kua2b_old_records(s2a2_root, tag, "main"); D <- kua2b_old_records(s2a2_root, tag, "default")
  recs <- c(M$recs, D$recs)
  W <- kua2b_frame_of(recs, study, cells_file)
  # the stored distances of 2A-1 (made without a seed), from its unit records
  reuse <- kl2g_read_plain(file.path(s2a2_root, "tables", "ua_s2a2_reuse.tsv"))
  old <- kub22_stored_frame(lapply(M$units$dataset_id, function(d) {
    k <- reuse[reuse$dataset_id == d & reuse$role == "unit_2a1", ]
    x <- kua2_read_done(file.path(study, k$file))
    if (!identical(x$sha, k$sha256)) kua2b_stop("a unit record of 2A-1 differs from the one of the table step of 2A-2")
    x$rec
  }))
  if (keys == "old") W <- kub22_add_stored(W, old) else W <- W[W$arm != "T+default", , drop = FALSE]
  s1 <- kl2g_read_table(file.path(s2a_root, "tables", "tasks_ua_s2a_units.tsv"))
  info <- M$units
  info$set <- info$pilot_set; info$ua_half <- "pilot"
  j <- match(info$dataset_id, s1$dataset_id)
  info$unit_label <- s1$unit_root[j]; info$unit_row_id <- s1$unit_row_id[j]; info$unit_sha <- s1$unit_sha[j]
  Walf <- rbind(W, kua2b_alfak_rows(W, kua2b_stored_members(study, info)))
  files <- kua2b_score_core(W, Walf, recs, info, n_boot, as_2a2 = keys == "old")
  dir.create(file.path(out, "kh"), recursive = TRUE, showWarnings = FALSE)
  for (n in names(files)) kn_run2_write_tsv(files[[n]], file.path(out, paste0(n, ".tsv")))
  res <- NULL
  if (keys == "old") {
    # the seeded point values of the signal from all starting cells, against column signal_seeded of ua_repro
    repro <- kl2g_read_plain(file.path(s2a2_root, "score_main", "ua_repro.tsv"))
    repro <- repro[repro$engine == "abm5", ]
    seeded <- do.call(rbind, lapply(seq_len(nrow(repro)), function(i) {
      r <- repro[i, ]
      data.frame(set = r$set, arm = r$arm, ref = r$ref, engine = r$engine, signal_seeded = kub22_fig2d(W[W$fit == "true", ], r$set, r$engine, r$arm, r$ref, n_boot, stored = FALSE)$row$estimate, stringsAsFactors = FALSE)
    }))
    kn_run2_write_tsv(seeded, file.path(out, "ua_repro_seeded.tsv"))
    tab <- rbind(kua2b_compare_scoring(out, s2a2_root, "score_main", names(files)), kua2b_compare_scoring(out, s2a2_root, "score_default", names(files)))
    r <- kua2b_compare_table(kl2g_read_plain(file.path(out, "ua_repro_seeded.tsv")), repro[, c("set", "arm", "ref", "engine", "signal_seeded")])
    tab <- rbind(tab, data.frame(scoring = "score_main", table = "ua_repro signal_seeded", listed = TRUE, rows_compared = r$n, rows_differing = r$differ, largest_difference = r$largest,
                                 only_mine = r$only_mine, only_theirs_part1 = r$only_theirs, state = if (r$differ > 0 || r$n == 0 || r$only_theirs > 0) "FAIL" else "ok", stringsAsFactors = FALSE))
    res <- tab
  }
  secs <- proc.time()[["elapsed"]] - t0
  if (keys == "old") {
    print(res, row.names = FALSE, width = 250)
    kn_run2_write_tsv(res, file.path(out, "ua_check_old.tsv"))
    cat(sprintf("rows compared %d; rows that differ %d; largest difference %s; tables that fail %d; %s\n", sum(res$rows_compared), sum(res$rows_differing), format(max(res$largest_difference), digits = 4),
                sum(startsWith(res$state, "FAIL")), if (!any(startsWith(res$state, "FAIL")) && sum(res$rows_compared) > 0) "A2 holds" else "A2 FAILS"))
  }
  cat(sprintf("data sets %d; seconds %.1f; scaled to 1686 data sets: %.2f hours\n", nrow(M$units), secs, secs * 1686 / nrow(M$units) / 3600))
  invisible(res)
}

if (identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_ua_s2b_check_old_Ver2.R")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  suppressPackageStartupMessages(library(digest))
  if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
  source(file.path(KN_STUDY, "R", "kn_ua_s2b_lib_Ver2.R"))
  kua2b_load(KN_STUDY)
  sys.source(file.path(KN_STUDY, "R", "kn_ua_s2b_score_Ver2.R"), globalenv())
  args <- commandArgs(trailingOnly = TRUE)
  opt <- function(k) { i <- match(k, args); if (is.na(i) || i == length(args)) stop("missing option ", k, call. = FALSE); args[[i + 1L]] }
  r <- tryCatch({
    kua2b_code_check(KN_STUDY)
    kub22_guard_on(KN_STUDY)
    kn_split_guard_start()
    kua2b_check_old(KN_STUDY, kl2g_abs(opt("--s2a-root"), KN_STUDY), kl2g_abs(opt("--s2a2-root"), KN_STUDY), opt("--tag"), opt("--keys"), kl2g_abs(opt("--out"), KN_STUDY))
  }, error = function(e) e)
  if (inherits(r, "error")) {
    message("kn_ua_s2b_check_old: ", conditionMessage(r))
    quit(status = if (!is.null(r$exit)) r$exit else 1L)
  }
}
