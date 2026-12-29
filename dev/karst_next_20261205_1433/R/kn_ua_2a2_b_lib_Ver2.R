# kn_ua_2a2_b_lib_Ver2.R -- from R/kn_ua_2a2_b_lib.R (sha256 c8f2cf4be256b39ffae5a0b43f260fadd708c8fa7075a5ad7883e46d2a9b44d7), by step 2A.9f (briefs/UA_2A.9f_fix.md). Changed: the code list is
# code_set_ua_2a2_AB_Ver2.txt; the files in force are the _Ver2 files (and this library); the states of ua_config that are final (M4); the note of the rule of 5.2 (F2).
# Shared setup of line UA, stage 2A-2 part B (design/D_UA_STAGE2A2_r4.md, sha256 edfcea71; where silent design/D_UA_STAGE2A_r3.md, sha256 df586068): constants, the hash-checked
# sourcing, the two roots, the manifests of the tables, the gate files, the members of a unit record, and the plan of the new runs. A new file of step 2A.9 part B. It only defines; a script sources
# it after R/kn_boot_guard.R and digest, then calls kub22_load(). Part A's files are sourced unchanged.

KUB22 <- list(
  version = "UA stage 2A-2 part B Ver2 (design/D_UA_STAGE2A2_r4.md edfcea71)",
  # the one code list of parts A and B; its sha256 stands in <list without .txt>.sha256 and in the code gate
  list = "results_local/ua/code/code_set_ua_2a2_AB_Ver2.txt",
  first = c("R/kn_ua_s1_io.R", "R/kn_ua_s2a_lib.R", "R/kn_ua_2a2_lib.R"),
  a_after = c("R/kn_ua_f1c.R", "R/kn_ua_det.R", "R/kn_ua_fit.R", "R/kn_ua_propagate_Ver2.R"),
  a_new = c("R/kn_ua_shrink.R", "R/kn_ua_2a2_propagate.R", "R/kn_ua_2a2_fit.R"),
  # earlier studies' files that part B sources beyond part A's (checked against the stage 1 list of part A's library, as in 2A-1)
  s1_files = c("R/kn_measures.R", "R/kn_forecast_measures.R", "R/kn_e4_lib.R", "R/kn_l1e_fc_lib.R", "R/kn_l2d_a4_units_lib_Ver2.R", "R/kn_l2d_a4_score_lib_Ver3.R", "R/kn_ua_s1_lib.R", "R/kn_ua_kh.R"),
  # the check sheet of 2A-1, whose functions branch 1's sheet repeats on its own nodes (sha256 of the list code_set_ua_s2a_AB_Ver2.txt)
  zsheet_file = "R/kn_ua_zsheet_Ver2.R", zsheet_sha256 = "ee177585f8f23425b591b85a9128cba447890535401a81cbc480abdf0d7ff5f3",
  d4_file = "R/kn_d4_table_lib.R", d4_sha256 = "abc156d65584d06987a0eac9a5db54bcf85b04531f115deffd5cffa4dfb7e6e3",
  s0_file = "R/kn_ua_lib_Ver2.R", s0_sha256 = "afca8908b17f31a6bae51fa7f6cf156ae6204f76b95d6827967574e214491b85",
  # labelled cells of the valid truth of own landscapes (D_UA_STAGE1_r4.md part 6)
  land_cells = "results/run2/truth_counts/truthfull/truth_cells.tsv", land_cells_sha256 = "d9648fca7a28a83e12b2f9fc7fb7e00ea04aecb906cfe28f991aae7de211537c",
  own = list(tables = "R/kn_ua_2a2_tables_Ver2.R", units = "R/kn_ua_2a2_units_Ver2.R", score = c("R/kn_ua_2a2_score_Ver2.R", "R/kn_ua_2a2_units_Ver2.R"),
             zsheet = c("R/kn_ua_2a2_zsheet_Ver2.R", "R/kn_ua_zsheet_Ver2.R")),
  # M4: a configuration is fixed only in these states of ua_config; F2: the heading of the table of the rule of 5.2; M5 and S1
  final_states = c("final", "final: draws stay out", "no 20-run part: no"), note52 = "proposal for G2A2, rules nothing in stage 2A-2", lost_percent = 5,
  spec_gate = "log/gate_ua_s2a2_spec.txt", code_gate = "log/gate_ua_s2a2_code.txt", det2_gate = "log/gate_ua_s2a_det2.txt", pilot_gate = "log/gate_ua_s1_pilot.txt",
  format_units = "ua_s2a2_unit_v1", purpose_units = "UA-s2a2-units",
  modes = c("main", "draws50", "default", "runs20"),
  n_datasets = 338L,
  draws50_key = "UA|draws50|", n_draws50 = c(own = 3L, cpl = 4L),
  again_key = "UA|2A2|again|", n_again = c(own = 5L, cpl = 5L),
  groups = c("pool3", "stageC_old", "bg-G", "bg-MG"),
  main_sets = c("pilot_own_pool3", "pilot_cpl_old15"), bg_sets = c("pilot_bg-G", "pilot_bg-MG"),
  sets = c("pilot_own_pool3", "pilot_cpl_old15", "pilot_bg-G", "pilot_bg-MG"),
  bases = c("K0m", "F1b-m"), settings = c("c1", "c4", "sm", "tier"), forms = c("F1a-m", "F1b-m", "F1c-m"), refs = c("K0", "N", "T"),
  old_arms = c("K0", "N", "T", "K0m", "F1a-m", "F1b-m", "F1c-m"),
  engines = c("abm5", "det", "abm20", "abm50"),
  days = c(11, 26, 70), distances = 0:2,
  # bounds of spec 2.4, 3.2, 4.2, 9 and of r3 7
  fa_bound = 1.02, line50 = 0.005, fb_bound = -0.02, fig_bound = -0.03, major_factor = 1.05, missing_percent = 5, max_fail_percent = 5,
  min_bases = 6L, min_units = 20L, close = 1e-6, tol_repro = 1e-12, hangs = 0.01,
  step_guardrails = c("own", "r3")
)

