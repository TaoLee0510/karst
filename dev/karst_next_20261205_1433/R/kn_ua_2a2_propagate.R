# kn_ua_2a2_propagate.R -- the forecasts of line UA, stage 2A-2 (design/D_UA_STAGE2A2_r4.md 1, 2, 3, 9, 10.6): the maps of the arms, shrinkage, 20 or 50 posterior draws on the propagator
# (the mean of SHARE vectors, one kernel per map and rate), 20 and 50 runs (point values, or draw j with seed j), the remakes of K0m and F1b-m for check 10.6 (b), and forecasts at the default rate.
# A new file of step 2A.9 part A, written from R/kn_ua_propagate_Ver2.R (sha256 a518c8f4a6cc086dcbb8f8178b4fe0e0244e3f20fdface5b769e0d7af9a4cf83). That file is sourced (hash checked) and its
# functions are used unchanged for the maps of K0 and of the reference arms, for the engine calls, and for the check of K0 against the stored record. What is new here: the arms of 2A-2, the maps of
# the two branches, the draws, abm20 / abm50, the two roots, the remake comparison, the ua_fit of a row, and the task function.
#
#   Rscript R/kn_ua_2a2_propagate.R TABLE TASK
#   Environment: KN_UA_S2A_IN = <study>/results_hpc/ua/ua_s2a_20261225 (read only), KN_UA_S2A2_OUT = <study>/results_hpc/ua/ua_s2a2_<date> (the only write root);
#     R_LIBS: lib_alfak_dev_f93b2d2 (ABM) and a karst library (DET: karst_pij_cpp).
#   TABLE: rows of kind "forecast" with task, row_id, kind, ua_arm, ua_engine, ua_fit, dataset_id, population_id, base_seed, condition_id, set, rate_id, generator, design_id, split, cutoff_day,
#     beta_own, k_root, k_id, k_sha (the stored K0 record of the rate of the row), bundle_sha (ua_fit true: required), draws_sha (draw arms, ua_fit true: required), o_sha (remakes: the stored
#     record of 2A-1, required), n_root, n_id, n_sha (N), t_root, t_id, t_sha (T).
#   Writes (with a run record): see kua22_fc_file().
#   Exit codes: 0 done, 1 a defect or a failed check, 3 an input is missing, 4 out of memory, 5 a guard refused a read.

KUA22_FC_CODE <- c("R/kn_ua_2a2_propagate.R", "R/kn_ua_2a2_lib.R", "R/kn_ua_shrink.R", "R/kn_ua_s2a_lib.R", "R/kn_ua_s1_io.R")

# ---- the maps of the method arms: from the bundle and the start only -------------------------------------------------------------------------

# The nodes of a branch's map: branch 1 = the nodes of R_d (on_rd), branch 2 = every node of the bundle.
kua22_branch_idx <- function(bundle, branch) {
  if (identical(branch, 1L)) return(which(bundle$nodes$on_rd))
  if (identical(branch, 2L)) return(seq_len(nrow(bundle$nodes)))
  kua2_defect(paste("unknown branch:", branch))
}

# Returns list(map (k, mean = the point values at mean_model, shrunk for -z), outcome, extra, idx, branch, shrink). `start`: named cells of the last training time point.
kua22_map <- function(arm, bundle, start) {
  a <- kua22_arm(arm)
  if (a$reference) kua2_defect(paste("not a method arm:", arm))
  if (!identical(names(start), names(bundle$parent)) || !isTRUE(all(start == bundle$parent))) kua2_defect("the start is not the one of the bundle")
  diag <- kl2g_diagnostics(kua2_rd_map(bundle, "mean_model"), start)
  diag$n_floor_hit <- sum(bundle$nodes$floor_hit)
  idx <- kua22_branch_idx(bundle, a$branch)
  map <- data.frame(k = bundle$nodes$k[idx], mean = bundle$nodes$mean_model[idx], stringsAsFactors = FALSE)
  out <- list(map = map, outcome = NULL, extra = diag, idx = idx, branch = a$branch, shrink = NULL)
  if (!is.na(a$shrink)) {
    sh <- kua22_shrink_bundle(bundle, idx, a$shrink)
    if (is.null(sh)) { out$outcome <- KUA2$no_start; out$map <- NULL; return(out) }
    out$map$mean <- sh$value
    out$shrink <- sh
    out$extra$shrink <- list(setting = sh$setting, m = sh$m, mean_minus_m = sh$mean_minus_m, n_nodes = length(sh$w), n_w0 = sum(sh$w == 0), n_w_below_0.9 = sum(sh$w > 0 & sh$w < 0.9))
  }
  out
}

