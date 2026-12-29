# kn_l2d_gap_lib.R -- pure functions of plan L2d-GAP (PLAN_L2d_GAP.md, steps 1.1 and 1.2): the four new forecast members, their checks, the pilot draw and the task-table columns.
# A new file. It reads nothing and loads no simulator, truth code or fit. The engine is kn_e2_engine() of R/kn_e2_forecast.R, sourced unchanged by the caller (the tests may pass another function).
# Needs, sourced by the caller before the functions are CALLED: R/kn_run2_lib.R, R/kn_e2_lib.R, R/kn_e2_forecast.R.

KL2G <- list(
  version = "L2d gap Ver1 (PLAN_L2d_GAP 7213649c)",
  plan_sha256 = "7213649c3a78d814499440f3e25763240d9baf1f64d9f618bfaaa1fe7721453a",
  label_re = "^l2d_gap_[0-9]{8}$",
  members = c("Tstart", "Tmap", "Nmap", "Kfill"),
  remake = c(Kre = "K", Tre = "T", Nre = "N"),
  sets = c("own_pool3", "cpl_str", "cpl_m0p50", "cpl_m0p25", "cpl_p0p00", "cpl_p0p25"),
  levels = c("str", "m0p50", "m0p25", "p0p00", "p0p25"),
  own_groups = c("iso", "chr", "ctx"), own_rates = c("lit1", "lit2", "lit3"),
  arm = "oracle",                                  # the own missegregation rate (the six main sets hold no r1 data)
  n_pilot = 80L, n_remake_per_set = 4L,
  pilot_key = "L2G|pilot|",
  tol_start = 1e-12, tol_rel = 1e-12,
  purpose_fc = "L2d-gap-fc", purpose_units = "L2d-gap-units",
  format_fc = "l2d_gap_fc_v1", format_units = "l2d_gap_unit_v1",
  # where the stored records lie (relative to the study folder); every one is read only
  src = list(
    run2 = "results/run2", own_data = "results",
    s4 = "results_hpc/l2d/l2d_s4_20261219", stagec = "results_hpc/l2d/l2d_cpl_20261220",
    a4own = "results_hpc/l2d/l2d_a4own_20261223", a4cpl = "results_hpc/l2d/l2d_a4cpl_20261223", a4new = "results_hpc/l2d/l2d_a4new_20261224",
    units_tag = "u1",
    units_table = c(own = "tasks_l2d_a4o_units.tsv", cpl = "tasks_l2d_a4c_units.tsv", new = "tasks_l2d_a4n_units.tsv"),
    units_manifest = c(own = "tasks_l2d_a4o_units_manifest.tsv", cpl = "tasks_l2d_a4c_units_manifest.tsv", new = "tasks_l2d_a4n_units_manifest.tsv")),
  truth_cells = "results/qualification/truth_invalid_cells.tsv",
  truth_cells_sha256 = "cc84881a96a2258c1e7cf07b865ba5b0b3cd194c2b21b937bd51c259a5e19d6d")   # the file Amendment 4's scorer used (protocol_sha256_a4s_s2.txt)

# The code files of each step (the code hash of a run record; the code list of the audit holds these and the shell files).
kl2g_code_files <- function(mode) {
  common <- c("R/kn_l2d_gap_lib.R", "R/kn_l2d_gap_io.R", "R/kn_run2_lib.R", "R/kn_split_guard.R", "R/kn_guard.R", "R/kn_boot_guard.R")
  units <- c("R/kn_l2d_a4_units_lib_Ver2.R", "R/kn_l1e_fc_lib.R", "R/kn_measures.R", "R/kn_forecast_measures.R", "R/kn_e4_lib.R", "R/kn_e2_lib.R")
  switch(mode,
         fc = c("R/kn_l2d_gap_task.R", common, "R/kn_e2_lib.R", "R/kn_e2_forecast.R"),
         tables = c("R/kn_l2d_gap_tables.R", common),
         units = c("R/kn_l2d_gap_units.R", common, units),
         score = c("R/kn_l2d_gap_score.R", "R/kn_l2d_gap_score_lib.R", "R/kn_l2d_a4_score_lib_Ver3.R", common, units),
         stop("unknown mode ", mode))
}

kl2g_defect <- function(msg) stop(structure(class = c("kl2g_defect", "kn_run2_fail", "error", "condition"), list(message = msg, call = NULL, exit = 1L)))

