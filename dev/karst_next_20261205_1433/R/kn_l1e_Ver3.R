# Version 3 (2026-12-17, fix3): sources R/kn_l1e_lib_Ver3.R (a data set with no large edge, or no edge, is not a defect: step 1.8 array 25458713 task 2); the rest is Version 2.
# Version 2 (2026-12-17, fix2): the cross-check against the frozen D1c mapping runs only for data sets with planned O-L1c rows (iso); chr and ctx have none
#   (defect of the step 1.7 check job 25458708). Everything else is R/kn_l1e.R (e9156857), which stays as it is.
# kn_l1e_Ver3.R -- the large-step information profile (PLAN_OL1e step 1.4; design/D1e_PROFILE.md revision 1, sha256 018c1952...).
# Reads existing truth objects, fit records and score records of the development data sets; makes no fit. Exploratory tables for the
# gate note of step 1.9; the labels and the outcome mapping of 7.6 are in R/kn_l1e_lib_Ver3.R (written before any result exists).
#
#   Rscript R/kn_l1e_Ver3.R --baseline T --d4 T --ol1b T --truth-cells F --group iso|chr|ctx --label NAME [--out DIR]
#                      [--ol1c-map F] [--ol1c-scores F] [--datasets F] [--sample K] [--check-only]
#     --baseline     tasks_run2_fit_baseline.tsv (karst default, alfak-dev, alfak-main; absolute or relative to KN_STUDY)
#     --d4           tasks_run2_fit_d4.tsv (B7b, O-L1, O-L1+B7b, ...)
#     --ol1b         tasks_d4b_fit_ol1b.tsv (O-L1b, O-L1b+B7b); O-L1c is a logical variant made from these rows (iso only)
#     --truth-cells  truth_cells.tsv of R/kn_run2_truth_counts.R (consequence 4 of DESIGN 11)
#     --group        one group per job (iso 900 data sets, chr 720, ctx 720); with --check-only it may be left out (all groups)
#     --label, --out the output folder is <out>/<label>/<group>/ (default <out> = <KN_RUN2_OUT>/l1e); never overwritten
#     --ol1c-map     the frozen D1c mapping (<run2>/ol1c_20261214/mapping.tsv): cross-check of the O-L1c group of each data set (step 1.7 names it)
#     --ol1c-scores  <run2>/ol1c_20261214/scores.rds: the stored measures of the O-L1c records (reproduction); optional
#     --datasets     the design table of the data sets (default design/tables/datasets.tsv of the study): dt = cutoff_day - t0 (U1)
#     --targets F    TEST ONLY: replaces the built-in reproduction targets of section 9 (hpc/l1e_job_submit.sh refuses it; the run says so in checks.txt)
#     --sample K     --check-only reads the content of K data sets per group and rate (default 3; 0 = tables and run records only)
#     --check-only   counts, presence of every planned record, dt assertion, scales, U3-U5 facts; writes nothing
# Setup in the order of rule 1 (PLAN_Ver6 5): kn_guard first (kn_boot_guard.R), packages and sources, kn_split_guard_start() LAST;
# kn_run2_assert_guard() before the read loop and for every data set (rule 2). Every table with a `split` column is read through the guard.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
suppressPackageStartupMessages(library(digest))                                    # (2) packages and sources
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))
source(file.path(KN_STUDY, "R", "kn_d4_score_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d4_table_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d4b_score_lib.R"))
source(file.path(KN_STUDY, "R", "kn_l1e_lib_Ver3.R"))
a <- commandArgs(trailingOnly = TRUE)
valued <- c("--baseline", "--d4", "--ol1b", "--truth-cells", "--ol1c-map", "--ol1c-scores", "--datasets", "--group", "--label", "--out", "--sample", "--targets")
bad <- a[grepl("^--", a) & !(a %in% c(valued, "--check-only"))]
if (length(bad)) stop("unknown option: ", bad[1L], call. = FALSE)
opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
check_only <- "--check-only" %in% a
group <- opt("--group"); label <- opt("--label", format(Sys.time(), "%Y%m%dT%H%M%S")); out_opt <- opt("--out"); n_sample <- as.integer(opt("--sample", "3"))
if (!grepl("^[A-Za-z0-9_.-]+$", label)) stop("--label: letters, digits, _ . - only", call. = FALSE)
if (is.null(group) && !check_only) stop("--group iso|chr|ctx is required (one job per group)", call. = FALSE)
if (!is.null(group) && !(group %in% KL1E$groups)) stop("--group must be one of ", paste(KL1E$groups, collapse = ", "), call. = FALSE)
abs_path <- function(p) if (is.null(p)) NULL else if (grepl("^/", p)) p else file.path(KN_STUDY, p)
need <- c("--baseline", "--d4", "--ol1b", "--truth-cells")
if (!all(need %in% a)) stop("usage: kn_l1e_Ver3.R --baseline T --d4 T --ol1b T --truth-cells F --group G --label NAME [--out DIR] [--ol1c-map F] [--ol1c-scores F] [--datasets F] [--sample K] [--check-only]", call. = FALSE)
f_base <- abs_path(opt("--baseline")); f_d4 <- abs_path(opt("--d4")); f_ol1b <- abs_path(opt("--ol1b")); f_cells <- abs_path(opt("--truth-cells"))
f_map <- abs_path(opt("--ol1c-map")); f_scores <- abs_path(opt("--ol1c-scores"))
f_design <- abs_path(opt("--datasets", file.path("design", "tables", "datasets.tsv")))
f_targets <- abs_path(opt("--targets"))
code_files <- file.path(KN_STUDY, "R", c("kn_l1e_Ver3.R", "kn_l1e_lib_Ver3.R", "kn_measures.R", "kn_d4_score_lib.R", "kn_d4_table_lib.R", "kn_d4b_score_lib.R",
                                        "kn_run2_lib.R", "kn_split_guard.R", "kn_guard.R", "kn_boot_guard.R"))
