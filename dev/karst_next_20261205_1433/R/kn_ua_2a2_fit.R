# kn_ua_2a2_fit.R -- the fit bundles at the default rate (design/D_UA_STAGE2A2_r4.md 9): three fits per data set (default settings, balance_level = "free", initial_state = "free"), and which
# checks run for which fit. A new file of line UA, step 2A.9 part A, written from R/kn_ua_fit.R (sha256 141ee297b7a23547c0dc968a8b3e05972b8ccdf3181814bf0e47d0880d045b56). That file is sourced (hash
# checked) and its bundle function kua2_bundle() (nodes, values, checks, draws) is used unchanged. What is new here: the rows of the default rate, the free settings, the refit with a free setting,
# the check of names in place of the check (a) for the free settings, the outputs under the write root. needs_truth = FALSE.
#
#   Rscript R/kn_ua_2a2_fit.R TABLE TASK
#   Environment: KN_UA_S2A2_OUT = <study>/results_hpc/ua/ua_s2a2_<date> (the only write root); R_LIBS: the karst library that made the stored default-rate fit, and lib_alfak_dev_f93b2d2.
#   TABLE: rows of kind "bundle" with task, row_id, kind, ua_fit (default, balance_free, initial_free), dataset_id, population_id, base_seed, condition_id, set, rate_id, generator, design_id,
#     split, cutoff_day, ua_group, beta_own, data_root, and the stored records AT THE DEFAULT RATE: k_root, k_id, k_sha (K0 forecast record), fit_root, fit_id, fit_sha (default fit record).
#   Writes: maps_default/<ua_fit>/<rate>/<ds>__ua__bundle.rds (with its run record), draws_default/<ua_fit>/<rate>/<ds>__ua__draws.rds, and for a refit fits_default/<ua_fit>/<rate>/<ds>__ua__fit.rds.
#   Exit codes: 0 done (a stored record without a map is a recorded outcome), 1 a defect or a failed check, 3 an input is missing, 4 out of memory, 5 a guard refused a read.

KUA22_FIT_CODE <- c("R/kn_ua_2a2_fit.R", "R/kn_ua_2a2_lib.R", "R/kn_ua_s2a_lib.R", "R/kn_ua_s1_io.R")

# The names of the checks of a bundle, by fit (spec 9): the default settings are checked as in 2A-1; of check (a) a free setting keeps the names only (no map of it is stored).
kua22_checks_of <- function(fit) {
  if (!(length(fit) == 1L && fit %in% names(KUA22$fit_args))) kua2_defect(paste("not a fit at the default rate:", fit))
  c(if (fit == "default") "a_map_bit_for_bit" else "a_map_names", "b_closed_formula", "c_library_build", "d_engine_build", "dropped_as_the_fit", "beta_of_fit_is_the_forecast_beta", "draws_share_latent")
}

# The stored default-rate fit repeated with its stored seed, with the extra arguments of a free setting: the calls of kn_e2_run_karst() (set.seed, then fit_sparse_joint).
kua22_refit <- function(counts, seed, beta, extra = list(), fit_fun = karst::fit_sparse_joint) {
  ct <- kn_e2_counts_times(list(counts = counts))
  absent <- setdiff(names(extra), names(formals(fit_fun)))
  if (length(absent)) kua2_defect(paste("the karst library has no argument", paste(absent, collapse = ", ")))
  set.seed(seed)
  args <- list(ct$counts, dt = diff(ct$times), beta = beta)
  if (ncol(ct$counts) > 2L) args$series <- "anchored"
  do.call(fit_fun, c(args, extra))
}