kl2g_label_ok <- function(x) is.character(x) && length(x) == 1L && !is.na(x) && grepl(KL2G$label_re, x)

# The main set of a row of a stored units table (NA: not one of the six main sets). `which`: own | cpl | new.
kl2g_main_set <- function(u, which) {
  if (which == "own") return(ifelse(u$group %in% KL2G$own_groups & u$rate_id %in% KL2G$own_rates, "own_pool3", NA_character_))
  ifelse(u$twin == "no" & u$level %in% KL2G$levels, paste0("cpl_", u$level), NA_character_)
}

# ---- the parent and the maps --------------------------------------------------------------------------------------------------

# The parent: the last training column of the data set, positive entries (as the stored task scripts). NULL without counts.
kl2g_parent <- function(counts) if (is.null(counts)) NULL else { x <- counts[, ncol(counts)]; x[x > 0] }

# Share of the parent's cells on a set of karyotypes.
kl2g_share_on <- function(parent, keys) sum(parent[names(parent) %in% keys]) / sum(parent)

# The fill value of Kfill: the mean of K's values over the starting cells on the map, weighted by cells. NA when no starting cell is on the map.
kl2g_fill <- function(kmap, parent) {
  on <- parent[names(parent) %in% kmap$k]
  if (!length(on) || !(sum(on) > 0)) return(NA_real_)
  sum(on * kmap$mean[match(names(on), kmap$k)]) / sum(on)
}

# The rows of `map` whose karyotype is in `keys`, in the order of `map`.
kl2g_restrict <- function(map, keys) { x <- map[map$k %in% keys, , drop = FALSE]; rownames(x) <- NULL; x }

# K's map, whole, then the parent's karyotypes off it (radix order) at the fill value. NULL when no starting cell is on the map (no fill value).
kl2g_kfill_map <- function(kmap, parent) {
  off <- sort(setdiff(names(parent), kmap$k), method = "radix")
  if (!length(off)) return(kmap)
  fill <- kl2g_fill(kmap, parent)
  if (!is.finite(fill)) return(NULL)
  add <- kmap[rep(NA_integer_, length(off)), , drop = FALSE]
  add$k <- off; add$mean <- fill
  x <- rbind(kmap, add); rownames(x) <- NULL
  x
}

# The diagnostics every result holds: from K's map and the parent only (tmap NULL: the number of K's karyotypes off T's map is not known).
kl2g_diagnostics <- function(kmap, parent, tmap = NULL) {
  off <- if (is.null(kmap)) NULL else setdiff(names(parent), kmap$k)
  list(n_k_map = if (is.null(kmap)) NA_integer_ else nrow(kmap),
       n_k_not_in_t = if (is.null(kmap) || is.null(tmap)) NA_integer_ else length(setdiff(kmap$k, tmap$k)),
       n_parent = length(parent),
       n_parent_off_k = if (is.null(off)) NA_integer_ else length(off),
       share_parent_off_k = if (is.null(off)) NA_real_ else sum(parent[off]) / sum(parent),
       fill = if (is.null(kmap)) NA_real_ else kl2g_fill(kmap, parent))
}

# ---- the checks on the stored records --------------------------------------------------------------------------------------------

# A recorded outcome without an engine run, in the form of the engine's result.
kl2g_outcome <- function(text, horizons, map = NULL, extra = list()) {
  hz <- as.character(horizons)
  list(map = map, x0 = NULL, start_share = NA_real_, engine = NULL, replicates = NULL, q = NULL, status = stats::setNames(rep(text, length(hz)), hz), extra = extra)
}

# A fatal defect of the stored records of a data set (brief): T or N start_share not 1; beta_forecast of N not identical to K's, of T not equal to 1e-12 relative; seeds that are not the data set's;
# K's beta not the own rate (1e-12 relative). T or N NULL: not read (Kfill reads K only). A record without a map (a recorded outcome) has no start_share.
kl2g_check_sources <- function(K, T = NULL, N = NULL, beta_own, seeds, label = "") {
  bad <- character(0)
  if (!isTRUE(abs(K$beta_forecast - beta_own) <= KL2G$tol_rel * beta_own)) bad <- c(bad, "K beta_forecast is not the own rate")
  for (r in list(list("K", K), list("T", T), list("N", N))) {
    x <- r[[2L]]
    if (is.null(x)) next
    if (!identical(as.numeric(x$seeds), as.numeric(seeds))) bad <- c(bad, paste(r[[1L]], "seeds are not the data set's"))
    if (r[[1L]] != "K" && !is.null(x$map) && !isTRUE(abs(x$start_share - 1) <= KL2G$tol_rel)) bad <- c(bad, sprintf("%s start_share is %s, not 1", r[[1L]], format(x$start_share, digits = 17)))
  }
  if (!is.null(N) && !identical(N$beta_forecast, K$beta_forecast)) bad <- c(bad, "N beta_forecast is not K's")
  if (!is.null(T) && !isTRUE(abs(T$beta_forecast - K$beta_forecast) <= KL2G$tol_rel * K$beta_forecast)) bad <- c(bad, "T beta_forecast is not K's (1e-12 relative)")
  if (length(bad)) kl2g_defect(paste0(label, ": ", paste(bad, collapse = "; ")))
  invisible(TRUE)
}

