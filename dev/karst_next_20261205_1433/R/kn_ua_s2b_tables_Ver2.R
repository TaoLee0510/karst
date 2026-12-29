# kn_ua_s2b_tables_Ver2.R -- made from R/kn_ua_s2b_tables.R (sha256 97a7f2c2455b52eca6bbc6d4d43d2b39ff0ae3987dd00a9ee49a8a9dc3f364af) by UA_2B.1f (briefs/UA_2B.1f_fix.md). Changed: M-1 (who takes part from oracle_K0_unit_day); S-4 test mode; S-8 event; S-11 stored start.
# kn_ua_s2b_tables_Ver2.R -- the task tables and manifest of line UA, stage 2B (design/D_UA_STAGE2B_r3.md parts 2, 8.4). A new file.
#
#   Rscript R/kn_ua_s2b_tables_Ver2.R main --root ROOT
#   Rscript R/kn_ua_s2b_tables_Ver2.R test --root ROOT --s2a2-root DIR --ids FILE      (ROOT = .../ua_s2b_20260101; FILE: one dataset_id a line, from R/kn_ua_s2b_check_chain_Ver2.R draw)
# Tables (ROOT/tables): tasks_ua_s2b_bundle_{true|default}_lib<j>.tsv, tasks_ua_s2b_fc_{true|default}_<arm>.tsv, tasks_ua_s2a2_units[_default].tsv (the names that the frozen unit task reads),
# ua_s2b_allowed.tsv, ua_s2b_default_stored.tsv, ua_s2b_inputs.tsv (every file read, with its sha256), ua_s2a2_manifest_main.tsv. A missing fit or reference is a stop.

# The data sets of the stage (main) or of `ids` (test, all halves), from the inventory and the split of the bases. One row per data set: ua_group, ua_half, eligible.
kua2b_candidates <- function(study, mode, ids = NULL) {
  inv <- file.path(study, KUB2B$inventory)
  if (!file.exists(inv)) kl2g_missing("the inventory of step 0.2 is missing")
  x <- kl2g_read_table(inv)
  sp <- kl2g_read_plain(file.path(study, KUB2B$split_bases))
  x <- x[x$ua_group %in% names(KUB2B$set_of), , drop = FALSE]
  if (mode == "test") x <- x[x$dataset_id %in% ids, , drop = FALSE]
  x$ua_half <- sp$ua_half[match(paste(x$ua_group, x$base_seed), paste(sp$group, sp$base_seed))]
  if (any(!(x$ua_half %in% c("pilot", "heldout")))) kua2b_stop("refused: a base has an unknown half")
  if (mode == "main") x <- x[x$ua_group %in% c("bg-G", "bg-MG") | x$ua_half == "heldout", , drop = FALSE]
  if (!("oracle_K0_unit_day" %in% names(x))) kua2b_stop("the inventory has no column oracle_K0_unit_day")
  x$eligible <- x$oracle_K0_unit_day %in% c("TRUE", TRUE)          # a stored score unit with status ok
  x
}

kua2b_check_counts <- function(cand, expected) {
  set <- unname(KUB2B$set_of[cand$ua_group])
  got <- list(eligible = table(factor(set[cand$eligible], names(expected$eligible))), left = table(factor(set[!cand$eligible], names(expected$left))),
              bases = vapply(names(expected$bases), function(s) length(unique(cand$base_seed[set == s & cand$eligible])), 0L),
              halves = table(factor(paste(set, cand$ua_half, sep = ":")[cand$eligible], names(expected$halves))))
  for (n in names(expected)) if (!identical(as.integer(got[[n]]), as.integer(expected[[n]])))
    kua2b_stop(sprintf("STOP (spec part 2): %s differs from the numbers of the spec: %s", n, paste(names(expected[[n]]), as.integer(got[[n]]), "of", expected[[n]], collapse = "; ")))
  invisible(TRUE)
}

