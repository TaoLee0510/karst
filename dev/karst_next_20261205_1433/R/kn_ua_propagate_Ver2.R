# kn_ua_propagate.R -- the forecasts of stage 2A-1 (design/D_UA_STAGE2A_r3.md 5 and 6): the arm maps, the two plug-ins (method arms, needs_truth = FALSE; reference arms, needs_truth = TRUE),
# the ABM (5 or 20 runs, kn_e2_engine() untouched) and DET, one data set and arm per task. A new file of line UA, step 2A.2 part A.
# Ver2 (finding S1 of log/UA_2A.3_audit_A.md): an engine error of a remake of K0 or K0m, and any error of DET's own code, stops with exit 1; an engine error of another ABM arm stays a
# recorded outcome (counted as a failure of the arm).
#
#   Rscript R/kn_ua_propagate_Ver2.R TABLE TASK
#   Environment: KN_UA_S2A_OUT = <study>/results_hpc/ua/ua_s2a_<date> (the only write root); R_LIBS: lib_alfak_dev_f93b2d2 (ABM), and a karst library (DET: karst_pij_cpp).
#   TABLE: rows of kind "forecast" with task, row_id, kind, ua_arm, ua_engine, dataset_id, population_id, base_seed, condition_id, set, rate_id, generator, design_id, split, cutoff_day,
#     beta_own, k_root, k_id, k_sha, and n_root, n_id, n_sha (N, N-g0, N-gm) or t_root, t_id, t_sha (T).
#   Reads: the bundle of the data set (maps/), the stored K0 record (seeds, rate, checks), for a reference arm its stored N or T record; DET also <study>/build/ua_det.
#   Writes: forecasts/<arm>/<rate>/<row id>.rds or det/<arm>/<rate>/<row id>.rds with its run record.

KUA2_FC_CODE <- c("R/kn_ua_propagate_Ver2.R", "R/kn_ua_s2a_lib.R", "R/kn_ua_f1c.R", "R/kn_ua_det.R", "src/kn_ua_det.cpp", "R/kn_ua_s1_io.R")

# ---- the maps of the method arms: from the bundle and the start only ----------------------------------------------------------------------

kua2_level_of <- function(arm) if (arm %in% c("K0", "F1a-g0", "F1b-g0", "F1c-g0", "N-g0")) "mean_g0" else "mean_model"
# R_d with the values of one level, in the order of the stored map.
kua2_rd_map <- function(bundle, level) {
  n <- bundle$nodes[bundle$nodes$on_rd, , drop = FALSE]
  data.frame(k = n$k, mean = n[[level]], stringsAsFactors = FALSE)
}
# Returns list(map, outcome (NULL or the recorded text), extra). `start`: named cells of the last training time point.
kua2_method_map <- function(arm, bundle, start, offset_on = TRUE) {
  if (!identical(names(start), names(bundle$parent)) || !isTRUE(all(start == bundle$parent))) kua2_defect("the start is not the one of the bundle")
  level <- kua2_level_of(arm)
  base <- kua2_rd_map(bundle, level)
  diag <- kl2g_diagnostics(base, start)
  diag$n_floor_hit <- sum(bundle$nodes$floor_hit)
  done <- function(map, outcome = NULL, more = list()) list(map = map, outcome = outcome, extra = c(diag, more))
  if (arm %in% c("K0", "K0m")) return(done(base))
  if (arm %in% c("F1a-g0", "F1a-m")) {
    if (!length(setdiff(names(start), base$k))) return(done(base))          # no starting cell off R_d: the constant is not used
    fill <- kl2g_fill(base, start)
    if (!is.finite(fill)) return(done(NULL, KUA2$no_start))
    if (!(fill > 0)) return(done(NULL, KUA2$not_positive))
    return(done(kl2g_kfill_map(base, start)))
  }
  if (!(arm %in% c("F1b-g0", "F1b-m", "F1c-g0", "F1c-m"))) kua2_defect(paste("not a method arm:", arm))
  map <- data.frame(k = bundle$nodes$k, mean = bundle$nodes[[level]], stringsAsFactors = FALSE)
  if (arm %in% c("F1b-g0", "F1b-m")) return(done(map))
  o <- kua2_f1c_offsets(bundle, offset_on)
  map$mean <- map$mean + o$delta
  done(map, more = list(n_offset = length(o$D), offset_applied = o$applied, offset_reason = o$reason, max_abs_offset = o$max_abs_offset))
}

# ---- the maps of the reference arms: from the stored N or T record; N-g0 and N-gm set every value to the mean of K0's or K0m's values over the starting cells --------

