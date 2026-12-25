# kn_l1e_fc_score.R -- the checks, the item R run and the table step of stage F (step F.3; design/D1e_FORECAST.md 3.4, 4.3, 9, 10).
#   Rscript R/kn_l1e_fc_score.R --check-only --baseline T --d4 T --ol1b T --ol1c-map F --truth-cells F --label L
#       F.5: counts, presence of every planned record, identity (a) per data set, the counts of not-acted data sets and base landscapes of
#       P1, P2, P4, P5 (4.3), the cells file with its sha256. Writes <fc>/tables/l1e_fc_presence.tsv, l1e_fc_check_counts.tsv, l1e_fc_check.txt
#       (a label folder <fc> = <KN_L1E_FC_OUT>; the files are never overwritten). Exit 1 when a stop condition S-F2 holds (the files are written).
#   Rscript R/kn_l1e_fc_score.R --repro --tasks T --score-label S
#       item R (3.4): F-default against K0 on every row of item `repro`; writes <fc>/repro/S/l1e_fc_repro.tsv (stays on RED; outside the score folders, audit B1). Exit 1 if any differs.
#   Rscript R/kn_l1e_fc_score.R --tables --units-table T --truth-cells F --score-label S [--repro-file F]
#       F.7: unit table, pair table and the mirrored summaries from the unit records; refuses a defect of item D or S, a main pair that fails
#       (b), a failed item R, two code hashes among the unit records, a missing unit record. Writes <fc>/score/S/ (never overwritten).
#       Item S reads the one parameter set KL1F$item_s_params (option A, Tao 2026-12-17, ledger 517: 1e-12; W1 values 1e-6; ratio through ratio_consistency; win_wasserstein ties exempt).
#   Rscript R/kn_l1e_fc_score.R --compare DIR_A DIR_B     F.7 recomputation of the eight mirrored summaries, read by name and nothing else: equal within 1e-9 * max(1, |value|); labels, flags, counts identical
#   Rscript R/kn_l1e_fc_score.R --code-hash
# Environment: KN_RUN2_OUT (package E's folder; read only), KN_L1E_FC_OUT (<KN_RUN2_OUT>/l1e_fc/<label>). Setup order of rule 1 (PLAN_Ver6 5):
# kn_boot_guard.R first, packages and sources, kn_split_guard_start() LAST; the guard is checked before every read loop (rule 2).
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
suppressPackageStartupMessages({ library(digest); library(transport) })            # (2) packages and sources
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))
source(file.path(KN_STUDY, "R", "kn_forecast_measures.R"))
source(file.path(KN_STUDY, "R", "kn_e4_lib.R"))
source(file.path(KN_STUDY, "R", "kn_e2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_l1e_lib.R"))
source(file.path(KN_STUDY, "R", "kn_l1e_fc_lib.R"))
score_files <- file.path(KN_STUDY, "R", c("kn_l1e_fc_score.R", "kn_l1e_fc_lib.R", "kn_e4_lib.R", "kn_forecast_measures.R", "kn_measures.R", "kn_e2_lib.R", "kn_l1e_lib.R",
                                          "kn_run2_lib.R", "kn_split_guard.R", "kn_guard.R", "kn_boot_guard.R"))
code_hash <- kn_run2_sha_text(vapply(score_files, function(f) digest::digest(file = f, algo = "sha256"), ""))
a <- commandArgs(trailingOnly = TRUE)
if (length(a) == 1L && a[[1L]] == "--code-hash") { cat(code_hash, "\n", sep = ""); quit(status = 0L) }
modes <- c("--check-only", "--repro", "--tables", "--compare")
mode <- intersect(a, modes)
valued <- c("--baseline", "--d4", "--ol1b", "--ol1c-map", "--truth-cells", "--tasks", "--units-table", "--score-label", "--repro-file")
if (length(mode) != 1L) stop("usage: kn_l1e_fc_score.R --check-only|--repro|--tables|--compare ... | --code-hash", call. = FALSE)
opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
abs_path <- function(p) if (is.null(p)) NULL else if (grepl("^/", p)) p else file.path(KN_STUDY, p)
run2_root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
fc_root <- Sys.getenv("KN_L1E_FC_OUT", "")
fc_base <- file.path(kl1f_norm(run2_root), "l1e_fc")
if (mode != "--compare" && (!nzchar(fc_root) || !startsWith(kl1f_norm(fc_root), paste0(fc_base, "/"))))
  stop("KN_L1E_FC_OUT must be set and lie below <KN_RUN2_OUT>/l1e_fc/ (the label folder)", call. = FALSE)