# The bundle of one default-rate fit: kua2_bundle() of 2A-1. For a free setting `kmap` carries the names of the stored map only, and check (a) is that as_alfak() gives these names, in order.
kua22_bundle <- function(setting, fit, kmap, counts, beta, aa, sub_seed, seed_arg, dataset_id, api) {
  checks_wanted <- kua22_checks_of(setting)
  seen <- new.env()
  api2 <- api
  api2$as_alfak <- function(...) { out <- api$as_alfak(...); seen$k <- as.character(out$landscape$k); out }
  names_only <- setting != "default"
  if (names_only) kmap <- data.frame(k = as.character(kmap$k), mean = NA_real_, stringsAsFactors = FALSE)
  b <- kua2_bundle(fit, kmap, counts, beta, aa, sub_seed, seed_arg, dataset_id, api2)
  ck <- b$bundle$checks
  if (names_only) {
    i <- ck$check == "a_map_bit_for_bit"
    ck$check[i] <- "a_map_names"
    ck$pass[i] <- identical(seen$k, as.character(kmap$k))
    ck$value[i] <- sprintf("%d names of %d", sum(as.character(kmap$k) %in% seen$k), length(kmap$k))
  }
  b$bundle$checks <- ck
  stopifnot(setequal(ck$check, setdiff(checks_wanted, c("c_library_build", "d_engine_build"))))
  b
}

