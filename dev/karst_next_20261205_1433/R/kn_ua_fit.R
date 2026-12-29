# kn_ua_fit.R -- the fit bundle of one data set and its checks (a) to (d) (design/D_UA_STAGE2A_r3.md 1.1 and 2). A new file of line UA, step 2A.2 part A.
# needs_truth = FALSE: it reads the counts of the data set, the stored K0 forecast record and the stored default fit record. It never opens a population, a target record or U.
#
#   Rscript R/kn_ua_fit.R TABLE TASK
#   Environment: KN_UA_S2A_OUT = <study>/results_hpc/ua/ua_s2a_<date> (the only write root); R_LIBS holds the karst library that made the stored fit and lib_alfak_dev_f93b2d2.
#   TABLE: a task table (rows of kind "bundle") with task, row_id, kind, dataset_id, population_id, base_seed, condition_id, set, rate_id, generator, design_id, split, cutoff_day, ua_group,
#     beta_own, data_root, k_root, k_id, k_sha, fit_root, fit_id, fit_sha.
#   Writes: maps/<rate>/<ds>__ua__bundle.rds (with its run record), draws/<rate>/<ds>__ua__draws.rds, and for an own data set fits/<rate>/<ds>__ua__fit.rds (the refitted fit).
#   Exit codes: 0 done (a stored record without a map is a recorded outcome), 1 a defect or a failed check, 3 an input is missing, 4 out of memory, 5 a guard refused a read.

KUA2_FIT_CODE <- c("R/kn_ua_fit.R", "R/kn_ua_s2a_lib.R", "R/kn_ua_f1c.R", "R/kn_ua_s1_io.R")

# The functions of karst that the bundle uses (the namespace of the library on R_LIBS).
kua2_api <- function() {
  g <- function(n) utils::getFromNamespace(n, "karst")
  list(predict = function(fit, k) stats::predict(fit, k), self = g("sparse_joint_self_probability"), parse = g("parse_karyotypes"),
       rebuild = g("sparse_joint_rebuild"), draws = g("sparse_joint_relative_draws"), symm = g("alfak_symmetric_columns"),
       as_alfak = karst::as_alfak, rng_kind = g("alfak_rng_kind"))
}

# Check (b): the closed formula (r + L) / v against as_alfak()'s values on R_d, at nodes without a floor hit. Returns the largest difference.
kua2_closed_diff <- function(r, v, L, value, floor_hit) {
  k <- !floor_hit
  if (!any(k)) return(0)
  d <- abs((r[k] + L) / v[k] - value[k])
  if (any(!is.finite(d))) return(Inf)
  max(d)
}

# The nodes: R_d in the order of the stored map, then P0 off R_d in radix order.
kua2_node_keys <- function(map_keys, parent) c(as.character(map_keys), sort(setdiff(names(parent), as.character(map_keys)), method = "radix"))

# The two sets of draws of r / v (spec 2, point 4). Both start from the same generator state, so they share the latent draws; the set "model" takes relative_sd_model for relative_sd.
# Returns list(model, cal) (matrices, rows = nodes, pair j = columns 2j-1 and 2j) and `shared` (the latent draws of the two calls are identical).
kua2_draws <- function(fit, keys, prediction, v, dataset_id, api, n_dev = KUA2$n_dev, n_draw = KUA2$n_draw) {
  solver <- api$rebuild(fit)$solver
  seed <- kn_run2_seed(paste0(KUA2$draw_key, dataset_id))
  kind0 <- RNGkind()
  state0 <- if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) get(".Random.seed", envir = globalenv())
  on.exit({
    suppressWarnings(RNGkind(kind0[[1L]], kind0[[2L]], kind0[[3L]]))
    if (!is.null(state0)) assign(".Random.seed", state0, envir = globalenv())
  }, add = TRUE)
  one <- function(set) {
    p <- prediction
    sd <- prediction$relative_sd
    if (set == "model") { p$relative_sd <- prediction$relative_sd_model; sd <- prediction$relative_sd_model }
    RNGkind(api$rng_kind[[1L]], api$rng_kind[[2L]], api$rng_kind[[3L]])
    set.seed(seed)
    d <- api$draws(fit, solver, keys, p, n_dev)
    m <- api$symm(prediction$relative_fitness, sd, d$relative, n_draw) / v
    dimnames(m) <- list(keys, NULL)
    list(m = m, latent = d$latent)
  }
  a <- one("model"); b <- one("cal")
  list(model = a$m, cal = b$m, shared = identical(a$latent, b$latent), seed = seed)
}