# ---- draws (3.1) ----------------------------------------------------------------------------------------------------------------------------

# Draw j of a node = column j of draws$<set> (r / v) plus F / v, on the nodes `idx`, the first n columns. Returns nodes x n.
kua22_draw_values <- function(bundle, draws, set, idx, n) {
  if (!identical(as.character(draws$nodes), as.character(bundle$nodes$k))) kua2_defect("the draws are not those of the bundle's nodes")
  D <- draws[[set]]
  if (is.null(D) || ncol(D) < n) kua2_defect(sprintf("the draws of set %s hold fewer than %d columns", set, n))
  out <- D[idx, seq_len(n), drop = FALSE] + bundle$F / bundle$nodes$v[idx]
  dimnames(out) <- list(bundle$nodes$k[idx], NULL)
  out
}

# The value matrix of a draw arm: the draws on its map, shrunk around the shrunk values where the arm is shrunk.
kua22_draw_matrix <- function(arm, bundle, draws, m) {
  a <- kua22_arm(arm)
  D <- kua22_draw_values(bundle, draws, a$draws, m$idx, a$n_draw)
  if (!is.null(m$shrink)) D <- kua22_shrink_draws(D, m$shrink$f, m$shrink$value, m$shrink$w)
  D
}

# The effective rate (1/h) log mean_j exp(h f^(j)) of each node and day, with the values as they are (eff) and as the engine acts on them, max(value, 0) (acted). For K_h (spec 3.4).
kua22_effective <- function(keys, D, horizons) {
  one <- function(x, h) { a <- h * x; top <- apply(a, 1L, max); (top + log(rowSums(exp(a - top))) - log(ncol(a))) / h }
  out <- data.frame(k = keys, stringsAsFactors = FALSE)
  for (h in horizons) out[[paste0("eff", h)]] <- unname(one(D, h))
  for (h in horizons) out[[paste0("acted", h)]] <- unname(one(pmax(D, 0), h))
  out
}

# The share of draw values at 0 or less, weighted by the starting cells of the nodes (NA without a starting cell).
kua22_share_le0 <- function(D, cells) if (sum(cells) > 0) sum(cells * rowMeans(D <= 0)) / sum(cells) else NA_real_

# The propagator for a matrix of values (nodes x draws) on one map. The kernel is built ONCE. Returns list(reps: per draw, per day the named positive shares or NULL; lost: draws x days; entries).
kua22_det_shares <- function(det, pij, keys, D, x0, beta, horizons) {
  hz <- as.character(horizons)
  Q <- kua2_det_kernel(det, keys, beta, pij)
  days <- kua2_det_day_steps(horizons)
  o <- order(days)
  lost <- matrix(NA_real_, ncol(D), length(hz), dimnames = list(NULL, hz))
  reps <- lapply(seq_len(ncol(D)), function(j) {
    run <- kua2_det_steps(det, Q, D[, j], x0, days[o])
    q <- stats::setNames(vector("list", length(hz)), hz)
    for (i in seq_along(o)) {
      h <- hz[o[i]]
      x <- run$x[, i]; s <- sum(x)
      lost[j, h] <<- if (run$born[i] > 0) run$lost[i] / run$born[i] else 0
      if (is.finite(s) && s > 0) { v <- stats::setNames(x / s, keys); q[[h]] <- v[v > 0] }
    }
    q
  })
  list(reps = reps, lost = lost, entries = length(Q$val))
}

