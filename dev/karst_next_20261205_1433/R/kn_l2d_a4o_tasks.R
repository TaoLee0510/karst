# L2D-A4o change (begin; replaces lines 1-48 of the original)
# kn_l2d_a4o_tasks.R -- the fit task tables of stage 1 of amendment 4 (line L2d): the four forms on every (data set, arm) of stage 4's frame, and the alfak fit rows that step 1.1 lists as missing.
# A MARKED COPY of R/kn_l2d_s6_tasks_Ver3.R (sha256 be5e62300c0d17620455d0889197709861494468994ba3733577ac7e146eeb93).
# Every change is marked `L2D-A4o change` (one line, or a block between `L2D-A4o change (begin ...)` and `L2D-A4o change (end)`); every other line is the original's.
# The frame is stage 4's (R/kn_l2d_s4_tasks.R, sha256 84dcb7b9a75747be1aa29999059447b0ed8052b824cd67e8d4ba0935fb7f6b77): the kept data sets of <s1-dir>/<group>/l2d_datasets.tsv, oracle and default at lit1 to lit3, both at r1.
# Specification: PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 2.11, 6.1 to 6.3, step 1.4.
#
#   Rscript R/kn_l2d_a4o_tasks.R tasks --l2d-root DIR --s1-dir DIR --s3-dir DIR --baseline TABLE [--out DIR]
#   Rscript R/kn_l2d_a4o_tasks.R alfak --l2d-root DIR --s1-dir DIR --baseline TABLE --missing FILE [--out DIR]
#     --l2d-root  results_hpc/l2d/l2d_a4own_<date>
#     --s1-dir    stage 1's tables (development rows, through the guard)
#     --s3-dir    stage 3's tables folder (l2d_s3_select.tsv, l2d_s3_fits.tsv): the pilot rows of stages 3 and 6
#     --baseline  the stage-2 baseline fit task table (read only through the guard): the id fields, n_tp and beta_own of a data set
#     --missing   step 1.1's a4_cov_missing.tsv (dataset_id, group, rate_id, arm, method, need_fit, need_forecast)
#     tasks   tasks_l2d_a4o_first.tsv (576 rows x 4 forms = 2,304), tasks_l2d_a4o_rest.tsv (16,000) and run2_tables_manifest.tsv
#     alfak   tasks_l2d_a4o_alfak_dev.tsv / tasks_l2d_a4o_alfak_main.tsv for the rows with need_fit and run2_alfak_manifest.tsv; more than 10% of a build's rows: stop S-A4-2;
#             an empty list writes nothing and says so (the forecast tables of these rows are made by R/kn_l2d_a4o_fc_make_tasks.R)
# Setup order of rule 1 (PLAN_Ver5 5): kn_boot_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read.

