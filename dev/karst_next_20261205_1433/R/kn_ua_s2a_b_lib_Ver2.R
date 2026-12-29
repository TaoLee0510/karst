# kn_ua_s2a_b_lib_Ver2.R -- Ver2 after the audit of step 2A.3 (one code list for both parts, the gate of G1, the files in force). Shared part of line UA, step 2A.2 part B (design/D_UA_STAGE2A_r3.md, sha256 df586068): constants, the hash-checked sourcing of every file a part B script uses, the
# plan of the runs (which arm on which engine), the paths of the records part B reads and writes, and the gate files. A new file. It only defines; a script sources it after R/kn_boot_guard.R and
# digest, then calls kub_load().

KUB <- list(
  version = "UA stage 2A-1 part B Ver1 (design/D_UA_STAGE2A_r3.md df586068)",
  # the one code list of parts A and B. Its sha256 stands in <list without .txt>.sha256 (a pin in this file cannot name a list that holds this file); the code gate names it too.
  list = "results_local/ua/code/code_set_ua_s2a_AB_Ver2.txt",
  # files of part A that part B sources
  a_files = c("R/kn_ua_s2a_lib.R", "R/kn_ua_f1c.R", "R/kn_ua_det.R", "R/kn_ua_fit.R", "R/kn_ua_propagate_Ver2.R", "R/kn_ua_det_checks_Ver2.R", "src/kn_ua_det.cpp"),
  # files of stage 1 and earlier studies that part B sources beyond part A's (checked against the stage 1 list of part A's library)
  s1_files = c("R/kn_measures.R", "R/kn_forecast_measures.R", "R/kn_e4_lib.R", "R/kn_l1e_fc_lib.R", "R/kn_l2d_a4_units_lib_Ver2.R", "R/kn_l2d_a4_score_lib_Ver3.R", "R/kn_ua_s1_lib.R", "R/kn_ua_kh.R"),
  # part B's own files of the steps that write a code hash
  own = list(tables = "R/kn_ua_s2a_tables_Ver2.R", units = "R/kn_ua_s2a_units_Ver2.R", score = c("R/kn_ua_s2a_score_Ver2.R", "R/kn_ua_s2a_units_Ver2.R"), zsheet = "R/kn_ua_zsheet_Ver2.R",
             det2 = c("R/kn_ua_det_compare.R", "R/kn_ua_det_check2.R")),

  spec_gate = "log/gate_ua_s2a_spec.txt",
  code_gate = "log/gate_ua_s2a_code.txt",
  det2_gate = "log/gate_ua_s2a_det2.txt",
  pilot_gate = "log/gate_ua_s1_pilot.txt",
  g1_gate = "log/gate_ua_s2a_g1.txt",
  s1_label_re = "^ua_s1_[0-9]{8}$",

  format_units = "ua_s2a_unit_v1", purpose_units = "UA-s2a-units",
  manifest = "ua_s2a_manifest.tsv",
  groups = c("pool3", "stageC_old", "bg-G", "bg-MG"),
  main_sets = c("pilot_own_pool3", "pilot_cpl_old15"),
  bg_sets = c("pilot_bg-G", "pilot_bg-MG"),
  timing_quota = c(pool3 = 14L, stageC_old = 20L, `bg-G` = 3L, `bg-MG` = 3L),
  timing_key = "UA|timing40|",
  chunk = 100L,
  f1c_arms = c("F1c-g0", "F1c-m"),
  ref_arms = c("K0", "N", "T"),
  ladder_s = c("F1a-m", "F1b-m", "F1c-m"),
  engines = c("abm5", "det"),
  v2_maps = c("K0", "K0m"),
  # bounds of the guardrails (spec 7)
  fb_bound = -0.02, fig_bound = -0.03, major_factor = 1.05, missing_percent = 5,
  max_fail_percent = 5
)

# ---- sourcing --------------------------------------------------------------------------------------------------------------------------------