kua2_reference_map <- function(arm, record, bundle, start) {
  who <- if (arm == "T") "T" else "N"
  if (is.null(record$map)) return(list(map = NULL, outcome = paste0(who, " record has no map: ", paste(unique(record$status), collapse = "; ")), extra = list()))
  map <- data.frame(k = as.character(record$map$k), mean = as.numeric(record$map$mean), stringsAsFactors = FALSE)
  if (arm %in% c("N", "T")) return(list(map = map, outcome = NULL, extra = list()))
  if (!(arm %in% c("N-g0", "N-gm"))) kua2_defect(paste("not a reference arm:", arm))
  if (is.null(bundle$nodes)) return(list(map = NULL, outcome = KUA2$no_level, extra = list()))
  lv <- kl2g_fill(kua2_rd_map(bundle, if (arm == "N-g0") "mean_g0" else "mean_model"), start)
  if (!is.finite(lv)) return(list(map = NULL, outcome = KUA2$no_level, extra = list(level = lv)))
  if (!(lv > 0)) return(list(map = NULL, outcome = KUA2$not_positive, extra = list(level = lv)))
  map$mean <- rep(lv, nrow(map))
  list(map = map, outcome = NULL, extra = list(level = lv))
}

# ---- the two plug-ins ------------------------------------------------------------------------------------------------------------------------

# `runner`: an engine with the signature of kn_e2_engine() (ABM or DET).
kua2_run_map <- function(m, start, beta, horizons, seeds, seed_keys, runner) {
  if (!is.null(m$outcome)) return(kl2g_outcome(m$outcome, horizons, extra = m$extra))
  # DET is code of this study: an error of it is a defect (exit 1), not a recorded outcome
  if (isTRUE(attr(runner, "ua_det"))) return(runner(m$map, start, beta, horizons, seeds, seed_keys, extra = m$extra))
  kl2g_engine_call(runner, m$map, start, beta, horizons, seeds, seed_keys, extra = m$extra)
}
kua2_plugin_method <- list(
  name = "ua_method", needs_truth = FALSE, arms = function() setdiff(names(KUA2$arms), KUA2$reference_arms),
  run = function(arm, bundle, start, beta, horizons, seeds, seed_keys, runner) {
    if (is.null(bundle$nodes)) return(kl2g_outcome(bundle$outcome, horizons))
    kua2_run_map(kua2_method_map(arm, bundle, start), start, beta, horizons, seeds, seed_keys, runner)
  })
kua2_plugin_reference <- list(
  name = "ua_reference", needs_truth = TRUE, arms = function() KUA2$reference_arms,
  run = function(arm, record, bundle, start, beta, horizons, seeds, seed_keys, runner) {
    res <- kua2_run_map(kua2_reference_map(arm, record, bundle, start), start, beta, horizons, seeds, seed_keys, runner)
    res$extra$f0 <- record$extra$f0
    res
  })

# ---- the checks of a new record against the stored K0 record ------------------------------------------------------------------------------

# K0 and K0m start like the stored K0; K0 run again on the ABM gives the stored record bit for bit (on 20 runs: in the first five). Returns extra$remake or NULL; a difference is a stop.
kua2_check_against_k0 <- function(arm, engine, res, K, label) {
  if (!(arm %in% c("K0", "K0m")) || is.null(K$x0)) return(NULL)
  # the stored K0 has a start, so its remake (K0, K0m) must have one: an engine error here is not an outcome
  if (is.null(res$x0)) kua2_defect(sprintf("%s: the remake of %s gave no forecast where the stored K0 has one: %s", label, arm, paste(unique(res$status), collapse = "; ")))
  kl2g_check_start(res$x0, K$x0, label)
  if (arm != "K0" || engine == "det" || is.null(K$engine)) return(NULL)
  if (engine == "abm5") {
    same <- list(x0 = identical(res$x0, K$x0), replicates = identical(res$replicates, K$replicates), q = identical(res$q, K$q), status = identical(res$status, K$status))
  } else {
    same <- list(x0 = identical(res$x0, K$x0), replicates = identical(res$replicates[seq_along(K$replicates)], K$replicates))
  }
  if (!all(unlist(same))) kua2_defect(sprintf("%s: the stored K0 does not come out again (%s differ)", label, paste(names(same)[!unlist(same)], collapse = ", ")))
  same
}

# The record of a new forecast (the form of the stored ones with ua_arm and ua_engine; fm_check_run() accepts it).
kua2_fc_record <- function(row, arm, engine, res, K, seeds, seed_keys, sources) {
  status <- if (all(res$status == "ok")) "ok" else if (any(res$status == "ok")) "partial" else "error"
  list(format = KUA2$format_fc, dataset_id = row$dataset_id, population_id = row$population_id, base_seed = row$base_seed, condition_id = row$condition_id, set = row$set, rate_id = row$rate_id,
       generator = row$generator, design_id = row$design_id, split = row$split, cutoff_day = row$cutoff_day,
       method = kua2_method_of(arm), arm = KL2G$arm, variant = "none", ua_arm = arm, ua_engine = engine, beta_fit = K$beta_fit, beta_forecast = K$beta_forecast, fit_ids = K$fit_ids,
       map = res$map, x0 = res$x0, start_share = res$start_share, engine = res$engine, replicates = res$replicates, q = res$q, status = res$status, run_status = status,
       message = paste(unique(res$status[res$status != "ok"]), collapse = "; "), extra = res$extra, seeds = seeds, seed_keys = seed_keys, sources = sources)
}

