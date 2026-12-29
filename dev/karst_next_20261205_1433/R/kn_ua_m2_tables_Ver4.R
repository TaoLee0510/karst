# Ver4 of R/kn_ua_m2_tables_Ver3.R (sha256 9ed94a3b2d8216ced6c9b9eaa6806ba06c124024ce6e511b15bf7fade812447c): repair after the technical stop of check C3 (spec r4, part 6), by the main session of line UA.
# kn_ua_m2_tables_Ver4.R -- line UA, module M2: the task tables of a label and their manifest, with the sha256 of every file read. A new file of UA_M2.3D.
#
#   Rscript R/kn_ua_m2_tables_Ver4.R main|test --root ROOT        ROOT: <study>/results_hpc/ua/ua_s3m2_<date>.  R_LIBS: a karst library and alfakR.
#
# Forecast data sets: the 1,974 with F1b-m stored (the pilot data sets of 2A and those of 2B; a data set in both is read from 2B). The numbers of spec part 2, else a stop.
# main: refused without the opening gate; bundles with the G3 fit, forecasts of the arm G3, the unit tables and the two tables of the map (frame of stage 1).
# test (label ua_s3m2_20260102 only): the 12 data sets of check C1; the arm G3 computes with the default fit (form U0), no map table.

# ---- the data sets -----------------------------------------------------------------------------------------------------------------------------

# The dataset_id of a units table of a finished stage, checked against the manifest of its tables.
kum_units_ids <- function(study, label) {
  root <- file.path(study, "results_hpc", "ua", label)
  f <- file.path(root, "tables", "tasks_ua_s2a2_units.tsv")
  m <- kl2g_read_plain(file.path(root, "tables", "ua_s2a2_manifest_main.tsv"))
  k <- which(m$role == "output" & m$file == basename(f))
  if (length(k) != 1L || !identical(kn_run2_sha256(f), m$sha256[k])) kum_stop(paste("refused: the units table of", label, "differs from its manifest"))
  list(ids = kl2g_read_table(f)$dataset_id, sha = m$sha256[k], file = f)
}

# The forecast data sets and the label whose stored F1b-m each takes. The counts of spec part 2.
kum_forecast_ids <- function(study, n_2a = KUM$n_2a, n_2b = KUM$n_2b, n_both = KUM$n_both) {
  a <- kum_units_ids(study, KUM$s2a2); b <- kum_units_ids(study, KUM$s2b)
  if (anyDuplicated(a$ids) || anyDuplicated(b$ids)) kum_stop("STOP: a stored units table names a data set twice")
  both <- intersect(a$ids, b$ids)
  found <- c(length(a$ids), length(b$ids), length(both))
  if (!identical(as.integer(found), as.integer(c(n_2a, n_2b, n_both))))
    kum_stop(sprintf("STOP (spec part 2): the stored data sets are %d, %d and %d in both; the spec names %d, %d and %d", found[1L], found[2L], found[3L], n_2a, n_2b, n_both))
  ids <- sort(union(a$ids, b$ids), method = "radix")
  list(ids = ids, label = ifelse(ids %in% b$ids, KUM$s2b, KUM$s2a2), tables = list(a, b))
}

# Data sets and bases by set, and the bases of own_pool3 by own rate. A difference is a stop.
kum_check_sets <- function(u, counts = KUM$counts, bases = KUM$bases, own_rate_bases = KUM$own_rate_bases) {
  n <- vapply(names(counts), function(s) sum(u$pilot_set == s), 0L)
  b <- vapply(names(bases), function(s) length(unique(u$base_seed[u$pilot_set == s])), 0L)
  own <- u[u$pilot_set == "own_pool3", , drop = FALSE]
  r <- sort(unique(as.numeric(own$beta_own)))
  br <- vapply(r, function(x) length(unique(own$base_seed[as.numeric(own$beta_own) == x])), 0L)
  if (!identical(unname(n), unname(as.integer(counts))) || !identical(unname(b), unname(as.integer(bases))) || !identical(as.integer(br), as.integer(own_rate_bases)))
    kum_stop(sprintf("STOP (spec part 2): data sets by set %s (spec %s), bases %s (spec %s), own bases by rate %s (spec %s)", paste(n, collapse = ","), paste(counts, collapse = ","),
                     paste(b, collapse = ","), paste(bases, collapse = ","), paste(br, collapse = ","), paste(own_rate_bases, collapse = ",")))
  invisible(TRUE)
}

