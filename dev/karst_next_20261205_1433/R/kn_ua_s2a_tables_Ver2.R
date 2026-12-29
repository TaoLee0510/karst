# kn_ua_s2a_tables_Ver2.R -- Ver2 after the audit of step 2A.3 (log/UA_2A.3_audit_B.md, remark R2). The task tables and the manifest of line UA, stage 2A-1 (design/D_UA_STAGE2A_r3.md 1.2, 5.4, 8). A new file of step 2A.2 part B. It runs no forecast and computes no
# score; it reads no true value: of the stored neutral record only the karyotype names of its map (copy number 0, spec 5.1).
#
#   Rscript R/kn_ua_s2a_tables_Ver2.R make --root ROOT --pilot FILE --pilot-sha256 SHA --s1-root DIR [--gap-root DIR]
#   Rscript R/kn_ua_s2a_tables_Ver2.R state --root ROOT          counts by batch, set, arm, engine and status of the planned records
#   ROOT = <study>/results_hpc/ua/ua_s2a_<date> (the only write root). DIR of --s1-root: the label of stage 1 that holds the Ng0 records.
# Tables (ROOT/tables): tasks_ua_s2a_bundle[_timing]_lib<i>.tsv (one per karst library), tasks_ua_s2a_fc[_timing]_<arm>_<engine>.tsv, tasks_ua_s2a_v2.tsv, tasks_ua_s2a_units.tsv,
# ua_s2a_timing40.tsv and ua_s2a_manifest.tsv. A written table is never overwritten. Environment: KN_SUPERSEDE refused.

KUB_PILOT_COLS <- c("slot", "ua_group", "dataset_id", "rate_id", "design_id", "beta_own", "split")
KUB_ROW_COLS <- c("dataset_id", "population_id", "base_seed", "condition_id", "set", "rate_id", "generator", "design_id", "split", "cutoff_day", "ua_group", "beta_own", "data_root", "k_root", "k_id", "k_sha")
KUB_UNIT_COLS <- c(KUB_ROW_COLS, "pilot_set", "timing", "main_set", "group", "level", "event", "seeds", "n_root", "n_id", "n_sha", "t_root", "t_id", "t_sha", "t_done",
                   "target_root", "unit_root", "unit_row_id", "unit_sha", "fit_id", "fit_sha")

# The 40 timing data sets (spec 8 point 3): in each group the first `quota` by SHA-256 of "UA|timing40|<dataset_id>".
kub_timing_hash <- function(id) vapply(id, function(d) digest::digest(enc2utf8(paste0(KUB$timing_key, d)), algo = "sha256", serialize = FALSE), "", USE.NAMES = FALSE)
kub_timing_pick <- function(x, quota = KUB$timing_quota) {
  out <- lapply(names(quota), function(g) {
    y <- x[x$ua_group == g, c("dataset_id", "ua_group"), drop = FALSE]
    if (nrow(y) < quota[[g]]) kua2_defect(sprintf("group %s holds %d filled slots; the timing batch takes %d", g, nrow(y), quota[[g]]))
    y$hash <- kub_timing_hash(y$dataset_id)
    y[order(y$hash, method = "radix"), , drop = FALSE][seq_len(quota[[g]]), , drop = FALSE]
  })
  out <- do.call(rbind, out); rownames(out) <- NULL
  out$split <- "development"
  out
}

# Karyotype labels that hold a chromosome with copy number 0.
kub_zero_copy <- function(keys) as.character(keys)[grepl("(^|\\.)0+(\\.|$)", as.character(keys))]

# The karst libraries that could have made a stored fit: <study>/lib*/karst and the one of R's own path (the image). Named by folder, values = build ids.
kub_karst_libs <- function(study) {
  d <- Sys.glob(file.path(study, "lib*"))
  d <- d[file.exists(file.path(d, "karst", "DESCRIPTION"))]
  img <- find.package("karst", quiet = TRUE)
  d <- unique(c(sort(d, method = "radix"), if (length(img)) dirname(img)))
  stats::setNames(vapply(d, kua2_build_id_at, "", pkg = "karst"), d)
}