# ---- the task --------------------------------------------------------------------------------------------------------------------------------

kua2_fc_task <- function(study, root, table_file, task_no, det_dir = file.path(study, "build", "ua_det")) {
  table_file <- kl2g_abs(table_file, study)
  kua2_need(c(`task table` = table_file))
  tab <- kl2g_read_table(table_file)
  row <- tab[tab$task == task_no, , drop = FALSE]
  if (nrow(row) != 1L) kua2_defect(sprintf("task %d is not exactly one development row of %s", task_no, basename(table_file)))
  row <- as.list(row)
  if (!identical(row$kind, "forecast")) kua2_defect(paste("not a forecast row:", row$row_id))
  arm <- row$ua_arm; engine <- row$ua_engine
  kua2_check_arm(arm, engine)
  if (!identical(row$row_id, kua2_fc_row_id(row$dataset_id, arm, engine))) kua2_defect(paste("the row id is not the row's own:", row$row_id))
  reference <- arm %in% KUA2$reference_arms
  out <- kua2_fc_file(root, arm, engine, row$rate_id, row$dataset_id)
  kua2_assert_out(out, root)

  bundle_f <- kua2_bundle_file(root, row$rate_id, row$dataset_id)
  k_f <- kua2_record_file(study, row$k_root, "forecast", "karst", row$rate_id, row$k_id)
  files <- c(`fit bundle` = bundle_f, `K0 forecast record` = k_f)
  role <- if (!reference) NULL else if (arm == "T") "T" else "N"
  if (reference) {
    spec <- if (role == "T") list(root = row$t_root, id = row$t_id, sha = row$t_sha, method = "ref_true_landscape") else list(root = row$n_root, id = row$n_id, sha = row$n_sha, method = "ref_neutral")
    files[[paste(role, "forecast record")]] <- kua2_record_file(study, spec$root, "forecast", spec$method, row$rate_id, spec$id)
  }
  needs <- kua2_with_run(files)
  if (engine == "det") needs <- c(needs, `DET library manifest` = kua2_det_paths(det_dir)[["man"]], `DET source` = file.path(study, "src", "kn_ua_det.cpp"))
  kua2_need(needs)

  B <- kua2_read_done(bundle_f)
  bundle <- B$rec
  if (!identical(bundle$format, KUA2$format_bundle) || !identical(as.character(bundle$dataset_id), as.character(row$dataset_id))) kua2_defect("the bundle is not the one of this data set")
  if (!identical(as.character(bundle$sources$sha256[bundle$sources$role == "K0"]), as.character(row$k_sha))) kua2_defect("the bundle was made from another K0 record than the table names")
  K <- kl2g_read_record(row$k_root, study, "karst", row$rate_id, row$k_id, row$dataset_id, row$k_sha)
  seed_keys5 <- kn_run2_fc_seed_keys(row$dataset_id)
  ref <- NULL
  if (reference) ref <- kl2g_read_record(spec$root, study, spec$method, row$rate_id, spec$id, row$dataset_id, spec$sha)
  kl2g_check_sources(K$rec, if (identical(role, "T")) ref$rec, if (identical(role, "N")) ref$rec, row$beta_own, kn_run2_seed(seed_keys5), row$row_id)
  if (!is.null(ref) && !identical(ref$data_sha, K$data_sha)) kua2_defect("the reference record was made from another data set than the K0 record")
  start <- bundle$parent
  if (is.null(start) || !length(start)) kua2_defect("the bundle holds no start")
  beta <- K$rec$beta_forecast

  seed_keys <- kn_run2_fc_seed_keys(row$dataset_id, KUA2$n_seeds[[engine]])
  seeds <- kn_run2_seed(seed_keys)
  build <- NA_character_
  if (engine == "det") {
    det <- kua2_det_load(det_dir, file.path(study, "src", "kn_ua_det.cpp"))
    runner <- structure(kua2_det_engine(det, kua2_pij(), kn_e2_build_id("karst")), ua_det = TRUE)
    build <- det$lib_sha256
  } else {
    build <- kn_e2_build_id("alfakR")
    if (!is.null(K$rec$engine) && !identical(K$rec$engine$build$build_id, build)) kua2_defect("check (d) fails: the engine build of the stored K0 record is not that of the alfakR library on R_LIBS")
    runner <- kn_e2_engine
  }

  code_hash <- kua2_hash_files(study, c(KUA2_FC_CODE, kua2_deps("fc")))
  inputs <- c(bundle = B$sha, K0 = K$sha, if (!is.null(ref)) stats::setNames(ref$sha, role))
  cmp <- c(code_hash = code_hash, row_md5 = digest::digest(paste(unlist(row[setdiff(names(row), "task")]), collapse = "|"), algo = "md5", serialize = FALSE),
           seed = paste(seeds, collapse = ","), engine_build = build, stats::setNames(inputs, paste0("input_sha256:", names(inputs))))
  info <- rbind(kn_run2_info(row_id = row$row_id, task = task_no, table = basename(table_file), kind = "forecast", member = arm, engine = engine, memory_tier = kn_run2_memory_tier(),
                             node = Sys.info()[["nodename"]], R = R.version.string, started = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"), slurm_job = Sys.getenv("SLURM_JOB_ID"),
                             slurm_array_job = Sys.getenv("SLURM_ARRAY_JOB_ID"), slurm_array_task = Sys.getenv("SLURM_ARRAY_TASK_ID")),
                data.frame(item = paste0("cmp:", names(cmp)), value = kn_run2_clean(cmp), stringsAsFactors = FALSE))
  dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
  if (kn_run2_begin(out, info) == "exists") { cat(sprintf("EXISTS, not rerun (record verifies): %s\n", row$row_id)); return(invisible(0L)) }

  t0 <- proc.time()[["elapsed"]]
  res <- if (reference) kua2_plugin_reference$run(arm, ref$rec, bundle, start, beta, KR2$horizons, seeds, seed_keys, runner)
         else kua2_plugin_method$run(arm, bundle, start, beta, KR2$horizons, seeds, seed_keys, runner)
  remake <- kua2_check_against_k0(arm, engine, res, K$rec, row$row_id)
  if (!is.null(remake)) res$extra$remake <- remake
  sources <- data.frame(role = c("bundle", "K0", role), row_id = c(basename(bundle_f), row$k_id, if (reference) spec$id), sha256 = unname(c(B$sha, K$sha, if (reference) ref$sha)), stringsAsFactors = FALSE)
  rec <- kua2_fc_record(row, arm, engine, res, K$rec, seeds, seed_keys, sources)
  secs <- proc.time()[["elapsed"]] - t0
  rec <- c(rec, list(seconds = secs, peak_memory = kn_run2_peak_memory_mb(), memory_tier = kn_run2_memory_tier(), code_hash = code_hash, node = Sys.info()[["nodename"]], truth_read = reference))
  fm_check_run(rec, union(as.character(rec$map$k), names(start)))
  kn_run2_atomic_rds(rec, out)
  kn_run2_complete(out, kn_run2_info(status = rec$run_status, message = rec$message, seconds = sprintf("%.3f", secs), peak_memory_mb = sprintf("%.1f", rec$peak_memory), result_sha256 = kn_run2_sha256(out)))
  cat(sprintf("%s: %s in %.1f s%s\n", row$row_id, rec$run_status, secs, if (nzchar(rec$message)) paste0(" (", rec$message, ")") else ""))
  invisible(0L)
}