# ---- sourcing --------------------------------------------------------------------------------------------------------------------------------

kub22_sha <- function(f) digest::digest(file = f, algo = "sha256")

# Every file of `files` has the sha256 that the code list names.
kub22_check_list <- function(study, files, list_file = KUB22$list) {
  lf <- file.path(study, list_file)
  if (!file.exists(lf)) stop("the code list is missing: ", list_file, call. = FALSE)
  l <- readLines(lf, warn = FALSE)
  path <- sub("^[0-9a-f]{64} +", "", l); sha <- substr(l, 1L, 64L)
  for (f in files) {
    k <- which(path == f)
    if (length(k) != 1L) stop("a sourced file is not in the code list ", list_file, ": ", f, call. = FALSE)
    if (!identical(kub22_sha(file.path(study, f)), sha[k])) stop("a sourced file differs from the code list ", list_file, ": ", f, call. = FALSE)
  }
  invisible(TRUE)
}
# The sha256 of the code list, as the file beside it names it; the list itself must have it.
kub22_list_sha <- function(study) {
  f <- file.path(study, sub("\\.txt$", ".sha256", KUB22$list))
  if (!file.exists(f)) stop("the sha256 file of the code list is missing: ", KUB22$list, call. = FALSE)
  s <- substr(readLines(f, n = 1L, warn = FALSE), 1L, 64L)
  if (!identical(kub22_sha(file.path(study, KUB22$list)), s)) stop("the code list differs from its sha256 file: ", KUB22$list, call. = FALSE)
  s
}

# Sources everything part B uses, into the global environment. Part A's files and the earlier studies' files are checked against their frozen lists by part A's own checks.
kub22_source <- function(study) {
  g <- globalenv()
  for (f in KUB22$first) sys.source(file.path(study, f), g)
  kua2_source(study, c("fit", "fc"))
  kus_check_gap(study, KUB22$s1_files, KUA2$s1_list, KUA2$s1_list_sha256)
  # the last lines of the audited score library rename a function of a units script that is not sourced: an empty stand-in, never used (as R/kn_ua_s2a_b_lib_Ver2.R)
  assign("ka4u_code_files", function(mode = "units") character(0), envir = g)
  for (f in setdiff(KUB22$s1_files, c("R/kn_ua_kh.R", "R/kn_l1e_fc_lib.R"))) if (!(f %in% kua2_deps(c("fit", "fc")))) sys.source(file.path(study, f), g)
  if (!exists("kus_kh_map", envir = g)) sys.source(file.path(study, "R", "kn_ua_kh.R"), g)
  for (f in KUB22$a_after) sys.source(file.path(study, f), g)
  for (f in KUB22$a_new) sys.source(file.path(study, f), g)
  for (s in list(c(KUB22$d4_file, KUB22$d4_sha256), c(KUB22$s0_file, KUB22$s0_sha256))) {
    if (!identical(kub22_sha(file.path(study, s[1L])), s[2L])) stop("a sourced file differs from its pinned sha256: ", s[1L], call. = FALSE)
    sys.source(file.path(study, s[1L]), g)
  }
  invisible(TRUE)
}
# What a script that runs on real files does first: the code list, then the sources.
kub22_load <- function(study, step) {
  kub22_list_sha(study)
  kub22_check_list(study, kub22_code_files(study, step))
  kub22_source(study)
}