# The 12 data sets of check C1: by the order of sha256("UA|3M2|C1|<dataset_id>") — `want$own_rate` of own_pool3 at each own rate, want$cpl_old15 coupled, one of each control.
kum_c1_ids <- function(d, want = KUM$c1_counts) {
  h <- vapply(d$dataset_id, function(x) digest::digest(paste0("UA|3M2|C1|", x), algo = "sha256", serialize = FALSE), "", USE.NAMES = FALSE)
  d <- d[order(h, method = "radix"), , drop = FALSE]
  take <- function(sel, n) { x <- d$dataset_id[sel]; if (length(x) < n) kum_stop("too few data sets for check C1"); x[seq_len(n)] }
  own <- d$pilot_set == "own_pool3"
  rates <- sort(unique(d$rate_id[own]), method = "radix")
  c(unlist(lapply(rates, function(r) take(own & d$rate_id == r, want[["own_rate"]]))), take(d$pilot_set == "cpl_old15", want[["cpl_old15"]]),
    take(d$pilot_set == "bg-G", want[["bg-G"]]), take(d$pilot_set == "bg-MG", want[["bg-MG"]]))
}

# ---- the stored F1b-m records and the G3 fit records -----------------------------------------------------------------------------------------------

# Forecast and bundle of F1b-m at both rates. `u`: dataset_id, rate_id, stored_label. A record that is missing or not completed stops.
kum_stored_rows <- function(study, u) {
  out <- lapply(seq_len(nrow(u)), function(i) {
    d <- u$dataset_id[i]; rate <- u$rate_id[i]; lab <- u$stored_label[i]
    root <- file.path(study, "results_hpc", "ua", lab)
    files <- if (identical(lab, KUM$s2b)) list(
      c("true", "fc", kua22_fc_file(root, KUM$fc_arm, "abm5", rate, d, "true")), c("default", "fc", kua22_fc_file(root, KUM$fc_arm, "abm5", rate, d, "default")),
      c("true", "bundle", kua2_bundle_file(root, rate, d)), c("default", "bundle", kua22_bundle_file(root, root, "default", rate, d))
    ) else {
      r1 <- file.path(study, "results_hpc", "ua", KUM$s2a)
      list(c("true", "fc", kua2_fc_file(r1, KUM$fc_arm, "abm5", rate, d)), c("default", "fc", kua22_fc_file(root, KUM$fc_arm, "abm5", rate, d, "default")),
           c("true", "bundle", kua2_bundle_file(r1, rate, d)), c("default", "bundle", kua22_bundle_file(root, root, "default", rate, d)))
    }
    do.call(rbind, lapply(files, function(x) {
      sha <- kub22_done_sha(x[3L])
      if (is.na(sha)) kum_stop(sprintf("STOP (spec part 2): a stored %s of F1b-m is missing: %s %s", x[2L], d, x[1L]))
      data.frame(dataset_id = d, ua_fit = x[1L], kind = x[2L], label = lab, file = kub22_rel(x[3L], study), sha256 = sha, stringsAsFactors = FALSE)
    }))
  })
  x <- do.call(rbind, out); rownames(x) <- NULL
  x
}

