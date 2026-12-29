# kn_ua_s1_io.R -- the guarded readers, the hash check of the sourced files and the gates of line UA, step 1.2s part A. A new file; part B may use the refusals.
# Every reader of a data set, a record or a table with a `split` column needs the split guard: the scripts call kl2g_guard() as their last setup step, then kus_guard_on().
# Needs, sourced by the caller: R/kn_boot_guard.R (first), digest, R/kn_split_guard.R, R/kn_run2_lib.R, R/kn_e4_lib.R, R/kn_l2d_gap_lib.R, R/kn_l2d_gap_io.R, R/kn_ua_s1_lib.R.

# The split guard by name (idempotent): the last setup step of every script that reads.
kus_guard_on <- function() {
  kn_split_guard_start()
  if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active", call. = FALSE)
  invisible(TRUE)
}

# Every sourced file of the gap experiment or of earlier stages has the sha256 of the gap experiment's frozen code list, and the list is the pinned one (brief). `files`: paths relative to the study.
# Called BEFORE the files are sourced (digest only is loaded then).
kus_check_gap <- function(study, files, list_file, list_sha256) {
  lf <- file.path(study, list_file)
  if (!file.exists(lf) || !identical(digest::digest(file = lf, algo = "sha256"), list_sha256)) stop("the gap experiment's code list is missing or differs from the pinned sha256: ", list_file, call. = FALSE)
  l <- readLines(lf, warn = FALSE)
  path <- sub("^[0-9a-f]{64} +", "", l); sha <- substr(l, 1L, 64L)
  for (f in files) {
    k <- which(path == f)
    if (length(k) != 1L) stop("a sourced file is not in the gap experiment's code list: ", f, call. = FALSE)
    if (!identical(digest::digest(file = file.path(study, f), algo = "sha256"), sha[k])) stop("a sourced file differs from the gap experiment's code list: ", f, call. = FALSE)
  }
  invisible(TRUE)
}

# ---- tables with a manifest ----------------------------------------------------------------------------------------------------------------

# A file of a tables folder, checked against the sha256 in its manifest (file `man_name`, columns role, file, sha256). plain = TRUE: the path, else the rows through the guard.
kus_table_file <- function(dir, name, man_name = "ua_s1_manifest.tsv", plain = FALSE) {
  m <- kl2g_read_plain(file.path(dir, man_name))
  k <- which(m$role == "output" & m$file == name)
  f <- file.path(dir, name)
  if (length(k) != 1L || !identical(kn_run2_sha256(f), m$sha256[k])) kus_defect(paste(name, "differs from the manifest of the tables"))
  if (plain) f else kl2g_read_table(f)
}

# ---- the stored unit tables and unit records of the earlier study (as stored_facts and roots_of of R/kn_l2d_gap_tables_Ver2.R, which is a script and cannot be sourced) -----------------------

# The rows of one stored unit table (`own`, `cpl`; the ten new base seeds are never read), checked against its manifest.
kus_unit_rows <- function(which, study) {
  S <- KL2G$src
  lab <- S[[c(own = "a4own", cpl = "a4cpl")[[which]]]]
  tabs <- file.path(study, lab, "tables")
  tf <- file.path(tabs, S$units_table[[which]])
  m <- kl2g_read_plain(file.path(tabs, S$units_manifest[[which]]))
  k <- base::which(m$role == "output" & basename(m$file) == basename(tf))
  if (length(k) != 1L || !identical(kn_run2_sha256(tf), m$sha256[k])) kus_defect(paste("the units table differs from its manifest:", tf))
  u <- kl2g_read_table(tf)
  if (which == "own") {
    u$level <- NA_character_; u$event <- ifelse(u$group %in% KA4U$event_groups, "yes", "no"); u$seeds <- "old"; u$twin <- "no"
  }
  u$main_set <- kl2g_main_set(u, which)
  u$which <- which; u$unit_label <- lab; u$table_sha <- m$sha256[k]
  u
}