fail <- function(msg, code = 1L, class = "kn_run2_fail") stop(structure(class = unique(c(class, "kn_run2_fail", "error", "condition")), list(message = msg, call = NULL, exit = code)))
checks <- character(0)
note <- function(...) { s <- sprintf(...); checks <<- c(checks, s); cat(s, "\n", sep = "") }
read_done <- function(file, with_rec = TRUE) {
  kn_run2_assert_guard(); rf <- paste0(file, ".run.tsv")
  if (!(file.exists(file) && file.exists(rf))) return(NULL)
  info <- kn_run2_read_record(rf)
  list(rec = if (with_rec) readRDS(file) else NULL, status = kn_run2_record_value(info, "status"), result_sha = kn_run2_record_value(info, "result_sha256"),
       sha_now = kn_run2_sha256(file), parent_sha = kn_run2_record_value(info, "cmp:input_sha256:dataset"), node = kn_run2_record_value(info, "node"))
}
read_cells <- function(f) { x <- utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = ""); if ("split" %in% names(x)) x <- kn_dev_rows(x); x }
expected <- list(iso = c(lit1 = 198L, lit2 = 162L, lit3 = 180L, r1 = 360L), chr = c(lit1 = 198L, lit2 = 162L, lit3 = 180L, r1 = 180L), ctx = c(lit1 = 198L, lit2 = 162L, lit3 = 180L, r1 = 180L))

if (mode == "--compare") {                                                         # no data read: two folders of mirrored summaries
  ds <- a[a != "--compare"]
  if (length(ds) != 2L) stop("usage: --compare DIR_A DIR_B", call. = FALSE)
  # exactly the eight mirrored summaries, by name (audit B1): nothing else of the folder is read (the item R table lives outside the score folder)
  rd <- function(d) { x <- lapply(KL1F$mirror_names, function(n) { f <- file.path(d, paste0(n, ".tsv")); if (file.exists(f)) utils::read.delim(f, stringsAsFactors = FALSE, quote = "", colClasses = "character", na.strings = character(0)) else NULL }); names(x) <- KL1F$mirror_names; x[!vapply(x, is.null, NA)] }
  r <- kl1f_compare_tables(rd(ds[1L]), rd(ds[2L]))
  for (nm in names(r$detail)) cat(sprintf("%s: %s\n", nm, r$detail[[nm]]))
  cat(if (r$equal) "recomputation EQUAL (within 1e-9 relative; labels, flags and counts identical)\n" else "recomputation DIFFERS\n")
  quit(status = if (r$equal) 0L else 1L)
}