if (identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_ua_propagate_Ver2.R")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  suppressPackageStartupMessages(library(digest))
  for (f in c("kn_ua_s1_io.R", "kn_ua_s2a_lib.R")) source(file.path(KN_STUDY, "R", f))
  kua2_source(KN_STUDY, "fc")
  for (f in c("kn_ua_f1c.R", "kn_ua_det.R")) source(file.path(KN_STUDY, "R", f))
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) != 2L || is.na(suppressWarnings(as.integer(args[[2L]])))) stop("usage: kn_ua_propagate_Ver2.R TABLE TASK", call. = FALSE)
  if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a label is never overwritten", call. = FALSE)
  if (nzchar(Sys.getenv("KN_E2_TEST_ENGINE_POP")) && !identical(Sys.getenv("KN_UA_S2A_TEST"), "1")) stop("KN_E2_TEST_ENGINE_POP is set: a run uses the full engine size", call. = FALSE)
  for (p in c("karst", "alfakR")) suppressPackageStartupMessages(loadNamespace(p))
  r <- tryCatch({
    root <- kua2_out_root(KN_STUDY, Sys.getenv("KN_UA_S2A_OUT", ""))
    kua2_guard_on(KN_STUDY)
    kua2_fc_task(KN_STUDY, root, args[[1L]], as.integer(args[[2L]]))
  }, error = function(e) e)
  if (inherits(r, "error")) {
    code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else
            if (grepl(KR2$resource_error, conditionMessage(r), ignore.case = TRUE)) KR2$exit_memory else
            if (!is.null(r$exit)) r$exit else 1L
    message("kn_ua_propagate: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
    quit(status = code)
  }
}