# The bundle of one fit. `kmap`: the map of the stored K0 record (k, mean); `aa`: minobs, nboot, n0, nb, first_time of the stored fit record; `sub_seed`, `seed_arg`: its as_alfak sub-seed.
# `counts`: the data set's counts (columns are the training time points). `checks` holds (a) and (b) and the consistency checks; the caller stops when one fails.
kua2_bundle <- function(fit, kmap, counts, beta_forecast, aa, sub_seed, seed_arg, dataset_id, api) {
  counts <- as.matrix(counts); storage.mode(counts) <- "double"
  times <- as.numeric(colnames(counts))
  parent <- kl2g_parent(counts)
  beta <- fit$data$beta
  args <- list(fit, minobs = aa$minobs, nboot = aa$nboot, n0 = aa$n0, nb = aa$nb, correct_efflux = TRUE, first_time = aa$first_time, xval = FALSE, landscape_data_output = TRUE)
  if (seed_arg) args$seed <- sub_seed else set.seed(sub_seed)
  out <- do.call(api$as_alfak, args)
  land <- out$landscape
  L <- out$landscape_data$mean$level
  Fm <- fit$trend$reference$fitness

  rd <- as.character(kmap$k)
  keys <- kua2_node_keys(rd, parent)
  pr <- api$predict(fit, keys)
  if (!identical(as.character(pr$karyotype), keys)) kua2_defect("predict() returns other labels than the nodes")
  P <- unname(api$self(api$parse(keys), beta))
  v <- pmax(2 * P - 1, KUA2$floor_v)
  floor_hit <- (2 * P - 1) < KUA2$floor_v
  r <- as.numeric(pr$relative_fitness)
  on_rd <- keys %in% rd
  mean_g0 <- (r + L) / v
  mean_g0[on_rd] <- as.numeric(land$mean)[match(keys[on_rd], as.character(land$k))]
  mean_model <- (r + Fm) / v

  cells <- matrix(0, length(keys), ncol(counts))
  hit <- match(keys, rownames(counts))
  cells[!is.na(hit), ] <- counts[hit[!is.na(hit)], , drop = FALSE]
  s <- fit$summary
  major <- keys %in% as.character(s$karyotype)[s$major %in% TRUE]
  in_domain <- as.logical(pr$in_domain)
  dropped <- rowSums(cells) > 0 & !in_domain
  on_p0 <- keys %in% names(parent)
  cells_p0 <- numeric(length(keys)); cells_p0[on_p0] <- unname(parent[keys[on_p0]])

  nodes <- data.frame(k = keys, r = r, self = P, v = v, mean_g0 = mean_g0, mean_model = mean_model, sd_model = as.numeric(pr$relative_sd_model) / v,
                      sd_cal = as.numeric(pr$relative_sd) / v, shell = as.numeric(pr$shell), major = major, in_domain = in_domain, dropped = dropped,
                      on_rd = on_rd, on_p0 = on_p0, floor_hit = floor_hit, cells_p0 = cells_p0, stringsAsFactors = FALSE)
  for (j in seq_len(ncol(counts))) nodes[[paste0("cells_t", j)]] <- cells[, j]

  d <- kua2_draws(fit, keys, pr, v, dataset_id, api)
  diff_b <- kua2_closed_diff(r[on_rd], v[on_rd], L, mean_g0[on_rd], floor_hit[on_rd])
  same_a <- identical(as.character(land$k), rd) && identical(as.numeric(land$mean), as.numeric(kmap$mean))
  same_drop <- identical(dropped, keys %in% as.character(fit$dropped) & rowSums(cells) > 0)
  beta_ok <- isTRUE(abs(beta - beta_forecast) <= KUA2$tol_beta * beta_forecast)
  checks <- data.frame(check = c("a_map_bit_for_bit", "b_closed_formula", "dropped_as_the_fit", "beta_of_fit_is_the_forecast_beta", "draws_share_latent"),
                       value = c(sprintf("%d nodes", length(rd)), format(diff_b, digits = 4), sum(dropped), format(beta, digits = 17), d$shared),
                       pass = c(same_a, diff_b <= KUA2$tol_closed, same_drop, beta_ok, d$shared), stringsAsFactors = FALSE)
  bundle <- list(format = KUA2$format_bundle, dataset_id = dataset_id, nodes = nodes, times = times, parent = parent, F = Fm, L = L,
                 trend = list(coefficients = as.numeric(fit$trend$coefficients), centre = as.numeric(fit$trend$centre)),
                 observed_level = fit$trend$observed_level, beta = beta, birth_rate = fit$trend$birth_rate, checks = checks,
                 floor_hits = nodes$k[floor_hit], draw_seed = d$seed)
  list(bundle = bundle, draws = list(format = KUA2$format_draws, dataset_id = dataset_id, nodes = keys, model = d$model, cal = d$cal))
}