# The stored unit record of one data set (oracle arm), unchanged since its run record.
kus_stored_unit <- function(study, unit_root, rate_id, row_id, expect_sha = NA_character_) {
  kn_run2_assert_guard()
  f <- file.path(study, unit_root, paste0("a4_units_", KL2G$src$units_tag), rate_id, paste0(row_id, ".rds")); rf <- paste0(f, ".run.tsv")
  if (!file.exists(f) || !file.exists(rf)) kl2g_missing(paste("stored unit record missing:", f))
  run <- kn_run2_read_record(rf)
  sha <- kn_run2_sha256(f)
  if (!identical(kn_run2_record_value(run, "status"), "ok") || !identical(sha, kn_run2_record_value(run, "result_sha256"))) kus_defect(paste("stored unit record not completed or changed:", basename(f)))
  if (!is.na(expect_sha) && !identical(sha, expect_sha)) kus_defect(paste("the stored unit record differs from the one the table was built from:", basename(f)))
  r <- readRDS(f)
  a <- Filter(function(z) identical(as.character(z$arm), KL2G$arm), r$records)
  if (length(a) != 1L) kus_defect(paste(basename(f), "has no single oracle arm record"))
  list(record = r, arm = a[[1L]], sha = sha, file = f)
}

# What the stored unit record says about K, T and N (no score is read out of it here).
kus_stored_facts <- function(row, study) {
  s <- kus_stored_unit(study, row$unit_label, row$rate_id, row$row_id)
  if (!identical(as.character(s$record$dataset_id), as.character(row$dataset_id))) kus_defect("a stored unit record holds another data set")
  m <- s$arm$members; ck <- s$arm$checks
  one <- function(x) { v <- unique(as.character(x)); if (length(v) != 1L) kus_defect(paste(basename(s$file), "names two records for one member")); v }
  mm <- function(n) m[m$member == n, , drop = FALSE]
  k <- mm("K0"); ksrc <- one(k$source_member)
  slot <- if (identical(ksrc, "K0")) "K0" else "U0r"
  inp <- function(key) if (key %in% names(s$record$inputs)) s$record$inputs[[key]] else NA_character_
  cd <- function(n) { c0 <- ck[ck$member == n, , drop = FALSE]; if (nrow(c0) != 1L) kus_defect("no single check row"); c0 }
  data.frame(unit_sha = s$sha, k_source = ksrc,
             k_done = cd("K0")$done %in% TRUE, k_has_forecast = any(k$status == "ok"), k_status = paste(unique(k$status), collapse = "; "),
             t_done = cd("T")$done %in% TRUE, n_done = cd("N")$done %in% TRUE,
             k_id = if (is.na(ksrc)) NA_character_ else one(k$forecast_id), t_id = one(mm("T")$forecast_id), n_id = one(mm("N")$forecast_id),
             k_sha = inp(paste0("record:", slot, ":", KL2G$arm)), t_sha = inp(paste0("record:T:", KL2G$arm)), n_sha = inp(paste0("record:N:", KL2G$arm)),
             stringsAsFactors = FALSE)
}
kus_roots_of <- function(which, k_source) {
  S <- KL2G$src
  if (which == "own") return(data.frame(k_root = if (identical(k_source, "K0")) S$run2 else S$s4, t_root = S$run2, n_root = S$run2, data_root = S$own_data, target_root = S$run2, stringsAsFactors = FALSE))
  data.frame(k_root = S$stagec, t_root = S$stagec, n_root = S$a4cpl, data_root = S$stagec, target_root = S$stagec, stringsAsFactors = FALSE)
}

# ---- targets and stored measures (as read_target and compare_stored of R/kn_l2d_gap_units_Ver2.R, which is a script) -------------------------------------------------------------------------

kus_read_target <- function(study, target_root, rate_id, dataset_id) {
  kn_run2_assert_guard()
  r <- kl2g_abs(target_root, study); row <- list(rate_id = rate_id, dataset_id = dataset_id)
  f <- ke4_target_file(r, row); ref_file <- ke4_true_ref_file(r, row)
  if (file.exists(f)) return(list(target = readRDS(f), no_target = NULL, sha = kn_run2_sha256(f)))
  if (!(file.exists(ref_file) && file.exists(paste0(ref_file, ".run.tsv")))) kl2g_missing(paste0("the target record is missing and the true-landscape run has not completed: ", f))
  rr <- kn_run2_read_record(paste0(ref_file, ".run.tsv"))
  if (identical(kn_run2_record_value(rr, "status"), "ok")) kus_defect(paste0("the true-landscape run completed ok but its target record is missing: ", f))
  list(target = NULL, no_target = paste("no target record:", kn_run2_record_value(rr, "message")), sha = paste0("none; reference ", kn_run2_sha256(ref_file)))
}