# The name KL2S6 is the original's (the functions reused below read it).
KL2S6 <- list(
  version = "L2d a4 own tasks Ver1 (PLAN_L2d_AMENDMENT_4_r4 e94b7026)",
  label_re = "^l2d_a4own_[0-9]{8}$",
  purposes = c(first = "L2d-a4o-first", rest = "L2d-a4o-rest", alfak = "L2d-a4o-alfak"),
  tables = c(first = "tasks_l2d_a4o_first.tsv", rest = "tasks_l2d_a4o_rest.tsv", `alfak-dev` = "tasks_l2d_a4o_alfak_dev.tsv", `alfak-main` = "tasks_l2d_a4o_alfak_main.tsv"),
  manifest = c(tasks = "run2_tables_manifest.tsv", alfak = "run2_alfak_manifest.tsv"),
  variants = c("L2d-U1", "L2d-U3", "L2d-U4a", "L2d-U4b"),
  alfak_methods = c("alfak-dev", "alfak-main"),
  groups = c("iso", "chr", "ctx", "bg-G", "bg-MG"), rates_main = c("lit1", "lit2", "lit3"),
  beta_default = 5e-5,
  # stage 4's counts (design/D2d_STAGE4_r2.md 2) and the pilot rows of stages 3 and 6 (a difference is a stop)
  expected = c(kept = 2828L, planned = 4576L, r_lit1 = 693L, r_lit2 = 565L, r_lit3 = 490L, r_r1 = 1080L, pilot = 576L, pilot_oracle = 476L, pilot_default = 100L),
  missing_share = 0.10
)
# L2D-A4o change (end)
# ---- 1. Refusals the scripts and the tests share (3.1) --------------------------------------------------------------------------------------------
# L2D-S6 change (begin; replaces lines 54-71 of the original)
kn_l2s6_stop <- function(msg, stop = "S-6b") stop(structure(class = c("kn_l2s6_stop", "error", "condition"), list(message = sprintf("stop %s: %s", stop, msg), call = NULL, stop = stop)))
kn_l2s6_label_ok <- function(label) is.character(label) && length(label) == 1L && !is.na(label) && grepl(KL2S6$label_re, label)
# L2D-A4o change (begin; replaces lines 53-68 of the original)
# The label of a --l2d-root folder (its last part). A label of another stage is refused.
kn_l2s6_label_of_root <- function(root) {
  lab <- basename(sub("/+$", "", root))
  if (!kn_l2s6_label_ok(lab)) stop(sprintf("refused: the results folder %s is not a label folder of stage 1 of amendment 4 (l2d_a4own_<date>)", root), call. = FALSE)
  lab
}
# KN_SUPERSEDE is refused: a label is never overwritten.
kn_l2s6_refuse_supersede <- function(value = Sys.getenv("KN_SUPERSEDE", "")) {
  if (nzchar(value)) stop("refused: KN_SUPERSEDE is set; a label is never overwritten (amendment 4, 6.1)", call. = FALSE)
  invisible(TRUE)
}
kn_l2s6_refuse_args <- function(argv) {
  if (any(argv %in% c("--supersede", "--force"))) stop(sprintf("refused: %s is not an option here", intersect(argv, c("--supersede", "--force"))[1L]), call. = FALSE)
  invisible(TRUE)
}
# L2D-A4o change (end)

# L2D-A4o change: lines 70-111 of the original left out (the gate functions and the digests: the gate is read by the shell scripts and by the plug-in)
# ---- 4. Readers (guarded) -------------------------------------------------------------------------------------------------------------------------------
kn_l2s6_read_tsv <- function(f, cols = NULL) {            # tables of this study with no `split` column (stage 3's lists, our own check tables)   # L2D-S6 change: renamed
  kn_run2_assert_guard()
  hd <- strsplit(readLines(f, n = 1L, warn = FALSE), "\t", fixed = TRUE)[[1L]]
  cc <- rep("character", length(hd)); names(cc) <- hd
  if (!is.null(cols)) { miss <- setdiff(cols, hd); if (length(miss)) stop(sprintf("%s lacks: %s", basename(f), paste(miss, collapse = ", ")), call. = FALSE); cc[setdiff(hd, cols)] <- "NULL" }
  utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = cc, na.strings = "NA")
}

