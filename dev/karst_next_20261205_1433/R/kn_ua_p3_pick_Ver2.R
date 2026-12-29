# kn_ua_p3_pick_Ver2.R -- Ver2 (fix round UA_P3F: pins the stage 2A list code_set_ua_s2a_AB_Ver2.txt and loads the _Ver2 files of P3). Line UA, pre-diagnostic P3 (design/D_UA_P3_r2.md part 1): the count step (one number per data set: its scored sparse nodes) and the walks that take four data sets at each of lit1 to
# lit3. A new file; it also holds the loader of the P3 scripts (kup3_load: every sourced file is checked against a frozen list before it is sourced). The count step reads the node tables of the truth
# objects; the values part (R/kn_ua_p3_quadrature_Ver2.R) gets the list of the data sets and nothing else.
#
#   Rscript R/kn_ua_p3_pick_Ver2.R count --root ROOT --pilot FILE --pilot-sha256 SHA     R_LIBS: the karst library of the stored default fits (lib_d2_base)
#   Rscript R/kn_ua_p3_pick_Ver2.R pick  --root ROOT
#   ROOT = <study>/results_hpc/ua/ua_p3_<date>. Writes ROOT/tables: ua_p3_counts.tsv, ua_p3_count_manifest.tsv, ua_p3_list.tsv, tasks_ua_p3_lib<i>.tsv, ua_p3_manifest.tsv; never overwritten.
# Both modes refuse without log/gate_ua_s1_pilot.txt (PASS on line 1, the pilot table's sha256). Exit codes: 1 a defect, 3 an input is missing, 4 out of memory, 5 a guard refused a read.

KUP3P <- list(
  # the frozen lists of the sourced files
  a_list = "results_local/ua/code/code_set_ua_s2a_AB_Ver2.txt", a_list_sha256 = "33717793d6b85366e7f956872f4ce1e1bea2d2110ecb6907f384fafbdc3ec273",
  a_files = c("R/kn_ua_s1_io.R", "R/kn_ua_s2a_lib.R", "R/kn_ua_fit.R", "R/kn_ua_f1c.R"),
  # files of stage 1 and of earlier studies that P3 sources beyond R/kn_ua_fit.R's (checked against the list of stage 1)
  s1_files = c("R/kn_ua_s1_lib.R", "R/kn_e4_lib.R", "R/kn_l1e_fc_lib.R", "R/kn_l2d_a4_units_lib_Ver2.R", "R/kn_ua_axis1_lib.R", "R/kn_ua_axis1_pkg.R"),
  pilot_cols = c("dataset_id", "ua_group", "base_seed", "rate_id", "design_id", "beta_own", "event", "split"),
  row_cols = c("dataset_id", "population_id", "base_seed", "condition_id", "set", "rate_id", "generator", "design_id", "split", "cutoff_day", "ua_group", "beta_own", "data_root", "k_root", "k_id", "k_sha",
               "fit_root", "fit_id", "fit_sha")
)

kup3_check_list <- function(study, files, list_file, list_sha256) {
  lf <- file.path(study, list_file)
  if (!file.exists(lf) || !identical(digest::digest(file = lf, algo = "sha256"), list_sha256)) stop("the code list is missing or differs from the pinned sha256: ", list_file, call. = FALSE)
  l <- readLines(lf, warn = FALSE)
  path <- sub("^[0-9a-f]{64} +", "", l); sha <- substr(l, 1L, 64L)
  for (f in files) {
    k <- which(path == f)
    if (length(k) != 1L || !identical(digest::digest(file = file.path(study, f), algo = "sha256"), sha[k])) stop("a sourced file differs from the code list ", list_file, ": ", f, call. = FALSE)
  }
  invisible(TRUE)
}

# Sources everything that the P3 scripts use into the global environment (the P3 script that calls it is already loaded). Run after R/kn_boot_guard.R and digest.
kup3_load <- function(study) {
  g <- globalenv()
  kup3_check_list(study, KUP3P$a_files, KUP3P$a_list, KUP3P$a_list_sha256)
  sys.source(file.path(study, "R/kn_ua_s1_io.R"), g)
  sys.source(file.path(study, "R/kn_ua_s2a_lib.R"), g)
  kua2_source(study, c("fit", "fc"))
  kus_check_gap(study, KUP3P$s1_files, KUA2$s1_list, KUA2$s1_list_sha256)
  for (f in setdiff(KUP3P$s1_files, "R/kn_l1e_fc_lib.R")) sys.source(file.path(study, f), g)     # kn_l1e_fc_lib.R is sourced by the units library
  sys.source(file.path(study, "R/kn_ua_fit.R"), g)
  if (!exists("KUP3", envir = g, inherits = FALSE)) sys.source(file.path(study, "R/kn_ua_p3_quadrature_Ver2.R"), g)
  invisible(TRUE)
}