# The start of Tstart, Tmap, Nmap must equal K's stored x0 on the same karyotypes (1e-12).
kl2g_check_start <- function(x0, kx0, label = "") {
  if (is.null(x0) && is.null(kx0)) return(invisible(TRUE))
  if (is.null(x0) || is.null(kx0)) kl2g_defect(paste0(label, ": the start of the new forecast and K's stored x0 do not both exist"))
  keys <- union(names(x0), names(kx0))
  d <- max(abs(kn_e2_on(x0, keys) - kn_e2_on(kx0, keys)))
  if (!isTRUE(d <= KL2G$tol_start)) kl2g_defect(sprintf("%s: the start differs from K's stored x0 (max %s)", label, format(d, digits = 17)))
  invisible(TRUE)
}

# ---- the members ------------------------------------------------------------------------------------------------------------

# The call of the engine; an error of the engine that is not fatal is a recorded outcome (as the stored task scripts).
kl2g_engine_call <- function(engine, map, parent, beta, horizons, seeds, seed_keys, extra = list()) {
  res <- tryCatch(engine(map, parent, beta, horizons, seeds, seed_keys, extra = extra), error = function(e) e)
  if (inherits(res, "error")) {
    if (kn_run2_fatal_error(res)) stop(res)
    res <- kl2g_outcome(paste("engine error caught and recorded:", conditionMessage(res)), horizons, extra = extra)
  }
  res
}

# One member. `K`, `T`, `N`: stored forecast records (lists). Kfill takes K and the parent ONLY: handing it T or N is a defect (the trap of test 3).
# Returns the engine's result (or a recorded outcome) with `start_share` as the share of the WHOLE parent's cells in the start, and extra = the diagnostics.
kl2g_run_member <- function(member, parent, K, T = NULL, N = NULL, beta_own, horizons, seeds, seed_keys, engine = kn_e2_engine, label = "") {
  if (!(member %in% KL2G$members)) kl2g_defect(paste("unknown member", member))
  if (member == "Kfill" && (!is.null(T) || !is.null(N))) kl2g_defect("Kfill reads K's record and the counts only: a T or N record was handed to it")
  if (member != "Kfill" && (is.null(T) || is.null(N))) kl2g_defect(paste(member, "needs the T and the N record"))
  kl2g_check_sources(K, T, N, beta_own, seeds, label)
  if (is.null(parent) || !length(parent)) return(kl2g_outcome("data set unusable: a training day has no cells", horizons))
  kmap <- K$map
  diag <- kl2g_diagnostics(kmap, parent, if (member == "Kfill") NULL else T$map)
  no <- function(text) { r <- kl2g_outcome(text, horizons, extra = diag); r }
  if (is.null(kmap)) return(no(paste0("K record has no map: ", paste(unique(K$status), collapse = "; "))))
  beta <- K$beta_forecast
  if (member == "Kfill") {
    map <- kl2g_kfill_map(kmap, parent)
    if (is.null(map)) return(no("no start cell on K's map (no fill value)"))
    res <- kl2g_engine_call(engine, map, parent, beta, horizons, seeds, seed_keys, extra = diag)
    res$extra$engine_start_share <- res$start_share
    return(res)
  }
  src <- if (member == "Nmap") N else T
  if (is.null(src$map)) return(no(paste0(if (member == "Nmap") "N" else "T", " record has no map: ", paste(unique(src$status), collapse = "; "))))
  map <- if (member == "Tstart") src$map else kl2g_restrict(src$map, kmap$k)
  start <- parent[names(parent) %in% kmap$k]
  res <- kl2g_engine_call(engine, map, start, beta, horizons, seeds, seed_keys, extra = diag)
  res$extra$engine_start_share <- res$start_share
  res$start_share <- if (is.finite(res$start_share)) kl2g_share_on(parent, names(start)) * res$start_share else res$start_share
  if (!is.null(res$x0) || !is.null(res$engine)) kl2g_check_start(res$x0, K$x0, label)   # an engine that ran must have the start of K
  res
}