# The plain mean of the share vectors of the draws, per day, over the draws that have one (a draw without a population is left out, as an extinct run is by the replicate rule). The mean is taken as
# first + mean(differences to the first), so that draws that are equal give the shares bit for bit. Returns list(q: per day, positive entries in map order or NULL; n_live: per day).
kua22_mean_shares <- function(reps, keys, horizons) {
  hz <- as.character(horizons)
  q <- stats::setNames(vector("list", length(hz)), hz); n_live <- stats::setNames(integer(length(hz)), hz)
  for (h in hz) {
    live <- Filter(function(r) !is.null(r) && sum(r) > 0, lapply(reps, function(r) r[[h]]))
    n_live[h] <- length(live)
    if (!length(live)) next
    ks <- keys[keys %in% unlist(lapply(live, names))]
    M <- vapply(live, function(r) kn_e2_on(r, ks), numeric(length(ks)))
    M <- matrix(M, nrow = length(ks))
    m <- stats::setNames(M[, 1L] + rowMeans(M - M[, 1L]), ks)
    q[[h]] <- m[m > 0]
  }
  list(q = q, n_live = n_live)
}

# The result of a forecast that has no engine run: the form of the engine's result.
kua22_result <- function(map, horizons, status, extra, ...) {
  hz <- as.character(horizons)
  res <- list(map = map, x0 = NULL, start_share = NA_real_, engine = NULL, replicates = NULL, q = NULL, status = stats::setNames(rep(status, length(hz)), hz), extra = extra)
  given <- list(...)
  res[names(given)] <- given
  res
}

# The draws on the propagator, in the form of the engine's result. `map`: the point map; `D`: the values of the draws on it. replicates = the share vectors of the draws; q = their plain mean.
kua22_det_draws <- function(det, pij, map, D, parent, beta, horizons, extra = list(), pij_build = NA_character_) {
  hz <- as.character(horizons)
  if (!is.finite(beta) || beta <= 0) kua2_defect("the forecast needs a positive beta_forecast")
  if (is.null(map) || !nrow(map) || any(!is.finite(D)) || anyDuplicated(map$k)) return(kua22_result(map, horizons, "map empty or not finite", extra))
  keys <- as.character(map$k)
  if (nrow(D) != length(keys)) kua2_defect("the draws do not fit the map")
  x0 <- kn_e2_on(parent, keys)
  start_share <- sum(x0) / sum(parent)
  if (sum(x0) <= 0) return(kua22_result(map, horizons, KUA2$no_start, extra, start_share = start_share))
  x0 <- x0 / sum(x0)
  run <- kua22_det_shares(det, pij, keys, D, x0, beta, horizons)
  mean_q <- kua22_mean_shares(run$reps, keys, horizons)
  status <- stats::setNames(vapply(hz, function(h) if (is.null(mean_q$q[[h]])) sprintf("no positive population at %s", h) else "ok", ""), hz)
  extra$lost <- stats::setNames(colMeans(run$lost), hz)
  extra$lost_draws <- run$lost
  extra$n_live <- mean_q$n_live
  extra$kernel_entries <- run$entries
  list(map = map, x0 = x0, start_share = start_share,
       engine = list(name = "DET draws", beta = beta, settings = list(dt = KUA2$dt, cut = KUA2$cut, rescale_at = KUA2$rescale_at, steps = kua2_det_day_steps(horizons)), replicates = ncol(D),
                     build = list(det_source_sha256 = det$source_sha256, det_lib_sha256 = det$lib_sha256, pij_build_id = pij_build)),
       replicates = run$reps, q = mean_q$q, status = status, extra = extra)
}