# A stored forecast scored again must equal the stored unit record (every unit value, status, scored; 1e-12). Returns the largest difference.
kus_compare_stored <- function(ours, stored, label) {
  if (!identical(as.numeric(ours$horizon), as.numeric(stored$horizon))) kus_defect(paste(label, "the horizons differ from the stored unit record"))
  if (!identical(as.character(ours$status), as.character(stored$status)) || !identical(as.logical(ours$scored), as.logical(stored$scored))) kus_defect(paste(label, "status or scored differ from the stored unit record"))
  worst <- 0
  for (cn in c(KE4$unit_values, "truth_out_share")) {
    a <- as.numeric(ours[[cn]]); b <- as.numeric(stored[[cn]])
    if (!identical(is.na(a), is.na(b))) kus_defect(paste(label, cn, "is NA on one side only"))
    k <- !is.na(a) & a != b
    if (any(k)) worst <- max(worst, abs(a[k] - b[k]))
    if (any(abs(a[k] - b[k]) > 1e-12)) kus_defect(sprintf("%s %s differs from the stored unit record by %s", label, cn, format(max(abs(a[k] - b[k])), digits = 6)))
  }
  worst
}

# ---- the records of this step ------------------------------------------------------------------------------------------------------------

kus_fc_file <- function(root, member, rate_id, dataset_id) kn_run2_out_file(root, list(kind = "forecast", method = member, rate_id = rate_id, row_id = kus_row_id(dataset_id, member)))
kus_units_file <- function(root, tag, rate_id, dataset_id) file.path(root, paste0("units_", tag), rate_id, paste0(kus_units_row_id(dataset_id), ".rds"))

# A completed record of this step, unchanged since its run record. NULL when it is absent.
kus_read_completed <- function(f) {
  kn_run2_assert_guard()
  if (!(file.exists(f) && file.exists(paste0(f, ".run.tsv")))) return(NULL)
  run <- kn_run2_read_record(paste0(f, ".run.tsv"))
  sha <- kn_run2_sha256(f)
  if (!identical(sha, kn_run2_record_value(run, "result_sha256"))) kus_defect(paste("the record differs from its run record:", basename(f)))
  list(rec = readRDS(f), sha = sha, run = run)
}

# ---- gates -------------------------------------------------------------------------------------------------------------------------------

# The spec gate: line 1 PASS, a line starting with the spec's sha256, and the spec in the folder is that one.
kus_spec_gate <- function(study) {
  f <- file.path(study, KUS$spec_gate)
  if (!file.exists(f)) kus_defect(paste("refused: the gate file of the spec is missing:", KUS$spec_gate))
  l <- readLines(f, warn = FALSE)
  if (length(l) < 2L || l[1L] != "PASS" || !any(startsWith(l, KUS$spec_sha256))) kus_defect("refused: the gate file of the spec does not hold PASS and the spec's sha256")
  if (!identical(kn_run2_sha256(file.path(study, KUS$spec_file)), KUS$spec_sha256)) kus_defect("refused: the spec differs from its frozen sha256")
  invisible(TRUE)
}
# The gap experiment's recomputation gate: a file named by the caller whose first line is PASS. Returns its sha256.
kus_gap_gate <- function(file) {
  if (is.null(file) || !file.exists(file)) kus_defect("refused: the gap experiment's recomputation gate is missing (--gap-gate FILE)")
  l <- readLines(file, warn = FALSE)
  if (!length(l) || l[1L] != "PASS") kus_defect("refused: the gap experiment's recomputation gate does not say PASS")
  kn_run2_sha256(file)
}
# The pilot gate (spec 1.2): without it, the level part gets the word `not read`. Read as: line 1 PASS; the pilot table's sha256 stands in the file; every line `<sha256>  <path>.R` names a file of the study
# that still has that sha256, and there is at least one such line. Returns list(ok, reason); it never stops.
kus_pilot_gate <- function(study, file, table_sha) {
  no <- function(r) list(ok = FALSE, reason = r)
  if (!file.exists(file)) return(no("the pilot gate file is missing"))
  l <- readLines(file, warn = FALSE)
  if (!length(l) || l[1L] != "PASS") return(no("the pilot gate file does not say PASS"))
  if (!any(grepl(table_sha, l, fixed = TRUE))) return(no("the pilot gate file does not hold the sha256 of the pilot table that was used"))
  scr <- regmatches(l, regexec("^([0-9a-f]{64}) +(\\S+\\.[Rr])\\s*$", l))
  scr <- scr[lengths(scr) == 3L]
  if (!length(scr)) return(no("the pilot gate file names no drawing script with its sha256"))
  for (s in scr) {
    p <- file.path(study, s[3L])
    if (!file.exists(p) || !identical(digest::digest(file = p, algo = "sha256"), s[2L])) return(no(paste("the drawing script differs from the gate file:", s[3L])))
  }
  list(ok = TRUE, reason = "")
}
