# kn_trj_score.R -- the checks, the item R run and the table step of line TRJ (PLAN_TRJ step 2.4; design/DT_TRJ.md revision 1, 8, 9, 11).
#   Rscript R/kn_trj_score.R --check-only --label L --truth T --fit T --forecast T --targets T --units T
#       step 3.1: counts of the task tables against N 11.3, presence of every data set, population object and reused record the note names (no value opened: only the run records,
#       the sha256 of the files and the fields status, map_status, prediction_on, n_tp; the first truth-invalid day from package E's truth run records), the eligibility of 9.1, the
#       scored units expected per cell. Writes <L>/tables/trj_presence.tsv (population_id, split, eligible, ...), trj_check_counts.tsv, trj_check_expected.tsv, trj_check.txt
#       (never overwritten). Exit 1 when stop S-T2 holds (the files are written).
#   Rscript R/kn_trj_score.R --repro --label L --score-label S --fit T --forecast T --truth T [--second-label F]
#       step 3.2: items R1 (a, b, c), R3, R4, R5 summary and I1 of N 9.2 on the R sample. F is a one-line file holding the second label's name (the arguments are files). Writes
#       <L>/repro/S/trj_repro.tsv and trj_repro_checks.txt (stay on RED). Exit 1 if any of R1 to R5 fails or R3 did not run.
#   Rscript R/kn_trj_score.R --tables --label L --score-label S --units T --repro-file F
#       step 4.3: the unit table, fit table, identity table (RED), the paired differences, cells, levels, position, Fig. 2d, combined table, counts, identity summary, checks.txt,
#       manifest.tsv and the mirror set (under 20 MB, mirror.sha256) in <L>/score/S/. Refuses a missing unit record, two code hashes among the unit records, a failed item R, a
#       defect, and more than 5% `refit_differs` in a method x arm x rate group (S-T2). Never overwritten.
#   Rscript R/kn_trj_score.R --compare DIR_A DIR_B     step 5.1: recomputation of the mirrored summaries, read by name and nothing else (N 11.2)
#   Rscript R/kn_trj_score.R --code-hash
# Environment: KN_RUN2_OUT, KN_TRJ_OUT (= <KN_RUN2_OUT>/trj/<label>), KN_RUN2_DATASETS, KN_RUN2_POPULATIONS. For a test only (with KN_TRJ_TEST=1): KN_TRJ_NBOOT, the number of resamples.
# Setup order of rule 1 (PLAN_Ver5 5): kn_boot_guard.R first, packages and sources, kn_split_guard_start() LAST; the guard is checked before every read (rule 2).
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
suppressPackageStartupMessages({ library(digest); library(transport) })            # (2) packages and sources
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))
source(file.path(KN_STUDY, "R", "kn_forecast_measures.R"))
source(file.path(KN_STUDY, "R", "kn_e2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_trj_lib.R"))
source(file.path(KN_STUDY, "R", "kn_trj_score_lib.R"))
score_files <- file.path(KN_STUDY, "R", c("kn_trj_score.R", "kn_trj_score_lib.R", "kn_trj_lib.R", "kn_forecast_measures.R", "kn_measures.R", "kn_e2_lib.R", "kn_run2_lib.R",
                                          "kn_split_guard.R", "kn_guard.R", "kn_boot_guard.R"))
code_hash <- kn_run2_sha_text(vapply(score_files, function(f) digest::digest(file = f, algo = "sha256"), ""))
a <- commandArgs(trailingOnly = TRUE)
if (length(a) == 1L && a[[1L]] == "--code-hash") { cat(code_hash, "\n", sep = ""); quit(status = 0L) }
modes <- c("--check-only", "--repro", "--tables", "--compare")
mode <- intersect(a, modes)
valued <- c("--label", "--score-label", "--truth", "--fit", "--forecast", "--targets", "--units", "--repro-file", "--second-label")
if (length(mode) != 1L) stop("usage: kn_trj_score.R --check-only|--repro|--tables|--compare ... | --code-hash", call. = FALSE)
if (mode != "--compare") { bad <- a[grepl("^--", a) & !(a %in% c(modes, valued))]; if (length(bad)) stop("unknown option: ", bad[1L], call. = FALSE) }
opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
abs_path <- function(p) if (is.null(p)) NULL else if (grepl("^/", p)) p else file.path(KN_STUDY, p)
fail <- function(msg, code = 1L, class = "kn_run2_fail") stop(structure(class = unique(c(class, "kn_run2_fail", "error", "condition")), list(message = msg, call = NULL, exit = code)))
checks <- character(0)
note <- function(...) { s <- sprintf(...); checks <<- c(checks, s); cat(s, "\n", sep = "") }
n_boot <- if (identical(Sys.getenv("KN_TRJ_TEST"), "1") && nzchar(Sys.getenv("KN_TRJ_NBOOT"))) as.integer(Sys.getenv("KN_TRJ_NBOOT")) else KTRJ$n_boot