# Draw j run once on the engine with seed j (the 20-run part). `engine`: kn_e2_engine (or a test engine of the same signature). The forecast is the mean of the runs by the replicate rule of the
# engine (kn_e2_replicate_mean), as for point values.
kua22_abm_draws <- function(engine, map, D, parent, beta, horizons, seeds, seed_keys, extra = list()) {
  hz <- as.character(horizons)
  n <- ncol(D)
  if (length(seeds) != n || length(seed_keys) != n) kua2_defect("one seed per draw is needed")
  if (nrow(D) != nrow(map)) kua2_defect("the draws do not fit the map")
  reps <- vector("list", n); first <- NULL
  for (j in seq_len(n)) {
    m <- map; m$mean <- unname(D[, j])
    r <- engine(m, parent, beta, horizons, seeds[j], seed_keys[j], extra = list())
    if (is.null(r$x0)) return(kua22_result(map, horizons, unname(r$status[1L]), extra, start_share = r$start_share))
    if (is.null(first)) first <- r
    reps[[j]] <- r$replicates[[1L]]
  }
  q <- stats::setNames(vector("list", length(hz)), hz)
  for (h in hz) q[h] <- list(kn_e2_replicate_mean(lapply(reps, function(r) r[[h]])))
  status <- stats::setNames(vapply(hz, function(h) if (is.null(q[[h]])) sprintf("no positive population at %s (every replicate extinct)", h) else "ok", ""), hz)
  eng <- first$engine
  if (!is.null(eng)) { eng$replicates <- n; eng$abm_seeds <- as.integer(seeds %% 2147483646L + 1L); eng$replicate_seeds <- seeds; eng$replicate_seed_keys <- seed_keys }
  list(map = map, x0 = first$x0, start_share = first$start_share, engine = eng, replicates = reps, q = q, status = status, extra = extra)
}

# ---- one forecast --------------------------------------------------------------------------------------------------------------------------

# A method arm (the bases, shrunk, draws; and K0 on 20 or 50 runs). `ctx`: list(engine) with the runner of point values (kn_e2_engine, or the DET engine of kua2_det_engine, marked ua_det), and for
# the draws on the propagator also det, pij, pij_build.
kua22_forecast <- function(arm, engine, bundle, draws, start, beta, horizons, seeds, seed_keys, ctx) {
  a <- kua22_arm(arm)
  if (is.null(bundle$nodes)) return(kl2g_outcome(bundle$outcome, horizons))
  if (arm == "K0") return(kua2_plugin_method$run("K0", bundle, start, beta, horizons, seeds, seed_keys, ctx$engine))
  m <- kua22_map(arm, bundle, start)
  if (!is.null(m$outcome)) return(kl2g_outcome(m$outcome, horizons, extra = m$extra))
  if (is.na(a$draws)) return(kua2_run_map(list(map = m$map, outcome = NULL, extra = m$extra), start, beta, horizons, seeds, seed_keys, ctx$engine))
  D <- kua22_draw_matrix(arm, bundle, draws, m)
  cells <- bundle$nodes$cells_p0[m$idx]
  m$extra$draws <- list(set = a$draws, n = a$n_draw, share_le0 = kua22_share_le0(D, cells))
  m$extra$effective <- kua22_effective(rownames(D), D, horizons)
  if (engine == "det") return(kua22_det_draws(ctx$det, ctx$pij, m$map, D, start, beta, horizons, extra = m$extra, pij_build = ctx$pij_build))
  kl2g_engine_call(function(map, parent, beta, horizons, seeds, seed_keys, extra) kua22_abm_draws(ctx$engine, map, D, parent, beta, horizons, seeds, seed_keys, extra = extra),
                   m$map, start, beta, horizons, seeds, seed_keys, extra = m$extra)
}

# ---- checks of a new record -----------------------------------------------------------------------------------------------------------------