kup3_need_opt <- function(v, usage) { if (is.null(v)) stop(usage, call. = FALSE); v }
kup3_exit_code <- function(e) {
  if (inherits(e, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) return(KR2$exit_guard)
  if (grepl(KR2$resource_error, conditionMessage(e), ignore.case = TRUE)) return(KR2$exit_memory)
  if (!is.null(e$exit)) e$exit else 1L
}
kup3_code_hash <- function(study) kua2_hash_files(study, c("R/kn_ua_p3_pick_Ver2.R", "R/kn_ua_p3_quadrature_Ver2.R"))

# ---- the candidates ------------------------------------------------------------------------------------------------------------------------

# The own data sets of the pilot table's pool3 slots with a driver event at lit1 to lit3, with what the stored records say about them.
kup3_frame <- function(study, pil) {
  miss <- setdiff(KUP3P$pilot_cols, names(pil))
  if (length(miss)) kup3_defect(paste("the pilot table lacks:", paste(miss, collapse = ", ")))
  p <- pil[!is.na(pil$dataset_id) & pil$ua_group %in% "pool3" & pil$event %in% "yes" & pil$rate_id %in% KUP3$rates, , drop = FALSE]
  if (!nrow(p)) kup3_defect("the pilot table holds no own data set with a driver event at lit1 to lit3")
  if (anyDuplicated(p$dataset_id)) kup3_defect("a data set fills two slots of the pilot table")
  u <- kus_unit_rows("own", study)
  m <- match(p$dataset_id, u$dataset_id)
  if (anyNA(m)) kup3_defect(sprintf("%d pilot data set(s) are in no stored unit table (first: %s)", sum(is.na(m)), p$dataset_id[is.na(m)][1L]))
  u <- u[m, , drop = FALSE]; rownames(u) <- NULL
  bad <- character(0)
  if (any(as.character(u$rate_id) != as.character(p$rate_id) | u$design_id != p$design_id)) bad <- c(bad, "rate or design differs from the unit table")
  if (any(as.character(u$base_seed) != as.character(p$base_seed))) bad <- c(bad, "base seed differs from the unit table")
  if (any(!(abs(u$beta_own - as.numeric(p$beta_own)) <= 1e-12 * as.numeric(p$beta_own)))) bad <- c(bad, "beta_own differs from the unit table")
  if (any(!(u$n_tp == 2L))) bad <- c(bad, "a data set does not have two time points")
  if (any(!(u$group %in% KA4U$event_groups))) bad <- c(bad, "a data set is not of an event group")
  if (length(bad)) kup3_defect(paste("the pilot table does not fit the stored records:", paste(bad, collapse = "; ")))
  u <- cbind(u, do.call(rbind, lapply(seq_len(nrow(u)), function(i) kus_stored_facts(u[i, ], study))))
  u <- cbind(u, do.call(rbind, lapply(seq_len(nrow(u)), function(i) kus_roots_of("own", u$k_source[i]))))
  if (any(!(u$k_done & u$k_has_forecast) | is.na(u$k_sha))) kup3_defect("a pilot data set has no default forecast in its stored unit record")
  u$ua_group <- "pool3"
  u
}

# The stored K0 record of a data set and the stored default fit that it was made from (the true-rate arm).
kup3_k0_fit <- function(study, row) {
  K <- kl2g_read_record(row$k_root, study, "karst", row$rate_id, row$k_id, row$dataset_id, row$k_sha)
  ids <- K$rec$fit_ids
  if (!is.data.frame(ids) || nrow(ids) != 1L) kup3_defect(paste(row$dataset_id, ": the K0 record does not name one fit"))
  fit_id <- as.character(ids$fit_id); fit_sha <- as.character(ids$sha256)
  FR <- kua2_read_fit(study, row$k_root, row$rate_id, fit_id, row$dataset_id, fit_sha)
  if (!is.null(FR$rec$arm) && !identical(as.character(FR$rec$arm), "oracle")) kup3_defect(paste(row$dataset_id, ": the stored fit is not of the true-rate arm"))
  list(fit_id = fit_id, fit_sha = fit_sha, data_sha = K$data_sha, rec = FR$rec)
}

# ---- the count step ------------------------------------------------------------------------------------------------------------------------

# Scored sparse nodes of one data set: in the fit domain, not a major, at most 2 cells over the two time points, and a benchmark node of the node table with a finite true rate.
# `total`: cells per observed karyotype (named).
kup3_count_one <- function(nodes, domain, majors, total, max_cells = KUP3$sparse_max_cells) {
  cells <- unname(total[domain]); cells[is.na(cells)] <- 0
  sparse <- domain[!(domain %in% majors) & cells <= max_cells]
  bench <- nodes$karyotype[nodes$in_benchmark %in% TRUE & is.finite(nodes$rate)]
  sum(sparse %in% bench)
}

kup3_count <- function(study, root, pilot_file, pilot_sha, domain_fn) {
  kup3_spec_gate(study)
  out <- file.path(root, "tables")
  cf <- file.path(out, KUP3$counts_file); man <- file.path(out, KUP3$count_manifest)
  kua2_assert_out(man, root)
  if (file.exists(cf) || file.exists(man)) kup3_defect("refused: the counts exist already in this folder (never overwritten)")
  kup3_pilot_gate(study, pilot_sha)
  if (!file.exists(pilot_file)) kup3_missing(paste("the pilot table is missing:", pilot_file))
  if (!identical(kn_run2_sha256(pilot_file), pilot_sha)) kup3_defect("refused: the pilot table differs from the sha256 given")
  u <- kup3_frame(study, kl2g_read_table(pilot_file))
  n_invalid <- 0L; n_error <- 0L
  n <- vapply(seq_len(nrow(u)), function(i) {
    row <- as.list(u[i, ])
    k <- kup3_k0_fit(study, row)
    ds <- kl2g_read_counts(row$data_root, study, row$generator, row$dataset_id)
    if (!identical(k$data_sha, ds$sha)) kup3_defect(paste(row$dataset_id, ": the data set is not the one that the K0 record was made from"))
    tf <- file.path(kl2g_abs(KL2G$src$run2, study), "truths", "truth", row$rate_id, paste0(row$dataset_id, "__truth.rds"))
    tr <- kus_read_completed(tf)
    if (is.null(tr)) kup3_missing(paste("the truth object is missing or not completed:", tf))
    if (!identical(as.character(tr$rec$dataset_id), as.character(row$dataset_id))) kup3_defect(paste("the truth object holds another data set:", basename(tf)))
    if (!identical(as.character(tr$rec$status), "ok") || is.null(tr$rec$truth)) { n_error <<- n_error + 1L; return(0L) }
    truth <- tr$rec$truth
    if (!(truth$truth_valid %in% TRUE)) n_invalid <<- n_invalid + 1L
    kax_check_nodes(truth$nodes, ds$counts, row$dataset_id)
    times <- as.numeric(colnames(ds$counts))
    d <- kax_domain(ds$counts, k$rec$domain, domain_fn, diff(times), row$dataset_id)
    if (!setequal(utils::head(as.character(unlist(k$rec$domain)), length(d$majors)), d$majors)) kup3_defect(paste(row$dataset_id, ": the first labels of the record's domain are not the majors"))
    as.integer(kup3_count_one(truth$nodes, d$domain, d$majors, d$total))
  }, 0L)
  counts <- data.frame(dataset_id = u$dataset_id, n_scored = n, stringsAsFactors = FALSE)
  counts <- counts[order(counts$dataset_id, method = "radix"), , drop = FALSE]
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  kn_run2_write_tsv(counts, cf)
  m <- data.frame(role = c("output", "pilot", "code_hash"), file = c(KUP3$counts_file, pilot_file, "count"), sha256 = c(kn_run2_sha256(cf), pilot_sha, kup3_code_hash(study)), stringsAsFactors = FALSE)
  kn_run2_write_tsv(m, man)
  cat(sprintf("count step: %d candidate data sets, %d with fewer than %d scored nodes; truth objects with an error %d, not marked valid %d (kept)\n",
              nrow(counts), sum(counts$n_scored < KUP3$min_scored), KUP3$min_scored, n_error, n_invalid))
  invisible(counts)
}

# ---- the walks -----------------------------------------------------------------------------------------------------------------------------

kup3_walk_hash <- function(id) vapply(id, function(d) digest::digest(enc2utf8(paste0(KUP3$walk_key, d)), algo = "sha256", serialize = FALSE), "", USE.NAMES = FALSE)

# `x`: dataset_id, rate_id, base_seed, n_scored. Data sets with fewer than `min_scored` are struck out; then per rate, walks in the order of the hash: walk 1 takes a data set if its base has none
# yet, walk 2 if its base has one, and so on, until `per_rate` are taken. `scope`: whose picks count for "its base has" ("rate": this rate's; "all": those of all rates so far).
kup3_walk <- function(x, min_scored = KUP3$min_scored, per_rate = KUP3$n_per_rate, rates = KUP3$rates, scope = KUP3$walk_base_scope) {
  if (!(scope %in% c("rate", "all"))) kup3_defect(paste("unknown reading of the walk:", scope))
  if (anyDuplicated(x$dataset_id) || anyNA(x$n_scored)) kup3_defect("the walk needs one row and one count per data set")
  e <- x[x$n_scored >= min_scored, , drop = FALSE]
  out <- list(); done <- character(0)
  for (r in rates) {
    z <- e[e$rate_id == r, , drop = FALSE]
    z <- z[order(kup3_walk_hash(z$dataset_id), method = "radix"), , drop = FALSE]
    base <- as.character(z$base_seed)
    got <- integer(0); round_of <- integer(0); round <- 0L
    while (length(got) < per_rate && length(got) < nrow(z)) {
      for (i in seq_len(nrow(z))) {
        if (length(got) == per_rate) break
        if (i %in% got) next
        have <- sum(base[got] == base[i])
        if (scope == "all") have <- have + sum(done == base[i])
        if (have <= round) { got <- c(got, i); round_of <- c(round_of, round + 1L) }
      }
      round <- round + 1L
    }
    if (length(got) < per_rate) kup3_defect(sprintf("rate %s has %d data sets with at least %d scored nodes; %d are needed (the spec does not say what then)", r, nrow(z), min_scored, per_rate))
    out[[r]] <- data.frame(dataset_id = z$dataset_id[got], rate_id = r, base_seed = base[got], walk = round_of, stringsAsFactors = FALSE)
    done <- c(done, base[got])
  }
  res <- do.call(rbind, out); rownames(res) <- NULL
  res
}

# ---- the pick ------------------------------------------------------------------------------------------------------------------------------

# The karst libraries that could have made a stored fit: <study>/lib*/karst and the one of R's own path (the image). Named by folder, values = build ids.
kup3_karst_libs <- function(study) {
  d <- Sys.glob(file.path(study, "lib*"))
  d <- d[file.exists(file.path(d, "karst", "DESCRIPTION"))]
  img <- find.package("karst", quiet = TRUE)
  d <- unique(c(sort(d, method = "radix"), if (length(img)) dirname(img)))
  stats::setNames(vapply(d, kua2_build_id_at, "", pkg = "karst"), d)
}

kup3_pick <- function(study, root, libs_found) {
  kup3_spec_gate(study)
  out <- file.path(root, "tables")
  man <- file.path(out, KUP3$manifest)
  kua2_assert_out(man, root)
  if (file.exists(man) || length(list.files(out, pattern = "^tasks_ua_p3|^ua_p3_list"))) kup3_defect("refused: the tables exist already in this folder (never overwritten)")
  cm <- kup3_manifest_check(root, KUP3$count_manifest, KUP3$counts_file)
  pilot_file <- cm$file[cm$role == "pilot"]; pilot_sha <- cm$sha256[cm$role == "pilot"]
  if (length(pilot_sha) != 1L) kup3_defect("the count manifest names no pilot table")
  kup3_pilot_gate(study, pilot_sha)
  if (!identical(kn_run2_sha256(pilot_file), pilot_sha)) kup3_defect("refused: the pilot table differs from the one of the count step")
  u <- kup3_frame(study, kl2g_read_table(pilot_file))
  counts <- kl2g_read_plain(file.path(out, KUP3$counts_file))
  counts$n_scored <- as.integer(counts$n_scored)
  if (!setequal(counts$dataset_id, u$dataset_id) || nrow(counts) != nrow(u)) kup3_defect("the counts are not of the candidates of the pilot table")
  x <- data.frame(dataset_id = u$dataset_id, rate_id = as.character(u$rate_id), base_seed = as.character(u$base_seed), n_scored = counts$n_scored[match(u$dataset_id, counts$dataset_id)], stringsAsFactors = FALSE)
  w <- kup3_walk(x)
  z <- u[match(w$dataset_id, u$dataset_id), , drop = FALSE]; rownames(z) <- NULL
  facts <- do.call(rbind, lapply(seq_len(nrow(z)), function(i) {
    k <- kup3_k0_fit(study, as.list(z[i, ]))
    build <- k$rec$extra$build$build_id
    hit <- names(libs_found)[!is.na(libs_found) & libs_found %in% build]
    if (is.null(build) || !length(hit)) kup3_defect(paste(z$dataset_id[i], ": no karst library of the study or of R's path has the build of the stored fit record"))
    data.frame(fit_root = z$k_root[i], fit_id = k$fit_id, fit_sha = k$fit_sha, lib = hit[1L], stringsAsFactors = FALSE)
  }))
  z <- cbind(z, facts)
  z$split <- "development"
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  files <- character(0); rows <- character(0); libmap <- character(0)
  write <- function(t, name) {
    f <- file.path(out, name); kua2_assert_out(f, root)
    kn_run2_write_tsv(t, f)
    files <<- c(files, name); rows <<- c(rows, stats::setNames(as.character(nrow(t)), name))
  }
  write(data.frame(dataset_id = w$dataset_id, rate_id = w$rate_id, base_seed = w$base_seed, walk = w$walk, split = "development", stringsAsFactors = FALSE), KUP3$list_file)
  libs <- sort(unique(z$lib), method = "radix")
  for (i in seq_along(libs)) {
    y <- z[z$lib == libs[i], , drop = FALSE]
    name <- sprintf("tasks_ua_p3_lib%d.tsv", i)
    write(cbind(data.frame(task = seq_len(nrow(y)), row_id = paste0(y$dataset_id, "__ua__bundle"), kind = "bundle", stringsAsFactors = FALSE), y[, KUP3P$row_cols]), name)
    libmap[[name]] <- libs[i]
  }
  line <- function(role, file, sha256 = "NA") data.frame(role = role, file = as.character(file), sha256 = as.character(sha256), stringsAsFactors = FALSE)
  m <- rbind(line(rep("output", length(files)), files, vapply(file.path(out, files), kn_run2_sha256, "")),
             line(rep("rows", length(rows)), names(rows), rows),
             line(rep("lib", length(libmap)), names(libmap), libmap),
             line("pilot", pilot_file, pilot_sha),
             line("input", KUP3$counts_file, cm$sha256[cm$role == "output"]),
             line("n_bases", "list", length(unique(w$base_seed))),
             line("code_hash", "pick", kup3_code_hash(study)))
  rownames(m) <- NULL
  kn_run2_write_tsv(m, man)
  cat(sprintf("pick: %d data sets, %d base seeds; per rate %s; data sets taken in a walk after the first: %d; karst libraries: %d\n", nrow(w), length(unique(w$base_seed)),
              paste(names(table(w$rate_id)), as.vector(table(w$rate_id)), sep = "=", collapse = " "), sum(w$walk > 1L), length(libs)))
  invisible(w)
}

if (identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_ua_p3_pick_Ver2.R")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  suppressPackageStartupMessages(library(digest))
  args <- commandArgs(trailingOnly = TRUE)
  mode <- if (length(args)) args[[1L]] else ""
  usage <- "usage: kn_ua_p3_pick_Ver2.R count --root ROOT --pilot FILE --pilot-sha256 SHA | pick --root ROOT"
  if (!(mode %in% c("count", "pick"))) stop(usage, call. = FALSE)
  if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a label is never overwritten", call. = FALSE)
  kup3_load(KN_STUDY)
  opt <- function(k) { i <- match(k, args); if (is.na(i)) return(NULL); if (i == length(args)) stop("missing value of ", k, call. = FALSE); args[[i + 1L]] }
  if (mode == "count") kax_pkg_load()
  r <- tryCatch({
    root <- kup3_root(KN_STUDY, kup3_need_opt(opt("--root"), usage))
    libs <- if (mode == "pick") kup3_karst_libs(KN_STUDY)          # before the path guard: a library of the image lies outside the study
    pkg <- if (mode == "count") kax_pkg()
    kua2_guard_on(KN_STUDY)
    kn_split_guard_start()                        # the split guard (kua2_guard_on has started it already; named here for R/kn_split_guard_check.R)
    if (mode == "count") kup3_count(KN_STUDY, root, kl2g_abs(kup3_need_opt(opt("--pilot"), usage), KN_STUDY), kup3_need_opt(opt("--pilot-sha256"), usage), pkg$domain)
    else kup3_pick(KN_STUDY, root, libs)
  }, error = function(e) e)
  if (inherits(r, "error")) {
    code <- kup3_exit_code(r)
    message("kn_ua_p3_pick: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
    quit(status = code)
  }
}
