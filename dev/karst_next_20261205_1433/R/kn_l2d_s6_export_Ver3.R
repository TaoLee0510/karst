# kn_l2d_s6_export_Ver3.R, step 6.12fix (L2D_6.4, 2026-12-20): Ver3 of R/kn_l2d_s6_export_Ver2.R (unchanged); defect 1 of RED (array 25567914): the script called kn_l2d_build_info(), defined in R/kn_l2d_s6_plugins_Ver2.R, which it did not source; the script block now sources that file; the file's own name is Ver3. Every changed line is marked `L2D-S6 fix3`; the earlier marks stay. L2D-S6 fix3
# Ver2 (fix round of L2D_6.3 after audit 6.5, log/L2D_6.5.md; R/kn_l2d_s6_export.R is unchanged). Every changed line is marked `L2D-S6 fix1`; the marks of Ver1 (`L2D-S6 change`) stay. Changes: file names (Ver2 files), it sources R/kn_l2d_s6_checks_Ver2.R.
# kn_l2d_s6_export_Ver3.R -- the second export of a stored fit of a new form under rule (b) of D4 ("flat"; stage 6 of line L2d, step 6.3, code A; design/D2d_U3U4_r2.md (sha256   # L2D-S6 fix1   # L2D-S6 fix3
# 083f41fe2e9c026d210a9c741d7444028872b622a2863ffdbf9e3ca7a4fdcb27) section 15.3, approved by Tao at S-6a on 2026-12-20: "run beside").
#
#   Rscript R/kn_l2d_s6_export_Ver3.R TABLE TASK   # L2D-S6 fix1   # L2D-S6 fix3
#     TABLE  results_hpc/l2d/<label>/tables/tasks_l2d_s6_export.tsv, made by R/kn_l2d_s6_tasks_Ver2.R export (absolute, or relative to KN_STUDY)   # L2D-S6 fix1
#     TASK   its `task` number (hpc/l2d_s6_array_task_Ver2.sh passes SLURM_ARRAY_TASK_ID + KN_ARRAY_OFFSET)   # L2D-S6 fix1
# One task per stored fit of a new form. No fit is run. Under lib_l2d_form3 the task reads the stored record of the fit (through the guard), makes a copy of its fit object, sets BOTH
# settings$trend_outside and trend$form_outside to "flat" (the object a fit made with trend_outside = "flat" would have given: the rule does not enter the fit; unit test V5), calls
# as_alfak(xval = FALSE, seed = the fit's own sub-seed) and predict() on the nodes, and writes a NEW record with the id <dataset_id>__fit__karst__<arm>__L2d-<F>-xb and its run record by the runner's
# begin and complete steps. The stored record is never touched. Record fields: RECORD_SPEC 4; `variant` L2d-<F>-xb; `map`, `domain`, `prediction` new; `seed`, `seed_key`, `convergence`, `status` of the
# parent; `extra$l2d` as the parent's with outside_rule = "flat", export_of = the parent's fit id, parent_sha256 = the sha256 of the parent's file; `state$fit` = the copy.
# Checks of every export (a failure is a defect stop, S-6d, and nothing is written): the structure check on the copy (with outside_rule "flat" accepted for an -xb variant only); the domain identical to the
# parent's; the rows of map and prediction at karyotypes whose copy numbers all lie in the fitted set identical() to the parent's; the rebuild check passes on the copy.
# Environment (hpc/l2d_s6_array_task_Ver2.sh): KN_RUN2_OUT (results_hpc/l2d/<label>, whose last part must match ^l2d_s6_), KN_RUN2_NODES (stage 2's node folder), R_LIBS (lib_l2d_form3), KN_MEM_TIER;   # L2D-S6 fix1
# KN_SUPERSEDE and every test switch are refused. The purpose is L2d-s6-xb; the checks gate log/gate_l2d_s6_checks.txt must read PASS for the build and the label.
# Setup order of rule 1 (PLAN_Ver5 section 5): kn_boot_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read. Exit codes as the runner's:
# 0 done, 1 a defect, 3 an input is missing, 4 R ran out of memory, 5 a guard refused a read.