# ---- the task -------------------------------------------------------------------------------------------------------------------------------

kua2_fit_task <- function(study, root, table_file, task_no) {
  table_file <- kl2g_abs(table_file, study)
  kua2_need(c(`task table` = table_file))
  tab <- kl2g_read_table(table_file)
  row <- tab[tab$task == task_no, , drop = FALSE]
  if (nrow(row) != 1L) kua2_defect(sprintf("task %d is not exactly one development row of %s", task_no, basename(table_file)))
  row <- as.list(row)
  if (!identical(row$kind, "bundle")) kua2_defect(paste("not a bundle row:", row$row_id))
  if (!(row$ua_group %in% c("pool3", "stageC_old", "bg-G", "bg-MG"))) kua2_defect(paste("unknown data group:", row$ua_group))
  own <- row$ua_group != "stageC_old"
  out <- kua2_bundle_file(root, row$rate_id, row$dataset_id)
  kua2_assert_out(out, root)

  data_f <- kua2_data_file(study, row$data_root, row$generator, row$dataset_id)
  k_f <- kua2_record_file(study, row$k_root, "forecast", "karst", row$rate_id, row$k_id)
  fit_f <- kua2_record_file(study, row$fit_root, "fit", "karst", row$rate_id, row$fit_id)
  kua2_need(kua2_with_run(c(`data set` = data_f, `K0 forecast record` = k_f, `default fit record` = fit_f)))

  K <- kl2g_read_record(row$k_root, study, "karst", row$rate_id, row$k_id, row$dataset_id, row$k_sha)
  ds <- kl2g_read_counts(row$data_root, study, row$generator, row$dataset_id)
  if (!identical(K$data_sha, ds$sha)) kua2_defect("the data set is not the one that the K0 record was made from")
  keys <- kn_run2_fc_seed_keys(row$dataset_id)
  kl2g_check_sources(K$rec, NULL, NULL, row$beta_own, kn_run2_seed(keys), row$row_id)
  ids <- K$rec$fit_ids
  if (!is.data.frame(ids) || nrow(ids) != 1L || !identical(as.character(ids$fit_id), as.character(row$fit_id)) || !identical(as.character(ids$sha256), as.character(row$fit_sha)))
    kua2_defect("the K0 record was made from another fit than the table names")
  FR <- kua2_read_fit(study, row$fit_root, row$rate_id, row$fit_id, row$dataset_id, row$fit_sha)
  fr <- FR$rec

  code_hash <- kua2_hash_files(study, c(KUA2_FIT_CODE, kua2_deps("fit")))
  build_karst <- kn_e2_build_id("karst"); build_alfak <- kn_e2_build_id("alfakR")
  inputs <- c(dataset = ds$sha, K0 = K$sha, fit = FR$sha)
  cmp <- c(code_hash = code_hash, row_md5 = digest::digest(paste(unlist(row[setdiff(names(row), "task")]), collapse = "|"), algo = "md5", serialize = FALSE),
           library_karst = build_karst, engine_build = build_alfak, stats::setNames(inputs, paste0("input_sha256:", names(inputs))))
  info <- rbind(kn_run2_info(row_id = row$row_id, task = task_no, table = basename(table_file), kind = "bundle", memory_tier = kn_run2_memory_tier(), node = Sys.info()[["nodename"]],
                             R = R.version.string, started = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"), slurm_job = Sys.getenv("SLURM_JOB_ID"),
                             slurm_array_job = Sys.getenv("SLURM_ARRAY_JOB_ID"), slurm_array_task = Sys.getenv("SLURM_ARRAY_TASK_ID")),
                data.frame(item = paste0("cmp:", names(cmp)), value = kn_run2_clean(cmp), stringsAsFactors = FALSE))
  dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
  if (kn_run2_begin(out, info) == "exists") { cat(sprintf("EXISTS, not rerun (record verifies): %s\n", row$row_id)); return(invisible(0L)) }
  t0 <- proc.time()[["elapsed"]]
  finish <- function(rec, status, message) {
    secs <- proc.time()[["elapsed"]] - t0
    rec <- c(rec, list(seconds = secs, peak_memory = kn_run2_peak_memory_mb(), memory_tier = kn_run2_memory_tier(), code_hash = code_hash, truth_read = FALSE))
    kn_run2_atomic_rds(rec, out)
    kn_run2_complete(out, kn_run2_info(status = status, message = message, seconds = sprintf("%.3f", secs), peak_memory_mb = sprintf("%.1f", rec$peak_memory), result_sha256 = kn_run2_sha256(out)))
    cat(sprintf("%s: %s in %.1f s%s\n", row$row_id, status, secs, if (nzchar(message)) paste0(" (", message, ")") else ""))
    invisible(0L)
  }
  meta <- list(row = row[setdiff(names(row), "task")], sources = data.frame(role = c("K0", "fit"), row_id = c(row$k_id, row$fit_id), sha256 = c(K$sha, FR$sha), stringsAsFactors = FALSE))

  if (is.null(K$rec$map)) {
    msg <- paste0("K0 record has no map: ", paste(unique(K$rec$status), collapse = "; "))
    return(finish(c(list(format = KUA2$format_bundle, dataset_id = row$dataset_id, nodes = NULL, outcome = msg, parent = kl2g_parent(ds$counts)), meta), "ok", msg))
  }

  # check (d): the engine of the stored K0 forecast is the one of the library that the new ABM runs and V1 use
  d_ok <- if (is.null(K$rec$engine)) NA else identical(K$rec$engine$build$build_id, build_alfak)
  # check (c): the library is the build of the stored fit record
  c_ok <- !is.null(fr$extra$build$build_id) && identical(fr$extra$build$build_id, build_karst)
  if (isFALSE(d_ok)) kua2_defect("check (d) fails: the engine build of the stored K0 record is not that of the alfakR library on R_LIBS")
  if (!c_ok) kua2_defect("check (c) fails: the karst library on R_LIBS is not the build of the stored fit record")

  if (!identical(as.integer(fr$seed), as.integer(kn_run2_seed(fr$seed_key)))) kua2_defect("the stored fit record's seed is not that of its seed key")
  if (!identical(as.integer(fr$extra$as_alfak_seed), as.integer(kn_e2_subseed(fr$seed_key, "as_alfak")))) kua2_defect("the stored as_alfak sub-seed is not that of its seed key")
  if (!isTRUE(abs(fr$beta_given - K$rec$beta_fit) <= KUA2$tol_beta * fr$beta_given)) kua2_defect("the fit record's beta is not the beta_fit of the K0 record")
  if (own) {
    # refitted by the calls of kn_e2_run_karst with the seeds, counts, times and beta of the stored record
    for (x in c("nboot", "n0", "nb")) if (!isTRUE(fr$extra[[x]] == KE2[[c(nboot = "nboot_karst", n0 = "n0", nb = "nb")[[x]]]])) kua2_defect(paste("the stored fit record was made with another", x))
    res <- kn_e2_run_karst(list(train = list(counts = ds$counts), seed = fr$seed, seed_key = fr$seed_key, beta = fr$beta_given), list())
    fit <- res$state$fit
  } else {
    fit <- fr$state$fit
    if (is.null(fit)) kua2_defect("the stored fit record of a coupled data set holds no fit object")
  }
  times <- as.numeric(colnames(ds$counts))
  aa <- list(minobs = fr$minobs, nboot = fr$extra$nboot, n0 = fr$extra$n0, nb = fr$extra$nb, first_time = times[1L])
  b <- kua2_bundle(fit, K$rec$map, ds$counts, K$rec$beta_forecast, aa, fr$extra$as_alfak_seed, isTRUE(fr$extra$as_alfak_seed_arg), row$dataset_id, kua2_api())
  checks <- rbind(b$bundle$checks, data.frame(check = c("c_library_build", "d_engine_build"), value = c(build_karst, build_alfak), pass = c(c_ok, d_ok), stringsAsFactors = FALSE))
  bad <- checks$check[checks$pass %in% FALSE]
  if (length(bad)) kua2_defect(paste0("a check of the bundle fails: ", paste(bad, collapse = ", "), " (", paste(checks$value[checks$check %in% bad], collapse = "; "), ")"))
  b$bundle$checks <- checks

  extra <- list()
  write_side <- function(x, f) { kua2_assert_out(f, root); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); kn_run2_atomic_rds(x, f); kn_run2_sha256(f) }
  if (own) extra$fit_sha256 <- write_side(fit, kua2_refit_file(root, row$rate_id, row$dataset_id))
  extra$draws_sha256 <- write_side(b$draws, kua2_draws_file(root, row$rate_id, row$dataset_id))
  if (length(b$bundle$floor_hits)) message(sprintf("floor 0.05 of v acts on %d node(s)", length(b$bundle$floor_hits)))
  finish(c(b$bundle, meta, extra, list(outcome = "", builds = list(karst = build_karst, alfakR = build_alfak))), "ok", "")
}

if (identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_ua_fit.R")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  suppressPackageStartupMessages(library(digest))
  for (f in c("kn_ua_s1_io.R", "kn_ua_s2a_lib.R")) source(file.path(KN_STUDY, "R", f))
  kua2_source(KN_STUDY, "fit")
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) != 2L || is.na(suppressWarnings(as.integer(args[[2L]])))) stop("usage: kn_ua_fit.R TABLE TASK", call. = FALSE)
  if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a label is never overwritten", call. = FALSE)
  for (p in c("karst", "alfakR")) suppressPackageStartupMessages(loadNamespace(p))
  r <- tryCatch({
    root <- kua2_out_root(KN_STUDY, Sys.getenv("KN_UA_S2A_OUT", ""))
    kua2_guard_on(KN_STUDY)
    kua2_fit_task(KN_STUDY, root, args[[1L]], as.integer(args[[2L]]))
  }, error = function(e) e)
  if (inherits(r, "error")) {
    code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else
            if (grepl(KR2$resource_error, conditionMessage(r), ignore.case = TRUE)) KR2$exit_memory else
            if (!is.null(r$exit)) r$exit else 1L
    message("kn_ua_fit: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
    quit(status = code)
  }
}