# The rows of one task table: `z` rows of the frame with the columns `cols`, numbered; kind, row_id and the extra leading columns first.
kub_task_table <- function(z, kind, row_id, cols, lead = list()) {
  head <- data.frame(task = seq_len(nrow(z)), row_id = row_id, kind = rep(kind, nrow(z)), stringsAsFactors = FALSE)
  for (n in names(lead)) head[[n]] <- rep(lead[[n]], nrow(z))
  out <- cbind(head, z[, cols, drop = FALSE]); rownames(out) <- NULL
  out
}

# The data sets of the filled slots with what the stored records say (the facts of stage 1's readers), checked against the pilot table.
kub_pilot_frame <- function(study, pil) {
  miss <- setdiff(KUB_PILOT_COLS, names(pil))
  if (length(miss)) kua2_defect(paste("the pilot table lacks:", paste(miss, collapse = ", ")))
  n_slot <- nrow(pil)
  pil <- pil[!is.na(pil$dataset_id), , drop = FALSE]
  cat(sprintf("pilot table: %d development slots, %d filled\n", n_slot, nrow(pil)))
  if (!nrow(pil)) kua2_defect("the pilot table holds no filled slot")
  if (anyDuplicated(pil$dataset_id)) kua2_defect("a data set fills two slots of the pilot table")
  if (!all(pil$ua_group %in% KUB$groups)) kua2_defect("the pilot table holds an unknown ua_group")
  u <- do.call(rbind, lapply(c("own", "cpl"), function(w) { z <- kus_unit_rows(w, study); z[, c("dataset_id", "population_id", "base_seed", "condition_id", "set", "rate_id", "generator", "design_id", "split",
    "cutoff_day", "n_tp", "beta_own", "group", "level", "event", "seeds", "main_set", "which", "unit_label", "row_id", "table_sha")] }))
  if (anyDuplicated(u$dataset_id)) kua2_defect("a data set is in two unit tables")
  miss <- setdiff(pil$dataset_id, u$dataset_id)
  if (length(miss)) kua2_defect(sprintf("%d pilot data set(s) are in no stored unit table (first: %s)", length(miss), miss[1L]))
  u <- u[u$dataset_id %in% pil$dataset_id, , drop = FALSE]
  u <- u[order(u$dataset_id, method = "radix"), , drop = FALSE]; rownames(u) <- NULL
  u <- cbind(u, do.call(rbind, lapply(seq_len(nrow(u)), function(i) kus_stored_facts(u[i, ], study))))
  u <- cbind(u, do.call(rbind, lapply(seq_len(nrow(u)), function(i) kus_roots_of(u$which[i], u$k_source[i]))))
  u$unit_root <- u$unit_label; u$unit_row_id <- u$row_id
  p <- pil[match(u$dataset_id, pil$dataset_id), , drop = FALSE]
  u$ua_group <- p$ua_group
  u$pilot_set <- unname(KUS$pilot_sets[u$ua_group])
  main <- ifelse(is.na(u$main_set), "", u$main_set)
  group_ok <- ifelse(u$ua_group == "pool3", main == "own_pool3", ifelse(u$ua_group == "stageC_old", startsWith(main, "cpl_") & u$seeds %in% "old", u$group %in% KUB$groups & u$group == u$ua_group))
  bad <- character(0)
  if (any(!group_ok)) bad <- c(bad, sprintf("%d with a group that is not the slot's", sum(!group_ok)))
  if (any(as.character(u$rate_id) != as.character(p$rate_id) | u$design_id != p$design_id)) bad <- c(bad, "rate or design differs from the unit table")
  if (any(!(abs(u$beta_own - p$beta_own) <= 1e-12 * p$beta_own))) bad <- c(bad, "beta_own differs from the unit table")
  if (any(!(u$k_done & u$k_has_forecast))) bad <- c(bad, sprintf("%d without a default forecast", sum(!(u$k_done & u$k_has_forecast))))
  if (any(!u$n_done)) bad <- c(bad, sprintf("%d without a completed neutral forecast", sum(!u$n_done)))
  if (any(is.na(u$k_sha) | is.na(u$n_sha) | (u$t_done & is.na(u$t_sha)))) bad <- c(bad, "a stored unit record holds no sha256 of a forecast it scored")
  if (length(bad)) kua2_defect(paste("the pilot table does not fit the stored records:", paste(bad, collapse = "; ")))
  attr(u, "slots") <- c(slots = n_slot, filled = nrow(pil))
  u
}