# ---- 5. The frame of stage 3's lists and the counts of 6.1 --------------------------------------------------------------------------------------------   # L2D-S6 change (S1)
# L2D-S6 change (begin; replaces lines 139-186 and 188-237 of the original: stage 6 has no frame of its own and no identity set)
# The rows of the pilot: one per (data set, arm) of stage 3's U2 fits (the carry-over rows of stage 4: 576). `sel`: l2d_s3_select.tsv (dataset_id, rate_id, stratum, arms); `fits`: l2d_s3_fits.tsv (fit_id, dataset_id, arm,
# variant). Returns data.frame(dataset_id, rate_id, arm, fit_id, in_check, stratum_avg, ... ) with one row per (data set, arm), the stored default fit id and the strata as a text.
kn_l2s6_rows <- function(sel, fits, hng = NULL) {
  u2 <- fits[fits$variant == "L2d-U2", c("fit_id", "dataset_id", "arm"), drop = FALSE]
  if (anyDuplicated(paste(u2$dataset_id, u2$arm))) kn_l2s6_stop("stage 3's fits table lists a (data set, arm) twice for L2d-U2")
  rate <- sel$rate_id[match(u2$dataset_id, sel$dataset_id)]
  if (anyNA(rate)) kn_l2s6_stop("a data set of stage 3's U2 fits is not in its selection table")
  x <- data.frame(dataset_id = u2$dataset_id, rate_id = rate, arm = u2$arm, u2_fit_id = u2$fit_id, stored_fit_id = kn_run2_fit_id(u2$dataset_id, "karst", u2$arm, "default"), hng = FALSE, stringsAsFactors = FALSE)
  chk <- unique(sel$dataset_id[sel$stratum == "check"])
  x$in_check <- x$dataset_id %in% chk
  x$strata <- vapply(seq_len(nrow(x)), function(i) paste(sort(unique(sel$stratum[sel$dataset_id == x$dataset_id[i] & vapply(strsplit(sel$arms, ",", fixed = TRUE), function(z) x$arm[i] %in% z, NA)])), collapse = ";"), "")
  if (!is.null(hng) && nrow(hng)) {
    h <- data.frame(dataset_id = hng$dataset_id, rate_id = hng$rate_id, arm = "oracle", u2_fit_id = NA_character_, stored_fit_id = kn_run2_fit_id(hng$dataset_id, "karst", "oracle", "default"), hng = TRUE, in_check = FALSE, strata = "hng", stringsAsFactors = FALSE)
    if (any(paste(h$dataset_id, h$arm) %in% paste(x$dataset_id, x$arm))) kn_l2s6_stop("a data set of the hng list is already a row of the pilot (stage 3's rows are not drawn again)")
    x <- rbind(x, h)
  }
  x <- x[order(x$dataset_id, x$arm, method = "radix"), , drop = FALSE]; rownames(x) <- NULL
  x
}
# 6.1: the counts of the frame, per stratum and arm; returns list(table = data sets and rows per stratum and arm, totals = item / value / expected / match). The `hng` rows are not part of the expected totals.
# L2D-A4o change: lines 143-158 of the original left out (the frame counts of stage 6: the counts of stage 4 and of the pilot are checked below)
# ---- 7. The task tables (2.2) ---------------------------------------------------------------------------------------------------------------------------------
# Rows for one (arm, variant) on the data sets `ids`: the runner's own kn_run2_rows() on the stage-2 baseline rows (method karst, variant default, two time points), the seed key of the stored
# default fit written over the key the runner gives (route 1 of the plug-in note 3.4), as kn_l2d_task_rows of stage 3 does.
kn_l2s6_task_rows <- function(base, ids, arm, variant, purpose) {   # L2D-S6 change: renamed
  b <- base[base$method == "karst" & base$variant == "default" & base$dataset_id %in% ids & base$n_tp == 2L, , drop = FALSE]
  b <- b[kn_run2_in_arm(b$arm, arm), , drop = FALSE]; b <- b[!duplicated(b$dataset_id), , drop = FALSE]
  if (!nrow(b)) return(NULL)
  r <- kn_run2_rows(b, "fit", purpose, "karst", arm, variant)
  r$seed_key <- sprintf("fit|%s|karst|default", r$dataset_id)
  r
}
# L2D-S6 change (begin; replaces lines 250-287 of the original: the three fit tables of stage 6 and the export table)
# `base`: development rows of the baseline table; `rows`: kn_l2s6_rows(); `stored`: the stored table (fit ids with status; may be NULL); `expected`: the row counts (NULL: not asserted).
# Returns list(check, modes, pilot) of finished tables. Every assertion is a stop S-6b.
# L2D-A4o change (begin; replaces lines 173-242 of the original)
# Stage 1's data-set tables, development rows, the named columns only; the kept rows are the frame (stage 4's rule).
kn_l2a4_read_frame <- function(s1_dir) {
  want <- c("dataset_id", "split", "base_id", "group", "rate_id", "kept")
  out <- lapply(KL2S6$groups, function(g) {
    f <- file.path(s1_dir, g, "l2d_datasets.tsv"); if (!file.exists(f)) return(NULL)
    kn_run2_assert_guard()
    hd <- strsplit(readLines(f, n = 1L, warn = FALSE), "\t", fixed = TRUE)[[1L]]
    miss <- setdiff(want, hd); if (length(miss)) kn_l2s6_stop(sprintf("%s lacks: %s", f, paste(miss, collapse = ", ")))
    cc <- rep("NULL", length(hd)); names(cc) <- hd; cc[want] <- "character"
    kn_dev_rows(utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = cc, na.strings = "NA"))
  })
  x <- do.call(rbind, Filter(Negate(is.null), out))
  if (is.null(x) || !nrow(x)) kn_l2s6_stop(paste("no stage-1 data-set table found under", s1_dir))
  x <- x[x$kept %in% c(TRUE, "TRUE"), c("dataset_id", "base_id", "group", "rate_id"), drop = FALSE]
  x <- x[order(x$dataset_id, method = "radix"), , drop = FALSE]; rownames(x) <- NULL
  if (anyDuplicated(x$dataset_id)) kn_l2s6_stop("the frame lists a data set twice")
  x
}
# The planned (data set, arm) rows of the frame: oracle and default at lit1 to lit3, both at r1.
kn_l2a4_planned <- function(frame) {
  lit <- frame[frame$rate_id %in% KL2S6$rates_main, , drop = FALSE]; r1 <- frame[frame$rate_id == "r1", , drop = FALSE]
  if (nrow(lit) + nrow(r1) != nrow(frame)) kn_l2s6_stop("a data set of the frame has a rate other than lit1, lit2, lit3, r1")
  x <- rbind(cbind(lit, arm = rep("oracle", nrow(lit))), cbind(lit, arm = rep("default", nrow(lit))), cbind(r1, arm = rep("both", nrow(r1))))
  x <- x[order(x$dataset_id, x$arm, method = "radix"), , drop = FALSE]; rownames(x) <- NULL
  x
}
# The counts that must hold; returns the named vector of counts.
kn_l2a4_counts <- function(frame, planned, pilot, expected = KL2S6$expected) {
  v <- c(kept = nrow(frame), planned = nrow(planned), r_lit1 = sum(frame$rate_id == "lit1"), r_lit2 = sum(frame$rate_id == "lit2"), r_lit3 = sum(frame$rate_id == "lit3"),
         r_r1 = sum(frame$rate_id == "r1"), pilot = nrow(pilot), pilot_oracle = sum(pilot$arm == "oracle"), pilot_default = sum(pilot$arm == "default"))
  if (!is.null(expected)) { bad <- names(v)[v != expected[names(v)]]; if (length(bad)) kn_l2s6_stop(sprintf("counts differ from stage 4's and the pilot's: %s", paste(sprintf("%s %d (expected %d)", bad, v[bad], expected[bad]), collapse = ", "))) }
  v
}
# The baseline rows (method karst, variant default, two time points) that give a data set's id fields, n_tp and beta_own for one arm.
kn_l2a4_base_rows <- function(base, ids, arm) {
  b <- base[base$method == "karst" & base$variant == "default" & base$dataset_id %in% ids & base$n_tp == 2L, , drop = FALSE]
  b <- b[kn_run2_in_arm(b$arm, arm), , drop = FALSE]; b <- b[!duplicated(b$dataset_id), , drop = FALSE]
  miss <- setdiff(ids, b$dataset_id)
  if (length(miss)) kn_l2s6_stop(sprintf("the baseline table has no row for %d data set(s) in the %s arm (first: %s)", length(miss), arm, miss[1L]))
  b
}
# Karst rows of the four forms on the (data set, arm) rows `ds` (kn_l2a4_planned form): arm `both` is asked as the default arm (the runner writes `both`).
kn_l2a4_form_rows <- function(base, ds, purpose) {
  do.call(rbind, unlist(lapply(c("default", "oracle"), function(a) {
    ids <- ds$dataset_id[if (a == "default") ds$arm %in% c("default", "both") else ds$arm == "oracle"]
    if (!length(ids)) return(list())
    kn_l2a4_base_rows(base, ids, a)
    lapply(KL2S6$variants, function(v) kn_l2s6_task_rows(base, ids, a, v, purpose))
  }), recursive = FALSE))
}
# The two fit tables. `pilot`: the pilot rows of stage 3's lists (kn_l2s6_rows). Returns list(first, rest) of finished tables.
kn_l2a4_task_tables <- function(base, planned, pilot, expected = TRUE) {
  chk <- function(cond, msg) if (!isTRUE(cond)) kn_l2s6_stop(msg)
  pk <- paste(planned$dataset_id, planned$arm); in1 <- pk %in% paste(pilot$dataset_id, pilot$arm)
  chk(sum(in1) == nrow(pilot), "a pilot row of stage 3 is not a planned row of the frame")
  out <- lapply(c(first = "first", rest = "rest"), function(nm) {
    ds <- planned[if (nm == "first") in1 else !in1, , drop = FALSE]
    if (!nrow(ds)) return(NULL)
    x <- kn_l2a4_form_rows(base, ds, KL2S6$purposes[[nm]])
    chk(nrow(x) == 4L * nrow(ds) && !anyDuplicated(x$row_id), sprintf("the %s table does not hold each row once per form", nm))
    chk(setequal(paste(x$dataset_id, x$arm), paste(ds$dataset_id, ds$arm)), sprintf("the arms of the %s table differ from the planned rows", nm))
    chk(all(x$rate_id == ds$rate_id[match(x$dataset_id, ds$dataset_id)]), "the baseline rate of a data set differs from the frame's")
    chk(all(x$seed_key == sprintf("fit|%s|karst|default", x$dataset_id)), "a seed key is not fit|<dataset_id>|karst|default")
    chk(all(ifelse(x$arm %in% c("default", "both"), x$beta_fit == KL2S6$beta_default, x$beta_fit == x$beta_own)), "a beta_fit is neither 5e-5 (default arm) nor the population's own rate (oracle arm)")
    kn_run2_finish(list(x))
  })
  if (isTRUE(expected)) chk(nrow(out$first) == 4L * KL2S6$expected[["pilot"]] && nrow(out$rest) == 4L * (KL2S6$expected[["planned"]] - KL2S6$expected[["pilot"]]), "the two tables do not have 2,304 and 16,000 rows")
  out
}
# Step 1.1's list of missing alfak rows, checked against the planned rows. More than 10% of a build's rows: stop S-A4-2.
kn_l2a4_missing <- function(f, planned, n_planned = nrow(planned)) {
  if (!file.exists(f)) stop("the list of missing rows is absent (step 1.1 writes it, empty when nothing is missing): ", f, call. = FALSE)
  x <- kn_l2s6_read_tsv(f)
  want <- c("dataset_id", "group", "rate_id", "arm", "method", "need_fit", "need_forecast")
  if ("split" %in% names(x)) stop("the missing-row list has a split column: not the list of step 1.1", call. = FALSE)
  miss <- setdiff(want, names(x)); if (length(miss)) stop(sprintf("%s lacks: %s", basename(f), paste(miss, collapse = ", ")), call. = FALSE)
  x <- x[, want, drop = FALSE]
  if (!nrow(x)) return(x)
  yes <- c("TRUE", "true"); no <- c("FALSE", "false")
  if (!all(x$need_fit %in% c(yes, no)) || !all(x$need_forecast %in% c(yes, no))) stop("need_fit and need_forecast must be TRUE or FALSE", call. = FALSE)
  x$need_fit <- x$need_fit %in% yes; x$need_forecast <- x$need_forecast %in% yes
  if (!all(x$method %in% KL2S6$alfak_methods)) stop("a method of the missing-row list is not alfak-dev or alfak-main", call. = FALSE)
  if (anyDuplicated(paste(x$dataset_id, x$arm, x$method))) stop("the missing-row list holds a row twice", call. = FALSE)
  if (!all(x$need_fit | x$need_forecast)) stop("a row of the missing-row list needs neither a fit nor a forecast", call. = FALSE)
  m <- match(paste(x$dataset_id, x$arm), paste(planned$dataset_id, planned$arm))
  if (anyNA(m)) stop(sprintf("%d row(s) of the missing-row list are not planned rows of the frame (first: %s %s)", sum(is.na(m)), x$dataset_id[is.na(m)][1L], x$arm[is.na(m)][1L]), call. = FALSE)
  if (!all(x$group == planned$group[m] & x$rate_id == planned$rate_id[m])) stop("the group or rate of a missing row differs from the frame's", call. = FALSE)
  limit <- floor(KL2S6$missing_share * n_planned)
  for (mt in KL2S6$alfak_methods) if (sum(x$method == mt) > limit) kn_l2s6_stop(sprintf("%d of %d rows of %s are missing, more than 10%% (%d): nothing is made", sum(x$method == mt), n_planned, mt, limit), "S-A4-2")
  x
}
# The fit table of one build's rows with need_fit, or NULL.
kn_l2a4_alfak_table <- function(base, missing, method) {
  s <- missing[missing$method == method & missing$need_fit, , drop = FALSE]
  if (!nrow(s)) return(NULL)
  parts <- lapply(c("default", "oracle"), function(a) {
    ids <- s$dataset_id[if (a == "default") s$arm %in% c("default", "both") else s$arm == "oracle"]
    if (!length(ids)) return(NULL)
    kn_run2_rows(kn_l2a4_base_rows(base, ids, a), "fit", KL2S6$purposes[["alfak"]], method, a, "default")
  })
  x <- kn_run2_finish(Filter(Negate(is.null), parts))
  if (nrow(x) != nrow(s) || !setequal(paste(x$dataset_id, x$arm), paste(s$dataset_id, s$arm))) kn_l2s6_stop(sprintf("the %s table does not hold the list's rows", method), "S-A4-2")
  x
}
# The manifest the submit script reads: one `output` row per task table (file tables/<name>) and the `input` rows.
kn_l2a4_manifest <- function(outputs, inputs, f) {
  rows <- rbind(data.frame(role = "output", file = file.path("tables", basename(outputs)), sha256 = vapply(outputs, kn_run2_sha256, ""), stringsAsFactors = FALSE),
                data.frame(role = "input", file = inputs, sha256 = vapply(inputs, kn_run2_sha256, ""), stringsAsFactors = FALSE))
  rownames(rows) <- NULL
  kn_run2_write_tsv(rows, f)
  invisible(rows)
}
# L2D-A4o change (end)
# L2D-A4o change (begin; replaces lines 243-312 of the original)
kn_l2s6_args <- function(a) {
  opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
  list(mode = a[1L], l2d = opt("--l2d-root"), s1 = opt("--s1-dir"), s3 = opt("--s3-dir"), baseline = opt("--baseline"), out = opt("--out"), missing = opt("--missing"))
}
kn_l2s6_say <- function(...) cat(sprintf(...), "\n", sep = "")
kn_l2s6_s3_inputs <- function(s3_dir, hng = NULL) {
  sel <- kn_l2s6_read_tsv(file.path(s3_dir, "l2d_s3_select.tsv"), c("stratum", "dataset_id", "rate_id", "arms"))
  fits <- kn_l2s6_read_tsv(file.path(s3_dir, "l2d_s3_fits.tsv"), c("fit_id", "dataset_id", "arm", "variant"))
  list(sel = sel, fits = fits, rows = kn_l2s6_rows(sel, fits))
}