# The code files of a part B step: its own, this library, part A's and every file they source. `study` is needed for part A's dependency lists, which are read after its first files.
kub22_code_files <- function(study, step) {
  if (!exists("kua2_deps", envir = globalenv())) for (f in KUB22$first) sys.source(file.path(study, f), globalenv())
  unique(c(KUB22$own[[step]], "R/kn_ua_2a2_b_lib_Ver2.R", KUB22$first, KUB22$a_new, kua2_deps(c("fit", "fc")), KUB22$a_after, KUB22$s1_files, KUB22$d4_file, KUB22$s0_file))
}
kub22_code_hash <- function(study, step) kua2_hash_files(study, kub22_code_files(study, step))
# The code hashes that part A writes into its records and bundles of this stage.
kub22_fc_hash <- function(study) kua2_hash_files(study, c(KUA22_FC_CODE, kua22_deps("fc")))
kub22_fit_hash <- function(study) kua2_hash_files(study, c(KUA22_FIT_CODE, kua22_deps("fit")))

# The last setup step of every part B script that reads: the path guard, then the split guard.
kub22_guard_on <- function(study) {
  kua22_guard_on(study)
  kn_split_guard_start()
}

# ---- roots, files, gates ----------------------------------------------------------------------------------------------------------------------

kub22_root <- function(study, root) kua22_out_root(study, kl2g_abs(root, study))
kub22_in <- function(study) kua22_in_root(study, file.path(study, "results_hpc", "ua", KUA22$read_label))
kub22_rel <- function(f, study) if (startsWith(f, paste0(study, "/"))) substring(f, nchar(study) + 2L) else f

kub22_units_row_id <- function(dataset_id) paste0(dataset_id, "__ua_s2a2_units")
# One folder per tag and mode: the units of a later mode never meet those of the main run.
kub22_units_file <- function(root, tag, rate_id, dataset_id, mode = "main")
  file.path(root, paste0("units_", tag, if (mode == "main") "" else paste0("_", mode)), rate_id, paste0(kub22_units_row_id(dataset_id), ".rds"))
kub22_units_table <- function(mode) paste0("tasks_ua_s2a2_units", if (mode == "main") "" else paste0("_", mode), ".tsv")

# The result_sha256 of a file's completed run record; the file must have it. NA when there is no completed record.
kub22_done_sha <- function(f) {
  if (!(file.exists(f) && file.exists(paste0(f, ".run.tsv")))) return(NA_character_)
  want <- kn_run2_record_value(kn_run2_read_record(paste0(f, ".run.tsv")), "result_sha256")
  have <- kn_run2_sha256(f)
  if (!identical(have, want)) kua2_defect(paste("a file differs from its run record:", basename(f)))
  have
}

# A gate file: it exists, its first line is PASS, and every string of `holds` stands in it.
kub22_gate <- function(study, file, holds = character(0), what = "the gate file") {
  f <- kl2g_abs(file, study)
  if (!file.exists(f)) kua2_defect(sprintf("refused: %s is missing: %s", what, file))
  l <- readLines(f, warn = FALSE)
  if (!length(l) || !startsWith(l[1L], "PASS")) kua2_defect(sprintf("refused: %s does not start with PASS: %s", what, file))
  for (h in holds) if (!any(grepl(h, l, fixed = TRUE))) kua2_defect(sprintf("refused: %s does not hold %s: %s", what, h, file))
  invisible(l)
}

# ---- the manifest of the tables of one mode ----------------------------------------------------------------------------------------------------

kub22_manifest_file <- function(root, mode) file.path(root, "tables", paste0("ua_s2a2_manifest_", mode, ".tsv"))
kub22_line <- function(role, file, sha256 = "NA") data.frame(role = role, file = as.character(file), sha256 = as.character(sha256), stringsAsFactors = FALSE)

# `tables`: named list of data frames. `rows`: named character vector of the task count per task table. Never overwrites.
kub22_write_tables <- function(study, root, mode, tables, rows, lines) {
  dir <- file.path(root, "tables")
  man <- kub22_manifest_file(root, mode)
  kua2_assert_out(man, root)
  files <- paste0(names(tables), ".tsv")
  if (file.exists(man) || any(file.exists(file.path(dir, files)))) kua2_defect("refused: tables of this mode exist already in this folder (never overwritten)")
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  for (i in seq_along(tables)) kn_run2_write_tsv(tables[[i]], file.path(dir, files[i]))
  m <- rbind(kub22_line("root", root), kub22_line("mode", mode),
             kub22_line(rep("output", length(files)), files, vapply(file.path(dir, files), kn_run2_sha256, "")),
             if (length(rows)) kub22_line(rep("rows", length(rows)), paste0(names(rows), ".tsv"), rows),
             lines, kub22_line("code_hash", kub22_code_hash(study, "tables")))
  rownames(m) <- NULL
  kn_run2_write_tsv(m, man)
  invisible(man)
}