# For every data set: the stored K0 record (seeds, rate, the fit it was made from), the stored default fit and the karst library of its build; no map holds a copy number of 0.
kub_fit_facts <- function(study, u, libs) {
  one <- function(i) {
    row <- as.list(u[i, ])
    K <- kl2g_read_record(row$k_root, study, "karst", row$rate_id, row$k_id, row$dataset_id, row$k_sha)
    kl2g_check_sources(K$rec, NULL, NULL, row$beta_own, kn_run2_seed(kn_run2_fc_seed_keys(row$dataset_id)), row$dataset_id)
    N <- kl2g_read_record(row$n_root, study, "ref_neutral", row$rate_id, row$n_id, row$dataset_id, row$n_sha)
    ds <- kl2g_read_counts(row$data_root, study, row$generator, row$dataset_id)
    if (!identical(K$data_sha, ds$sha) || !identical(N$data_sha, ds$sha)) kua2_defect(paste(row$dataset_id, ": a stored record was made from another data set"))
    z <- kub_zero_copy(c(as.character(K$rec$map$k), as.character(N$rec$map$k), names(kl2g_parent(ds$counts))))
    if (length(z)) kua2_defect(sprintf("STOP (spec 5.1): a map or the start of %s holds a karyotype with copy number 0", row$dataset_id))
    ids <- K$rec$fit_ids
    if (!is.data.frame(ids) || nrow(ids) != 1L) kua2_defect(paste(row$dataset_id, ": the K0 record does not name one fit"))
    fit_id <- as.character(ids$fit_id); fit_sha <- as.character(ids$sha256)
    FR <- kua2_read_fit(study, row$k_root, row$rate_id, fit_id, row$dataset_id, fit_sha)
    if (row$ua_group == "stageC_old" && is.null(FR$rec$state$fit)) kua2_defect(paste(row$dataset_id, ": the stored fit record of a coupled data set holds no fit object"))
    build <- FR$rec$extra$build$build_id
    hit <- names(libs)[!is.na(libs) & libs %in% build]
    if (is.null(build) || !length(hit)) kua2_defect(paste(row$dataset_id, ": no karst library of the study or of R's path has the build of the stored fit record"))
    data.frame(fit_root = row$k_root, fit_id = fit_id, fit_sha = fit_sha, lib = hit[1L], stringsAsFactors = FALSE)
  }
  cbind(u, do.call(rbind, lapply(seq_len(nrow(u)), one)))
}