# The U3 fit record of a data set at a rate: the oracle arm is the true rate, the default arm 5e-5.
kum_g3_file <- function(study, coupled, rate_id, d, fit) {
  root <- file.path(study, KUM$g3_roots[[if (coupled) "cpl" else "own"]])
  kn_run2_out_file(root, list(kind = "fit", method = "karst", rate_id = rate_id, row_id = paste0(d, "__fit__karst__", c(true = "oracle", default = "default")[[fit]], "__", KUM$form)))
}
kum_g3_rows <- function(study, u) {
  out <- lapply(c("true", "default"), function(fit) {
    f <- vapply(seq_len(nrow(u)), function(i) kum_g3_file(study, u$coupled[i] == "yes", u$rate_id[i], u$dataset_id[i], fit), "")
    sha <- vapply(f, kub22_done_sha, "", USE.NAMES = FALSE)
    if (anyNA(sha)) kum_stop(sprintf("STOP (spec part 2): %d U3 fit record(s) at the %s rate are missing (first: %s)", sum(is.na(sha)), fit, u$dataset_id[is.na(sha)][1L]))
    data.frame(dataset_id = u$dataset_id, ua_fit = fit, g_file = vapply(f, kub22_rel, "", study = study, USE.NAMES = FALSE), g_sha = sha, stringsAsFactors = FALSE)
  })
  do.call(rbind, out)
}

# ---- the map frame of stage 1 ---------------------------------------------------------------------------------------------------------------------

# The data sets of the two tables of stage 1 at lit1 to lit3 (own) and lit2 (coupled), each table checked against its manifest. The lowest rate r1 is not run.
kum_map_frame <- function(study, map_bases = KUM$map_bases) {
  dir <- file.path(study, "results_hpc", "ua", KUM$s1, "tables")
  m <- kl2g_read_plain(file.path(dir, "ua_axis1_manifest.tsv"))
  read <- function(pop) {
    f <- file.path(dir, paste0("tasks_ua_axis1_", pop, ".tsv"))
    k <- which(m$role == "output" & basename(m$file) == basename(f))
    if (length(k) != 1L || !identical(kn_run2_sha256(f), m$sha256[k])) kum_stop(paste("refused: a table of stage 1 differs from its manifest:", basename(f)))
    x <- kl2g_read_table(f)
    x <- x[x$rate_id %in% KAX$lit, , drop = FALSE]
    list(tab = x, sha = m$sha256[k], file = f)
  }
  own <- read("own"); cpl <- read("cpl")
  o <- own$tab; o$group <- l2d_group_label(o$condition_id); o$level <- NA_character_; o$event <- NA_character_
  p <- cpl$tab; p$group <- "cpl"
  u <- kus_unit_rows("cpl", study)
  j <- match(p$dataset_id, u$dataset_id)
  p$level <- u$level[j]; p$event <- u$event[j]
  p$level[is.na(j)] <- sub("^CPL-J3P4g-", "", sub("-chr-x2$", "", p$condition_id[is.na(j)]))
  for (s in names(map_bases)) {
    y <- if (s == "cpl_old15") p else o[o$set == s, , drop = FALSE]
    if (length(unique(y$base_seed)) != map_bases[[s]]) kum_stop(sprintf("STOP (spec part 2): the map frame of %s has %d bases, not %d", s, length(unique(y$base_seed)), map_bases[[s]]))
  }
  list(own = o, cpl = p, inputs = list(own, cpl))
}

# The task table of one population: about KUM$map_chunk data sets per task.
kum_map_table <- function(x, pop, chunk = KUM$map_chunk) {
  x <- x[order(x$dataset_id, method = "radix"), , drop = FALSE]
  cols <- c("dataset_id", "population_id", "rate_id", "base_seed", "condition_id", "design_id", "generator", "split", "set", "group", "level", "event", "fit_oracle", "fit_default", "fit_root",
            "truth_root", "data_root")
  if (!("population_id" %in% names(x))) x$population_id <- NA_character_
  r <- cbind(data.frame(task = as.integer(ceiling(seq_len(nrow(x)) / chunk)), row_id = paste0(x$dataset_id, "__ua__map"), kind = "map", pop = pop, stringsAsFactors = FALSE), x[, cols, drop = FALSE])
  rownames(r) <- NULL
  r
}