# Every file of `files` has the sha256 that the list names, and the list is the pinned one. digest only is needed.
kub_check_list <- function(study, files, list_file, list_sha256) {
  lf <- file.path(study, list_file)
  if (!file.exists(lf) || !identical(digest::digest(file = lf, algo = "sha256"), list_sha256)) stop("a code list is missing or differs from the pinned sha256: ", list_file, call. = FALSE)
  l <- readLines(lf, warn = FALSE)
  path <- sub("^[0-9a-f]{64} +", "", l); sha <- substr(l, 1L, 64L)
  for (f in files) {
    k <- which(path == f)
    if (length(k) != 1L) stop("a sourced file is not in the code list ", list_file, ": ", f, call. = FALSE)
    if (!identical(digest::digest(file = file.path(study, f), algo = "sha256"), sha[k])) stop("a sourced file differs from the code list ", list_file, ": ", f, call. = FALSE)
  }
  invisible(TRUE)
}

# The sha256 of the code list, as the file beside it names it; the list itself must have it.
kub_list_sha <- function(study) {
  f <- file.path(study, sub("\\.txt$", ".sha256", KUB$list))
  if (!file.exists(f)) stop("the sha256 file of the code list is missing: ", KUB$list, call. = FALSE)
  s <- substr(readLines(f, n = 1L, warn = FALSE), 1L, 64L)
  if (!identical(digest::digest(file = file.path(study, KUB$list), algo = "sha256"), s)) stop("the code list differs from its sha256 file: ", KUB$list, call. = FALSE)
  s
}

# Sources, after their hashes are checked, everything part B uses, into the global environment.
kub_load <- function(study) {
  sha <- kub_list_sha(study)
  kub_check_list(study, KUB$a_files, KUB$list, sha)
  g <- globalenv()
  for (f in c("R/kn_ua_s1_io.R", "R/kn_ua_s2a_lib.R")) {
    if (f == "R/kn_ua_s1_io.R") kub_check_list(study, f, KUB$list, sha)
    sys.source(file.path(study, f), g)
  }
  kua2_source(study, c("fit", "fc"))                                       # checks every dependency of part A against the stage 1 list and the pins
  kus_check_gap(study, KUB$s1_files, KUA2$s1_list, KUA2$s1_list_sha256)
  # the last lines of the audited score library rename a function of the units script of Amendment 4, which is not sourced: an empty stand-in, never used (as R/kn_ua_s1_score_Ver2.R)
  assign("ka4u_code_files", function(mode = "units") character(0), envir = g)
  for (f in setdiff(KUB$s1_files, c("R/kn_ua_kh.R", "R/kn_l1e_fc_lib.R"))) if (!(f %in% kua2_deps(c("fit", "fc")))) sys.source(file.path(study, f), g)
  for (f in c("R/kn_ua_f1c.R", "R/kn_ua_det.R", "R/kn_ua_fit.R", "R/kn_ua_propagate_Ver2.R", "R/kn_ua_det_checks_Ver2.R")) sys.source(file.path(study, f), g)
  invisible(TRUE)
}

# The code hash of a part B step: its own files, this library and every file it sources.
kub_code_files <- function(step) unique(c(KUB$own[[step]], "R/kn_ua_s2a_b_lib_Ver2.R", KUA2_FIRST, KUB$a_files, kua2_deps(c("fit", "fc")), KUB$s1_files))
kub_code_hash <- function(study, step) kua2_hash_files(study, kub_code_files(step))
# The code hashes that part A writes into its records.
kub_fit_hash <- function(study) kua2_hash_files(study, c(KUA2_FIT_CODE, kua2_deps("fit")))
kub_fc_hash <- function(study) kua2_hash_files(study, c(KUA2_FC_CODE, kua2_deps("fc")))

# The last setup step of every part B script that reads: part A's path guard, then the split guard.
kub_guard_on <- function(study) {
  kua2_guard_on(study)
  kn_split_guard_start()
}

# ---- the plan of the runs ----------------------------------------------------------------------------------------------------------------------