# `expected` FALSE only in tests on small made-up frames.
kn_l2s6_main <- function(argv, expected = TRUE) {
  kn_l2s6_refuse_args(argv); kn_l2s6_refuse_supersede()
  A <- kn_l2s6_args(argv)
  if (is.na(A$mode) || !(A$mode %in% c("tasks", "alfak"))) stop("usage: kn_l2d_a4o_tasks.R tasks|alfak ...", call. = FALSE)
  if (is.null(A$l2d) || is.null(A$s1) || is.null(A$baseline)) stop("--l2d-root, --s1-dir and --baseline are required", call. = FALSE)
  if (A$mode == "tasks" && is.null(A$s3)) stop("--s3-dir is required", call. = FALSE)
  if (A$mode == "alfak" && is.null(A$missing)) stop("--missing is required", call. = FALSE)
  label <- kn_l2s6_label_of_root(A$l2d)
  out <- if (is.null(A$out)) file.path(A$l2d, "tables") else A$out
  files <- file.path(out, KL2S6$tables[if (A$mode == "tasks") c("first", "rest") else KL2S6$alfak_methods])
  man <- file.path(out, KL2S6$manifest[[A$mode]])
  if (any(file.exists(c(files, man)))) stop(sprintf("refused: %s exists already (a table of a label is never overwritten)", c(files, man)[file.exists(c(files, man))][1L]), call. = FALSE)
  kn_run2_assert_guard()
  frame <- kn_l2a4_read_frame(A$s1)
  planned <- kn_l2a4_planned(frame)
  s1_files <- Filter(file.exists, file.path(A$s1, KL2S6$groups, "l2d_datasets.tsv"))
  base <- kn_split_guard_start(A$baseline)
  if (A$mode == "tasks") {
    s3 <- kn_l2s6_s3_inputs(A$s3)
    u1 <- s3$fits[s3$fits$variant == "L2d-U1", , drop = FALSE]
    if (!all(paste(s3$rows$dataset_id, s3$rows$arm) %in% paste(u1$dataset_id, u1$arm))) kn_l2s6_stop("a pilot row has no stored L2d-U1 fit in stage 3's fits table", "S-A4-2")
    cnt <- kn_l2a4_counts(frame, planned, s3$rows, if (expected) KL2S6$expected else NULL)
    kn_l2s6_say("L2d a4 own tasks (%s), label %s: %s", KL2S6$version, label, paste(names(cnt), cnt, sep = " ", collapse = ", "))
    tabs <- kn_l2a4_task_tables(base, planned, s3$rows, expected)
    for (nm in names(tabs)) if (!is.null(tabs[[nm]])) { f <- file.path(out, KL2S6$tables[[nm]]); kn_run2_write_tsv(tabs[[nm]], f); kn_l2s6_say("task table %s: %d rows", basename(f), nrow(tabs[[nm]])) }
    kn_l2a4_manifest(files[file.exists(files)], c(A$baseline, file.path(A$s3, c("l2d_s3_select.tsv", "l2d_s3_fits.tsv")), s1_files), man)
    return(invisible(0L))
  }
  missing <- kn_l2a4_missing(A$missing, planned, if (expected) KL2S6$expected[["planned"]] else nrow(planned))
  if (!nrow(missing)) { kn_l2s6_say("the list of missing alfak rows is empty: no alfak table, no alfak array"); return(invisible(0L)) }
  made <- character(0)
  for (mt in KL2S6$alfak_methods) {
    tab <- kn_l2a4_alfak_table(base, missing, mt)
    kn_l2s6_say("%s: %d row(s) listed, %d need a fit, %d need a forecast", mt, sum(missing$method == mt), sum(missing$method == mt & missing$need_fit), sum(missing$method == mt & missing$need_forecast))
    if (is.null(tab)) { kn_l2s6_say("%s: no fit table, no fit array", mt); next }
    f <- file.path(out, KL2S6$tables[[mt]]); kn_run2_write_tsv(tab, f); made <- c(made, f)
    kn_l2s6_say("task table %s: %d rows", basename(f), nrow(tab))
  }
  if (length(made)) kn_l2a4_manifest(made, c(A$baseline, A$missing, s1_files), man)
  invisible(0L)
}
# L2D-A4o change (end)
# L2D-A4o change (begin; replaces lines 313-328 of the original)
local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_a4o_tasks.R")) {
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    for (f in c("kn_split_guard.R", "kn_run2_lib.R"))
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    argv <- commandArgs(trailingOnly = TRUE)
    if (!length(argv) || !(argv[[1L]] %in% c("tasks", "alfak"))) stop("usage: kn_l2d_a4o_tasks.R tasks|alfak ...", call. = FALSE)
    kn_split_guard_start()                                                             # (3) the guard, LAST
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    quit(status = kn_l2s6_main(argv, expected = !(identical(Sys.getenv("KN_L2D_TEST"), "1") && identical(Sys.getenv("KN_L2D_TEST_SMALL"), "1"))))
  }
})
# L2D-A4o change (end)