kub_make_tables <- function(study, root, pilot_file, pilot_sha, s1_root, gap_root, quota = KUB$timing_quota, libs_found = kub_karst_libs(study)) {
  out <- file.path(root, "tables")
  man <- file.path(out, KUB$manifest)
  kua2_assert_out(man, root)
  if (file.exists(man) || length(list.files(out, pattern = "^tasks_ua_s2a"))) kua2_defect("refused: the tables exist already in this folder (never overwritten)")
  s1_root <- sub("/+$", "", s1_root)
  if (!identical(dirname(s1_root), file.path(study, "results_hpc", "ua")) || !grepl(KUB$s1_label_re, basename(s1_root))) kua2_defect("refused: --s1-root must be <study>/results_hpc/ua/ua_s1_<date>")
  if (!file.exists(pilot_file)) kua2_missing(paste("the pilot table is missing:", pilot_file))
  if (!identical(kn_run2_sha256(pilot_file), pilot_sha)) kua2_defect("refused: the pilot table differs from the sha256 given")
  u <- kub_pilot_frame(study, kl2g_read_table(pilot_file))
  slots <- attr(u, "slots")
  u <- kub_fit_facts(study, u, libs_found)
  timing <- kub_timing_pick(u, quota)
  u$timing <- ifelse(u$dataset_id %in% timing$dataset_id, "yes", "no")
  t_done <- u$t_done; u$t_done <- ifelse(t_done, "yes", "no")
  libs <- sort(unique(u$lib), method = "radix")

  files <- character(0); rows <- character(0); libmap <- character(0)
  write <- function(x, name) {
    f <- file.path(out, name); kua2_assert_out(f, root)
    kn_run2_write_tsv(x, f)
    files <<- c(files, name); rows[[name]] <<- as.character(nrow(x))
  }
  plan <- kub_plan()
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  for (batch in c("main", "timing")) {
    d <- if (batch == "main") u else u[u$timing == "yes", , drop = FALSE]
    mid <- if (batch == "main") "" else "_timing"
    for (i in seq_along(libs)) {
      z <- d[d$lib == libs[i], , drop = FALSE]
      if (!nrow(z)) next
      name <- sprintf("tasks_ua_s2a_bundle%s_lib%d.tsv", mid, i)
      write(kub_task_table(z, "bundle", paste0(z$dataset_id, "__ua__bundle"), c(KUB_ROW_COLS, "fit_root", "fit_id", "fit_sha")), name)
      libmap[[name]] <- libs[i]
    }
    p <- plan[plan$batch == batch, ]
    for (j in seq_len(nrow(p))) {
      arm <- p$arm[j]; engine <- p$engine[j]
      z <- if (arm == "T") d[d$t_done == "yes", , drop = FALSE] else d
      cols <- c(KUB_ROW_COLS, if (arm == "T") c("t_root", "t_id", "t_sha") else if (arm %in% KUA2$reference_arms) c("n_root", "n_id", "n_sha"))
      write(kub_task_table(z, "forecast", vapply(z$dataset_id, kua2_fc_row_id, "", arm = arm, engine = engine, USE.NAMES = FALSE), cols, list(ua_arm = arm, ua_engine = engine)),
            sprintf("tasks_ua_s2a_fc%s_%s_%s.tsv", mid, arm, engine))
    }
  }
  tm <- u[match(timing$dataset_id, u$dataset_id), , drop = FALSE]
  write(tm[, c("dataset_id", "split", "rate_id", "k_root", "k_id", "k_sha")], "tasks_ua_s2a_v2.tsv")
  un <- cbind(data.frame(task = (seq_len(nrow(u)) - 1L) %/% KUB$chunk + 1L, row_id = kub_units_row_id(u$dataset_id), kind = "units", purpose = KUB$purpose_units, stringsAsFactors = FALSE),
              u[, KUB_UNIT_COLS])
  write(un, "tasks_ua_s2a_units.tsv")
  rows[["tasks_ua_s2a_units.tsv"]] <- as.character(max(un$task))              # the number of tasks, not of rows
  write(timing[, c("dataset_id", "ua_group", "hash", "split")], "ua_s2a_timing40.tsv")

  inputs <- unique(u[, c("unit_label", "table_sha")])
  det_lib <- sort(unique(u$lib[u$ua_group == "pool3"]), method = "radix")
  if (!length(det_lib)) det_lib <- libs
  line <- function(role, file, sha256 = "NA") data.frame(role = role, file = as.character(file), sha256 = as.character(sha256), stringsAsFactors = FALSE)
  m <- rbind(line("root", root),
             line(rep("output", length(files)), files, vapply(file.path(out, files), kn_run2_sha256, "")),
             line(rep("rows", length(rows)), names(rows), rows),
             line(rep("lib", length(libmap)), names(libmap), libmap),
             line("det_lib", det_lib[1L]),
             line("pilot", pilot_file, pilot_sha),
             line("slots", slots[["slots"]]), line("filled_slots", slots[["filled"]]),
             line("s1_root", s1_root), line("gap_root", sub("/+$", "", gap_root)),
             line(rep("input", nrow(inputs)), file.path(inputs$unit_label, "tables"), inputs$table_sha),
             line("code_hash", kub_code_hash(study, "tables")))
  rownames(m) <- NULL
  kn_run2_write_tsv(m, man)
  cat("## data sets by set, timing\n"); print(table(factor(u$pilot_set, unname(KUS$pilot_sets)), factor(u$timing, c("no", "yes"))))
  cat(sprintf("data sets without a completed true-landscape forecast (no T arm, no unit counted): %d\n", sum(u$t_done == "no")))
  cat(sprintf("written: %d tables in %s; karst libraries: %d; manifest %s\n", length(files), out, length(libs), man))
  invisible(TRUE)
}