# A remade K0m or F1b-m against the stored record of 2A-1 (spec 10.6 b): bit for bit, else a stop. Returns the named logicals.
kua22_compare_remake <- function(res, orig, engine, label) {
  same <- list(map = identical(res$map, orig$map), x0 = identical(res$x0, orig$x0), start_share = identical(res$start_share, orig$start_share),
               q = identical(res$q, orig$q), status = identical(res$status, orig$status))
  if (engine == "det") {
    same$lost <- identical(res$extra$lost, orig$extra$lost)
    same$det_lib <- identical(res$engine$build$det_lib_sha256, orig$engine$build$det_lib_sha256)
  } else same$replicates <- identical(res$replicates, orig$replicates)
  if (!all(unlist(same))) kua2_defect(sprintf("%s: the remake does not equal the stored record of 2A-1 (%s differ)", label, paste(names(same)[!unlist(same)], collapse = ", ")))
  same
}

# The start of a new record: an arm of branch 1 begins with the cells of the stored K0, an arm of branch 2 with every starting cell.
kua22_check_start <- function(arm, res, K, label) {
  a <- kua22_arm(arm)
  if (a$reference || is.null(res$x0)) return(invisible(TRUE))
  if (identical(a$branch, 1L)) { if (!is.null(K$x0)) kl2g_check_start(res$x0, K$x0, label) }
  else if (!isTRUE(abs(res$start_share - 1) <= KL2G$tol_start)) kua2_defect(sprintf("%s: an arm of the second branch does not begin with every starting cell (start share %s)", label, format(res$start_share, digits = 17)))
  invisible(TRUE)
}

# ---- the record -----------------------------------------------------------------------------------------------------------------------------

# The form of a 2A-1 record (fm_check_run() accepts it), with ua_fit, ua_rate, ua_branch. The arm of the study is "oracle" at the true rate and "default" at the default rate.
kua22_fc_record <- function(row, arm, engine, fit, res, K, seeds, seed_keys, sources) {
  rec <- kua2_fc_record(row, arm, engine, res, K, seeds, seed_keys, sources)
  rec$format <- KUA22$format_fc
  rec$arm <- if (fit == "true") KL2G$arm else "default"
  c(rec, list(ua_fit = fit, ua_rate = if (fit == "true") "true" else "default", ua_branch = kua22_arm(arm)$branch))
}

# ---- the task -------------------------------------------------------------------------------------------------------------------------------

# The draws file of a bundle: its sha256 is the one the bundle holds (and, for the stored ones, the one the table names).
kua22_read_draws <- function(file, bundle, dataset_id, table_sha = NA_character_) {
  kn_run2_assert_guard()
  sha <- kn_run2_sha256(file)
  if (!identical(sha, as.character(bundle$draws_sha256))) kua2_defect(paste("the draws file differs from the sha256 that its bundle holds:", basename(file)))
  if (!is.na(table_sha) && !identical(sha, table_sha)) kua2_defect(paste("the draws file differs from the sha256 that the table names:", basename(file)))
  d <- readRDS(file)
  if (!identical(as.character(d$dataset_id), as.character(dataset_id))) kua2_defect("the draws file holds another data set")
  d
}

kua22_row_value <- function(row, name) if (is.null(row[[name]])) NA_character_ else as.character(row[[name]])