if (mode == "--compare") {                                                         # no data read: two folders of mirrored summaries, by name
  ds <- a[a != "--compare"]
  if (length(ds) != 2L) stop("usage: --compare DIR_A DIR_B", call. = FALSE)
  rd <- function(d) { x <- lapply(KTRJS$mirror_names, function(n) { f <- file.path(d, paste0(n, ".tsv")); if (file.exists(f)) utils::read.delim(f, stringsAsFactors = FALSE, quote = "", colClasses = "character", na.strings = character(0)) else NULL }); names(x) <- KTRJS$mirror_names; x }
  r <- ktrj_compare_sets(rd(ds[1L]), rd(ds[2L]))
  for (nm in names(r$detail)) cat(sprintf("%s: %s\n", nm, r$detail[[nm]]))
  cat(if (r$equal) "recomputation EQUAL (within 1e-9 relative; labels, flags and counts identical)\n" else "recomputation DIFFERS\n")
  quit(status = if (r$equal) 0L else 1L)
}

run2_root <- ktrj_norm(Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2")))
trj_root <- Sys.getenv("KN_TRJ_OUT", "")
trj_base <- file.path(run2_root, "trj")
if (!nzchar(trj_root) || !identical(ktrj_norm(dirname(trj_root)), trj_base) || !ktrj_label_ok(basename(trj_root)))
  stop("KN_TRJ_OUT must be set and be exactly <KN_RUN2_OUT>/trj/<label> (a label of letters, digits, _ . -)", call. = FALSE)
trj_root <- file.path(trj_base, basename(trj_root))
if (!identical(opt("--label"), basename(trj_root))) stop("--label must be the label of KN_TRJ_OUT", call. = FALSE)
if (Sys.getenv("KN_SUPERSEDE") == "1") stop("KN_SUPERSEDE=1 is refused: a TRJ label is never overwritten", call. = FALSE)
ds_root <- Sys.getenv("KN_RUN2_DATASETS", file.path(KN_OUT, "datasets"))
pop_root <- Sys.getenv("KN_RUN2_POPULATIONS", file.path(KN_OUT, "populations"))
slabel <- opt("--score-label")
if (mode %in% c("--repro", "--tables") && !(ktrj_label_ok(slabel %||% ""))) stop(mode, " needs --score-label S (letters, digits, _ . -)", call. = FALSE)

# A completed record: object (optional), run status, sha256 (the file's must be the run record's result_sha256: else a defect); NULL when the file or its run record is absent.
read_done <- function(file, keep = TRUE, fields = NULL) {
  kn_run2_assert_guard()
  rf <- paste0(file, ".run.tsv")
  if (!(file.exists(file) && file.exists(rf))) return(NULL)
  info <- kn_run2_read_record(rf); sha <- kn_run2_sha256(file)
  if (!identical(sha, kn_run2_record_value(info, "result_sha256"))) fail(sprintf("the file's sha256 is not its run record's result_sha256: %s", basename(file)), 1L)
  obj <- if (keep || !is.null(fields)) readRDS(file) else NULL
  list(rec = if (keep) obj else NULL, fields = if (!is.null(fields)) obj[fields] else NULL, status = kn_run2_record_value(info, "status"), sha = sha, info = info)
}
# A target record that a run wrote as an extra output: read only when its sha256 is the one the writing run's record names (audit 2.6, finding 14). `writer`: the writing run's file.
# Returns list(rec, why): rec is NULL (and `why` says why) when the file or the run record is missing or the sha256 is not the one named.
read_target <- function(file, writer) {
  kn_run2_assert_guard()
  rf <- paste0(writer, ".run.tsv")
  if (!file.exists(file)) return(list(rec = NULL, why = "a target record is missing"))
  if (!file.exists(rf)) return(list(rec = NULL, why = "the writing run has no record"))
  ex <- kn_run2_record_value(kn_run2_read_record(rf), "extra_outputs")
  named <- if (is.na(ex) || !nzchar(ex)) character(0) else strsplit(ex, ";", fixed = TRUE)[[1L]]
  if (!(paste0(basename(file), "=", kn_run2_sha256(file)) %in% named)) return(list(rec = NULL, why = "a target record's sha256 is not the one the writing run names in extra_outputs"))
  list(rec = readRDS(file), why = "")
}
status_of <- function(file) { kn_run2_assert_guard(); rf <- paste0(file, ".run.tsv"); if (!(file.exists(file) && file.exists(rf))) return(NA_character_); kn_run2_record_value(kn_run2_read_record(rf), "status") }
write_lines <- function(x, f) { dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); writeLines(x, f) }