# Which arm runs on which engine (spec 6 and 8 point 3). main: every new record of the main run (K0 on abm5 is the stored record; no 20 runs). timing: the same without F1c, and 20 runs of K0 and K0m.
kub_plan <- function(arms = KUA2$arms) {
  main <- do.call(rbind, lapply(names(arms), function(a) {
    e <- setdiff(arms[[a]], "abm20")
    if (a == "K0") e <- setdiff(e, "abm5")
    data.frame(arm = a, engine = e, stringsAsFactors = FALSE)
  }))
  timing <- rbind(main[!(main$arm %in% KUB$f1c_arms), ], data.frame(arm = c("K0", "K0m"), engine = "abm20", stringsAsFactors = FALSE))
  main$batch <- "main"; timing$batch <- "timing"
  out <- rbind(main, timing); rownames(out) <- NULL
  out
}
# The records that the units of one data set are made from: arm, engine, source (stored: the earlier studies' K0, N, T; new: part A's; gap: Kfill = F1a-g0 on the ABM; s1: stage 1's Ng0).
kub_members <- function(pilot_set, t_done, timing) {
  p <- kub_plan()
  p <- p[p$batch == "main", c("arm", "engine")]
  p$source <- "new"
  add <- function(arm, source) data.frame(arm = arm, engine = "abm5", source = source, stringsAsFactors = FALSE)
  p <- rbind(p, add("K0", "stored"), add("N", "stored"), add("T", "stored"), add("N-g0", "s1"))
  if (pilot_set %in% KUB$main_sets) p <- rbind(p, add("F1a-g0", "gap"))
  if (!t_done) p <- p[p$arm != "T", ]
  if (timing) p <- rbind(p, data.frame(arm = c("K0", "K0m"), engine = "abm20", source = "new", stringsAsFactors = FALSE))
  rownames(p) <- NULL
  p
}

# ---- paths ------------------------------------------------------------------------------------------------------------------------------------

kub_units_row_id <- function(dataset_id) paste0(dataset_id, "__ua_s2a_units")
kub_units_file <- function(root, tag, rate_id, dataset_id) file.path(root, paste0("units_", tag), rate_id, paste0(kub_units_row_id(dataset_id), ".rds"))
kub_member_file <- function(m_arm, m_engine, m_source, row, root, gap_root, s1_root, study) {
  if (m_source == "new") return(kua2_fc_file(root, m_arm, m_engine, row$rate_id, row$dataset_id))
  if (m_source == "gap") return(kn_run2_out_file(gap_root, list(kind = "forecast", method = "Kfill", rate_id = row$rate_id, row_id = kl2g_row_id(row$dataset_id, "Kfill"))))
  if (m_source == "s1") return(kus_fc_file(s1_root, "Ng0", row$rate_id, row$dataset_id))
  spec <- switch(m_arm, K0 = list(row$k_root, "karst", row$k_id), N = list(row$n_root, "ref_neutral", row$n_id), T = list(row$t_root, "ref_true_landscape", row$t_id))
  kua2_record_file(study, spec[[1L]], "forecast", spec[[2L]], row$rate_id, spec[[3L]])
}

# The label folder of this step, and no other: <study>/results_hpc/ua/ua_s2a_<date>.
kub_root <- function(study, root) kua2_out_root(study, kl2g_abs(root, study))

# ---- the tables of a label --------------------------------------------------------------------------------------------------------------------

# The manifest of the tables, checked: it names this root, and every table it lists has the listed sha256.
kub_manifest <- function(root) {
  f <- file.path(root, "tables", KUB$manifest)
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
kub_man_value <- function(m, role, col = "file") { v <- m[[col]][m$role == role]; if (length(v) != 1L) kua2_defect(paste("the manifest names no single", role)); v }
kub_man_table <- function(root, name) kl2g_read_table(file.path(root, "tables", name))

# ---- gate files --------------------------------------------------------------------------------------------------------------------------------

# A gate file: it exists, its first line is PASS, and every string of `holds` stands in it. Returns its lines.
kub_gate <- function(study, file, holds = character(0), what = "the gate file") {
  f <- kl2g_abs(file, study)
  if (!file.exists(f)) kua2_defect(sprintf("refused: %s is missing: %s", what, file))
  l <- readLines(f, warn = FALSE)
  if (!length(l) || l[1L] != "PASS") kua2_defect(sprintf("refused: %s does not start with PASS: %s", what, file))
  for (h in holds) if (!any(grepl(h, l, fixed = TRUE))) kua2_defect(sprintf("refused: %s does not hold %s: %s", what, h, file))
  invisible(l)
}