kua22_fc_task <- function(study, in_root, out_root, table_file, task_no, det_dir = file.path(study, "build", "ua_det")) {
  table_file <- kl2g_abs(table_file, study)
  kua2_need(c(`task table` = table_file))
  tab <- kl2g_read_table(table_file)
  row <- tab[tab$task == task_no, , drop = FALSE]
  if (nrow(row) != 1L) kua2_defect(sprintf("task %d is not exactly one development row of %s", task_no, basename(table_file)))
  row <- as.list(row)
  if (!identical(row$kind, "forecast")) kua2_defect(paste("not a forecast row:", row$row_id))
  arm <- row$ua_arm; engine <- row$ua_engine; fit <- row$ua_fit
  if (is.null(fit)) kua2_defect("the table has no column ua_fit")
  kua22_check_arm(arm, engine, fit)
  kua22_runs20_gate(study, engine)
  if (!identical(row$row_id, kua22_fc_row_id(row$dataset_id, arm, engine, fit))) kua2_defect(paste("the row id is not the row's own:", row$row_id))
  a <- kua22_arm(arm)
  true_fit <- fit == "true"
  remake <- kua22_is_remake(arm, engine, fit)
  draw_arm <- !is.na(a$draws)
  out <- kua22_fc_file(out_root, arm, engine, row$rate_id, row$dataset_id, fit)
  kua2_assert_out(out, out_root)
  need_sha <- function(name, why) { x <- kua22_row_value(row, name); if (is.na(x)) kua2_defect(sprintf("%s: the table must name %s (%s)", row$row_id, name, why)); x }
  if (true_fit) { need_sha("bundle_sha", "10.6 a"); if (draw_arm) need_sha("draws_sha", "10.6 a") }
  if (remake) need_sha("o_sha", "the remake of spec 10.6 b")

  bundle_f <- kua22_bundle_file(in_root, out_root, fit, row$rate_id, row$dataset_id)
  k_f <- kua2_record_file(study, row$k_root, "forecast", "karst", row$rate_id, row$k_id)
  files <- c(`fit bundle` = bundle_f, `K0 forecast record` = k_f)
  role <- if (!(arm %in% c("N", "T"))) NULL else arm
  if (!is.null(role)) {
    spec <- if (role == "T") list(root = row$t_root, id = row$t_id, sha = row$t_sha, method = "ref_true_landscape") else list(root = row$n_root, id = row$n_id, sha = row$n_sha, method = "ref_neutral")
    files[[paste(role, "forecast record")]] <- kua2_record_file(study, spec$root, "forecast", spec$method, row$rate_id, spec$id)
  }
  if (remake) files[["stored record of 2A-1"]] <- kua2_fc_file(in_root, arm, engine, row$rate_id, row$dataset_id)
  needs <- kua2_with_run(files)
  if (draw_arm) needs <- c(needs, `draws file` = kua22_draws_file(in_root, out_root, fit, row$rate_id, row$dataset_id))
  if (engine == "det") needs <- c(needs, `DET library manifest` = kua2_det_paths(det_dir)[["man"]], `DET source` = file.path(study, "src", "kn_ua_det.cpp"))
  kua2_need(needs)

  B <- kua2_read_done(bundle_f)
  bundle <- B$rec
  if (!identical(bundle$format, if (true_fit) KUA2$format_bundle else KUA22$format_bundle) || !identical(as.character(bundle$dataset_id), as.character(row$dataset_id)))
    kua2_defect("the bundle is not the one of this data set")
  if (!true_fit && !identical(bundle$ua_fit, fit)) kua2_defect("the bundle is of another fit than the row")
  if (!identical(as.character(bundle$sources$sha256[bundle$sources$role == "K0"]), as.character(row$k_sha))) kua2_defect("the bundle was made from another K0 record than the table names")
  if (!is.na(kua22_row_value(row, "bundle_sha")) && !identical(B$sha, row$bundle_sha)) kua2_defect("the bundle differs from the sha256 that the table names")
  K <- kl2g_read_record(row$k_root, study, "karst", row$rate_id, row$k_id, row$dataset_id, row$k_sha)
  seed_keys5 <- kn_run2_fc_seed_keys(row$dataset_id)
  ref <- NULL
  if (!is.null(role)) ref <- kl2g_read_record(spec$root, study, spec$method, row$rate_id, spec$id, row$dataset_id, spec$sha)
  rate <- if (true_fit) row$beta_own else KR2$beta_default
  kl2g_check_sources(K$rec, if (identical(role, "T")) ref$rec, if (identical(role, "N")) ref$rec, rate, kn_run2_seed(seed_keys5), row$row_id)
  if (!is.null(ref) && !identical(ref$data_sha, K$data_sha)) kua2_defect("the reference record was made from another data set than the K0 record")
  start <- bundle$parent
  if (is.null(start) || !length(start)) kua2_defect("the bundle holds no start")
  beta <- K$rec$beta_forecast
  draws <- NULL
  if (draw_arm) draws <- kua22_read_draws(kua22_draws_file(in_root, out_root, fit, row$rate_id, row$dataset_id), bundle, row$dataset_id, kua22_row_value(row, "draws_sha"))
  orig <- NULL
  if (remake) {
    orig <- kua2_read_done(kua2_fc_file(in_root, arm, engine, row$rate_id, row$dataset_id))
    if (!identical(orig$sha, row$o_sha)) kua2_defect("the stored record of 2A-1 differs from the sha256 that the table names")
    if (!identical(as.character(orig$rec$dataset_id), as.character(row$dataset_id)) || !identical(orig$rec$ua_arm, arm) || !identical(orig$rec$ua_engine, engine))
      kua2_defect("the stored record of 2A-1 is not the one of its place")
  }

  n_seed <- KUA22$n_seeds[[engine]]
  seed_keys <- kn_run2_fc_seed_keys(row$dataset_id, n_seed)
  seeds <- kn_run2_seed(seed_keys)
  if (draw_arm && engine != "det" && n_seed != a$n_draw) kua2_defect("one run per draw: the engine's runs and the draws differ in number")
  ctx <- list()
  if (engine == "det") {
    ctx$det <- kua2_det_load(det_dir, file.path(study, "src", "kn_ua_det.cpp"))
    ctx$pij <- kua2_pij(); ctx$pij_build <- kn_e2_build_id("karst")
    ctx$engine <- structure(kua2_det_engine(ctx$det, ctx$pij, ctx$pij_build), ua_det = TRUE)
    build <- ctx$det$lib_sha256
  } else {
    build <- kn_e2_build_id("alfakR")
    if (!is.null(K$rec$engine) && !identical(K$rec$engine$build$build_id, build)) kua2_defect("check (d) fails: the engine build of the stored K0 record is not that of the alfakR library on R_LIBS")
    ctx$engine <- kn_e2_engine
  }

  code_hash <- kua2_hash_files(study, c(KUA22_FC_CODE, kua22_deps("fc")))
  inputs <- c(bundle = B$sha, K0 = K$sha, if (!is.null(ref)) stats::setNames(ref$sha, role), if (!is.null(orig)) c(stored_2a1 = orig$sha), if (draw_arm) c(draws = as.character(bundle$draws_sha256)))
  cmp <- c(code_hash = code_hash, row_md5 = digest::digest(paste(unlist(row[setdiff(names(row), "task")]), collapse = "|"), algo = "md5", serialize = FALSE),
           seed = paste(seeds, collapse = ","), engine_build = build, stats::setNames(inputs, paste0("input_sha256:", names(inputs))))
  info <- rbind(kn_run2_info(row_id = row$row_id, task = task_no, table = basename(table_file), kind = "forecast", member = arm, engine = engine, ua_fit = fit, memory_tier = kn_run2_memory_tier(),
                             node = Sys.info()[["nodename"]], R = R.version.string, started = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"), slurm_job = Sys.getenv("SLURM_JOB_ID"),
                             slurm_array_job = Sys.getenv("SLURM_ARRAY_JOB_ID"), slurm_array_task = Sys.getenv("SLURM_ARRAY_TASK_ID")),
                data.frame(item = paste0("cmp:", names(cmp)), value = kn_run2_clean(cmp), stringsAsFactors = FALSE))
  dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
  if (kn_run2_begin(out, info) == "exists") { cat(sprintf("EXISTS, not rerun (record verifies): %s\n", row$row_id)); return(invisible(0L)) }

  t0 <- proc.time()[["elapsed"]]
  horizons <- KR2$horizons
  res <- if (!is.null(role)) kua2_plugin_reference$run(arm, ref$rec, bundle, start, beta, horizons, seeds, seed_keys, ctx$engine)
         else kua22_forecast(arm, engine, bundle, draws, start, beta, horizons, seeds, seed_keys, ctx)
  # checks against the stored records
  if (remake) res$extra$remake <- kua22_compare_remake(res, orig$rec, engine, row$row_id)
  if (arm == "K0") {
    same <- kua2_check_against_k0("K0", engine, res, K$rec, row$row_id)
    if (!is.null(same)) res$extra$remake <- same
  } else kua22_check_start(arm, res, K$rec, row$row_id)
  if (!is.null(role) && !is.null(res$x0) && !is.null(ref$rec$x0)) {
    kl2g_check_start(res$x0, ref$rec$x0, row$row_id)
    if (engine %in% KUA22$engines_runs20) res$extra$first_runs_equal <- identical(res$replicates[seq_along(ref$rec$replicates)], ref$rec$replicates)
  }
  sources <- data.frame(role = c("bundle", "K0", role, if (remake) "stored_2a1", if (draw_arm) "draws"),
                        row_id = c(basename(bundle_f), row$k_id, if (!is.null(role)) spec$id, if (remake) basename(kua2_fc_file(in_root, arm, engine, row$rate_id, row$dataset_id)), if (draw_arm) "draws"),
                        sha256 = unname(c(B$sha, K$sha, if (!is.null(role)) ref$sha, if (remake) orig$sha, if (draw_arm) as.character(bundle$draws_sha256))), stringsAsFactors = FALSE)
  rec <- kua22_fc_record(row, arm, engine, fit, res, K$rec, seeds, seed_keys, sources)
  secs <- proc.time()[["elapsed"]] - t0
  rec <- c(rec, list(seconds = secs, peak_memory = kn_run2_peak_memory_mb(), memory_tier = kn_run2_memory_tier(), code_hash = code_hash, node = Sys.info()[["nodename"]], truth_read = !is.null(role)))
  fm_check_run(rec, union(as.character(rec$map$k), names(start)))
  kn_run2_atomic_rds(rec, out)
  kn_run2_complete(out, kn_run2_info(status = rec$run_status, message = rec$message, seconds = sprintf("%.3f", secs), peak_memory_mb = sprintf("%.1f", rec$peak_memory), result_sha256 = kn_run2_sha256(out)))
  cat(sprintf("%s: %s in %.1f s%s\n", row$row_id, rec$run_status, secs, if (nzchar(rec$message)) paste0(" (", rec$message, ")") else ""))
  invisible(0L)
}

