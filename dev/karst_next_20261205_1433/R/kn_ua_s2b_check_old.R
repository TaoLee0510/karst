# kn_ua_s2b_check_old.R -- check A2 (and the pilot run of A5) of stage 2B: the new scorer functions on the stored unit records of 2A-2 (338 pilot data sets, arms of part 1, abm5). A new file.
# Reads records of 2A-1 and 2A-2 (main runs it; only the comparing programs and the table step read there).
#
#   Rscript R/kn_ua_s2b_check_old.R --s2a-root DIR --s2a2-root DIR --tag uN --keys old|new --out DIR
#     --tag: the unit tag of the 2A-2 records that its scoring used.
#     --keys old: old key words, pilot set names, stored distances of 2A-1 as 2A-2 did; compared with score_main and score_default of 2A-2 (A2).
#     --keys new: the key word 2B, seeded distances, no T at the default rate; the tables only, for the second program (A5).
# OUT: a new folder under <study>/results_hpc/ua/ua_s2b_20260101.

KUA2B_KEY_COLS <- c("set", "engine", "arm", "ref", "kind", "reading", "units", "horizon", "rate_id", "design_id", "bin", "version", "nodes", "C", "branch")

# Rows of `mine` against rows of `theirs`, matched by their key columns. Returns list(n, differ, largest, lines).
kua2b_compare_table <- function(mine, theirs, extra_key = character(0)) {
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
  list(n = n, differ = sum(differ), largest = largest, only_mine = sum(!both), only_theirs = sum(!(k(theirs) %in% k(mine))))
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
  files <- kua2b_score_core(W, Walf, recs, info, n_boot)
  dir.create(file.path(out, "kh"), recursive = TRUE, showWarnings = FALSE)
  for (n in names(files)) kn_run2_write_tsv(files[[n]], file.path(out, paste0(n, ".tsv")))
  res <- list()
  if (keys == "old") {
    # the seeded point values of the signal from all starting cells, against column signal_seeded of ua_repro
    repro <- kl2g_read_plain(file.path(s2a2_root, "score_main", "ua_repro.tsv"))
    repro <- repro[repro$engine == "abm5", ]
    seeded <- do.call(rbind, lapply(seq_len(nrow(repro)), function(i) {
      r <- repro[i, ]
      data.frame(set = r$set, arm = r$arm, ref = r$ref, engine = r$engine, signal_seeded = kub22_fig2d(W[W$fit == "true", ], r$set, r$engine, r$arm, r$ref, n_boot, stored = FALSE)$row$estimate, stringsAsFactors = FALSE)
    }))
    kn_run2_write_tsv(seeded, file.path(out, "ua_repro_seeded.tsv"))
    read <- function(dir, name) kl2g_read_plain(file.path(dir, paste0(name, ".tsv")))
    for (n in setdiff(names(files), c("ua_guardrails", "ua_decision", "ua_by_landscape", "ua_controls_by_half", "ua_alfak"))) {
      for (sc in c("score_main", "score_default")) {
        their <- file.path(s2a2_root, sc, paste0(n, ".tsv"))
        if (!file.exists(their)) next
        mine <- kl2g_read_plain(file.path(out, paste0(n, ".tsv")))
        theirs <- kl2g_read_plain(their)
        if (!all(c("set") %in% names(theirs)) && n != "ua_failures") next
        res[[paste(sc, n)]] <- kua2b_compare_table(mine, theirs, extra_key = if (n == "ua_counts") c("status", "message") else character(0))
      }
    }
    # the default-rate comparisons of 2A-2 are in its table ua_default
    res[["score_default ua_default (my ua_diff)"]] <- kua2b_compare_table(kl2g_read_plain(file.path(out, "ua_diff.tsv")), read(file.path(s2a2_root, "score_default"), "ua_default"))
    res[["ua_repro signal_seeded"]] <- kua2b_compare_table(kl2g_read_plain(file.path(out, "ua_repro_seeded.tsv")), repro[, c("set", "arm", "ref", "engine", "signal_seeded")])
  }
  secs <- proc.time()[["elapsed"]] - t0
  if (length(res)) {
    tab <- do.call(rbind, lapply(names(res), function(n) data.frame(table = n, rows_compared = res[[n]]$n, rows_differing = res[[n]]$differ, largest_difference = res[[n]]$largest,
                                                                   only_mine = res[[n]]$only_mine, only_theirs = res[[n]]$only_theirs, stringsAsFactors = FALSE)))
    print(tab, row.names = FALSE)
    kn_run2_write_tsv(tab, file.path(out, "ua_check_old.tsv"))
    cat(sprintf("rows compared %d; rows that differ %d; largest difference %s; %s\n", sum(tab$rows_compared), sum(tab$rows_differing), format(max(tab$largest_difference), digits = 4),
                if (sum(tab$rows_differing) == 0 && sum(tab$rows_compared) > 0) "A2 holds" else "A2 FAILS"))
  }
  cat(sprintf("data sets %d; seconds %.1f; scaled to 1686 data sets: %.2f hours\n", nrow(M$units), secs, secs * 1686 / nrow(M$units) / 3600))
  invisible(res)
}

if (identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_ua_s2b_check_old.R")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  suppressPackageStartupMessages(library(digest))
  if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
  source(file.path(KN_STUDY, "R", "kn_ua_s2b_lib.R"))
  kua2b_load(KN_STUDY)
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