# ---- the task tables of the forecast ------------------------------------------------------------------------------------------------------------------

# `u`, `def`: the frame of 2B (kua2b_frame) with the set names of this module; `g3`: kum_g3_rows; `form`: "G3" (main) or "U0" (test: the default fit). `g3_lib`: the library path of the G3 fits.
kum_tables_of <- function(u, def, g3, form, g3_lib) {
  u$timing <- "no"; u$draws50 <- "no"; u$again <- "no"; u$t_done <- "yes"; u$truth_root <- u$target_root
  u$bundle_sha <- NA_character_; u$draws_sha <- NA_character_
  get <- function(role, col) { y <- def[def$role == role, ]; y[[col]][match(u$dataset_id, y$dataset_id)] }
  u$def_k_root <- get("fit_K0", "root"); u$def_k_id <- get("fit_K0", "id"); u$def_k_sha <- get("fit_K0", "sha256")
  u$def_n_root <- get("N", "root"); u$def_n_id <- get("N", "id"); u$def_n_sha <- get("N", "sha256")
  u$def_t_root <- NA_character_; u$def_t_id <- NA_character_; u$def_t_sha <- NA_character_
  w <- u
  w$k_root <- u$def_k_root; w$k_id <- u$def_k_id; w$k_sha <- u$def_k_sha; w$n_root <- u$def_n_root; w$n_id <- u$def_n_id; w$n_sha <- u$def_n_sha
  b <- w; b$fit_root <- get("fit_K0", "fit_root"); b$fit_id <- get("fit_K0", "fit_id"); b$fit_sha <- get("fit_K0", "fit_sha"); b$lib <- get("fit_K0", "lib")
  tables <- list(); rows <- character(0); libmap <- character(0)
  put <- function(name, x) { tables[[name]] <<- x; rows[[name]] <<- as.character(nrow(x)) }
  for (fit in c("true", "default")) {
    z <- if (fit == "true") u else b
    k <- match(paste(z$dataset_id, fit), paste(g3$dataset_id, g3$ua_fit))
    z$form <- form
    z$g_file <- if (form == "G3") g3$g_file[k] else NA_character_
    z$g_sha <- if (form == "G3") g3$g_sha[k] else NA_character_
    z$lib <- if (form == "G3") g3_lib else z$lib
    libs <- sort(unique(z$lib), method = "radix")
    for (j in seq_along(libs)) {
      y <- z[z$lib == libs[j], , drop = FALSE]
      id <- if (fit == "true") paste0(y$dataset_id, "__ua__bundle") else vapply(y$dataset_id, kua22_bundle_row_id, "", fit = "default", USE.NAMES = FALSE)
      name <- sprintf("tasks_ua_m2_bundle_%s_%s_lib%d", fit, form, j)
      put(name, kub22_task_rows(y, "bundle", id, c(KUB22_BUNDLE_COLS, "form", "g_file", "g_sha"), list(ua_fit = fit)))
      libmap[[paste0(name, ".tsv")]] <- libs[j]
    }
    put(sprintf("tasks_ua_m2_fc_%s_%s", fit, KUM$arm), kub22_fc_rows(if (fit == "true") u else w, KUM$arm, "abm5", fit))
  }
  members <- function(fit) {
    m <- rbind(do.call(rbind, lapply(if (fit == "true") c("K0", "N", "T") else c("K0", "N"), kub22_member, engine = "abm5", fit = fit, source = "earlier")),
               kub22_member(KUM$fc_arm, "abm5", fit, "stored"), kub22_member(KUM$arm, "abm5", fit, "new"))
    rep(kub22_members_string(m), nrow(u))
  }
  extra <- c("unit_label", "unit_row_id", "unit_sha", "target_sha", "truth_sha", "ua_half")
  put("tasks_ua_s2a2_units", kub22_units_rows(u, "main", members("true"), extra))
  put("tasks_ua_s2a2_units_default", kub22_units_rows(u, "default", members("default"), c(KUB22_DEF_COLS, extra)))
  list(tables = tables, rows = rows, libmap = libmap, det_lib = sort(unique(u$lib[u$ua_group == "pool3"]), method = "radix"), u = u)
}