# A remake: the stored map of `R` (K, T or N) with the whole parent and R's own rate, through the same engine. Returns the result with extra$remake = what is identical to R.
kl2g_run_remake <- function(parent, R, horizons, seeds, seed_keys, engine = kn_e2_engine) {
  if (is.null(R$map)) return(kl2g_outcome(paste0("source record has no map: ", paste(unique(R$status), collapse = "; ")), horizons))
  res <- kl2g_engine_call(engine, R$map, parent, R$beta_forecast, horizons, seeds, seed_keys, extra = list())
  res$extra$remake <- list(replicates_identical = identical(res$replicates, R$replicates), q_identical = identical(res$q, R$q),
                           x0_identical = identical(res$x0, R$x0), status_identical = identical(res$status, R$status))
  res
}

# ---- the pilot draw -----------------------------------------------------------------------------------------------------------

# The hash order of data sets (brief): SHA-256 of `L2G|pilot|<dataset_id>`.
kl2g_hash <- function(dataset_id) vapply(dataset_id, function(d) digest::digest(enc2utf8(paste0(KL2G$pilot_key, d)), algo = "sha256", serialize = FALSE), "", USE.NAMES = FALSE)

# `x`: data frame dataset_id, main_set. The pilot spread evenly over the sets in the order of KL2G$sets (80 = 6 x 13 + 2: the first two sets take one more), each set's data sets in hash order;
# the remake rows are the first n_remake of each set's pilot. Returns x's pilot rows with columns hash and remake.
kl2g_pilot <- function(x, n = KL2G$n_pilot, n_remake = KL2G$n_remake_per_set, sets = KL2G$sets) {
  k <- length(sets)
  quota <- rep(n %/% k, k) + as.integer(seq_len(k) <= n %% k)
  out <- lapply(seq_len(k), function(i) {
    s <- x[x$main_set == sets[i], , drop = FALSE]
    if (nrow(s) < quota[i]) kl2g_defect(sprintf("set %s holds %d data sets; the pilot takes %d", sets[i], nrow(s), quota[i]))
    s$hash <- kl2g_hash(s$dataset_id)
    s <- s[order(s$hash, method = "radix"), , drop = FALSE][seq_len(quota[i]), , drop = FALSE]
    s$remake <- seq_len(nrow(s)) <= n_remake
    s
  })
  out <- do.call(rbind, out); rownames(out) <- NULL
  out
}

# ---- names -----------------------------------------------------------------------------------------------------------------------

kl2g_row_id <- function(dataset_id, member) paste(dataset_id, "fc", "gap", member, sep = "__")
kl2g_variant <- function(member) paste0("F-L2d-gap-", member)
kl2g_units_row_id <- function(dataset_id) paste0(dataset_id, "__l2d_gap_units")

# The result record of a forecast row. `res`: kl2g_run_member / kl2g_run_remake. `K`: K's record (the rate and fit ids of a member; the remake passes its source record).
kl2g_fc_record <- function(row, member, res, K, seeds, seed_keys, sources) {
  status <- if (all(res$status == "ok")) "ok" else if (any(res$status == "ok")) "partial" else "error"
  list(format = KL2G$format_fc, dataset_id = row$dataset_id, population_id = row$population_id, base_seed = row$base_seed, condition_id = row$condition_id, set = row$set, rate_id = row$rate_id,
       generator = row$generator, design_id = row$design_id, split = row$split, cutoff_day = row$cutoff_day, main_set = row$main_set, member = member,
       method = "karst", arm = row$arm, variant = kl2g_variant(member), beta_fit = K$beta_fit, beta_forecast = K$beta_forecast, fit_ids = K$fit_ids,
       map = res$map, x0 = res$x0, start_share = res$start_share, engine = res$engine, replicates = res$replicates, q = res$q, status = res$status, run_status = status,
       message = paste(unique(res$status[res$status != "ok"]), collapse = "; "), extra = res$extra, seeds = seeds, seed_keys = seed_keys, sources = sources)
}