# What the stored records of line L2d say about the data sets of `cand` (eligible rows), and the stored files of every one, checked against their run records. A file that is not found stops.
# Returns list(u: one row per data set, def: the default-rate records, inputs: file and sha256 of every file read).
kua2b_frame <- function(study, cand, libs) {
  u <- do.call(rbind, lapply(c("own", "cpl"), function(w) { z <- kus_unit_rows(w, study); z[, c("dataset_id", "population_id", "base_seed", "condition_id", "set", "rate_id", "generator", "design_id", "split",
    "cutoff_day", "n_tp", "beta_own", "group", "level", "event", "seeds", "main_set", "which", "unit_label", "row_id", "table_sha")] }))
  if (anyDuplicated(u$dataset_id)) kua2b_stop("a data set is in two unit tables")
  miss <- setdiff(cand$dataset_id, u$dataset_id)
  if (length(miss)) kua2b_stop(sprintf("%d data set(s) are in no stored unit table (first: %s)", length(miss), miss[1L]))
  u <- u[u$dataset_id %in% cand$dataset_id, , drop = FALSE]
  u <- u[order(u$dataset_id, method = "radix"), , drop = FALSE]; rownames(u) <- NULL
  u <- cbind(u, do.call(rbind, lapply(seq_len(nrow(u)), function(i) kus_stored_facts(u[i, ], study))))
  u <- cbind(u, do.call(rbind, lapply(seq_len(nrow(u)), function(i) kus_roots_of(u$which[i], u$k_source[i]))))
  j <- match(u$dataset_id, cand$dataset_id)
  u$unit_root <- u$unit_label; u$unit_row_id <- u$row_id; u$ua_group <- cand$ua_group[j]; u$ua_half <- cand$ua_half[j]
  u$pilot_set <- unname(KUB2B$set_of[u$ua_group])
  main <- ifelse(is.na(u$main_set), "", u$main_set)
  ok <- ifelse(u$ua_group == "pool3", main == "own_pool3", ifelse(u$ua_group == "stageC_old", startsWith(main, "cpl_") & u$seeds %in% "old", u$group %in% c("bg-G", "bg-MG") & u$group == u$ua_group))
  if (any(!ok)) kua2b_stop(sprintf("%d data set(s) have a group that is not that of the inventory (first: %s)", sum(!ok), u$dataset_id[!ok][1L]))
  gone <- !(u$k_done & u$k_has_forecast & u$n_done & u$t_done) | is.na(u$k_sha) | is.na(u$n_sha) | is.na(u$t_sha)
  if (any(gone)) kua2b_stop(sprintf("STOP (spec part 2): %d data set(s) lack a stored default KARST, neutral or true-landscape forecast (first: %s)", sum(gone), u$dataset_id[gone][1L]))
  u$coupled <- ifelse(u$data_root == KL2G$src$stagec, "yes", ifelse(u$data_root == KL2G$src$own_data, "no", NA_character_))
  if (anyNA(u$coupled)) kua2b_stop("a data set is neither an own nor a coupled one (data_root)")
  odd <- u$coupled == "yes" & !(u$event %in% c("yes", "no"))
  if (any(odd)) kua2b_stop(sprintf("STOP: %d coupled data set(s) have an event that is not yes or no (first: %s)", sum(odd), u$dataset_id[odd][1L]))
  u <- kua2b_s2a$kub_fit_facts(study, u, libs)                      # K0, neutral, data set, default fit at the true rate; a coupled data set without a fit object stops
  # true-landscape forecast, target and truth object
  extra <- do.call(rbind, lapply(seq_len(nrow(u)), function(i) {
    r <- as.list(u[i, ])
    kl2g_read_record(r$t_root, study, "ref_true_landscape", r$rate_id, r$t_id, r$dataset_id, r$t_sha)
    tg <- kus_read_target(study, r$target_root, r$rate_id, r$dataset_id)
    if (is.null(tg$target)) kua2b_stop(paste("STOP: the target record is missing:", r$dataset_id))
    kua2b_check_start(tg$target, kl2g_read_counts(r$data_root, study, r$generator, r$dataset_id)$counts, r$dataset_id)
    tf <- file.path(kl2g_abs(r$target_root, study), "truths", "truth", r$rate_id, paste0(r$dataset_id, "__truth.rds"))
    tr <- kus_read_completed(tf)
    if (is.null(tr)) kl2g_missing(paste("the truth object is missing or not completed:", tf))
    data.frame(target_sha = tg$sha, truth_sha = tr$sha, stringsAsFactors = FALSE)
  }))
  u <- cbind(u, extra)
  def <- kub22_bind(lapply(seq_len(nrow(u)), function(i) kub22_default_of(study, as.list(u[i, ]), libs)))
  bad <- def[def$role %in% c("fit_K0", "N") & def$state != "stored", , drop = FALSE]
  if (nrow(bad)) kua2b_stop(sprintf("STOP (spec part 2): %d default-rate record(s) or fit(s) are not found (first: %s %s %s)", nrow(bad), bad$dataset_id[1L], bad$role[1L], bad$state[1L]))
  list(u = u, def = def, inputs = kua2b_inputs(study, u, def))
}