# ---- the functions (sourced by the tests; sourcing runs nothing) ----------------------------------------------------------------------------------------
KL2X <- list(
  version = "L2d stage-6 export Ver1 (design/D2d_U3U4_r2.md 083f41fe, 15.3)",
  purpose = "L2d-s6-xb", variants = c("L2d-U3-xb", "L2d-U4a-xb", "L2d-U4b-xb"),
  label_re = "^l2d_s6_[A-Za-z0-9_.-]+$", map_tol = 0, exit_input_missing = 3L, exit_memory = 4L, exit_guard = 5L
)
# The id of the stored fit an export row starts from, and the form key of its variant ("L2d-U4a-xb" -> "U4a").
kn_l2x_parent_id <- function(row_id) sub("-xb$", "", row_id)
kn_l2x_form_key <- function(variant) sub("-xb$", "", sub("^L2d-", "", variant))
# The copy of a fit object that the export works on: both fields of the rule set to "flat" (note 15.3, "Why both fields"). A fit that is not U3 or U4, or whose rule is already "flat", is refused.
kn_l2x_flat_copy <- function(fit) {
  f <- fit$settings$trend_form
  if (!(f %in% c("U3", "U4"))) stop("an export needs the fit of a U3 or U4 trend", call. = FALSE)
  if (!identical(fit$trend$form_outside, "continue") || !is.null(fit$settings$trend_outside)) stop("the stored fit does not have the default rule (continue): it is not the fit of record", call. = FALSE)
  cp <- fit
  cp$settings$trend_outside <- "flat"; cp$trend$form_outside <- "flat"
  cp
}
# Rows of a map (column k) or of a prediction (column karyotype) whose copy numbers all lie in the fitted set `levels` (the p x 2 matrix of the lowest and highest copy number of each chromosome).
kn_l2x_in_set <- function(labels, levels) {
  vapply(as.character(labels), function(l) { cn <- as.integer(strsplit(l, ".", fixed = TRUE)[[1L]]); length(cn) == nrow(levels) && all(cn >= levels[, 1L] & cn <= levels[, 2L]) }, NA, USE.NAMES = FALSE)
}
# The checks of an export (the fourth of 15.3 is the rebuild check, run by the caller on the copy). Returns data.frame(item, check, pass, detail).
kn_l2x_checks <- function(parent, new_domain, new_map, new_prediction, levels, outside_rule, variant) {
  in_map <- kn_l2x_in_set(new_map$k, levels); in_pred <- kn_l2x_in_set(new_prediction$karyotype, levels)
  pm <- parent$map[match(new_map$k[in_map], parent$map$k), , drop = FALSE]; nm <- new_map[in_map, , drop = FALSE]; rownames(pm) <- NULL; rownames(nm) <- NULL
  pp <- parent$prediction[match(new_prediction$karyotype[in_pred], parent$prediction$karyotype), , drop = FALSE]; np <- new_prediction[in_pred, , drop = FALSE]; rownames(pp) <- NULL; rownames(np) <- NULL
  data.frame(item = 1:4,
             check = c("outside_rule is flat, and for an -xb variant only", "the domain is identical to the parent's", "the map rows within the fitted set are identical() to the parent's", "the prediction rows within the fitted set are identical() to the parent's"),
             pass = c(identical(outside_rule, "flat") && grepl("-xb$", variant), identical(as.character(unlist(new_domain)), as.character(unlist(parent$domain))), identical(nm, pm) && nrow(nm) > 0L, identical(np, pp) && nrow(np) > 0L),
             detail = c(outside_rule, sprintf("%d states", length(new_domain)), sprintf("%d of %d map rows within the fitted set", sum(in_map), nrow(new_map)), sprintf("%d of %d prediction rows within the fitted set", sum(in_pred), nrow(new_prediction))), stringsAsFactors = FALSE)
}