kub22_manifest <- function(root, mode) {
  f <- kub22_manifest_file(root, mode)
  if (!file.exists(f)) kua2_missing(paste("the manifest of the tables is missing:", f))
  m <- kl2g_read_plain(f)
  r <- m$file[m$role == "root"]
  if (length(r) != 1L || !identical(r, root)) kua2_defect("the tables were made for another label folder than this one")
  out <- m[m$role == "output", ]
  for (i in seq_len(nrow(out))) {
    p <- file.path(root, "tables", out$file[i])
    if (!file.exists(p)) kua2_missing(paste("a table of the manifest is missing:", out$file[i]))
    if (!identical(kn_run2_sha256(p), out$sha256[i])) kua2_defect(paste("a table differs from the manifest:", out$file[i]))
  }
  m
}
kub22_man_value <- function(m, role, col = "file") { v <- m[[col]][m$role == role]; if (length(v) != 1L) kua2_defect(paste("the manifest names no single", role)); v }
kub22_table <- function(root, name) kl2g_read_table(file.path(root, "tables", name))
kub22_bind <- function(l) if (length(l)) { x <- do.call(rbind, l); rownames(x) <- NULL; x } else data.frame(empty = character(0))

# ---- the members of a unit record ---------------------------------------------------------------------------------------------------------------

# A member: arm, engine, fit (true, default, balance_free) and source (earlier: the K0, N, T records of the earlier studies; s2a: a record of 2A-1; new: a record of this stage).
kub22_member <- function(arm, engine, fit = "true", source = "new") data.frame(arm = arm, engine = engine, fit = fit, source = source, stringsAsFactors = FALSE)
kub22_members_string <- function(m) paste(paste(m$arm, m$engine, m$fit, m$source, sep = "@"), collapse = ";")
kub22_members <- function(s) {
  p <- strsplit(strsplit(as.character(s), ";", fixed = TRUE)[[1L]], "@", fixed = TRUE)
  if (!length(p) || any(lengths(p) != 4L)) kua2_defect("the units table names members of another form")
  x <- as.data.frame(do.call(rbind, p), stringsAsFactors = FALSE)
  names(x) <- c("arm", "engine", "fit", "source")
  if (anyDuplicated(paste(x$arm, x$engine, x$fit))) kua2_defect("the units table names a member twice")
  x
}
# The name of a member in the unit record and in the scorer: the arm; at the default rate arm+fit.
kub22_arm_name <- function(arm, fit) ifelse(fit == "true", arm, paste0(arm, "+", fit))

# The new forecasts of the main run by arm and engine. scope: all 338 data sets; again = the 10 of spec 10.6 (b); draws50 = the 60 of spec 3.2.
kub22_main_plan <- function() {
  p <- list()
  add <- function(arm, engines, scope) for (e in engines) p[[length(p) + 1L]] <<- data.frame(arm = arm, engine = e, scope = scope, stringsAsFactors = FALSE)
  for (b in KUB22$bases) {
    add(b, c("abm5", "det"), "again")
    add(paste0(b, "-z"), c("abm5", "det"), "all")
    for (s in KUB22$settings) add(paste0(b, "-z.", s), "det", "all")
    for (a in c("-p", "-zp", "-p.cal")) add(paste0(b, a), "det", "all")
    for (a in c("-p50", "-zp50")) add(paste0(b, a), "det", "draws50")
  }
  p <- do.call(rbind, p); rownames(p) <- NULL
  for (i in seq_len(nrow(p))) kua22_check_arm(p$arm[i], p$engine[i])
  p
}
# The members of one data set in the main scoring. t_done: a true-landscape forecast is stored; draws50: the data set is one of the 60.
kub22_main_members <- function(t_done, draws50) {
  m <- list()
  add <- function(arm, engine, source) m[[length(m) + 1L]] <<- kub22_member(arm, engine, "true", source)
  refs <- if (t_done) KUB22$refs else setdiff(KUB22$refs, "T")
  for (a in refs) { add(a, "abm5", "earlier"); add(a, "det", "s2a") }
  for (a in unique(c("K0m", KUB22$forms))) add(a, "abm5", "s2a")
  for (a in KUB22$bases) add(a, "det", "s2a")
  p <- kub22_main_plan()
  p <- p[p$scope == "all" | (p$scope == "draws50" & draws50), ]
  for (i in seq_len(nrow(p))) add(p$arm[i], p$engine[i], "new")
  do.call(rbind, m)
}