kua2b_inputs <- function(study, u, def) {
  one <- function(d, role, file, sha) data.frame(dataset_id = d, role = role, file = kub22_rel(file, study), sha256 = sha, stringsAsFactors = FALSE)
  unit_tables <- unique(u[, c("unit_label", "table_sha")])
  out <- list(one("-", "inventory", file.path(study, KUB2B$inventory), kn_run2_sha256(file.path(study, KUB2B$inventory))),
              one("-", "split_bases", file.path(study, KUB2B$split_bases), kn_run2_sha256(file.path(study, KUB2B$split_bases))),
              do.call(rbind, lapply(seq_len(nrow(unit_tables)), function(i) one("-", "unit_tables", file.path(study, unit_tables$unit_label[i], "tables"), unit_tables$table_sha[i]))))
  for (i in seq_len(nrow(u))) {
    r <- as.list(u[i, ]); d <- r$dataset_id; rt <- r$rate_id
    rec <- function(root, method, id) kua2_record_file(study, root, "forecast", method, rt, id)
    out <- c(out, list(one(d, "unit_record", file.path(study, r$unit_root, paste0("a4_units_", KL2G$src$units_tag), rt, paste0(r$unit_row_id, ".rds")), r$unit_sha),
      one(d, "K0", rec(r$k_root, "karst", r$k_id), r$k_sha), one(d, "N", rec(r$n_root, "ref_neutral", r$n_id), r$n_sha), one(d, "T", rec(r$t_root, "ref_true_landscape", r$t_id), r$t_sha),
      one(d, "fit", kua2_record_file(study, r$fit_root, "fit", "karst", rt, r$fit_id), r$fit_sha),
      one(d, "dataset", kua2_data_file(study, r$data_root, r$generator, d), kn_run2_sha256(kua2_data_file(study, r$data_root, r$generator, d))),
      one(d, "target", ke4_target_file(kl2g_abs(r$target_root, study), list(rate_id = rt, dataset_id = d)), r$target_sha),
      one(d, "truth", file.path(kl2g_abs(r$target_root, study), "truths", "truth", rt, paste0(d, "__truth.rds")), r$truth_sha)))
    for (j in which(def$dataset_id == d & def$role %in% c("fit_K0", "N"))) {
      x <- def[j, ]
      out <- c(out, list(one(d, paste0(x$role, "_default"), rec(x$root, x$method, x$id), x$sha256)))
      if (x$role == "fit_K0") out <- c(out, list(one(d, "fit_default", kua2_record_file(study, x$fit_root, "fit", "karst", rt, x$fit_id), x$fit_sha)))
    }
  }
  do.call(rbind, out)
}