# The work of one export (no file is read or written): the copy with the rule "flat", as_alfak and predict() on it, the prediction on the nodes, and the six checks of 15.3.
# Returns list(fit2, map, domain, prediction, checks). `parent`: the stored record; `nodes`: the sorted node labels; `variant`: L2d-<F>-xb.
kn_l2x_core <- function(parent, nodes, variant) {
  l2d <- parent$extra$l2d
  fit2 <- kn_l2x_flat_copy(parent$state$fit)
  cl <- l2d$call
  out_a <- do.call(karst::as_alfak, list(fit2, minobs = cl$minobs, nboot = cl$nboot, n0 = cl$n0, nb = cl$nb, correct_efflux = TRUE, first_time = cl$first_time, xval = FALSE, seed = cl$seed))
  land <- out_a$landscape
  pr <- stats::predict(fit2, as.character(land$k))
  map2 <- data.frame(k = as.character(land$k), mean = as.numeric(land$mean), in_domain = as.logical(pr$in_domain)[match(land$k, pr$karyotype)], stringsAsFactors = FALSE)
  s <- fit2$summary; dom <- as.character(s$karyotype); if (!is.null(s$major)) dom <- c(dom[s$major %in% TRUE], dom[!(s$major %in% TRUE)])
  pred2 <- kn_e2_predict_karst(list(method = "karst", fit = fit2), nodes)
  lv <- matrix(as.integer(fit2$trend$form_levels), ncol = 2L)
  ck <- kn_l2x_checks(parent, dom, map2, pred2, lv, fit2$trend$form_outside, variant)
  form <- if (identical(l2d$form, "U4")) "U4" else "U3"
  po <- kn_l2d_try(kn_l2d_postfit(fit2, form, with_outer_gradient = FALSE, share = if (form == "U4") fit2$settings$trend_share else NA_real_))
  ck <- rbind(ck, data.frame(item = 5L, check = "the structure check on the copy", pass = !kn_l2d_caught(po) && isTRUE(po$structure_ok), detail = if (kn_l2d_caught(po)) po$message else "all items", stringsAsFactors = FALSE))
  rb <- kn_l2d_try(kn_l2d_rebuild_check(fit2, l2d, map2, form))
  ck <- rbind(ck, data.frame(item = 6L, check = "the rebuild check on the copy (four items)", pass = !kn_l2d_caught(rb) && all(rb$pass), detail = if (kn_l2d_caught(rb)) rb$message else paste(rb$pass, collapse = ","), stringsAsFactors = FALSE))
  list(fit2 = fit2, map = map2, domain = dom, prediction = pred2, checks = ck)
}