kua22_fit_task <- function(study, out_root, table_file, task_no) {
  table_file <- kl2g_abs(table_file, study)
  kua2_need(c(`task table` = table_file))
  tab <- kl2g_read_table(table_file)
  row <- tab[tab$task == task_no, , drop = FALSE]
  if (nrow(row) != 1L) kua2_defect(sprintf("task %d is not exactly one development row of %s", task_no, basename(table_file)))
  row <- as.list(row)
  if (!identical(row$kind, "bundle")) kua2_defect(paste("not a bundle row:", row$row_id))
  setting <- row$ua_fit
  if (is.null(setting)) kua2_defect("the table has no column ua_fit")
  wanted <- kua22_checks_of(setting)
  if (!identical(row$row_id, kua22_bundle_row_id(row$dataset_id, setting))) kua2_defect(paste("the row id is not the row's own:", row$row_id))
  if (!(row$ua_group %in% c("pool3", "stageC_old", "bg-G", "bg-MG"))) kua2_defect(paste("unknown data group:", row$ua_group))
  rate <- KR2$beta_default
  out <- kua22_bundle_file(NA_character_, out_root, setting, row$rate_id, row$dataset_id)
  kua2_assert_out(out, out_root)

  data_f <- kua2_data_file(study, row$data_root, row$generator, row$dataset_id)
  k_f <- kua2_record_file(study, row$k_root, "forecast", "karst", row$rate_id, row$k_id)
  fit_f <- kua2_record_file(study, row$fit_root, "fit", "karst", row$rate_id, row$fit_id)
  kua2_need(kua2_with_run(c(`data set` = data_f, `default-rate K0 forecast record` = k_f, `default-rate fit record` = fit_f)))

  K <- kl2g_read_record(row$k_root, study, "karst", row$rate_id, row$k_id, row$dataset_id, row$k_sha)
  ds <- kl2g_read_counts(row$data_root, study, row$generator, row$dataset_id)
  if (!identical(K$data_sha, ds$sha)) kua2_defect("the data set is not the one that the K0 record was made from")
  kl2g_check_sources(K$rec, NULL, NULL, rate, kn_run2_seed(kn_run2_fc_seed_keys(row$dataset_id)), row$row_id)
  if (!isTRUE(abs(K$rec$beta_fit - rate) <= KUA2$tol_beta * rate)) kua2_defect("the K0 record was not fitted at the default rate")
  ids <- K$rec$fit_ids
  if (!is.data.frame(ids) || nrow(ids) != 1L || !identical(as.character(ids$fit_id), as.character(row$fit_id)) || !identical(as.character(ids$sha256), as.character(row$fit_sha)))
    kua2_defect("the K0 record was made from another fit than the table names")
  FR <- kua2_read_fit(study, row$fit_root, row$rate_id, row$fit_id, row$dataset_id, row$fit_sha)
  fr <- FR$rec

  code_hash <- kua2_hash_files(study, c(KUA22_FIT_CODE, kua22_deps("fit")))
  build_karst <- kn_e2_build_id("karst"); build_alfak <- kn_e2_build_id("alfakR")
  inputs <- c(dataset = ds$sha, K0 = K$sha, fit = FR$sha)
  cmp <- c(code_hash = code_hash, row_md5 = digest::digest(paste(unlist(row[setdiff(names(row), "task")]), collapse = "|"), algo = "md5", serialize = FALSE),
           library_karst = build_karst, engine_build = build_alfak, stats::setNames(inputs, paste0("input_sha256:", names(inputs))))
  info <- rbind(kn_run2_info(row_id = row$row_id, task = task_no, table = basename(table_file), kind = "bundle", ua_fit = setting, memory_tier = kn_run2_memory_tier(), node = Sys.info()[["nodename"]],
                             R = R.version.string, started = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"), slurm_job = Sys.getenv("SLURM_JOB_ID"),
                             slurm_array_job = Sys.getenv("SLURM_ARRAY_JOB_ID"), slurm_array_task = Sys.getenv("SLURM_ARRAY_TASK_ID")),
                data.frame(item = paste0("cmp:", names(cmp)), value = kn_run2_clean(cmp), stringsAsFactors = FALSE))
  dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
  if (kn_run2_begin(out, info) == "exists") { cat(sprintf("EXISTS, not rerun (record verifies): %s\n", row$row_id)); return(invisible(0L)) }
  t0 <- proc.time()[["elapsed"]]
  finish <- function(rec, status, message) {
    secs <- proc.time()[["elapsed"]] - t0
    rec <- c(rec, list(ua_fit = setting, ua_rate = "default", seconds = secs, peak_memory = kn_run2_peak_memory_mb(), memory_tier = kn_run2_memory_tier(), code_hash = code_hash, truth_read = FALSE))
    kn_run2_atomic_rds(rec, out)
    kn_run2_complete(out, kn_run2_info(status = status, message = message, seconds = sprintf("%.3f", secs), peak_memory_mb = sprintf("%.1f", rec$peak_memory), result_sha256 = kn_run2_sha256(out)))
    cat(sprintf("%s: %s in %.1f s%s\n", row$row_id, status, secs, if (nzchar(message)) paste0(" (", message, ")") else ""))
    invisible(0L)
  }
  meta <- list(row = row[setdiff(names(row), "task")], sources = data.frame(role = c("K0", "fit"), row_id = c(row$k_id, row$fit_id), sha256 = c(K$sha, FR$sha), stringsAsFactors = FALSE))

  if (is.null(K$rec$map)) {
    msg <- paste0("K0 record has no map: ", paste(unique(K$rec$status), collapse = "; "))
    return(finish(c(list(format = KUA22$format_bundle, dataset_id = row$dataset_id, nodes = NULL, outcome = msg, parent = kl2g_parent(ds$counts)), meta), "ok", msg))
  }

  # checks (c) and (d), with the builds of the default-rate records
  d_ok <- if (is.null(K$rec$engine)) NA else identical(K$rec$engine$build$build_id, build_alfak)
  c_ok <- !is.null(fr$extra$build$build_id) && identical(fr$extra$build$build_id, build_karst)
  if (isFALSE(d_ok)) kua2_defect("check (d) fails: the engine build of the default-rate K0 record is not that of the alfakR library on R_LIBS")
  if (!c_ok) kua2_defect("check (c) fails: the karst library on R_LIBS is not the build of the default-rate fit record")

  if (!identical(as.integer(fr$seed), as.integer(kn_run2_seed(fr$seed_key)))) kua2_defect("the stored fit record's seed is not that of its seed key")
  if (!identical(as.integer(fr$extra$as_alfak_seed), as.integer(kn_e2_subseed(fr$seed_key, "as_alfak")))) kua2_defect("the stored as_alfak sub-seed is not that of its seed key")
  if (!isTRUE(abs(fr$beta_given - rate) <= KUA2$tol_beta * rate)) kua2_defect("the fit record's beta is not the default rate")
  stored <- fr$state$fit
  if (setting == "default") {
    if (!is.null(stored)) { fit <- stored; source <- "stored" }
    else {
      # no fit object is stored: the fit is repeated with the stored seeds (spec 9), by the calls that made the record
      for (x in c("nboot", "n0", "nb")) if (!isTRUE(fr$extra[[x]] == KE2[[c(nboot = "nboot_karst", n0 = "n0", nb = "nb")[[x]]]])) kua2_defect(paste("the stored fit record was made with another", x))
      fit <- kn_e2_run_karst(list(train = list(counts = ds$counts), seed = fr$seed, seed_key = fr$seed_key, beta = fr$beta_given), list())$state$fit
      source <- "refit"
    }
  } else { fit <- kua22_refit(ds$counts, fr$seed, fr$beta_given, KUA22$fit_args[[setting]]); source <- "refit" }
  times <- as.numeric(colnames(ds$counts))
  aa <- list(minobs = fr$minobs, nboot = fr$extra$nboot, n0 = fr$extra$n0, nb = fr$extra$nb, first_time = times[1L])
  b <- kua22_bundle(setting, fit, K$rec$map, ds$counts, K$rec$beta_forecast, aa, fr$extra$as_alfak_seed, isTRUE(fr$extra$as_alfak_seed_arg), row$dataset_id, kua2_api())
  checks <- rbind(b$bundle$checks, data.frame(check = c("c_library_build", "d_engine_build"), value = c(build_karst, build_alfak), pass = c(c_ok, d_ok), stringsAsFactors = FALSE))
  if (!setequal(checks$check, wanted)) kua2_defect("the checks made are not those of this fit")
  bad <- checks$check[checks$pass %in% FALSE]
  if (length(bad)) kua2_defect(paste0("a check of the bundle fails: ", paste(bad, collapse = ", "), " (", paste(checks$value[checks$check %in% bad], collapse = "; "), ")"))
  b$bundle$checks <- checks
  b$bundle$format <- KUA22$format_bundle

  extra <- list(fit_source = source)
  write_side <- function(x, f) { kua2_assert_out(f, out_root); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); kn_run2_atomic_rds(x, f); kn_run2_sha256(f) }
  if (source == "refit") extra$fit_sha256 <- write_side(fit, kua22_fit_file(out_root, setting, row$rate_id, row$dataset_id))
  extra$draws_sha256 <- write_side(b$draws, kua22_draws_file(NA_character_, out_root, setting, row$rate_id, row$dataset_id))
  if (length(b$bundle$floor_hits)) message(sprintf("floor 0.05 of v acts on %d node(s)", length(b$bundle$floor_hits)))
  finish(c(b$bundle, meta, extra, list(outcome = "", builds = list(karst = build_karst, alfakR = build_alfak))), "ok", "")
}