# The task tables of a label from the frame.
kua2b_tables_of <- function(u, def) {
  u$timing <- "no"; u$draws50 <- "no"; u$again <- "no"; u$t_done <- "yes"; u$truth_root <- u$target_root
  u$bundle_sha <- NA_character_; u$draws_sha <- NA_character_
  get <- function(role, col) { y <- def[def$role == role, ]; y[[col]][match(u$dataset_id, y$dataset_id)] }
  u$def_k_root <- get("fit_K0", "root"); u$def_k_id <- get("fit_K0", "id"); u$def_k_sha <- get("fit_K0", "sha256")
  u$def_n_root <- get("N", "root"); u$def_n_id <- get("N", "id"); u$def_n_sha <- get("N", "sha256")
  u$def_t_root <- NA_character_; u$def_t_id <- NA_character_; u$def_t_sha <- NA_character_          # no true-landscape forecast at the default rate
  w <- u                                                                                            # the default-rate rows: the records at the default rate
  w$k_root <- u$def_k_root; w$k_id <- u$def_k_id; w$k_sha <- u$def_k_sha; w$n_root <- u$def_n_root; w$n_id <- u$def_n_id; w$n_sha <- u$def_n_sha
  b <- w; b$fit_root <- get("fit_K0", "fit_root"); b$fit_id <- get("fit_K0", "fit_id"); b$fit_sha <- get("fit_K0", "fit_sha"); b$lib <- get("fit_K0", "lib")
  tables <- list(); rows <- character(0); libmap <- character(0)
  put <- function(name, x) { tables[[name]] <<- x; rows[[name]] <<- as.character(nrow(x)) }
  libs <- sort(unique(c(u$lib, b$lib)), method = "radix")
  for (fit in c("true", "default")) {
    z <- if (fit == "true") u else b
    for (j in seq_along(libs)) {
      y <- z[z$lib == libs[j], , drop = FALSE]
      if (!nrow(y)) next
      id <- if (fit == "true") paste0(y$dataset_id, "__ua__bundle") else vapply(y$dataset_id, kua22_bundle_row_id, "", fit = "default", USE.NAMES = FALSE)
      name <- sprintf("tasks_ua_s2b_bundle_%s_lib%d", fit, j)
      put(name, kub22_task_rows(y, "bundle", id, KUB22_BUNDLE_COLS[KUB22_BUNDLE_COLS %in% names(y)], list(ua_fit = fit)))
      libmap[[paste0(name, ".tsv")]] <- libs[j]
    }
    for (a in KUB2B$C) put(sprintf("tasks_ua_s2b_fc_%s_%s", fit, a), kub22_fc_rows(if (fit == "true") u else w, a, "abm5", fit))
  }
  members <- function(fit) {
    m <- rbind(do.call(rbind, lapply(if (fit == "true") c("K0", "N", "T") else c("K0", "N"), kub22_member, engine = "abm5", fit = fit, source = "earlier")),
               do.call(rbind, lapply(KUB2B$C, kub22_member, engine = "abm5", fit = fit, source = "new")))
    rep(kub22_members_string(m), nrow(u))
  }
  extra <- c("unit_label", "unit_row_id", "unit_sha", "target_sha", "truth_sha", "ua_half")
  put("tasks_ua_s2a2_units", kub22_units_rows(u, "main", members("true"), extra))
  put("tasks_ua_s2a2_units_default", kub22_units_rows(u, "default", members("default"), c(KUB22_DEF_COLS, extra)))
  list(tables = tables, rows = rows, libmap = libmap, det_lib = sort(unique(u$lib[u$ua_group == "pool3"]), method = "radix"), u = u)
}

# mode "main" needs the opening gate; "test" takes only the test label and pilot data sets named in the 2A-2 units table (`pilot_ids`), refused before any of their files is opened.
kua2b_make_tables <- function(study, root, mode, libs, ids = NULL, pilot_ids = NULL, expected = KUB2B$counts) {
  run <- kua2b_start(study, root)
  if (!identical(run, mode)) kua2b_stop(sprintf("refused: mode %s does not go with the label %s (the label %s is for test mode only)", mode, basename(root), KUB2B$test_label))
  if (file.exists(kub22_manifest_file(root, "main"))) kua2b_stop("refused: the tables exist already in this label (never overwritten)")
  if (mode == "test") {
    if (!length(ids) || is.null(pilot_ids)) kua2b_stop("refused: test mode needs the data sets and the pilot list")
    kua2b_refuse_ids(ids, pilot_ids)
  }
  cand <- kua2b_candidates(study, mode, ids)
  if (mode == "test" && any(cand$ua_half != "pilot")) kua2b_stop("refused in test mode, no file of a data set opened: a data set is not of the pilot half")
  if (mode == "main") kua2b_check_counts(cand, expected)
  if (mode == "test" && !setequal(cand$dataset_id, ids)) kua2b_stop("a data set of the list is not in the inventory")
  if (mode == "test" && !all(cand$eligible)) kua2b_stop("a data set of the list has no default forecast")
  F <- kua2b_frame(study, cand[cand$eligible, , drop = FALSE], libs)
  T <- kua2b_tables_of(F$u, F$def)
  u <- T$u
  T$tables$ua_s2b_allowed <- data.frame(dataset_id = u$dataset_id, set = u$pilot_set, stringsAsFactors = FALSE)
  T$tables$ua_s2b_default_stored <- F$def
  T$tables$ua_s2b_inputs <- F$inputs
  det_lib <- if (length(T$det_lib)) T$det_lib[1L] else sort(unique(u$lib), method = "radix")[1L]
  lines <- rbind(kub22_line("ua_s2b_mode", mode), kub22_line("ua_s2b_code_list", KUB2B$list, kua2b_code_check(study)), kub22_line("det_lib", det_lib),
                 kub22_line("datasets", nrow(u)), kub22_line(rep("lib", length(T$libmap)), names(T$libmap), T$libmap))
  kua2b_no_old(c(unlist(lapply(T$tables, function(x) unlist(x[vapply(x, is.character, NA)], use.names = FALSE)))))
  kub22_write_tables(study, root, "main", T$tables, T$rows, lines)
  cat("## data sets by set, half\n"); print(table(u$pilot_set, u$ua_half))
  cat(sprintf("without a default forecast, left out: %d; files read and checked: %d; tables written: %d in %s\n", sum(!cand$eligible), nrow(F$inputs), length(T$tables), file.path(root, "tables")))
  invisible(TRUE)
}