kn_l2x_main <- function(argv, tab) {
  if (any(argv %in% c("--supersede", "--force")) || nzchar(Sys.getenv("KN_SUPERSEDE", ""))) stop("refused: --supersede, --force and KN_SUPERSEDE are not accepted: a stage-6 label is never overwritten", call. = FALSE)
  if (length(argv) != 2L) stop("usage: kn_l2d_s6_export_Ver3.R TABLE TASK", call. = FALSE)   # L2D-S6 fix1   # L2D-S6 fix3
  if (nzchar(Sys.getenv("KN_L2D_TEST", "")) || nzchar(Sys.getenv("KN_L2D_TEST_GATE", ""))) stop("refused: a test switch is set", call. = FALSE)
  study <- Sys.getenv("KN_STUDY")
  table_file <- if (grepl("^/", argv[[1L]])) argv[[1L]] else file.path(study, argv[[1L]]); task_no <- as.integer(argv[[2L]])
  if (is.na(task_no)) stop("TASK must be an integer", call. = FALSE)
  out_root <- Sys.getenv("KN_RUN2_OUT", "")
  if (!nzchar(out_root) || !grepl(KL2X$label_re, basename(sub("/+$", "", out_root))) || !grepl("/results_hpc/l2d/", paste0(normalizePath(out_root, mustWork = FALSE), "/"), fixed = TRUE))
    stop("refused: KN_RUN2_OUT is not a stage-6 label folder under results_hpc/l2d/", call. = FALSE)
  label <- basename(sub("/+$", "", out_root)); node_root <- Sys.getenv("KN_RUN2_NODES", "")
  if (!nzchar(node_root)) stop("KN_RUN2_NODES must be set", call. = FALSE)
  kn_l2d_assert_library()
  row <- tab[tab$task == task_no, , drop = FALSE]
  fail <- function(msg, code) stop(structure(class = c("kn_run2_fail", "error", "condition"), list(message = msg, call = NULL, exit = code)))
  if (nrow(row) != 1L) fail(sprintf("task %d is not exactly one development row of %s", task_no, basename(table_file)), 1L)
  if (!(row$variant %in% KL2X$variants) || !identical(as.character(row$purpose), KL2X$purpose)) fail(sprintf("row %s has variant %s and purpose %s: not an export row", row$row_id, row$variant, row$purpose), 1L)
  if (!identical(as.character(row$seed_key), sprintf("fit|%s|karst|default", row$dataset_id))) fail(sprintf("the seed key of row %s is not key0", row$row_id), 1L)
  binfo <- kn_l2d_build_info()
  gate_file <- file.path(study, KL2DC$gate_file)
  if (!kn_l2d_gate_ok(gate_file, binfo$build_sha256, label)) fail(sprintf("%s is not PASS for build %s and label %s: no export before the checks were read", KL2DC$gate_file, binfo$build_sha256, label), 1L)
  parent_id <- kn_l2x_parent_id(row$row_id)
  rec_file <- function(root, rid) kn_run2_out_file(root, list(kind = "fit", method = "karst", rate_id = row$rate_id, row_id = rid))
  pf <- rec_file(out_root, parent_id); out <- rec_file(out_root, row$row_id)
  kn_run2_assert_guard()
  if (!(file.exists(pf) && file.exists(paste0(pf, ".run.tsv")))) fail(paste0("the stored record of the fit is missing or not completed: ", pf), KL2X$exit_input_missing)
  node_file <- file.path(node_root, row$rate_id, paste0(row$dataset_id, "__nodes.tsv"))
  if (!file.exists(node_file)) fail(paste0("the node file is missing: ", node_file), KL2X$exit_input_missing)
  parent_sha <- kn_run2_sha256(pf); nodes_sha <- kn_run2_sha256(node_file)
  # the runner's begin step (a rerun with any difference stops; an existing result that verifies is kept)
  hashes <- list(code = digest::digest(paste(vapply(file.path(study, "R", c("kn_l2d_s6_export_Ver3.R", "kn_l2d_s6_checks_Ver2.R", "kn_l2d_form3.patch", "kn_e2_plugins.R")), function(f) kn_run2_sha256(f), ""), collapse = "|"), algo = "sha256", serialize = FALSE),   # L2D-S6 fix1   # L2D-S6 fix3
                 library = kn_l2d_library_hash(dirname(system.file("DESCRIPTION", package = "karst"))))
  seed <- kn_run2_seed(row$seed_key)
  row_md5 <- digest::digest(paste(unlist(row[setdiff(names(row), "task")]), collapse = "|"), algo = "md5", serialize = FALSE)
  cmp <- c(code_hash = hashes$code, library_hash = hashes$library, row_md5 = row_md5, seed = as.character(seed), `input_sha256:fit` = parent_sha, `input_sha256:nodes` = nodes_sha)
  info <- rbind(do.call(kn_run2_info, list(row_id = row$row_id, task = task_no, table = basename(table_file), kind = "fit", purpose = row$purpose, method = "karst", arm = row$arm, variant = row$variant,
                                           beta_fit = row$beta_fit, beta_forecast = row$beta_forecast, seed_key = row$seed_key, plugin = "kn_l2d_s6_export", memory_tier = kn_run2_memory_tier(),
                                           node = Sys.info()[["nodename"]], R = R.version.string, started = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"), slurm_job = Sys.getenv("SLURM_JOB_ID"),
                                           slurm_array_job = Sys.getenv("SLURM_ARRAY_JOB_ID"), slurm_array_task = Sys.getenv("SLURM_ARRAY_TASK_ID"), sif_sha256 = Sys.getenv("KN_SIF_SHA256"))),
                data.frame(item = paste0("cmp:", names(cmp)), value = kn_run2_clean(cmp), stringsAsFactors = FALSE))
  if (kn_run2_begin(out, info) == "exists") { cat(sprintf("EXISTS, not rerun (record verifies): %s\n", row$row_id)); return(invisible(0L)) }
  t0 <- proc.time()[["elapsed"]]
  parent <- readRDS(pf)
  if (!identical(parent$status, "ok") || is.null(parent$state$fit) || is.null(parent$map) || is.null(parent$prediction)) fail(sprintf("the stored record %s has no usable fit, map and prediction", parent_id), 1L)
  l2d <- parent$extra$l2d
  if (!identical(kn_l2x_form_key(row$variant), kn_l2d_form_key(parent))) fail("the form of the stored record is not the form of the export variant", 1L)
  if (!identical(parent$extra$build_sha256, binfo$build_sha256)) fail("the stored record carries another build than the loaded library", 1L)
  nodes <- sort(utils::read.delim(node_file, stringsAsFactors = FALSE, colClasses = "character")$karyotype)
  ex_core <- kn_l2x_core(parent, nodes, row$variant)
  kn_run2_check_prediction(ex_core$prediction, nodes)
  fit2 <- ex_core$fit2; map2 <- ex_core$map; dom <- ex_core$domain; pred2 <- ex_core$prediction; ck <- ex_core$checks
  if (!all(ck$pass)) {
    write.table(ck, file.path(dirname(out), paste0(row$row_id, ".export_checks.tsv")), sep = "\t", quote = FALSE, row.names = FALSE)
    fail(sprintf("stop S-6d: the export checks of %s failed (items %s)", row$row_id, paste(ck$item[!ck$pass], collapse = ",")), 1L)
  }
  # the new record
  l2 <- l2d; l2$variant <- row$variant; l2$outside_rule <- "flat"; l2$export_of <- parent_id; l2$parent_sha256 <- parent_sha; l2$stored_fit_id <- kn_run2_fit_id(row$dataset_id, "karst", as.character(row$arm), "default")
  ex <- parent$extra; ex$l2d <- l2
  secs <- proc.time()[["elapsed"]] - t0; peak <- kn_run2_peak_memory_mb()
  keep <- c("dataset_id", "population_id", "base_seed", "base_id", "condition_id", "set", "rate_id", "rate_level", "generator", "design_id", "split", "cutoff_day", "n_tp", "method", "arm", "arms_served", "plugin", "beta_given",
            "status", "message", "convergence", "minobs", "minobs_source", "seed", "seed_key", "scored_fit", "record_spec", "runner_version")
  rec <- c(parent[intersect(keep, names(parent))], list(fit_id = row$row_id, row_id = row$row_id, variant = row$variant, map = map2, domain = dom, map_status = "ok", no_map_reason = NA_character_,
                                                         prediction = pred2, prediction_on = "nodes", extra = ex, state = list(method = "karst", fit = fit2), export_checks = ck, export_of = parent_id,
                                                         seconds = secs, peak_memory = peak, memory_tier = kn_run2_memory_tier(), code_hash = hashes$code, runner_hash = parent$runner_hash, method_hash = parent$method_hash,
                                                         library_hash = hashes$library, node = Sys.info()[["nodename"]], truth_read = FALSE, warnings = character(0)))
  kn_run2_atomic_rds(rec, out)
  kn_run2_complete(out, kn_run2_info(status = "ok", message = "", seconds = sprintf("%.3f", secs), peak_memory_mb = sprintf("%.1f", peak), result_sha256 = kn_run2_sha256(out), extra_outputs = "", truth_read = FALSE))
  cat(sprintf("%s: ok in %.1f s (export of %s under the rule flat; %d checks passed)\n", row$row_id, secs, parent_id, nrow(ck)))
  invisible(0L)
}