main <- function() {
  # ---------------------------------------------------------------------------------------------------------------------------------
  if (mode == "--check-only") {
    need <- c("--truth", "--fit", "--forecast", "--targets", "--units")
    if (!all(need %in% a)) stop("--check-only needs ", paste(need, collapse = " "), call. = FALSE)
    tt <- list(truth = kn_split_guard_start(abs_path(opt("--truth"))), fit = kn_split_guard_start(abs_path(opt("--fit"))), forecast = kn_split_guard_start(abs_path(opt("--forecast"))),
               targets = kn_split_guard_start(abs_path(opt("--targets"))), units = kn_split_guard_start(abs_path(opt("--units"))))
    kn_run2_assert_guard(); if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    tdir <- file.path(trj_root, "tables"); pres_f <- file.path(tdir, "trj_presence.tsv")
    if (file.exists(pres_f)) stop("the presence table exists (never overwritten): ", pres_f, call. = FALSE)
    note("TRJ check-only, code hash %s, note %s", code_hash, KTRJ$note_sha256)
    stops <- character(0); stop_rule <- function(...) { s <- sprintf(...); stops <<- c(stops, s); note("STOP S-T2: %s", s) }
    un <- tt$units; P <- nrow(un)
    # 1. the task tables equal N 11.3
    n_main <- vapply(KTRJ$main_levels, function(l) sum(un$rate_id == l), 0L); n_r1 <- sum(un$rate_id == "r1")
    note("populations: %d (lit1 %d, lit2 %d, lit3 %d, lit4 %d; r1 %d)", P, n_main[["lit1"]], n_main[["lit2"]], n_main[["lit3"]], n_main[["lit4"]], n_r1)
    cc <- ktrj_check_counts(tt, n_main, n_r1)
    for (i in seq_len(nrow(cc))) note("count %-28s expected %6d actual %6d %s", cc$item[i], as.integer(cc$expected[i]), as.integer(cc$actual[i]), if (cc$ok[i]) "ok" else "DIFFERS")
    if (!all(cc$ok)) stop_rule("%d count(s) of the task tables differ from the formulas of N 11.3", sum(!cc$ok))
    if (identical(unname(n_main), unname(KTRJ$expected_full$main)) && n_r1 == KTRJ$expected_full$r1) {
      ac <- ktrj_count_tables(tt); ok_l <- vapply(names(KTRJ$literal_full), function(i) identical(as.integer(ac[[i]]), as.integer(KTRJ$literal_full[[i]])), NA)
      note("the full design: the literal numbers of N 11.3: %s", if (all(ok_l)) "all equal" else paste("DIFFER:", paste(names(KTRJ$literal_full)[!ok_l], collapse = ", ")))
      if (!all(ok_l)) stop_rule("the task tables differ from the literal numbers of N 11.3")
    } else note("the design is not the full one: only the formulas of N 11.3 were applied")
    # 2. the files of dsA, dsB, ds8 and of the population (a completed run record each)
    ds_file <- function(gen, id) file.path(ds_root, gen, paste0(id, ".rds")); pop_file <- function(gen, id) file.path(pop_root, gen, paste0(id, ".rds"))
    has <- function(f) { kn_run2_assert_guard(); file.exists(f) && file.exists(paste0(f, ".run.tsv")) }
    kn_run2_assert_guard()
    pres <- data.frame(population_id = un$population_id, split = un$split, eligible = NA, stringsAsFactors = FALSE)
    pres$dsA_ok <- vapply(seq_len(P), function(i) has(ds_file(un$generator[i], un$ds_t2[i])), NA)
    pres$dsB_ok <- vapply(seq_len(P), function(i) has(ds_file(un$generator[i], un$ds_s4[i])), NA)
    pres$ds8_ok <- vapply(seq_len(P), function(i) has(ds_file(un$generator[i], un$ds_s8[i])), NA)
    pres$pop_ok <- vapply(seq_len(P), function(i) has(pop_file(un$generator[i], un$population_id[i])), NA)
    note("data sets and population objects with a completed record: dsA %d, dsB %d, ds8 %d, population %d of %d", sum(pres$dsA_ok), sum(pres$dsB_ok), sum(pres$ds8_ok), sum(pres$pop_ok), P)
    miss <- !(pres$dsA_ok & pres$dsB_ok & pres$ds8_ok & pres$pop_ok)
    if (any(miss)) stop_rule("%d population(s) lack a data set or the population object (no completed record), first: %s", sum(miss), pres$population_id[miss][1L])
    # 3. package E's reused fit records (N 11.4 item 3): a completed record; the sha256 equals result_sha256; from the record only status, map_status, prediction_on, n_tp
    fcm <- tt$forecast[tt$forecast$item == "main" & tt$forecast$fit_root %in% "E" & nzchar(tt$forecast$fit_ids), , drop = FALSE]
    fcm <- fcm[!duplicated(fcm$fit_ids), , drop = FALSE]
    rows <- vector("list", nrow(fcm)); kn_run2_assert_guard()
    for (i in seq_len(nrow(fcm))) {
      f <- kn_run2_out_file(run2_root, list(kind = "fit", method = fcm$method[i], rate_id = fcm$rate_id[i], row_id = fcm$fit_ids[i]))
      x <- tryCatch(read_done(f, keep = FALSE, fields = c("status", "map_status", "prediction_on", "n_tp")), error = function(e) e)
      oc <- if (inherits(x, "error")) "sha256 differs" else if (is.null(x)) "missing" else if (identical(x$fields$status, "ok")) (if (identical(x$fields$map_status, "ok")) "ok with a map" else "ok without a map") else "recorded error"
      rows[[i]] <- data.frame(case = if (identical(fcm$variant[i], "TRJ-A")) "A" else "B", method = fcm$method[i], arm = fcm$arm[i], rate_id = fcm$rate_id[i], outcome = oc, stringsAsFactors = FALSE)
    }
    fr <- if (length(rows)) do.call(rbind, rows) else data.frame(case = character(0), method = character(0), arm = character(0), rate_id = character(0), outcome = character(0))
    fcnt <- as.data.frame(table(case = fr$case, method = fr$method, arm = fr$arm, rate_id = fr$rate_id, outcome = fr$outcome), stringsAsFactors = FALSE); fcnt <- fcnt[fcnt$Freq > 0L, , drop = FALSE]; names(fcnt)[names(fcnt) == "Freq"] <- "n"
    note("reused fit records: %d read; %s", nrow(fr), paste(names(table(fr$outcome)), table(fr$outcome), collapse = ", "))
    n_pa <- 2L * sum(un$rate_id != "r1") + sum(un$rate_id == "r1")                  # population-arms; six reused fits each: dsA K, A-dev, A-main and dsB K, A-dev, A-main (16,920 = 6 x 2,820; N 11.4 item 3)
    note("reused fit records expected: 6 per population-arm x %d = %d; read %d", n_pa, 6L * n_pa, nrow(fr))
    if (nrow(fr) != 6L * n_pa) stop_rule("the number of reused fit records read (%d) is not 6 per population-arm (%d)", nrow(fr), 6L * n_pa)
    if (any(fr$outcome %in% c("missing", "sha256 differs"))) stop_rule("%d reused fit record(s) are missing or their sha256 differs from the run record's", sum(fr$outcome %in% c("missing", "sha256 differs")))
    # 4. package E's truth object and node file of dsA, and 6. the first truth-invalid day from its run record (no object opened)
    fid <- rep(NA_real_, P); sfit <- rep(NA, P); e_truth_ok <- rep(FALSE, P)
    for (i in seq_len(P)) {
      f <- kn_run2_out_file(run2_root, list(kind = "truth", method = "truth", rate_id = un$rate_id[i], row_id = paste0(un$ds_t2[i], "__truth")))
      kn_run2_assert_guard(); nf <- file.path(dirname(f), paste0(un$ds_t2[i], "__nodes.tsv"))
      if (file.exists(f) && file.exists(paste0(f, ".run.tsv"))) {
        info <- kn_run2_read_record(paste0(f, ".run.tsv")); sha_ok <- identical(kn_run2_sha256(f), kn_run2_record_value(info, "result_sha256"))
        st <- kn_run2_record_value(info, "status"); e_truth_ok[i] <- sha_ok && (identical(st, "error") || file.exists(nf))
        fid[i] <- suppressWarnings(as.numeric(kn_run2_record_value(info, "first_invalid_day"))); sfit[i] <- identical(kn_run2_record_value(info, "scored_fit"), "TRUE")
      }
    }
    pres$e_truth_ok <- e_truth_ok; pres$scored_fit_dsA <- sfit; pres$first_invalid_day <- fid
    note("package E's truth object and node file of dsA: %d of %d present (a truth record with status error has no node file)", sum(e_truth_ok), P)
    if (any(!e_truth_ok)) stop_rule("%d truth object(s) of dsA are missing or their sha256 differs", sum(!e_truth_ok))
    # 5. package E's forecast and target records of dsA and dsB: presence; the eligibility of 9.1 (KARST, default arm, status ok or partial, both data sets)
    e_st <- function(ds, rate, m, armkey) status_of(kn_run2_out_file(run2_root, list(kind = "forecast", method = m, rate_id = rate, row_id = ktrj_fc_id(ds, m, armkey, "none"))))
    kn_run2_assert_guard()
    pres$e_fc_karst_dsA <- vapply(seq_len(P), function(i) e_st(un$ds_t2[i], un$rate_id[i], "karst", ktrj_arm_key("default", un$rate_id[i], "karst")), "")
    pres$e_fc_karst_dsB <- vapply(seq_len(P), function(i) e_st(un$ds_s4[i], un$rate_id[i], "karst", ktrj_arm_key("default", un$rate_id[i], "karst")), "")
    pres$eligible <- pres$e_fc_karst_dsA %in% c("ok", "partial") & pres$e_fc_karst_dsB %in% c("ok", "partial")
    tf <- function(ds, rate) { kn_run2_assert_guard(); f <- file.path(run2_root, "forecasts", "ref_true_landscape", rate, paste0(ds, "__fc_targets.rds")); file.exists(f) }
    pres$e_target_dsA <- vapply(seq_len(P), function(i) tf(un$ds_t2[i], un$rate_id[i]), NA); pres$e_target_dsB <- vapply(seq_len(P), function(i) tf(un$ds_s4[i], un$rate_id[i]), NA)
    note("package E's KARST forecast records (default arm) of dsA and dsB with status ok or partial: %d of %d populations eligible; target records of package E: dsA %d, dsB %d (R2 d is skipped, and counted, where one is absent)",
         sum(pres$eligible), P, sum(pres$e_target_dsA), sum(pres$e_target_dsB))
    if (any(is.na(pres$e_fc_karst_dsA) | is.na(pres$e_fc_karst_dsB))) note("populations with no completed KARST forecast record of package E (dsA or dsB): %d (they are not eligible; a recorded outcome)", sum(is.na(pres$e_fc_karst_dsA) | is.na(pres$e_fc_karst_dsB)))
    # 7. R5 b: the presence of the stored 640-cell draws at tp3 (dsA) and tp5 (dsB), by the field's name only (the data set is opened; no value is kept)
    d3 <- function(gen, id, tp) { f <- ds_file(gen, id); kn_run2_assert_guard(); x <- readRDS(f); key <- ktrj_day_key(x$days[1L] + KTRJ$step_days * (tp - 1L)); r <- !is.null(x$targets[[key]]$d3); rm(x); r }
    pres$d3_dsA_tp3 <- vapply(seq_len(P), function(i) if (pres$dsA_ok[i]) d3(un$generator[i], un$ds_t2[i], 3L) else NA, NA)            # a data set that item 2 found missing is not opened (audit 2.6, finding 14)
    pres$d3_dsB_tp5 <- vapply(seq_len(P), function(i) if (pres$dsB_ok[i]) d3(un$generator[i], un$ds_s4[i], 5L) else NA, NA)
    note("stored 640-cell draws by name: tp3 of dsA %d, tp5 of dsB %d of %d (R5 b is not applicable where a target day has no draw; %d data set(s) not opened because they are missing)",
         sum(pres$d3_dsA_tp3, na.rm = TRUE), sum(pres$d3_dsB_tp5, na.rm = TRUE), P, sum(is.na(pres$d3_dsA_tp3)) + sum(is.na(pres$d3_dsB_tp5)))
    # 6. the scored units expected per cell and trajectory point (upper bounds: an extinct tp day is not visible without opening a population; dsB's scored_fit is read as dsA's)
    ex <- list()
    for (i in seq_len(P)) {
      T0 <- un$cutoff_day[i] - 3 * KTRJ$step_days
      for (case in c("A", "B", "C")) { cd <- ktrj_case_days(case, T0)
        sc <- vapply(cd$day, function(d) ktrj_day_scored(d, fid[i], isTRUE(sfit[i]), TRUE)$scored, NA)
        ex[[length(ex) + 1L]] <- data.frame(type = ktrj_type_of(un$set[i], un$condition_id[i]), rate_id = un$rate_id[i], case = case, point = paste0("tp", cd$tp), scored_upper = sc, stringsAsFactors = FALSE) }
    }
    ex <- do.call(rbind, ex)
    exs <- stats::aggregate(scored_upper ~ type + rate_id + case + point, data = transform(ex, scored_upper = as.integer(scored_upper)), FUN = sum)
    note("populations with a first truth-invalid day: %d; scored units expected (upper bound) over all cells: %d of %d planned", sum(!is.na(fid)), sum(exs$scored_upper), nrow(ex))
    dir.create(tdir, recursive = TRUE, showWarnings = FALSE)
    ktrj_write_tsv(pres, pres_f); ktrj_write_tsv(cc, file.path(tdir, "trj_check_counts.tsv")); ktrj_write_tsv(exs, file.path(tdir, "trj_check_expected.tsv")); ktrj_write_tsv(fcnt, file.path(tdir, "trj_check_reused_fits.tsv"))
    note("written to %s", tdir)
    write_lines(c(checks, if (length(stops)) paste("STOPS:", length(stops)) else "no stop condition"), file.path(tdir, "trj_check.txt"))
    return(invisible(if (length(stops)) 1L else 0L))
  }

  # ---------------------------------------------------------------------------------------------------------------------------------
  if (mode == "--repro") {
    need <- c("--fit", "--forecast", "--truth")
    if (!all(need %in% a)) stop("--repro needs ", paste(need, collapse = " "), call. = FALSE)
    tf <- kn_split_guard_start(abs_path(opt("--fit"))); tc <- kn_split_guard_start(abs_path(opt("--forecast"))); tr <- kn_split_guard_start(abs_path(opt("--truth")))
    kn_run2_assert_guard(); if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    odir <- file.path(trj_root, "repro", slabel); of <- file.path(odir, "trj_repro.tsv")
    if (file.exists(of)) stop("the item R table exists (never overwritten): ", of, call. = FALSE)
    label2 <- NULL
    if (!is.null(opt("--second-label"))) { kn_run2_assert_guard(); l2 <- trimws(readLines(abs_path(opt("--second-label")), n = 1L, warn = FALSE)); if (!ktrj_label_ok(l2)) stop("the second label is not a label", call. = FALSE); label2 <- l2 }
    root2 <- if (is.null(label2)) NULL else file.path(trj_base, label2)
    if (!is.null(root2) && identical(root2, trj_root)) stop("the second label must differ from the first", call. = FALSE)
    note("TRJ repro, code hash %s, note %s; second label %s", code_hash, KTRJ$note_sha256, if (is.null(label2)) "none (R3 will not run)" else label2)
    out <- list(); kn_run2_assert_guard()
    add <- function(row, item, part, method, ok, differ = "", detail = "", ...) out[[length(out) + 1L]] <<- data.frame(split = row$split, population_id = row$population_id, rate_id = row$rate_id, item = item, part = part, method = method,
                                                                                          ok = ok, differ = paste(differ, collapse = ","), detail = detail, stringsAsFactors = FALSE)
    fit_f <- function(root, r) kn_run2_out_file(root, list(kind = "fit", method = r$method, rate_id = r$rate_id, row_id = r$row_id))
    fc_f <- function(root, r) kn_run2_out_file(root, list(kind = "forecast", method = r$method, rate_id = r$rate_id, row_id = r$row_id))
    out_file_e <- function(rate, id) kn_run2_out_file(run2_root, list(kind = "forecast", method = "ref_true_landscape", rate_id = rate, row_id = id))
    # R1 a and R4: a refit against package E's record
    for (i in which(tf$item == "repro" & tf$variant == "TRJ-A-default" | tf$item == "main" & tf$variant == "TRJ-B-default" & tf$method == "karst" & as.logical(tf$r_sample) & tf$arm %in% c("default", "both"))) {
      r <- tf[i, ]; a1 <- read_done(fit_f(trj_root, r)); base_ds <- r$dataset_id
      sid <- kn_run2_fit_id(base_ds, r$method, kn_run2_arm_key("default", r$rate_id, r$method), "default"); s1 <- read_done(kn_run2_out_file(run2_root, list(kind = "fit", method = r$method, rate_id = r$rate_id, row_id = sid)))
      item <- if (r$variant == "TRJ-A-default") "R1a" else "R4"
      if (is.null(a1) || is.null(s1)) { add(r, item, r$variant, r$method, FALSE, detail = if (is.null(a1)) "TRJ record missing" else "package E's record missing"); next }
      z <- if (item == "R1a") ktrj_item_r1a(a1$rec, s1$rec) else ktrj_item_r4(a1$rec, s1$rec)
      add(r, item, r$variant, r$method, z$ok, z$differ)
    }
    # R1 b, R1 c: the TRJ runner forecasts package E's stored fits of dsA at 11, 26, 70
    for (i in which(tc$item == "repro" & tc$variant == "TRJ-A-repro")) {
      r <- tc[i, ]; is_ref <- r$method %in% KR2$references
      a1 <- read_done(fc_f(trj_root, r)); eid <- kn_run2_fc_id(r$dataset_id, r$method, r$arm, "none")
      s1 <- read_done(kn_run2_out_file(run2_root, list(kind = "forecast", method = r$method, rate_id = r$rate_id, row_id = eid)))
      item <- if (is_ref) "R1c" else "R1b"
      if (is.null(a1) || is.null(s1)) { add(r, item, r$variant, r$method, FALSE, detail = if (is.null(a1)) "TRJ record missing" else "package E's record missing"); next }
      z <- tryCatch(ktrj_item_r1b(a1$rec, s1$rec), error = function(e) list(ok = FALSE, differ = paste("error:", conditionMessage(e))))
      add(r, item, r$variant, r$method, z$ok, z$differ)
      if (identical(r$method, "ref_true_landscape")) {                              # the target record of the repro run against package E's
        tt1 <- file.path(dirname(fc_f(trj_root, r)), paste0(r$dataset_id, "__trj_targets_repro.rds")); te <- file.path(run2_root, "forecasts", "ref_true_landscape", r$rate_id, paste0(r$dataset_id, "__fc_targets.rds"))
        x1 <- read_target(tt1, fc_f(trj_root, r)); x2 <- read_target(te, out_file_e(r$rate_id, eid))
        if (is.null(x1$rec) || is.null(x2$rec)) add(r, "R1c", "target record", r$method, FALSE, detail = paste(c(x1$why, x2$why)[nzchar(c(x1$why, x2$why))], collapse = "; "))
        else { z <- ktrj_item_r1c(x1$rec, x2$rec); add(r, "R1c", "target record", r$method, z$ok, z$differ) }
      }
    }
    # R3: the new fits and forecasts of the R sample run again under a second label (default arm)
    r3f <- which(tf$item == "main" & tf$variant %in% KTRJ$new_fit_variants & as.logical(tf$r_sample) & tf$arm %in% c("default", "both"))
    r3c <- which(tc$item == "main" & tc$variant %in% c("TRJ-C", "TRJ-BC") & as.logical(tc$r_sample) & tc$arm %in% c("default", "both"))
    if (is.null(root2)) { if (length(r3f) + length(r3c)) add(tf[1L, ], "R3", "not run", "-", FALSE, detail = "no second label was given (--second-label)") }
    else {
      for (i in r3f) { r <- tf[i, ]; x <- read_done(fit_f(trj_root, r)); y <- read_done(fit_f(root2, r))
        if (is.null(x) || is.null(y)) add(r, "R3", paste0("fit ", r$variant), r$method, FALSE, detail = "a record is missing") else { z <- ktrj_item_r3(x$rec, y$rec, "fit"); add(r, "R3", paste0("fit ", r$variant), r$method, z$ok, z$differ) } }
      for (i in r3c) { r <- tc[i, ]; x <- read_done(fc_f(trj_root, r)); y <- read_done(fc_f(root2, r))
        if (is.null(x) || is.null(y)) add(r, "R3", paste0("forecast ", r$variant), r$method, FALSE, detail = "a record is missing") else { z <- ktrj_item_r3(x$rec, y$rec, "forecast"); add(r, "R3", paste0("forecast ", r$variant), r$method, z$ok, z$differ) }
        if (identical(r$method, "ref_true_landscape")) { f1 <- file.path(dirname(fc_f(trj_root, r)), paste0(ktrj_targets_id(r$dataset_id), ".rds")); f2 <- file.path(dirname(fc_f(root2, r)), paste0(ktrj_targets_id(r$dataset_id), ".rds"))
          x1 <- read_target(f1, fc_f(trj_root, r)); x2 <- read_target(f2, fc_f(root2, r))
          if (is.null(x1$rec) || is.null(x2$rec)) add(r, "R3", "target record", r$method, FALSE, detail = paste(c(x1$why, x2$why)[nzchar(c(x1$why, x2$why))], collapse = "; ")) else { z <- ktrj_item_r3(x1$rec, x2$rec, "target"); add(r, "R3", "target record", r$method, z$ok, z$differ) } } }
    }
    # R5 (and the R2 parts) summary: the truth step's records of every population of the table
    for (i in seq_len(nrow(tr))) {
      r <- tr[i, ]; x <- read_done(file.path(trj_root, "truths", "trj", r$rate_id, paste0(ktrj_truth_row_id(r$ds_s4), ".rds")))
      if (is.null(x)) add(r, "R5", "truth step", "-", FALSE, detail = "the truth step's record is missing")
      else add(r, "R5", "truth step", "-", isTRUE(x$rec$r5_ok) && isTRUE(x$rec$r2_ok) && x$status %in% c("ok", "error"), detail = paste("status", x$status, "collation", x$rec$collation))
    }
    # I1 (information): the trajectory forecast at +26 days against package E's, on the R sample (when the trajectory forecasts exist)
    for (i in which(tc$item == "main" & tc$variant %in% c("TRJ-A", "TRJ-B") & tc$method %in% KR2$fit_methods & as.logical(tc$r_sample) & tc$arm %in% c("default", "both"))) {
      r <- tc[i, ]; x <- read_done(fc_f(trj_root, r)); y <- read_done(kn_run2_out_file(run2_root, list(kind = "forecast", method = r$method, rate_id = r$rate_id, row_id = kn_run2_fc_id(r$dataset_id, r$method, r$arm, "none"))))
      if (is.null(x) || is.null(y)) next
      z <- ktrj_i1_compare(x$rec$q[["26"]], y$rec$q[["26"]])
      add(r, "I1", r$variant, r$method, NA, detail = sprintf("identical %s; largest absolute difference %s", z$identical, format(z$max_abs, digits = 6)))
    }
    R <- ktrj_rbind_fill(out)
    if (is.null(R)) stop("no item R row was found in the tables (the R sample is empty)", call. = FALSE)
    for (it in unique(R$item)) note("item %s: %d compared, %d equal, %d differ", it, sum(R$item == it & !is.na(R$ok)), sum(R$item == it & R$ok %in% TRUE), sum(R$item == it & R$ok %in% FALSE))
    ktrj_write_tsv(R, of); write_lines(checks, file.path(odir, "trj_repro_checks.txt"))
    bad <- R$ok %in% FALSE & R$item %in% c("R1a", "R1b", "R1c", "R3", "R4", "R5")
    if (any(bad)) { message("STOP S-T2: an identity item differs in ", sum(bad), " comparison(s): ", paste(unique(R$item[bad]), collapse = ", ")); return(invisible(1L)) }
    return(invisible(0L))
  }

  # ---------------------------------------------------------------------------------------------------------------------------------
  if (mode == "--tables") {
    if (!all(c("--units", "--repro-file") %in% a)) stop("--tables needs --units T --repro-file F", call. = FALSE)
    planned <- kn_split_guard_start(abs_path(opt("--units"))); f_rep <- abs_path(opt("--repro-file")); kn_run2_assert_guard()
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    odir <- file.path(trj_root, "score", slabel)
    if (file.exists(file.path(odir, "trj_cells.tsv"))) stop("the score label has its tables (never overwritten): ", odir, call. = FALSE)
    repro <- kn_dev_rows(utils::read.delim(f_rep, stringsAsFactors = FALSE, quote = "", comment.char = ""))
    bad <- repro$ok %in% FALSE & repro$item %in% c("R1a", "R1b", "R1c", "R3", "R4", "R5")
    note("TRJ tables, code hash %s, note %s; n_boot %d; item R file %s: %d rows, %d failed", code_hash, KTRJ$note_sha256, n_boot, kn_run2_sha256(f_rep), nrow(repro), sum(bad))
    if (any(bad)) fail(sprintf("item R has %d failed comparison(s) (stop S-T2): the tables are not made", sum(bad)), 1L)
    recs <- list(); miss <- character(0); hashes <- character(0); unit_sha <- character(0); kn_run2_assert_guard()
    for (i in seq_len(nrow(planned))) {
      p <- planned$population_id[i]; x <- read_done(ktrj_units_file(trj_root, planned$rate_id[i], p))
      if (is.null(x)) { miss <- c(miss, p); next }
      if (!identical(x$rec$population_id, p)) fail("a unit record holds another population", 1L)
      recs[[p]] <- x$rec; hashes <- c(hashes, x$rec$code_hash); unit_sha[[p]] <- x$sha
    }
    if (length(miss)) fail(sprintf("%d unit record(s) are missing or not completed (first: %s)", length(miss), miss[1L]), KR2$exit_input_missing, "kn_run2_input_missing")
    if (length(unique(hashes)) != 1L) fail(sprintf("the unit records come from %d code hashes", length(unique(hashes))), 1L)
    unit_list_sha <- kn_run2_sha_text(paste0(names(unit_sha), "=", unit_sha))        # one hash over the ordered list "population=sha256" (the planned order; audit 2.6, finding 9)
    note("unit records: %d (one code hash %s; sha256 over their ordered list %s)", length(recs), hashes[1L], unit_list_sha)
    U <- ktrj_rbind_fill(lapply(recs, `[[`, "units")); Fm <- ktrj_rbind_fill(lapply(recs, `[[`, "fits")); Id <- ktrj_rbind_fill(lapply(recs, `[[`, "identity")); RF <- ktrj_rbind_fill(lapply(recs, `[[`, "refits"))
    if (any(Id$ok %in% FALSE)) fail(sprintf("%d identity part(s) failed in the unit records (a defect)", sum(Id$ok %in% FALSE)), 1L)
    rate_of <- stats::setNames(planned$rate_id, planned$population_id)
    # the 5% rule (N 4.3): refit_differs by method x arm x rate. The rate is the row's own (population ids hold `__`; never parsed from fit_id); an NA rate is a defect
    if (!is.null(RF)) {
      st <- ktrj_refit_stop(RF, rate_of); RF <- st$RF; rg <- st$groups
      note("refit_differs: %d of %d refits; groups over 5%%: %d of %d", sum(RF$refit_differs), nrow(RF), sum(rg$stop), nrow(rg))
      if (any(rg$stop)) fail(sprintf("stop S-T2: more than 5%% refit_differs in %d method x arm x rate group(s), first %s", sum(rg$stop), paste(rg[rg$stop, ][1L, c("method", "arm", "rate_id")], collapse = "/")), 1L)
    }
    pa <- 2L * sum(planned$rate_id != "r1") + sum(planned$rate_id == "r1")
    note("unit rows %d (92 per population-arm x %d = %d planned); fit rows %d; identity rows %d", nrow(U), pa, 92L * pa, nrow(Fm), nrow(Id))
    if (nrow(U) != 92L * pa) fail(sprintf("the unit table has %d rows, the plan 92 per population-arm (%d)", nrow(U), 92L * pa), 1L)
    opts <- list(n_boot = n_boot, full = TRUE)
    t0 <- proc.time()[["elapsed"]]
    c1 <- ktrj_cells1(U, opts); c2 <- ktrj_cells2(Fm, opts); cells <- ktrj_rbind_fill(list(c1, c2))
    lv <- ktrj_levels(U, Fm, opts); ps <- ktrj_position(U, opts); f2d <- ktrj_fig2d(U, opts); cn <- ktrj_counts(U, Fm)
    main_rows <- cells[cells$type %in% KTRJ$types & cells$rate_set %in% c(KTRJ$main_levels, "r1"), , drop = FALSE]
    comb <- ktrj_rbind_fill(list(ktrj_combined(main_rows, "default"), ktrj_combined(main_rows, "oracle")))
    ids <- ktrj_identity_summary(Id, rate_of)
    note("cells: %d (analysis 1 %d, analysis 2 %d), labels %s; levels %d; position %d; Fig. 2d %d; combined %d (%.1f s)", nrow(cells), NROW(c1), NROW(c2), paste(names(table(cells$label)), table(cells$label), collapse = ", "),
         NROW(lv), NROW(ps), NROW(f2d), NROW(comb), proc.time()[["elapsed"]] - t0)
    mir <- list(trj_cells = ktrj_mirror_cells(cells), trj_levels = lv, trj_position = ps, trj_fig2d = f2d, trj_combined = comb, trj_counts = cn, trj_identity_summary = ids)
    ktrj_check_mirror(mir, ids = c(planned$population_id, planned$ds_t2, planned$ds_s4, planned$ds_s8))
    dir.create(odir, recursive = TRUE, showWarnings = FALSE)
    red <- c(ktrj_write_tsv(U, file.path(odir, "trj_units.tsv.gz"), gz = TRUE), ktrj_write_tsv(Fm, file.path(odir, "trj_fits.tsv.gz"), gz = TRUE), ktrj_write_tsv(Id, file.path(odir, "trj_identity.tsv.gz"), gz = TRUE),
             ktrj_write_tsv(cells, file.path(odir, "trj_cells_all.tsv.gz"), gz = TRUE))
    mfiles <- vapply(names(mir), function(n) { if (is.null(mir[[n]])) mir[[n]] <- data.frame(); ktrj_write_tsv(mir[[n]], file.path(odir, paste0(n, ".tsv"))) }, "")
    note("mirror set: %d files, %.2f MB (limit %.0f MB)", length(mfiles), ktrj_mirror_bytes(mfiles) / 1e6, KTRJ$mirror_max_bytes / 1e6)
    ktrj_check_mirror_size(mfiles)
    write_lines(checks, file.path(odir, "checks.txt"))
    mir_files <- c(mfiles, file.path(odir, "checks.txt"))
    ktrj_check_mirror_size(mir_files)
    write_lines(sprintf("%s  %s", vapply(mir_files, kn_run2_sha256, ""), basename(mir_files)), file.path(odir, "mirror.sha256"))
    outf <- c(red, mir_files, file.path(odir, "mirror.sha256"))
    mf <- rbind(data.frame(kind = "note", path = "design/DT_TRJ.md", sha256 = KTRJ$note_sha256, stringsAsFactors = FALSE), data.frame(kind = "code_hash", path = "R/kn_trj_score.R", sha256 = code_hash, stringsAsFactors = FALSE),
                data.frame(kind = "n_boot", path = "bootstrap resamples", sha256 = as.character(n_boot), stringsAsFactors = FALSE),
                data.frame(kind = "input", path = basename(c(abs_path(opt("--units")), f_rep)), sha256 = vapply(c(abs_path(opt("--units")), f_rep), kn_run2_sha256, ""), stringsAsFactors = FALSE),
                data.frame(kind = "unit_records", path = sprintf("%d unit records in the order of the unit table, sha256 over 'population=sha256' lines", length(unit_sha)), sha256 = unit_list_sha, stringsAsFactors = FALSE),
                data.frame(kind = "output", path = basename(outf), sha256 = vapply(outf, kn_run2_sha256, ""), stringsAsFactors = FALSE))
    ktrj_write_tsv(mf, file.path(odir, "manifest.tsv"))
    cat(sprintf("tables written to %s\n", odir))
    return(invisible(0L))
  }
}

r <- tryCatch(main(), error = function(e) e)
if (inherits(r, "error")) {
  code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else
          if (grepl(KR2$resource_error, conditionMessage(r), ignore.case = TRUE)) KR2$exit_memory else
          if (inherits(r, "ktrj_defect")) 1L else if (!is.null(r$exit)) r$exit else 1L
  message("kn_trj_score: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
  quit(status = code)
}
quit(status = as.integer(r))