# Counts of the planned records by batch, set, arm, engine and status (absent, started, ok, partial, error). No value is read.
kub_state <- function(study, root) {
  m <- kub_manifest(root)
  set_of <- kub_man_table(root, "tasks_ua_s2a_units.tsv")
  set_of <- stats::setNames(set_of$pilot_set, set_of$dataset_id)
  out <- list()
  for (name in m$file[m$role == "output" & grepl("^tasks_ua_s2a_(bundle|fc)", m$file)]) {
    t <- kub_man_table(root, name)
    if (!nrow(t)) next
    batch <- if (grepl("_timing_", name)) "timing" else "main"
    f <- if (all(t$kind == "bundle")) vapply(seq_len(nrow(t)), function(i) kua2_bundle_file(root, t$rate_id[i], t$dataset_id[i]), "") else
      vapply(seq_len(nrow(t)), function(i) kua2_fc_file(root, t$ua_arm[i], t$ua_engine[i], t$rate_id[i], t$dataset_id[i]), "")
    out[[name]] <- data.frame(batch = batch, set = unname(set_of[t$dataset_id]), arm = if (all(t$kind == "bundle")) "bundle" else t$ua_arm, engine = if (all(t$kind == "bundle")) "-" else t$ua_engine,
                              status = vapply(f, kn_run2_row_state, ""), stringsAsFactors = FALSE)
  }
  x <- do.call(rbind, out)
  cnt <- as.data.frame(table(x$batch, x$set, x$arm, x$engine, x$status), stringsAsFactors = FALSE)
  names(cnt) <- c("batch", "set", "arm", "engine", "status", "n")
  cnt <- cnt[cnt$n > 0, ]
  cnt <- cnt[order(cnt$batch, cnt$set, cnt$arm, cnt$engine, cnt$status, method = "radix"), ]
  rownames(cnt) <- NULL
  cat("## planned records by batch, set, arm, engine and status\n"); print(cnt, row.names = FALSE)
  invisible(cnt)
}

if (identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_ua_s2a_tables_Ver2.R")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  suppressPackageStartupMessages(library(digest))
  source(file.path(KN_STUDY, "R", "kn_ua_s2a_b_lib_Ver2.R"))
  kub_load(KN_STUDY)
  args <- commandArgs(trailingOnly = TRUE)
  mode <- if (length(args)) args[[1L]] else ""
  if (!(mode %in% c("make", "state"))) stop("usage: kn_ua_s2a_tables_Ver2.R make|state ...", call. = FALSE)
  if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a label is never overwritten", call. = FALSE)
  opt <- function(k, default = NULL) { i <- match(k, args); if (is.na(i)) { if (is.null(default)) stop("missing option ", k, call. = FALSE); return(default) }; if (i == length(args)) stop("missing value of ", k, call. = FALSE); args[[i + 1L]] }
  r <- tryCatch({
    root <- kub_root(KN_STUDY, opt("--root"))
    libs <- if (mode == "make") kub_karst_libs(KN_STUDY)        # before the path guard: a library of the image lies outside the study
    kub_guard_on(KN_STUDY)
    if (mode == "make") kub_make_tables(KN_STUDY, root, kl2g_abs(opt("--pilot"), KN_STUDY), opt("--pilot-sha256"), kl2g_abs(opt("--s1-root"), KN_STUDY),
                                        kl2g_abs(opt("--gap-root", KUS$gap_root), KN_STUDY), libs_found = libs) else kub_state(KN_STUDY, root)
  }, error = function(e) e)
  if (inherits(r, "error")) {
    code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else if (!is.null(r$exit)) r$exit else 1L
    message("kn_ua_s2a_tables_Ver2: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
    quit(status = code)
  }
}