if (identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_ua_2a2_propagate.R")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  suppressPackageStartupMessages(library(digest))
  for (f in c("kn_ua_s1_io.R", "kn_ua_s2a_lib.R", "kn_ua_2a2_lib.R")) source(file.path(KN_STUDY, "R", f))
  kua22_source(KN_STUDY, "fc")
  source(file.path(KN_STUDY, "R", "kn_ua_shrink.R"))
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) != 2L || is.na(suppressWarnings(as.integer(args[[2L]])))) stop("usage: kn_ua_2a2_propagate.R TABLE TASK", call. = FALSE)
  if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a label is never overwritten", call. = FALSE)
  if (nzchar(Sys.getenv("KN_E2_TEST_ENGINE_POP")) && !identical(Sys.getenv("KN_UA_S2A2_TEST"), "1")) stop("KN_E2_TEST_ENGINE_POP is set: a run uses the full engine size", call. = FALSE)
  for (p in c("karst", "alfakR")) suppressPackageStartupMessages(loadNamespace(p))
  r <- tryCatch({
    out_root <- kua22_out_root(KN_STUDY, Sys.getenv("KN_UA_S2A2_OUT", ""))
    in_root <- kua22_in_root(KN_STUDY, Sys.getenv("KN_UA_S2A_IN", ""))
    kl2g_guard(KN_STUDY)
    kn_split_guard_start()                 # with the two calls around it: kua2_guard_on() of 2A-1
    kus_guard_on()
    kua22_fc_task(KN_STUDY, in_root, out_root, args[[1L]], as.integer(args[[2L]]))
  }, error = function(e) e)
  if (inherits(r, "error")) {
    code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else
            if (grepl(KR2$resource_error, conditionMessage(r), ignore.case = TRUE)) KR2$exit_memory else
            if (!is.null(r$exit)) r$exit else 1L
    message("kn_ua_2a2_propagate: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
    quit(status = code)
  }
}