# ---- the table step ------------------------------------------------------------------------------------------------------------------------------

# `expected`: list(n_2a, n_2b, n_both, counts, bases, own_rate_bases, map_bases) — the numbers of the spec (a made-up study gives its own). `ids`: test mode only (default: the 12 of C1).
kum_expected <- function() list(n_2a = KUM$n_2a, n_2b = KUM$n_2b, n_both = KUM$n_both, counts = KUM$counts, bases = KUM$bases, own_rate_bases = KUM$own_rate_bases,
                                map_bases = KUM$map_bases, c1_counts = KUM$c1_counts)

kum_make_tables <- function(study, root, mode, libs, expected = kum_expected(), ids = NULL) {
  run <- kum_start(study, root)
  if (!identical(run, mode)) kum_stop(sprintf("refused: mode %s does not go with the label %s (the label %s is for test mode only)", mode, basename(root), KUM$test_label))
  if (file.exists(kub22_manifest_file(root, "main"))) kum_stop("refused: the tables exist already in this label (never overwritten)")
  if (mode == "main" && !is.null(ids)) kum_stop("refused: main mode takes no list of data sets")
  # G3 fits: the library of their build
  g3_lib <- names(libs)[basename(names(libs)) == KUM$g3_lib]
  if (length(g3_lib) != 1L) kum_stop(paste("the library of the U3 fits is not found:", KUM$g3_lib))
  S <- kum_forecast_ids(study, expected$n_2a, expected$n_2b, expected$n_both)
  cand <- kua2b_candidates(study, "test", S$ids)          # "test" here: every id of the list is kept, the pilot ones too
  if (nrow(cand) != length(S$ids) || !all(cand$eligible)) kum_stop("STOP: a data set with stored F1b-m is not in the inventory or has no default forecast")
  if (mode == "test") {
    pick <- if (is.null(ids)) {
      x <- kus_unit_rows("own", study); y <- kus_unit_rows("cpl", study)
      r <- rbind(x[, c("dataset_id", "rate_id")], y[, c("dataset_id", "rate_id")])
      d <- data.frame(dataset_id = cand$dataset_id, pilot_set = unname(KUM$set_of[cand$ua_group]), rate_id = r$rate_id[match(cand$dataset_id, r$dataset_id)], stringsAsFactors = FALSE)
      kum_c1_ids(d, expected$c1_counts)
    } else ids
    if (!all(pick %in% cand$dataset_id)) kum_stop("a data set of the list is not a forecast data set")
    cand <- cand[cand$dataset_id %in% pick, , drop = FALSE]
  }
  F <- kua2b_frame(study, cand, libs)
  u <- F$u
  u$pilot_set <- unname(KUM$set_of[u$ua_group])
  u$stored_label <- S$label[match(u$dataset_id, S$ids)]
  if (mode == "main") kum_check_sets(u, expected$counts, expected$bases, expected$own_rate_bases)
  stored <- kum_stored_rows(study, u)
  g3 <- if (mode == "main") kum_g3_rows(study, u) else NULL
  T <- kum_tables_of(u[, setdiff(names(u), "stored_label"), drop = FALSE], F$def, g3, if (mode == "main") KUM$arm else "U0", g3_lib)
  u2 <- T$u
  T$tables$ua_m2_allowed <- data.frame(dataset_id = u2$dataset_id, set = u2$pilot_set, stored_label = u$stored_label, stringsAsFactors = FALSE)
  T$tables$ua_m2_stored <- stored
  T$tables$ua_m2_default_stored <- F$def
  inputs <- F$inputs
  add <- function(d, role, file, sha) data.frame(dataset_id = d, role = role, file = file, sha256 = sha, stringsAsFactors = FALSE)
  inputs <- rbind(inputs, do.call(rbind, lapply(S$tables, function(t) add("-", "units_of_stored", kub22_rel(t$file, study), t$sha))),
                  add(stored$dataset_id, paste0("stored_", stored$kind, "_", stored$ua_fit), stored$file, stored$sha256))
  if (!is.null(g3)) inputs <- rbind(inputs, add(g3$dataset_id, paste0("g3_fit_", g3$ua_fit), g3$g_file, g3$g_sha))
  map_note <- "no map table (test mode)"
  if (mode == "main") {
    M <- kum_map_frame(study, expected$map_bases)
    for (p in c("own", "cpl")) {
      name <- paste0("tasks_ua_m2_map_", p)
      x <- kum_map_table(M[[p]], p)
      T$tables[[name]] <- x; T$rows[[name]] <- as.character(max(x$task))
      T$libmap[[paste0(name, ".tsv")]] <- file.path(study, KAX$lib_of[[p]])
    }
    inputs <- rbind(inputs, do.call(rbind, lapply(M$inputs, function(t) add("-", "stage1_table", kub22_rel(t$file, study), t$sha))))
    map_note <- sprintf("map: own %d data sets in %s tasks, coupled %d in %s", nrow(M$own), T$rows[["tasks_ua_m2_map_own"]], nrow(M$cpl), T$rows[["tasks_ua_m2_map_cpl"]])
  }
  T$tables$ua_m2_inputs <- inputs
  det_lib <- if (length(T$det_lib)) T$det_lib[1L] else sort(unique(u2$lib), method = "radix")[1L]
  lines <- rbind(kub22_line("ua_m2_mode", mode), kub22_line("ua_m2_code_list", KUM$list, kum_code_check(study)), kub22_line("det_lib", det_lib),
                 kub22_line("datasets", nrow(u2)), kub22_line(rep("lib", length(T$libmap)), names(T$libmap), T$libmap))
  kub22_write_tables(study, root, "main", T$tables, T$rows, lines)
  cat("## data sets by set, stored label\n"); print(table(u$pilot_set, u$stored_label))
  cat(sprintf("files read and named: %d; tables written: %d in %s\n%s\n", nrow(inputs), length(T$tables), file.path(root, "tables"), map_note))
  invisible(TRUE)
}