# ---- the script ----------------------------------------------------------------------------------------------------------------------------------------------
local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_s6_export_Ver3.R")) {   # L2D-S6 fix1   # L2D-S6 fix3
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard_install(strict = TRUE)
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_split_guard.R"))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_run2_lib.R"))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_e2_plugins.R"))                  # kn_e2_predict_karst
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_s6_checks_Ver2.R"))   # L2D-S6 fix1
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_s6_plugins_Ver2.R"))   # defines kn_l2d_build_info (the plug-in file registers the fit plug-in at source: harmless here)   # L2D-S6 fix3
    suppressPackageStartupMessages(loadNamespace("karst"))
    argv <- commandArgs(trailingOnly = TRUE)
    table_file <- if (length(argv)) (if (grepl("^/", argv[[1L]])) argv[[1L]] else file.path(Sys.getenv("KN_STUDY"), argv[[1L]])) else stop("usage: kn_l2d_s6_export_Ver3.R TABLE TASK", call. = FALSE)   # L2D-S6 fix1   # L2D-S6 fix3
    kn_guard_install(sealed = file.path(Sys.getenv("KN_STUDY"), "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)   # readers of the packages loaded above
    tab_ <- kn_split_guard_start(table_file); kn_run2_assert_guard()                  # (3) kn_split_guard_start(): LAST setup step
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    r <- tryCatch(kn_l2x_main(argv, tab_), error = function(e) e)
    if (inherits(r, "error")) {
      code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KL2X$exit_guard else
              if (grepl(KR2$resource_error, conditionMessage(r), ignore.case = TRUE)) KL2X$exit_memory else if (!is.null(r$exit)) r$exit else 1L
      message("kn_l2d_s6_export: ", if (code == KL2X$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
      quit(status = code)
    }
    quit(status = 0L)
  }
})