if (identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_ua_2a2_fit.R")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  suppressPackageStartupMessages(library(digest))
  for (f in c("kn_ua_s1_io.R", "kn_ua_s2a_lib.R", "kn_ua_2a2_lib.R")) source(file.path(KN_STUDY, "R", f))
  kua22_source(KN_STUDY, "fit")
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) != 2L || is.na(suppressWarnings(as.integer(args[[2L]])))) stop("usage: kn_ua_2a2_fit.R TABLE TASK", call. = FALSE)
  if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a label is never overwritten", call. = FALSE)
  for (p in c("karst", "alfakR")) suppressPackageStartupMessages(loadNamespace(p))
  r <- tryCatch({
    out_root <- kua22_out_root(KN_STUDY, Sys.getenv("KN_UA_S2A2_OUT", ""))
    kua22_guard_on(KN_STUDY)
    kua22_fit_task(KN_STUDY, out_root, args[[1L]], as.integer(args[[2L]]))
  }, error = function(e) e)
  if (inherits(r, "error")) {
    code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else
            if (grepl(KR2$resource_error, conditionMessage(r), ignore.case = TRUE)) KR2$exit_memory else
            if (!is.null(r$exit)) r$exit else 1L
    message("kn_ua_2a2_fit: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
    quit(status = code)
  }
}