if (identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_ua_m2_tables_Ver4.R")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  suppressPackageStartupMessages(library(digest))
  source(file.path(KN_STUDY, "R", "kn_ua_m2_lib_Ver4.R"))
  kum_load(KN_STUDY)
  args <- commandArgs(trailingOnly = TRUE)
  mode <- if (length(args)) args[[1L]] else ""
  if (!(mode %in% c("main", "test"))) stop("usage: kn_ua_m2_tables_Ver4.R main|test --root ROOT", call. = FALSE)
  if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a label is never overwritten", call. = FALSE)
  opt <- function(k) { i <- match(k, args); if (is.na(i) || i == length(args)) stop("missing option ", k, call. = FALSE); args[[i + 1L]] }
  r <- tryCatch({
    root <- kua2b_root(KN_STUDY, opt("--root"))
    libs <- kub22_libs(KN_STUDY)                        # before the path guard: a library of the image lies outside the study
    kub22_guard_on(KN_STUDY)
    kn_split_guard_start()
    kum_make_tables(KN_STUDY, root, mode, libs)
  }, error = function(e) e)
  if (inherits(r, "error")) {
    code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else if (!is.null(r$exit)) r$exit else 1L
    message("kn_ua_m2_tables: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
    quit(status = code)
  }
}