code_hash <- kn_run2_sha_text(vapply(code_files, function(f) digest::digest(file = f, algo = "sha256"), ""))
tab_base <- kn_split_guard_start(f_base)                                           # (3) the task tables, through the guard,
tab_d4 <- kn_split_guard_start(f_d4); tab_ol1b <- kn_split_guard_start(f_ol1b)     #     LAST setup step
design <- kn_split_guard_start(f_design)
map <- if (!is.null(f_map)) kn_split_guard_start(f_map) else NULL
kn_run2_assert_guard()
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)   # rule 2

checks <- character(0)
note <- function(...) { s <- sprintf(...); checks <<- c(checks, s); cat(s, "\n", sep = "") }
note("D1e profile %s, code hash %s, %s", KL1E$version, code_hash, format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"))
note("note: design/D1e_PROFILE.md sha256 %s", KL1E$note_sha256)

# ---- the planned rows ----
P <- kl1e_plan(list(tab_base, tab_d4, tab_ol1b), if (is.null(group)) KL1E$groups else group)
ds <- P$ds; plan <- P$plan
if (!all(c("dataset_id", "cutoff_day", "t0") %in% names(design))) stop("the design table of the data sets lacks dataset_id, cutoff_day or t0", call. = FALSE)
if (!all(ds$dataset_id %in% design$dataset_id)) stop("a planned data set has no development row in the design table of the data sets", call. = FALSE)
dts <- vapply(seq_len(nrow(ds)), function(i) kl1e_dt(design[match(ds$dataset_id[i], design$dataset_id), , drop = FALSE]), 0)
names(dts) <- ds$dataset_id
note("dt = cutoff_day - t0 of the guarded design row, asserted in {11, 26, 70} for %d data sets: PASS (11: %d, 26: %d, 70: %d)", nrow(ds), sum(dts == 11), sum(dts == 26), sum(dts == 70))
ct <- table(ds$group, factor(ds$rate_id, levels = c("lit1", "lit2", "lit3", "r1")))
for (g in rownames(ct)) note("planned data sets, group %s: %d (%s)", g, sum(ct[g, ]), paste(colnames(ct), ct[g, ], sep = " ", collapse = ", "))
if ("iso" %in% rownames(ct)) note("expected iso 900 (lit1 198, lit2 162, lit3 180, r1 360), chr 720, ctx 720: %s",
  if (all(ct["iso", ] == KL1E$expected_iso[colnames(ct)])) "iso rate counts as expected" else "iso rate counts DIFFER from the expectation")
for (g in rownames(ct)) if (sum(ct[g, ]) != KL1E$expected_group[[g]]) note("WARNING: group %s has %d planned data sets, expected %d", g, sum(ct[g, ]), KL1E$expected_group[[g]])

cells_tc <- utils::read.delim(f_cells, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character")
if ("split" %in% names(cells_tc)) cells_tc <- kn_dev_rows(cells_tc)
note("truth cells %s: %d rows", basename(f_cells), nrow(cells_tc))

run2_root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
exists2 <- function(f) file.exists(f) && file.exists(paste0(f, ".run.tsv"))
fit_file <- function(row_id, rate_id, method) kn_run2_out_file(run2_root, list(kind = "fit", method = method, rate_id = rate_id, row_id = row_id))
truth_file <- function(dataset_id, rate_id) kd4_truth_file(run2_root, list(rate_id = rate_id, dataset_id = dataset_id))
read_rds <- function(f) { kn_run2_assert_guard(); readRDS(f) }
rec_status <- function(f) { kn_run2_assert_guard(); v <- kn_run2_record_value(kn_run2_read_record(paste0(f, ".run.tsv")), "status"); if (is.na(v)) "unknown" else v }
# the stored measures of a fit (reproduction, section 9): D4b score records (default, B7b, O-L1b, O-L1b+B7b), stage-2 score records
# (O-L1, O-L1+B7b; the same names), and the O-L1c score table
ol1c_scores <- NULL
if (!is.null(f_scores)) { kn_run2_assert_guard(); ol1c_scores <- kn_dev_rows(readRDS(f_scores)) }
stored_of <- function(row_id, rate_id) {
  for (d in c("scores_d4b", "scores")) {
    f <- file.path(run2_root, d, "karst", rate_id, paste0(row_id, "__score.rds"))
    if (file.exists(f)) { s <- read_rds(f); m <- s[["measures", exact = TRUE]]; if (is.data.frame(m) && nrow(m) == 1L && identical(s[["status", exact = TRUE]], "ok")) return(m) else return(NULL) }
  }
  if (!is.null(ol1c_scores)) { r <- ol1c_scores[ol1c_scores$fit_id == row_id & !(ol1c_scores$reused %in% TRUE), , drop = FALSE]; if (nrow(r) == 1L) return(r) }
  NULL
}
# one data set: the truth object and the planned fit records (a missing record is NULL)
load_dataset <- function(row, pr) {
  kn_run2_assert_guard()
  tf <- truth_file(row$dataset_id, row$rate_id)
  tr <- if (exists2(tf)) read_rds(tf) else NULL
  fits <- list(); stored <- list()
  for (k in seq_len(nrow(pr))) {
    if (!is.null(fits[[pr$row_id[k]]]) || pr$row_id[k] %in% names(fits)) next
    f <- fit_file(pr$row_id[k], pr$rate_id[k], pr$method[k])
    fits[pr$row_id[k]] <- list(if (exists2(f)) read_rds(f) else NULL)
    if (!is.null(fits[[pr$row_id[k]]]) && !pr$method[k] %in% c("alfak-dev", "alfak-main")) { s <- stored_of(pr$row_id[k], pr$rate_id[k]); if (!is.null(s)) stored[[pr$row_id[k]]] <- s }
  }
  list(truth = tr, fits = fits, stored = stored)
}
n_map_checked <- 0L; n_map_nogroup <- 0L; n_map_notplanned <- 0L
process <- function(i) {
  row <- ds[i, ]; pr <- plan[plan$dataset_id == row$dataset_id, , drop = FALSE]
  x <- load_dataset(row, pr)
  if (is.null(x$truth) || is.null(x$truth$truth)) return(list(missing = "truth"))
  r <- kl1e_dataset(row, x$truth$truth, x$fits, dts[[row$dataset_id]], pr, x$stored)
  has_ol1c <- any(plan$dataset_id == row$dataset_id & plan$variant %in% c("O-L1c", "O-L1c+B7b"))   # Version 2: O-L1c is planned for iso only
  if (!is.null(map) && has_ol1c && !is.na(r$info$frame_group)) {   # cross-check against the frozen D1c mapping (U2): the group of each O-L1c row (F5: a missing row is a defect)
    for (v in c("O-L1c", "O-L1c+B7b")) {
      mm <- map[map$dataset_id == row$dataset_id & map$variant == v, , drop = FALSE]
      if (nrow(mm) != 1L) kl1e_defect(sprintf("no single row of the frozen mapping for %s, %s (%d rows)", row$dataset_id, v, nrow(mm)))
      if (!identical(as.character(mm$frame_group), r$info$frame_group))
        kl1e_defect(sprintf("%s: the O-L1c group %s of the record differs from the frozen mapping's %s (%s)", row$dataset_id, r$info$frame_group, mm$frame_group, v))
      n_map_checked <<- n_map_checked + 1L
    }
  } else if (!is.null(map) && has_ol1c) n_map_nogroup <<- n_map_nogroup + 1L
  else if (!is.null(map)) n_map_notplanned <<- n_map_notplanned + 1L
  r
}

# ---- --check-only: counts, presence of every planned record, dt, scales, U3-U5 facts; writes nothing ----
if (check_only) {
  kn_run2_assert_guard()
  note("check only: nothing is written")
  note("U1: dt assertion above; the fit's own dt is confirmed by step 1.7 in R/kn_e2_fit.R (the check reads the interval between the two time points, not a horizon)")
  phys <- plan[!plan$logical, , drop = FALSE]
  for (g in sort(unique(ds$group))) {
    ids <- ds$dataset_id[ds$group == g]
    for (w in c("oracle", "default", "both")) for (v in KL1E$variants) {
      p <- phys[phys$dataset_id %in% ids & phys$view == w & phys$variant == v, , drop = FALSE]
      if (!nrow(p)) next
      pres <- vapply(seq_len(nrow(p)), function(k) exists2(fit_file(p$row_id[k], p$rate_id[k], p$method[k])), NA)
      st <- vapply(seq_len(nrow(p)), function(k) if (pres[k]) rec_status(fit_file(p$row_id[k], p$rate_id[k], p$method[k])) else "absent", "")
      note("records %s / view %s / %s: planned %d, present %d (status ok %d, error %d, other %d), missing %d%s", g, w, v, nrow(p), sum(pres), sum(st == "ok"), sum(st == "error"),
           sum(pres & !(st %in% c("ok", "error"))), sum(!pres), if (v %in% KL1E$alfak_variants) "; alfak errors are counted as outcomes" else "")
      if (v %in% KL1E$karst_variants) {   # F2: the score records, by file name only (nothing is read)
        a1 <- sum(file.exists(file.path(run2_root, "scores_d4b", "karst", p$rate_id, paste0(p$row_id, "__score.rds"))))
        a2 <- sum(file.exists(file.path(run2_root, "scores", "karst", p$rate_id, paste0(p$row_id, "__score.rds"))))
        a3 <- if (is.null(ol1c_scores)) 0L else sum(p$row_id %in% ol1c_scores$fit_id)
        note("score records %s / view %s / %s: fit records present %d; score record found %d (scores_d4b %d, scores %d, O-L1c table %d)", g, w, v, sum(pres), a1 + a2 + a3, a1, a2, a3)
      }
    }
    lg <- plan[plan$logical & plan$dataset_id %in% ids & plan$view != "default", , drop = FALSE]
    if (nrow(lg)) {
      pres <- vapply(seq_len(nrow(lg)), function(k) exists2(fit_file(lg$row_id[k], lg$rate_id[k], lg$method[k])), NA)
      note("O-L1c (logical variants, group %s): %d planned rows; physical O-L1c records present for %d (group C only; groups A and B read the O-L1b or default record)", g, nrow(lg), sum(pres))
    }
  }
  if (n_sample > 0L) {
    note("content of %d data set(s) per group and rate (deterministic: the first in radix order)", n_sample)
    sel <- do.call(rbind, lapply(split(ds, paste(ds$group, ds$rate_id)), function(d) d[seq_len(min(n_sample, nrow(d))), , drop = FALSE]))
    got <- list(); scl <- list(); arms_s <- character(0); n_out18 <- 0L; n_obs_nodes <- 0L; n_defect <- 0L
    for (i in match(sel$dataset_id, ds$dataset_id)) {
      r <- tryCatch(process(i), kl1e_defect = function(e) e)
      if (inherits(r, "kl1e_defect")) { n_defect <- n_defect + 1L; note("  defect (%s): %s", ds$dataset_id[i], conditionMessage(r)); next }
      if (!is.null(r$missing)) { note("  %s: the truth object is missing", ds$dataset_id[i]); next }
      got[[length(got) + 1L]] <- r
      tr <- read_rds(truth_file(ds$dataset_id[i], ds$rate_id[i]))
      obs <- tr$truth$nodes[tr$truth$nodes$distance == 0L, ]
      K <- km_parse_karyotypes(obs$karyotype); n_obs_nodes <- n_obs_nodes + nrow(obs); n_out18 <- n_out18 + sum(rowSums(K < 1 | K > 8) > 0)
    }
    if (length(got)) {
      dsm <- do.call(rbind, lapply(got, `[[`, "dsm")); dd <- do.call(rbind, lapply(got, `[[`, "ds"))
      for (v in unique(dsm$variant)) { x <- dsm[dsm$variant == v & dsm$status == "ok", , drop = FALSE]; note("U5 scales, variant %s: %d ok records, %d hold extra$scales", v, nrow(x), sum(x$scale_held)) }
      nms <- unique(unlist(lapply(got, function(r) paste(r$info$scale_names, collapse = ","))))
      note("U5 scale names carried by the sample records that hold extra$scales: %s", if (length(nms) && any(nzchar(nms))) paste(nms[nzchar(nms)], collapse = " | ") else "none held")
      dd0 <- dsm[dsm$variant == "default" & dsm$status == "ok", , drop = FALSE]
      note("U5 default records: %d ok, %d hold extra$scales (RECORD_SPEC 4 does not require it of default records)", nrow(dd0), sum(dd0$scale_held))
      note("U4: alfak rows are planned per view as: %s", paste(unique(paste(plan$method[plan$method %in% KL1E$alfak_variants], plan$view[plan$method %in% KL1E$alfak_variants])), collapse = "; "))
      note("U3: observed karyotypes with a copy number outside 1 to 8 in the sample: %d of %d observed nodes", n_out18, n_obs_nodes)
      note("major_check in the sample: %s", paste(names(table(dd$major_check)), table(dd$major_check), sep = " ", collapse = ", "))
      note("O-L1c frame groups in the sample (iso): %s", paste(names(table(dd$frame_group, useNA = "ifany")), table(dd$frame_group, useNA = "ifany"), sep = " ", collapse = ", "))
      note("far end equal to the reference (large edges) in the sample: %d; far-end tie without a reference: %d", sum(dd$n_far_is_ref), sum(dd$n_far_tie_no_ref))
    }
    note("sample defects: %d", n_defect)
    if (!is.null(map)) note("frozen D1c mapping (sample): %d O-L1c rows checked, %d iso data sets without a group, %d data sets not checked (no O-L1c planned)", n_map_checked, n_map_nogroup, n_map_notplanned)
  }
  quit(status = 0L)
}

# ---- the full run ----
odir <- file.path(if (is.null(out_opt)) file.path(run2_root, "l1e") else out_opt, label, group)
if (dir.exists(odir)) stop("the output folder exists: ", odir, " (never overwritten; give another --label)", call. = FALSE)
dir.create(odir, recursive = TRUE, showWarnings = FALSE)
refuse <- function(msg) { cat(c(checks, paste("REFUSED:", msg)), sep = "\n", file = file.path(odir, "checks.txt")); stop(msg, call. = FALSE) }
res <- list(); miss <- list(); t0 <- proc.time()[["elapsed"]]
kn_run2_assert_guard()                                                             # rule 2, before the read loop
for (i in seq_len(nrow(ds))) {
  kn_run2_assert_guard()
  r <- tryCatch(process(i), kl1e_defect = function(e) e)
  if (inherits(r, "kl1e_defect")) refuse(paste("defect:", conditionMessage(r)))
  if (!is.null(r$missing)) { miss[[length(miss) + 1L]] <- data.frame(dataset_id = ds$dataset_id[i], split = ds$split[i], missing = r$missing, stringsAsFactors = FALSE); next }
  res[[length(res) + 1L]] <- r
  if (i %% 100L == 0L) cat(sprintf("  %d of %d data sets (%.0f s)\n", i, nrow(ds), proc.time()[["elapsed"]] - t0))
}
note("read: %d of %d planned data sets (%.0f s); missing a truth object: %d", length(res), nrow(ds), proc.time()[["elapsed"]] - t0, length(miss))
if (!length(res)) refuse("no data set could be read")
asm <- kl1e_assemble(res); rm(res)
# per-fit reproduction (section 9): the stored measures to 1e-10 on every fit with a score record
dsm <- asm$DSM
n_rep <- sum(dsm$repro_ok %in% TRUE); n_rep_bad <- sum(dsm$repro_ok %in% FALSE); n_rep_na <- sum(is.na(dsm$repro_ok) & dsm$status == "ok")
note("reproduction per fit (tolerance %g): %d fits with a score record reproduced, %d failed, %d fits without a score record (no check)", KL1E$tol_fit, n_rep, n_rep_bad, n_rep_na)
if (n_rep_bad) refuse(sprintf("a per-fit reproduction failed for %d fit(s) (first: %s): no table is written", n_rep_bad, dsm$fit_id[dsm$repro_ok %in% FALSE][1L]))
# F2 (main-session ruling): every KARST variant that has score records (the default arm included; not alfak) must compare at least one fit; a fit of the logical O-L1c rows
# counts where its record is its own (group C)
pf <- list()
for (w in unique(dsm$arm)) for (v in unique(dsm$variant[dsm$arm == w])) {
  x <- dsm[dsm$arm == w & dsm$variant == v & dsm$status == "ok" & (!(v %in% c("O-L1c", "O-L1c+B7b")) | dsm$source_variant == v), , drop = FALSE]
  need <- v %in% KL1E$karst_variants        # every KARST variant has score records, the default arm included (alfak: none)
  pf[[length(pf) + 1L]] <- data.frame(target = paste("per-fit", w, v, sep = ":"), source = "stored score records of the variant", expected = nrow(x), computed = sum(x$repro_ok %in% TRUE),
    tolerance = KL1E$tol_fit, n_expected = "fits with status ok", n_computed = sprintf("%d compared, %d without a score record", sum(x$repro_ok %in% TRUE), sum(is.na(x$repro_ok))),
    pass = if (need && nrow(x) > 0L) sum(x$repro_ok %in% TRUE) > 0L else NA, stringsAsFactors = FALSE)
  note("per-fit reproduction %s / %s: %d ok fits, %d compared%s", w, v, nrow(x), sum(x$repro_ok %in% TRUE), if (!need) " (no score record expected)" else "")
}
pf <- do.call(rbind, pf)
if (any(pf$pass %in% FALSE)) refuse(sprintf("no fit was compared for %s: the score records were not found (a wrong score path?); no table is written", paste(sub("^per-fit:", "", pf$target[pf$pass %in% FALSE]), collapse = ", ")))
note("frozen D1c mapping: %s", if (is.null(map)) "no mapping given, no cross-check" else sprintf("%d O-L1c rows checked, %d iso data sets without a group (O-L1b record missing or in error), %d data sets not checked (no O-L1c planned)", n_map_checked, n_map_nogroup, n_map_notplanned))

# consequence 4 (kd4_join_truth_cells): truth validity of every data set
DS <- asm$DS
j <- kd4_join_truth_cells(data.frame(condition_id = DS$condition_id, design_id = DS$design_id, generator = DS$generator, rate_level = DS$rate_id,
                                     truth_valid = DS$truth_valid_object, stringsAsFactors = FALSE), cells_tc)
DS$truth_valid <- j$truth_valid; DS$truth_cell_invalid <- j$truth_cell_invalid
dsm$truth_valid <- DS$truth_valid[match(dsm$dataset_id, DS$dataset_id)]
note("consequence 4 joined: %d of %d data sets in a labelled cell; truth valid %d", sum(DS$truth_cell_invalid), nrow(DS), sum(DS$truth_valid))
note("in-record checks: wide_not_node (a wide label that is not a node; counted, not a stop): O-L1 %d, O-L1b %d data sets",
     sum(DS$wide_not_node_OL1 %in% TRUE), sum(DS$wide_not_node_OL1b %in% TRUE))
note("data sets with no large edge (they keep their per-fit measures and add no edge to any cell): %d of %d; with no edge at all: %d", sum(DS$n_large == 0L), nrow(DS), sum(DS$n_edges_all == 0L))
note("F3: data sets whose released edges come from the +B7b record because the plain O-L1 or O-L1b record is missing or in error: %d", sum(DS$used_cross %in% TRUE))
note("majors: major_check %s; far end equal to the reference in %d large edges (data sets: %d); far-end tie without a reference: %d; edges whose type would change under the recomputed majors: %d",
     paste(names(table(DS$major_check)), table(DS$major_check), sep = " ", collapse = ", "), sum(DS$n_far_is_ref), sum(DS$n_far_is_ref > 0), sum(DS$n_far_tie_no_ref), sum(DS$edge_type_differs))
V <- kl1e_valid(asm, DS$dataset_id[DS$truth_valid])
asm$EF$truth_valid <- DS$truth_valid[match(asm$EF$dataset_id, DS$dataset_id)]

# the cells of D1 (6.1), the reproduction targets (9) and the scales (6.2)
perds <- kl1e_perds(dsm, data.frame(dataset_id = plan$dataset_id, arm = plan$view, variant = plan$variant, status = NA_character_, stringsAsFactors = FALSE),
                    data.frame(dataset_id = ds$dataset_id, base_id = as.character(ds$base_seed), rate_id = ds$rate_id, stringsAsFactors = FALSE), group)     # F1: D1's planned count is every planned data set
targets <- KL1E$targets
if (!is.null(f_targets)) {
  targets <- utils::read.delim(f_targets, stringsAsFactors = FALSE, quote = "", comment.char = "")
  if (!all(names(KL1E$targets) %in% names(targets))) refuse("--targets: the file lacks a column of the built-in targets")
  note("WARNING: the reproduction targets were REPLACED by %s (test use; not the note's section 9)", basename(f_targets))
}
repro_t <- kl1e_repro_targets(perds, group, targets)
if (identical(group, "iso")) for (k in seq_len(nrow(repro_t))) note("target %s: expected %s (%s), computed %s (%s): %s", repro_t$target[k], format(repro_t$expected[k], digits = 7), repro_t$n_expected[k],
                                                                    format(repro_t$computed[k], digits = 7), repro_t$n_computed[k], if (isTRUE(repro_t$pass[k])) "PASS" else "FAIL")
if (identical(group, "iso") && any(repro_t$pass %in% FALSE)) refuse(sprintf("reproduction target(s) %s not reproduced: no table is written", paste(repro_t$target[repro_t$pass %in% FALSE], collapse = ", ")))
note("reproduction targets: %s", if (identical(group, "iso")) "all PASS" else "not applicable outside iso (the targets are cells of iso)")
scales <- tryCatch(kl1e_scale_table(dsm, group), kl1e_defect = function(e) refuse(conditionMessage(e)))

# the profile (5), the pairs and labels (7), headroom, support, counts, selection
prof <- kl1e_profile(V$EF, V$PV, V$DSV, V$DS, group)
pairs <- kl1e_pairs(V$EF, V$PV, V$DSV, V$DS, group)
labels <- kl1e_labels(pairs$cells)
head <- if (identical(group, "iso") && !is.null(labels)) kl1e_headroom(V$EF, labels, pairs$cells, group) else NULL
supp <- kl1e_support(V$EF, V$PV, V$DSV, V$DS, group)
cnts <- kl1e_counts(V$EF, V$DS, group, V$PV)
ec <- asm$EC; ec$truth_valid <- DS$truth_valid[match(ec$dataset_id, DS$dataset_id)]
sel <- kl1e_selection(V$EF, ec[ec$truth_valid %in% TRUE, , drop = FALSE], group)
out <- if (identical(group, "iso") && !is.null(labels)) kl1e_outcome(labels) else NULL
if (!is.null(out)) {
  note("outcome mapping 7.6 (main reading, primary tables): %s; row 4 (C1 behind) %s%s", out$outcome, if (out$row4) "holds" else "does not hold", if (out$row4) paste0(": ", out$behind) else "")
  note("outcome: trade-off levels: %s; not released levels: %s", if (nzchar(out$trade_off)) out$trade_off else "none", if (nzchar(out$not_released)) out$not_released else "none")
}
n_lab <- if (is.null(labels)) 0L else sum(!is.na(labels$label))
note("labelled cells (no correction for multiplicity, J22): %d", n_lab)

# ---- the files (section 8) ----
write_gz <- function(x, f) { tmp <- paste0(f, ".tmp", Sys.getpid()); con <- gzfile(tmp, "w"); utils::write.table(x, con, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA"); close(con); file.rename(tmp, f) }
EF <- asm$EF
id_cols <- c("dataset_id", "lo", "hi", "split", "base_id", "group", "condition_id", "rate_id", "generator", "design_id", "dt", "truth_valid", "theta", "chromosome", "base", "n_observed", "dr", "event",
             "mult_lo", "mult_hi", "c0_lo", "c1_lo", "c0_hi", "c1_hi", "ref", "ref_n_tied", "major_lo", "major_hi", "in_domain_lo", "in_domain_hi", "dom_status", "far", "far_tie", "far_tie_no_ref",
             "far_is_ref", "far_label", "far_c0", "far_c1", "far_t_s", "far_t_r", "far_ghat", "info_class", "seen", "info_index", "info_index_edge", "z", "z_class", "n_odd", "odd_lo", "odd_hi",
             "two_odd", "edge_type", "edge_type_node", "effect", "effect_size", "direction", "stepfar", "far_is_stepfar")
wide_out <- function(nm, side, arm) { v <- EF[[paste0("wide_", nm, "_", side)]]; ifelse(EF$arm_view == arm, v, NA) }
arm_cols <- list()
for (arm in c("oracle", "both")) {
  for (nm in c("OL1", "OL1b", "OL1c")) for (side in c("lo", "hi")) arm_cols[[paste0("wide_", nm, "_", side, "_", arm)]] <- wide_out(nm, side, arm)
  for (nm in c("OL1", "OL1b")) for (fl in c("rel", "touched", "untouched")) arm_cols[[paste0(fl, "_", nm, "_", arm)]] <- ifelse(EF$arm_view == arm, EF[[paste0(fl, "_", nm)]], NA)
}
edges_out <- cbind(EF[, id_cols], as.data.frame(arm_cols, stringsAsFactors = FALSE))
write_gz(edges_out, file.path(odir, "l1e_edges.tsv.gz"))
# edge predictions: one row per (large edge, view, variant) of a fit that exists (alfak-main: the full dp; the table-only value follows from src_lo and src_hi)
pi_rows <- list()
for (view in names(asm$PV)) for (v in setdiff(names(asm$PV[[view]]), "alfak-main+rec")) {
  e <- asm$PV[[view]][[v]]; k <- which(e$planned)
  if (!length(k)) next
  info <- asm$PI[asm$PI$view == view & asm$PI$variant == v, , drop = FALSE]; m <- match(EF$dataset_id[k], info$dataset_id)
  pi_rows[[length(pi_rows) + 1L]] <- data.frame(dataset_id = EF$dataset_id[k], lo = EF$lo[k], hi = EF$hi[k], arm = view, variant = v, split = EF$split[k], fit_id = info$fit_id[m],
    source_variant = info$source_variant[m], dp = e$dp_full[k], has_pred = is.finite(e$dp_full[k]), src_lo = e$src_lo[k], src_hi = e$src_hi[k], far_p_s = e$ps_full[k], far_p_r = e$pr_full[k],
    sref_ok = e$sref_full[k], sref_table_ok = e$sref_table_ok[k], r_src = e$r_src[k], stringsAsFactors = FALSE)
}
write_gz(do.call(rbind, pi_rows), file.path(odir, "l1e_edge_pred.tsv.gz"))
ec_out <- ec[, c("dataset_id", "info_class", "seen", "n_edges", "n_large", "n_partner")]; ec_out$split <- DS$split[match(ec_out$dataset_id, DS$dataset_id)]
kn_run2_write_tsv(ec_out, file.path(odir, "l1e_edge_counts.tsv"))
dsm_out <- merge(dsm, DS[, c("dataset_id", "ref", "ref_n_tied")], by = "dataset_id", all.x = TRUE, sort = FALSE)
names(dsm_out)[names(dsm_out) == "arm"] <- "arm"
kn_run2_write_tsv(dsm_out, file.path(odir, "l1e_datasets.tsv"))
fill <- function(l) { cols <- unique(unlist(lapply(l, names))); do.call(rbind, lapply(l, function(x) { for (c in setdiff(cols, names(x))) x[[c]] <- NA; x[, cols, drop = FALSE] })) }
bs <- fill(Filter(Negate(is.null), list(prof$base, pairs$base)))
kn_run2_write_tsv(bs, file.path(odir, "l1e_base.tsv"))
kn_run2_write_tsv(prof$cells, file.path(odir, "l1e_profile_cells.tsv"))
kn_run2_write_tsv(pairs$cells, file.path(odir, "l1e_pair_cells.tsv"))
if (!is.null(labels)) kn_run2_write_tsv(labels, file.path(odir, "l1e_labels.tsv"))
if (!is.null(head)) kn_run2_write_tsv(head, file.path(odir, "l1e_headroom.tsv"))
if (!is.null(supp)) kn_run2_write_tsv(supp, file.path(odir, "l1e_support.tsv"))
if (!is.null(cnts)) kn_run2_write_tsv(cnts, file.path(odir, "l1e_counts.tsv"))
if (!is.null(sel)) kn_run2_write_tsv(sel, file.path(odir, "l1e_selection.tsv"))
if (!is.null(perds)) kn_run2_write_tsv(perds, file.path(odir, "l1e_perds_cells.tsv"))
if (!is.null(scales)) kn_run2_write_tsv(scales, file.path(odir, "l1e_scales.tsv"))
kn_run2_write_tsv(rbind(data.frame(target = "per-fit", source = "stored score records: rmse_d0, r_large_all, r_large_obs, r_large_unobs", expected = 0, computed = n_rep_bad, tolerance = KL1E$tol_fit,
                                   n_expected = "every fit with a score record", n_computed = sprintf("%d reproduced, %d without a score record", n_rep, n_rep_na), pass = n_rep_bad == 0L, stringsAsFactors = FALSE), pf, repro_t),
                  file.path(odir, "l1e_repro.tsv"))
if (!is.null(out)) kn_run2_write_tsv(data.frame(outcome = out$outcome, row4_behind = out$row4, behind = out$behind, trade_off = out$trade_off, not_released = out$not_released,
                                                  rule = "design/D1e_PROFILE.md 7.6", stringsAsFactors = FALSE), file.path(odir, "l1e_outcome.tsv"))
if (length(miss)) kn_run2_write_tsv(do.call(rbind, miss), file.path(odir, "l1e_missing.tsv"))
cat(checks, sep = "\n", file = file.path(odir, "checks.txt"))
outs <- list.files(odir, full.names = TRUE)
ins <- c(f_base, f_d4, f_ol1b, f_cells, f_design, f_map, f_scores, code_files)
man <- data.frame(role = c(rep("input", length(ins)), rep("output", length(outs))), file = c(basename(ins), basename(outs)),
                  sha256 = vapply(c(ins, outs), function(f) digest::digest(file = f, algo = "sha256"), ""), stringsAsFactors = FALSE)
kn_run2_write_tsv(man, file.path(odir, "manifest.tsv"))
cat(sprintf("D1e profile done: %s\n", odir))