# The list of pilot data sets: the units table of 2A-2 (only this step and the comparing programs read there).
kua2b_pilot_ids <- function(s2a2_root) {
  if (!identical(basename(s2a2_root), KUB2B$s2a2_label)) kua2b_stop(paste("refused: the folder of stage 2A-2 is", KUB2B$s2a2_label, "and no other"))
  f <- file.path(s2a2_root, "tables", "tasks_ua_s2a2_units.tsv")
  m <- kl2g_read_plain(file.path(s2a2_root, "tables", "ua_s2a2_manifest_main.tsv"))
  k <- which(m$role == "output" & m$file == basename(f))
  if (length(k) != 1L || !identical(kn_run2_sha256(f), m$sha256[k])) kua2b_stop("refused: the units table of 2A-2 differs from its manifest")
  u <- kl2g_read_table(f)
  if (nrow(u) != KUB2B$n_pilot) kua2b_stop(sprintf("refused: the units table of 2A-2 has %d rows, not %d", nrow(u), KUB2B$n_pilot))
  u$dataset_id
}

if (identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_ua_s2b_tables_Ver2.R")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  suppressPackageStartupMessages(library(digest))
  source(file.path(KN_STUDY, "R", "kn_ua_s2b_lib_Ver2.R"))
  kua2b_load(KN_STUDY)
  args <- commandArgs(trailingOnly = TRUE)
  mode <- if (length(args)) args[[1L]] else ""
  if (!(mode %in% c("main", "test"))) stop("usage: kn_ua_s2b_tables_Ver2.R main|test --root ROOT [--s2a2-root DIR --ids FILE]", call. = FALSE)
  if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a label is never overwritten", call. = FALSE)
  opt <- function(k) { i <- match(k, args); if (is.na(i) || i == length(args)) stop("missing option ", k, call. = FALSE); args[[i + 1L]] }
  r <- tryCatch({
    root <- kua2b_root(KN_STUDY, opt("--root"))
    libs <- kub22_libs(KN_STUDY)                        # before the path guard: a library of the image lies outside the study
    kub22_guard_on(KN_STUDY)
    kn_split_guard_start()
    ids <- NULL; pilot <- NULL
    if (mode == "test") {
      ids <- readLines(kl2g_abs(opt("--ids"), KN_STUDY), warn = FALSE); ids <- ids[nzchar(ids)]
      pilot <- kua2b_pilot_ids(kl2g_abs(opt("--s2a2-root"), KN_STUDY))
    }
    kua2b_make_tables(KN_STUDY, root, mode, libs, ids, pilot)
  }, error = function(e) e)
  if (inherits(r, "error")) {
    code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else if (!is.null(r$exit)) r$exit else 1L
    message("kn_ua_s2b_tables: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
    quit(status = code)
  }
}