main <- function() {
  # ---------------------------------------------------------------------------------------------------------------------------------
  if (mode == "--check-only") {
    if (!all(c("--baseline", "--d4", "--ol1b", "--ol1c-map", "--truth-cells") %in% a)) stop("--check-only needs --baseline --d4 --ol1b --ol1c-map --truth-cells", call. = FALSE)
    f_base <- abs_path(opt("--baseline")); f_d4 <- abs_path(opt("--d4")); f_ol1b <- abs_path(opt("--ol1b")); f_map <- abs_path(opt("--ol1c-map")); f_cells <- abs_path(opt("--truth-cells"))
    tab_base <- kn_split_guard_start(f_base); tab_d4 <- kn_split_guard_start(f_d4); tab_ol1b <- kn_split_guard_start(f_ol1b); map <- kn_split_guard_start(f_map)
    kn_run2_assert_guard(); if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    tdir <- file.path(fc_root, "tables")
    if (file.exists(file.path(tdir, "l1e_fc_presence.tsv"))) stop("the presence table exists (never overwritten): ", file.path(tdir, "l1e_fc_presence.tsv"), call. = FALSE)
    note("F.5 check-only, code hash %s, note %s", code_hash, KL1F$note_sha256)
    stops <- character(0); stop_rule <- function(...) { s <- sprintf(...); stops <<- c(stops, s); note("STOP S-F2: %s", s) }
    ds <- kl1f_planned_ds(tab_ol1b)
    ct <- table(factor(ds$group, KL1F$groups), factor(ds$rate_id, KL1F$rate_ids))
    note("planned data sets: %d", nrow(ds))
    for (g in KL1F$groups) { got <- ct[g, ]; ok <- identical(as.integer(got), as.integer(expected[[g]][KL1F$rate_ids])); note("  group %s: %s (expected %s): %s", g, paste(names(got), got, collapse = ", "), paste(expected[[g]], collapse = "/"), if (ok) "as in N 9" else "DIFFERS from N 9") }
    fr <- kl1f_check_fit_rows(ds, list(tab_base, tab_d4, tab_ol1b))
    note("planned fit rows in the fit tables: %d of %d", fr$n_planned - nrow(fr$missing), fr$n_planned)
    if (!fr$ok) stop_rule("%d planned fit row(s) are not in the fit tables", nrow(fr$missing))
    cells <- read_cells(f_cells)
    note("cells file %s: %d rows, sha256 %s", basename(f_cells), nrow(cells), kn_run2_sha256(f_cells))
    mm <- map[map$variant %in% c("O-L1c", "O-L1c+B7b") & map$dataset_id %in% ds$dataset_id[ds$group == "iso"], , drop = FALSE]
    mg <- tapply(mm$frame_group, mm$dataset_id, function(z) paste(sort(unique(z)), collapse = ","))
    note("frozen mapping: %d iso data sets with a group (A %d, B %d, C %d); group C rows %d (2 variants each: at most %d forecasts)", length(mg), sum(mg == "A"), sum(mg == "B"), sum(mg == "C"), sum(mg == "C"), 2L * sum(mg == "C"))
    fit_file <- function(d, rate, v) kn_run2_out_file(run2_root, list(kind = "fit", method = "karst", rate_id = rate, row_id = kl1f_fit_id(d, rate, v)))
    e_file <- function(d, rate, m) kn_run2_out_file(run2_root, list(kind = "forecast", method = kl1f_e_method(m), rate_id = rate, row_id = kl1f_e_fc_id(d, rate, m)))
    kn_run2_assert_guard()
    rows <- list()
    for (i in seq_len(nrow(ds))) {
      d <- ds$dataset_id[i]; rate <- ds$rate_id[i]
      fs <- stats::setNames(lapply(setdiff(KL1F$fit_variants, c("O-L1c", "O-L1c+B7b")), function(v) read_done(fit_file(d, rate, v), with_rec = v %in% c("O-L1", "O-L1+B7b", "O-L1b", "O-L1b+B7b"))), setdiff(KL1F$fit_variants, c("O-L1c", "O-L1c+B7b")))
      kept <- !is.null(fs[["default"]]) && identical(fs[["default"]]$status, "ok")
      k0 <- read_done(e_file(d, rate, "K0"))
      ida <- if (kept) kl1f_id_a(k0, list(id = kl1f_fit_id(d, rate, "default"), sha_now = fs[["default"]]$sha_now, result_sha = fs[["default"]]$result_sha)) else list(ok = NA, reason = "not kept")
      st <- function(m) { x <- read_done(e_file(d, rate, m), with_rec = FALSE); if (is.null(x)) "absent" else x$status }
      tf <- ke4_target_file(run2_root, list(rate_id = rate, dataset_id = d)); rf <- ke4_true_ref_file(run2_root, list(rate_id = rate, dataset_id = d))
      ref_ok <- file.exists(rf) && file.exists(paste0(rf, ".run.tsv")); ref_st <- if (ref_ok) kn_run2_record_value(kn_run2_read_record(paste0(rf, ".run.tsv")), "status") else "absent"
      miss <- names(fs)[vapply(fs, is.null, NA)]
      acts <- vapply(c("P1", "P2", "P4", "P5"), function(p) { pr <- KL1F$pairs[KL1F$pairs$pair == p, ]; kl1f_acted(if (is.null(fs[[pr$fit_first]])) NULL else list(status = fs[[pr$fit_first]]$status, acts = fs[[pr$fit_first]]$rec$extra[["oracle"]][["acts"]]), pr$acts_key) }, NA)
      rows[[i]] <- data.frame(split = ds$split[i], dataset_id = d, group = ds$group[i], rate_id = rate, base_id = as.character(ds$base_seed[i]), kept = kept,
                              default_fit_status = if (is.null(fs[["default"]])) "absent" else fs[["default"]]$status, n_fit_missing = length(miss), fit_missing = paste(miss, collapse = ","),
                              k0_status = if (is.null(k0)) "absent" else k0$status, k0_eligible = !is.null(k0) && k0$status %in% c("ok", "partial"), id_a_k0 = ida$ok, id_a_reason = ida$reason,
                              target_present = file.exists(tf), ref_status = ref_st, a_dev_status = st("A-dev"), a_main_status = st("A-main"), n_status = st("N"),
                              acts_P1 = acts[["P1"]], acts_P2 = acts[["P2"]], acts_P4 = acts[["P4"]], acts_P5 = acts[["P5"]], stringsAsFactors = FALSE)
      rm(fs, k0)
    }
    P <- .kl1f_bind(rows)
    # audit C7 (N 1, third row): the O-L1c group C fit records (O-L1c and O-L1c+B7b) of the kept iso data sets: present, ok, with a map
    gc_ids <- intersect(names(mg)[mg == "C"], P$dataset_id[P$kept])
    cc <- list()
    for (d in gc_ids) { rate <- ds$rate_id[match(d, ds$dataset_id)]
      for (v in c("O-L1c", "O-L1c+B7b")) { x <- read_done(fit_file(d, rate, v))
        cc[[length(cc) + 1L]] <- data.frame(present = !is.null(x), ok = !is.null(x) && identical(x$status, "ok"), has_map = !is.null(x) && !is.null(x$rec$map), stringsAsFactors = FALSE) } }
    cc <- if (length(cc)) .kl1f_bind(cc) else data.frame(present = logical(0), ok = logical(0), has_map = logical(0))
    note("O-L1c group C fit records of kept data sets: %d planned, %d present, %d with status ok, %d with a map", 2L * length(gc_ids), sum(cc$present), sum(cc$ok), sum(cc$has_map))
    if (any(!cc$present)) stop_rule("%d planned O-L1c group C fit record(s) are missing (no completed run record)", sum(!cc$present))
    shared <- tapply(ds$group, as.character(ds$base_seed), function(z) length(unique(z)))
    note("base ids shared by more than one group: %d of %d (audit C4; the pooled D0 keys base landscapes by the base id alone)", sum(shared > 1L), length(shared))
    note("kept data sets (default fit record ok): %d of %d (n_ds_no_default %d)", sum(P$kept), nrow(P), sum(!P$kept))
    for (g in KL1F$groups) for (r in KL1F$rate_ids) { x <- P[P$group == g & P$rate_id == r, ]; note("  %s / %s: planned %d, kept %d", g, r, nrow(x), sum(x$kept)) }
    K <- P[P$kept, , drop = FALSE]
    if (any(K$n_fit_missing > 0L)) stop_rule("%d kept data set(s) miss a planned fit record (no completed run record), e.g. %s: %s", sum(K$n_fit_missing > 0L), K$dataset_id[K$n_fit_missing > 0L][1L], K$fit_missing[K$n_fit_missing > 0L][1L])
    note("K0 present for %d kept data sets (ok or partial %d); identity (a) holds for %d, fails or K0 absent for %d (F-default replaces them)", sum(K$k0_status != "absent"), sum(K$k0_eligible), sum(K$id_a_k0 %in% TRUE), sum(!(K$id_a_k0 %in% TRUE)))
    if (any(P$k0_status == "absent" & P$default_fit_status == "absent")) stop_rule("%d data set(s) have no K0 record and no default fit record (e.g. %s)", sum(P$k0_status == "absent" & P$default_fit_status == "absent"), P$dataset_id[P$k0_status == "absent" & P$default_fit_status == "absent"][1L])
    tmiss <- K$ref_status == "ok" & !K$target_present
    if (any(tmiss)) stop_rule("%d kept data set(s) have a completed ok true-landscape run but no target record", sum(tmiss))
    note("target records: present for %d kept data sets; reference run status %s", sum(K$target_present), paste(names(table(K$ref_status)), table(K$ref_status), collapse = ", "))
    note("package E members (kept): A-dev %s; A-main %s; N %s", paste(names(table(K$a_dev_status)), table(K$a_dev_status), collapse = ", "), paste(names(table(K$a_main_status)), table(K$a_main_status), collapse = ", "), paste(names(table(K$n_status)), table(K$n_status), collapse = ", "))
    # the noise-floor counts (4.3): data sets and base landscapes where the pair's option did not act, in the main cell and in the widest pooling
    cnt <- list()
    for (p in KL1F$noise_pairs) {
      col <- paste0("acts_", p); no <- K[K[[col]] %in% FALSE, , drop = FALSE]
      main_c <- no[no$group == "iso" & no$rate_id %in% c("lit1", "lit2", "lit3"), , drop = FALSE]
      cnt[[length(cnt) + 1L]] <- data.frame(pair = p, scope = c("main cell", "widest pooling"), n_ds_not_acted = c(nrow(main_c), nrow(no)),
                                            n_base_not_acted = c(length(unique(main_c$base_id)), length(unique(no$base_id))),
                                            n_ds_acted = c(sum(K[[col]][K$group == "iso" & K$rate_id %in% c("lit1", "lit2", "lit3")] %in% TRUE), sum(K[[col]] %in% TRUE)), stringsAsFactors = FALSE)
      note("%s: not-acted data sets %d (base landscapes %d) in the main cell; %d (%d) in the widest pooling", p, cnt[[length(cnt)]]$n_ds_not_acted[1L], cnt[[length(cnt)]]$n_base_not_acted[1L], cnt[[length(cnt)]]$n_ds_not_acted[2L], cnt[[length(cnt)]]$n_base_not_acted[2L])
      if (nrow(no) == 0L) stop_rule("%s has 0 not-acted data sets in the widest pooling: its noise floor cannot be measured", p)
    }
    dir.create(tdir, recursive = TRUE, showWarnings = FALSE)
    kl1f_write_tsv(P, file.path(tdir, "l1e_fc_presence.tsv")); kl1f_write_tsv(.kl1f_bind(cnt), file.path(tdir, "l1e_fc_check_counts.tsv"))
    writeLines(c(checks, if (length(stops)) paste("STOPS:", length(stops)) else "no stop condition"), file.path(tdir, "l1e_fc_check.txt"))
    note("written to %s", tdir)
    return(invisible(if (length(stops)) 1L else 0L))
  }

  # ---------------------------------------------------------------------------------------------------------------------------------
  if (mode == "--repro") {
    f_tasks <- abs_path(opt("--tasks")); sl <- opt("--score-label")
    if (is.null(f_tasks) || is.null(sl) || !kl1f_label_ok(sl)) stop("--repro needs --tasks T --score-label S", call. = FALSE)
    tab <- kn_split_guard_start(f_tasks); kn_run2_assert_guard()
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    odir <- file.path(fc_root, "repro", sl); of <- file.path(odir, "l1e_fc_repro.tsv")      # outside the score folder (audit B1)
    if (file.exists(of)) stop("the item R table exists (never overwritten): ", of, call. = FALSE)
    rp <- tab[tab$item == "repro", , drop = FALSE]
    if (!nrow(rp)) stop("the task table has no item R row", call. = FALSE)
    rp$hash <- vapply(rp$dataset_id, function(d) digest::digest(enc2utf8(paste0(KL1F$repro_prefix, d)), algo = "sha256", serialize = FALSE), "")
    out <- list(); kn_run2_assert_guard()
    for (i in seq_len(nrow(rp))) {
      d <- rp$dataset_id[i]; rate <- rp$rate_id[i]
      k0 <- read_done(kn_run2_out_file(run2_root, list(kind = "forecast", method = "karst", rate_id = rate, row_id = kl1f_e_fc_id(d, rate, "K0"))))
      f <- read_done(kl1f_fc_file(fc_root, rate, kl1f_fc_id(d, rate, "F-default")))
      r <- if (is.null(k0) || is.null(f)) list(ok = FALSE, differ = if (is.null(k0)) "K0 record missing" else "F-default record missing") else kl1f_item_r(f$rec, k0$rec)
      rk <- rank(rp$hash[rp$group == rp$group[i] & rp$rate_id == rate], ties.method = "first")[match(rp$hash[i], rp$hash[rp$group == rp$group[i] & rp$rate_id == rate])]
      out[[i]] <- data.frame(split = rp$split[i], dataset_id = d, group = rp$group[i], rate_id = rate, rank = rk, ok = r$ok, differ = paste(r$differ, collapse = ","),
                             node_K0 = if (is.null(k0)) NA_character_ else k0$node, node_F = if (is.null(f)) NA_character_ else f$node, stringsAsFactors = FALSE)
      note("item R %s %s rank %d: %s (nodes %s / %s)", rp$group[i], rate, rk, if (r$ok) "identical" else paste("DIFFERS:", paste(r$differ, collapse = ",")), out[[i]]$node_K0, out[[i]]$node_F)
    }
    R <- .kl1f_bind(out); dir.create(odir, recursive = TRUE, showWarnings = FALSE)
    kl1f_write_tsv(R, of)
    note("item R: %d of %d identical", sum(R$ok), nrow(R))
    if (!all(R$ok)) { message("STOP S-F2: item R differs in ", sum(!R$ok), " of ", nrow(R), " reproductions"); return(invisible(1L)) }
    return(invisible(0L))
  }

  # ---------------------------------------------------------------------------------------------------------------------------------
  if (mode == "--tables") {
    f_units <- abs_path(opt("--units-table")); f_cells <- abs_path(opt("--truth-cells")); sl <- opt("--score-label"); f_rep <- abs_path(opt("--repro-file"))
    if (is.null(f_units) || is.null(f_cells) || is.null(sl) || !kl1f_label_ok(sl)) stop("--tables needs --units-table T --truth-cells F --score-label S [--repro-file F]", call. = FALSE)
    if (is.null(f_rep)) f_rep <- file.path(fc_root, "repro", sl, "l1e_fc_repro.tsv")
    planned <- kn_split_guard_start(f_units); kn_run2_assert_guard()
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    odir <- file.path(fc_root, "score", sl)
    if (file.exists(file.path(odir, "l1e_fc_cells.tsv"))) stop("the score label has its tables (never overwritten): ", odir, call. = FALSE)
    cells <- read_cells(f_cells)
    repro <- if (file.exists(f_rep)) kn_dev_rows(utils::read.delim(f_rep, stringsAsFactors = FALSE, quote = "", comment.char = "")) else NULL
    note("F.7 tables, code hash %s, note %s; cells file sha256 %s; item R file %s", code_hash, KL1F$note_sha256, kn_run2_sha256(f_cells), if (is.null(repro)) "absent" else kn_run2_sha256(f_rep))
    recs <- list(); miss <- character(0); hashes <- character(0); kn_run2_assert_guard()
    for (i in seq_len(nrow(planned))) {
      d <- planned$dataset_id[i]; rate <- planned$rate_id[i]
      x <- read_done(kl1f_units_file(fc_root, rate, d))
      if (is.null(x)) { miss <- c(miss, d); next }
      if (!identical(x$rec$id$dataset_id, d)) fail("a unit record holds another data set", 1L)
      recs[[d]] <- x$rec; hashes <- c(hashes, x$rec$code_hash)
    }
    if (length(miss)) fail(sprintf("%d unit record(s) are missing or not completed (first: %s)", length(miss), miss[1L]), KR2$exit_input_missing, "kn_run2_input_missing")
    if (length(unique(hashes)) != 1L) fail(sprintf("the unit records come from %d code hashes", length(unique(hashes))), 1L)
    note("unit records: %d (one code hash %s)", length(recs), hashes[1L])
    res <- tryCatch(kl1f_assemble(recs, planned, cells, repro, require_repro = TRUE), kl1f_defect = function(e) e)
    if (inherits(res, "kl1f_defect")) fail(conditionMessage(res), 1L)
    res$checks <- c(checks, res$checks)
    files <- kl1f_write_outputs(res, odir, ids = planned$dataset_id)
    mir <- c(files[grepl("\\.tsv$", files)], file.path(odir, "checks.txt"))
    writeLines(sprintf("%s  %s", vapply(mir, kn_run2_sha256, ""), basename(mir)), file.path(odir, "mirror.sha256"))
    mf <- rbind(data.frame(kind = "note", path = "design/D1e_FORECAST.md", sha256 = KL1F$note_sha256, stringsAsFactors = FALSE),
                data.frame(kind = "code_hash", path = "R/kn_l1e_fc_score.R", sha256 = code_hash, stringsAsFactors = FALSE),
                data.frame(kind = "input", path = basename(c(f_units, f_cells, if (!is.null(repro)) f_rep)), sha256 = vapply(c(f_units, f_cells, if (!is.null(repro)) f_rep), kn_run2_sha256, ""), stringsAsFactors = FALSE),
                data.frame(kind = "output", path = basename(files), sha256 = vapply(files, kn_run2_sha256, ""), stringsAsFactors = FALSE))
    kl1f_write_tsv(mf, file.path(odir, "manifest.tsv"))
    if (!isTRUE(res$issued)) message("STOP S-F3: a noise floor of P1, P2, P4 or P5 did not pass: none of the five main labels is issued (see l1e_fc_outcome.tsv)")
  cat(sprintf("labels issued: %s; seed reading: %s; written to %s\n", res$issued, res$seed_reading, odir))
    return(invisible(0L))
  }

}

r <- tryCatch(main(), error = function(e) e)
if (inherits(r, "error")) {
  code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else
          if (grepl(KR2$resource_error, conditionMessage(r), ignore.case = TRUE)) KR2$exit_memory else
          if (!is.null(r$exit)) r$exit else 1L
  message("kn_l1e_fc_score: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
  quit(status = code)
}
quit(status = as.integer(r))
