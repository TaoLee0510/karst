# kn_ua_s1_lib.R -- pure functions of line UA, step 1.2s part A (design/D_UA_STAGE1_r4.md, sha256 dd24d655): the maps of Ng0, Nmapg0 and Kedge, the forecast member, the parts of N - K, shares,
# words, the descriptive tables of the gap, the K_h tables, the coupled landscapes read together and the rows of gate G1. It reads no file (the guarded readers are in R/kn_ua_s1_io.R).
# A new file. The gap experiment's files are sourced unchanged by the caller; nothing of them is copied except what is inside a script and cannot be sourced (stated where it is).
# Needs, sourced by the caller before the functions are CALLED: R/kn_run2_lib.R, R/kn_measures.R, R/kn_forecast_measures.R, R/kn_e4_lib.R, R/kn_e2_lib.R, R/kn_e2_forecast.R (the engine),
# R/kn_l2d_a4_units_lib_Ver2.R (ka4u_abs_b), R/kn_l2d_a4_score_lib_Ver3.R (ka4s_*), R/kn_l2d_gap_lib.R, R/kn_l2d_gap_score_lib_Ver2.R. Sourced here: R/kn_ua_kh.R.
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_ua_kh.R"))

KUS <- list(
  version = "UA stage 1 part A Ver1 (design/D_UA_STAGE1_r4.md dd24d655)",
  spec_file = "design/D_UA_STAGE1_r4.md",
  spec_sha256 = "dd24d655bdb94aa684feead9ad224b9357474db0a9eb32f32b6d9bfb213646ad",
  spec_gate = "log/gate_ua_s1_spec.txt",
  pilot_gate = "log/gate_ua_s1_pilot.txt",
  gap_list = "results_local/l2d_gap/code_set_gap_v3.txt",
  gap_list_sha256 = "b2cc592b39c738cd036d0dc93852ce4e775c27be6cee3e8267c7a3131112bbf5",
  gap_root = "results_hpc/l2d/l2d_gap_20261224",
  label_re = "^ua_s1_[0-9]{8}$",
  members = c("Ng0", "Nmapg0", "Kedge"),
  remake = "Nre",
  purpose_fc = "UA-s1-fc", purpose_units = "UA-s1-units",
  format_fc = "ua_s1_fc_v1", format_units = "ua_s1_unit_v1",
  pilot_sets = c(pool3 = "pilot_own_pool3", stageC_old = "pilot_cpl_old15", `bg-G` = "pilot_bg-G", `bg-MG` = "pilot_bg-MG"),
  levels = c("str", "m0p50", "m0p25", "p0p00", "p0p25"),
  min_bases = 6L, conf = 0.95, n_boot = 10000L,
  level_line = 0.10, item2_line = 0.10,
  max_fail_percent = 5,
  n_remake_per_set = 3L, chunk = 100L,
  remake_key = "UA|remake|", test_key = "UA|test|",
  level_not_positive = "mean level not positive",
  tol_sum = 1e-12,
  horizons = c(11, 26, 70),
  intervals = c(11, 26, 70),
  min_cells = 10L                                  # "10 or more training cells" (part 3)
)
# The gap sets of parts 4 and 5 on the old bases only.
kus_gap_sets <- function() c("own_pool3", "cpl_old15", paste0("cpl_", KUS$levels, "_old"))

kus_defect <- function(msg) kl2g_defect(msg)
kus_label_ok <- function(x) is.character(x) && length(x) == 1L && !is.na(x) && grepl(KUS$label_re, x)
kus_boot_key <- function(set, reading) paste("UA|boot", set, reading, sep = "|")

# ---- 1. maps (spec 1.1, 3) ----------------------------------------------------------------------------------------------------------------

# Ng0: the karyotypes of N's map, all at `level`.
kus_ng0_map <- function(nmap, level) { m <- nmap; m$mean <- rep(as.numeric(level), nrow(m)); m }
# Nmapg0: the rows of N's map that are on K's map, in N's order, all at `level`.
kus_nmapg0_map <- function(nmap, kmap, level) kus_ng0_map(kl2g_restrict(nmap, kmap$k), level)
# The fill value of Kedge: unweighted mean of K's values over the karyotypes with 10 or more training cells, all time points together. NA when none is on the map.
kus_edge_fill <- function(kmap, counts) {
  if (is.null(kmap) || is.null(counts)) return(NA_real_)
  tot <- rowSums(as.matrix(counts))
  keys <- names(tot)[tot >= KUS$min_cells]
  v <- kmap$mean[kmap$k %in% keys]
  if (!length(v)) return(NA_real_)
  mean(v)
}
# Kedge: K's map, then every starting karyotype off it in radix order (as kl2g_kfill_map), those at `fill`.
kus_kedge_map <- function(kmap, parent, fill) {
  off <- sort(setdiff(names(parent), kmap$k), method = "radix")
  if (!length(off)) return(kmap)
  add <- kmap[rep(NA_integer_, length(off)), , drop = FALSE]
  add$k <- off; add$mean <- as.numeric(fill)
  x <- rbind(kmap, add); rownames(x) <- NULL
  x
}
kus_level_ok <- function(x) is.numeric(x) && length(x) == 1L && is.finite(x) && x > 0

# f0 of the stored neutral map: every value is the same one (spec 1.1).
kus_f0 <- function(nmap) {
  v <- unique(as.numeric(nmap$mean))
  if (length(v) != 1L) kus_defect("the neutral map holds more than one value")
  v
}

# ---- 2. the forecast members --------------------------------------------------------------------------------------------------------------

# One member. K, N: stored forecast records. Ng0, Nmapg0 read K, N and the counts' last column (the parent); Kedge reads K, the parent and the counts only (handing it N is a defect).
# `level`: replaces g0 in the two level members (tests of spec 8.2 only; NULL in every run).
kus_run_member <- function(member, parent, K, N = NULL, counts = NULL, beta_own, horizons, seeds, seed_keys, engine = kn_e2_engine, label = "", level = NULL) {
  if (!(member %in% KUS$members)) kus_defect(paste("unknown member", member))
  if (member == "Kedge" && (!is.null(N))) kus_defect("Kedge reads K's record and the counts only: an N record was handed to it")
  if (member == "Kedge" && is.null(counts)) kus_defect("Kedge needs the counts")
  if (member != "Kedge" && is.null(N)) kus_defect(paste(member, "needs the N record"))
  kl2g_check_sources(K, NULL, N, beta_own, seeds, label)
  no <- function(text, extra = list()) kl2g_outcome(text, horizons, extra = extra)
  if (is.null(parent) || !length(parent)) return(no("data set unusable: a training day has no cells"))
  kmap <- K$map
  if (is.null(kmap)) return(no(paste0("K record has no map: ", paste(unique(K$status), collapse = "; "))))
  if (member != "Kedge" && is.null(N$map)) return(no(paste0("N record has no map: ", paste(unique(N$status), collapse = "; "))))
  diag <- kl2g_diagnostics(kmap, parent)
  beta <- K$beta_forecast
  if (member == "Kedge") {
    fill <- kus_edge_fill(kmap, counts)
    if (!is.finite(fill)) kus_defect(paste0(label, ": no karyotype with 10 or more training cells is on K's map (the spec says the fill value always exists)"))
    diag$edge_fill <- fill
    if (!kus_level_ok(fill)) return(no(KUS$level_not_positive, diag))
    res <- kl2g_engine_call(engine, kus_kedge_map(kmap, parent, fill), parent, beta, horizons, seeds, seed_keys, extra = diag)
    res$extra$engine_start_share <- res$start_share
    return(res)
  }
  g0 <- kl2g_fill(kmap, parent)
  f0 <- kus_f0(N$map)
  diag$g0 <- g0; diag$f0 <- f0
  lv <- if (is.null(level)) g0 else level
  if (!is.finite(lv)) return(no("no start cell on K's map (no level)", diag))
  if (!kus_level_ok(lv)) return(no(KUS$level_not_positive, diag))
  if (member == "Ng0") {
    res <- kl2g_engine_call(engine, kus_ng0_map(N$map, lv), parent, beta, horizons, seeds, seed_keys, extra = diag)
    res$extra$engine_start_share <- res$start_share
    if (!is.null(res$x0) || !is.null(res$engine)) kl2g_check_start(res$x0, N$x0, label)          # Ng0 has N's map keys and the whole parent
    return(res)
  }
  map <- kus_nmapg0_map(N$map, kmap, lv)
  start <- parent[names(parent) %in% kmap$k]
  res <- kl2g_engine_call(engine, map, start, beta, horizons, seeds, seed_keys, extra = diag)     # as the gap experiment's Nmap (kl2g_run_member)
  res$extra$engine_start_share <- res$start_share
  res$start_share <- if (is.finite(res$start_share)) kl2g_share_on(parent, names(start)) * res$start_share else res$start_share
  if (!is.null(res$x0) || !is.null(res$engine)) kl2g_check_start(res$x0, K$x0, label)
  res
}

kus_row_id <- function(dataset_id, member) paste(dataset_id, "fc", "ua", member, sep = "__")
kus_variant <- function(member) paste0("F-UA-s1-", member)
kus_units_row_id <- function(dataset_id) paste0(dataset_id, "__ua_s1_units")

# The result record, in the form of kl2g_fc_record (method "karst", a variant of its own), so that fm_check_run accepts it once the unit step sets the variant to "none".
kus_fc_record <- function(row, member, res, src, seeds, seed_keys, sources) {
  status <- if (all(res$status == "ok")) "ok" else if (any(res$status == "ok")) "partial" else "error"
  list(format = KUS$format_fc, dataset_id = row$dataset_id, population_id = row$population_id, base_seed = row$base_seed, condition_id = row$condition_id, set = row$set, rate_id = row$rate_id,
       generator = row$generator, design_id = row$design_id, split = row$split, cutoff_day = row$cutoff_day, member = member,
       method = "karst", arm = KL2G$arm, variant = kus_variant(member), beta_fit = src$beta_fit, beta_forecast = src$beta_forecast, fit_ids = src$fit_ids,
       map = res$map, x0 = res$x0, start_share = res$start_share, engine = res$engine, replicates = res$replicates, q = res$q, status = res$status, run_status = status,
       message = paste(unique(res$status[res$status != "ok"]), collapse = "; "), extra = res$extra, seeds = seeds, seed_keys = seed_keys, sources = sources)
}

# The fields of a new forecast record that are wrong for its place. `row`: the task-table row (dataset_id, rate_id, beta_own, k_sha, n_sha); `kbuild`: the engine build of the stored records
# (NULL: none of them ran the engine; then only the record's own engine checks are made). A record without an engine (a recorded outcome) holds no forecast.
kus_new_problems <- function(rec, row, member, kbuild, fc_hash) {
  bad <- character(0)
  if (!identical(rec$format, KUS$format_fc)) bad <- c(bad, "format")
  if (!identical(as.character(rec$dataset_id), as.character(row$dataset_id))) bad <- c(bad, "dataset_id")
  if (!identical(as.character(rec$member), member)) bad <- c(bad, "member")
  if (!identical(as.character(rec$rate_id), as.character(row$rate_id))) bad <- c(bad, "rate_id")
  if (!identical(as.character(rec$arm), KL2G$arm)) bad <- c(bad, "arm")
  if (!identical(as.character(rec$variant), kus_variant(member))) bad <- c(bad, "variant")
  want <- switch(member, Kedge = c(K = row$k_sha), Nre = c(N = row$n_sha), c(K = row$k_sha, N = row$n_sha))
  s <- rec$sources
  if (is.null(s) || !identical(as.character(s$role), names(want)) || !identical(as.character(s$sha256), unname(as.character(want)))) bad <- c(bad, "sources")
  if (!identical(rec$code_hash, fc_hash)) bad <- c(bad, "code_hash")
  if (is.null(rec$engine)) {
    if (!identical(as.character(rec$run_status), "error")) bad <- c(bad, "engine (absent, but run_status is not 'error')")
    if (!is.null(rec$q) || !is.null(rec$replicates) || any(rec$status == "ok")) bad <- c(bad, "engine (absent, but the record holds a forecast)")
  } else {
    e <- ka4u_abs_b(rec, as.character(row$dataset_id), row$beta_own)
    if (length(e)) bad <- c(bad, e)
    if (!is.null(kbuild) && !identical(rec$engine$build$build_id, kbuild)) bad <- c(bad, "engine$build$build_id")
  }
  bad
}
kus_verify_new <- function(rec, row, member, kbuild, fc_hash, label) {
  bad <- kus_new_problems(rec, row, member, kbuild, fc_hash)
  if (length(bad)) kus_defect(sprintf("%s: the new forecast record is not the one of its place, field(s): %s", label, paste(bad, collapse = ", ")))
  invisible(TRUE)
}
# A stored source record must be of the rate, seeds, engine setting and build of the data set (spec 8.3). `build`: the running engine build (NULL: not compared). A record without an engine: rate and seeds only.
kus_check_source_engine <- function(rec, dataset_id, beta_want, build, label) {
  if (is.null(rec$engine)) return(invisible(TRUE))
  bad <- ka4u_abs_b(rec, dataset_id, beta_want)
  if (!is.null(build) && !identical(rec$engine$build$build_id, build)) bad <- c(bad, "b4: engine build")
  if (length(bad)) kus_defect(sprintf("%s: a stored record is of another rate, seed, engine setting or build: %s", label, paste(bad, collapse = ", ")))
  invisible(TRUE)
}

# ---- 3. forecasts side by side -----------------------------------------------------------------------------------------------------------

# One row per unit (data set, horizon): the attributes and, per forecast of `forecasts`, the log score (NA unless the status is ok and the score finite) and the status; the truth validity by
# the rule of kl2g_wide (the record's own on the coupled landscapes, else package E's cells). The same columns as kl2g_wide for the forecasts named.
kus_wide <- function(recs, forecasts, cells = NULL) {
  if (!length(recs)) return(NULL)
  one <- lapply(recs, function(r) {
    m <- r$members
    hz <- KUS$horizons
    get <- function(member) { x <- m[m$member == member, , drop = FALSE]; if (nrow(x) != length(hz)) kus_defect(paste(r$dataset_id, "member", member, "has not one row per horizon")); x[match(hz, x$horizon), , drop = FALSE] }
    first <- get(forecasts[1L])
    out <- data.frame(dataset_id = r$dataset_id, main_set = r$main_set, group = r$group, rate_id = r$rate_id, level = r$level, event = r$event, seeds = r$seeds, generator = r$generator,
                      base = as.character(r$base_seed), condition_id = r$condition_id, design_id = r$design_id, horizon = hz, scored = first$scored, stringsAsFactors = FALSE)
    for (f in forecasts) {
      x <- get(f)
      ls <- as.numeric(x$log_score); ok <- x$status == "ok" & is.finite(ls)
      out[[paste0("LS_", f)]] <- ifelse(ok, ls, NA_real_)
      out[[paste0("ST_", f)]] <- ifelse(ok, "ok", ifelse(x$status == "ok", "log score not finite", x$status))
    }
    out$truth_valid <- if (is.null(r$truth_valid)) NA else unname(r$truth_valid[as.character(hz)])
    out
  })
  W <- do.call(rbind, one); rownames(W) <- NULL
  need <- is.na(W$truth_valid)
  if (any(need)) {
    if (is.null(cells)) kus_defect("the cells file of package E is needed for the truth validity of the own landscapes")
    z <- ke4_join_cells(W[need, , drop = FALSE], cells)
    W$truth_valid[need] <- z$truth_valid
  }
  W$truth_valid <- W$truth_valid %in% TRUE
  W
}

# ---- 4. summaries over base landscapes (spec 1.3) ----------------------------------------------------------------------------------------

kus_interval_of <- function(design_id) {
  m <- regmatches(design_id, regexec("^T2-i([123])-d[123]$", design_id))
  bad <- lengths(m) != 2L
  if (any(bad)) kus_defect(paste("not a two-time-point design:", paste(unique(design_id[bad]), collapse = ", ")))
  KUS$intervals[as.integer(vapply(m, function(z) z[2L], ""))]
}
# The three bins of forecast day / training interval (spec 5.1).
kus_bin_of <- function(horizon, interval) {
  r <- horizon / interval
  ifelse(r < 1, "below1", ifelse(r <= 3, "1to3", "above3"))
}
KUS_BINS <- c("below1", "1to3", "above3")

# One quantity: per base the mean (or the median) of the values that exist, then the median and the mean over bases; the interval (of the median, or of the mean with `of`) from 10,000 resamples of
# whole bases, when 6 or more bases have a value.
kus_summary <- function(base, value, key, of = "median", within = "mean", n_boot = KUS$n_boot) {
  ok <- is.finite(value)
  base <- as.character(base)[ok]; value <- value[ok]
  ids <- sort(unique(base), method = "radix")
  out <- data.frame(n_values = length(value), n_bases = length(ids), median = NA_real_, mean = NA_real_, lo = NA_real_, hi = NA_real_)
  if (!length(ids)) return(out)
  f <- factor(base, levels = ids)
  v <- as.numeric(tapply(value, f, if (within == "mean") mean else stats::median))
  out$median <- stats::median(v); out$mean <- mean(v)
  if (length(ids) >= KUS$min_bases) {
    idx <- fm_boot_indices(ids, key, n_boot)$idx
    m <- matrix(v[idx], nrow = n_boot)
    ci <- fm_interval(if (of == "median") .ka4s_rowmed(m) else rowMeans(m), KUS$conf)
    out$lo <- ci[1L]; out$hi <- ci[2L]
  }
  out
}

# ---- 5. the second division of the gap (spec 2) -----------------------------------------------------------------------------------------

# Units of part 2: truth valid and finite log scores of N, Ng0, Nmapg0, K. level = N - Ng0, support = Ng0 - Nmapg0, values = Nmapg0 - K; their sum is N - K (1e-12).
kus_parts_units <- function(P) {
  k <- P$truth_valid & is.finite(P$LS_N) & is.finite(P$LS_Ng0) & is.finite(P$LS_Nmapg0) & is.finite(P$LS_K)
  u <- P[k, , drop = FALSE]
  u$level_part <- u$LS_N - u$LS_Ng0; u$support_part <- u$LS_Ng0 - u$LS_Nmapg0; u$values_part <- u$LS_Nmapg0 - u$LS_K; u$gap <- u$LS_N - u$LS_K
  if (nrow(u) && max(abs(u$level_part + u$support_part + u$values_part - u$gap)) > KUS$tol_sum) kus_defect("the three parts do not add up to the gap N - K (1e-12)")
  u
}

# Word of the level part from the interval of its share (spec 2).
kus_level_word <- function(n_bases, gap_lo, lo, hi) {
  if (!isTRUE(n_bases >= KUS$min_bases)) return("not read")
  if (!isTRUE(gap_lo > 0)) return("no gap to divide")
  if (!isTRUE(is.finite(lo)) || !isTRUE(is.finite(hi))) return("not read")
  if (lo > KUS$level_line) "above 10%" else if (hi < KUS$level_line) "below 10%" else "not separated from 10%"
}

# Parts and shares of one (set, reading), in the way of kl2g_split_stat: value of a base = mean over its units; summary = mean; share = mean part / mean gap; medians beside; the same resamples for
# every part and the gap; share intervals over the resamples whose mean gap is above 0. `words`: the word is given (the main reading of a pilot set).
kus_parts_stat <- function(u, set, reading, words = FALSE, n_boot = KUS$n_boot) {
  ids <- sort(unique(u$base), method = "radix"); n <- length(ids)
  f <- factor(u$base, levels = ids)
  parts <- c(level = "level_part", support = "support_part", values = "values_part", gap = "gap")
  per <- lapply(parts, function(v) as.numeric(tapply(u[[v]], f, mean)))
  out <- data.frame(set = set, reading = reading, n_units = nrow(u), n_bases = n, stringsAsFactors = FALSE)
  nm <- names(parts)
  mean_of <- if (n) vapply(per, mean, 0) else stats::setNames(rep(NA_real_, 4L), nm)
  med_of <- if (n) vapply(per, stats::median, 0) else mean_of
  g <- mean_of[["gap"]]
  for (p in nm) out[[paste0("mean_", p)]] <- mean_of[[p]]
  for (p in nm[1:3]) out[[paste0("share_", p)]] <- if (isTRUE(g > 0)) mean_of[[p]] / g else NA_real_
  for (p in nm) out[[paste0("median_", p)]] <- med_of[[p]]
  cis <- c("gap", "share_level", "share_support", "share_values")
  ci <- stats::setNames(rep(list(c(NA_real_, NA_real_)), length(cis)), cis)
  left_out <- NA_integer_
  if (n >= KUS$min_bases) {
    idx <- fm_boot_indices(ids, kus_boot_key(set, reading), n_boot)$idx
    mb <- lapply(per, function(v) rowMeans(matrix(v[idx], nrow = n_boot)))
    ci$gap <- fm_interval(mb$gap, KUS$conf)
    if (isTRUE(ci$gap[1L] > 0)) {
      pos <- mb$gap > 0
      left_out <- sum(!pos)
      for (p in nm[1:3]) ci[[paste0("share_", p)]] <- fm_interval((mb[[p]] / mb$gap)[pos], KUS$conf)
    } else {
      for (p in nm[1:3]) out[[paste0("share_", p)]] <- NA_real_                                     # "no share is given"
    }
  }
  for (p in cis) { out[[paste0(p, "_lo")]] <- ci[[p]][1L]; out[[paste0(p, "_hi")]] <- ci[[p]][2L] }
  out$word <- if (words) kus_level_word(n, ci$gap[1L], ci$share_level[1L], ci$share_level[2L]) else ""
  out$n_resamples_left_out <- left_out
  out
}
# The readings of part 2 for one set: main (the word), by training interval and by forecast day (no word).
kus_parts_readings <- function() data.frame(reading = c("p2:main", paste0("p2:int", KUS$intervals), paste0("p2:day", KUS$horizons)),
                                            col = c(NA, rep("interval", 3L), rep("horizon", 3L)), value = c(NA, KUS$intervals, KUS$horizons), stringsAsFactors = FALSE)
kus_part2 <- function(u, set) {
  u$interval <- kus_interval_of(u$design_id)
  rd <- kus_parts_readings()
  do.call(rbind, lapply(seq_len(nrow(rd)), function(i) {
    s <- if (is.na(rd$col[i])) u else u[u[[rd$col[i]]] == rd$value[i], , drop = FALSE]
    kus_parts_stat(s, set, rd$reading[i], words = rd$reading[i] == "p2:main")
  }))
}
# g0 / f0 by training interval. `d`: one row per data set: base, design_id, ratio.
kus_g0_table <- function(d, set) {
  d$interval <- kus_interval_of(d$design_id)
  do.call(rbind, lapply(KUS$intervals, function(iv) {
    s <- d[d$interval == iv, , drop = FALSE]
    cbind(data.frame(set = set, reading = paste0("p2:int", iv), stringsAsFactors = FALSE), kus_summary(s$base, s$ratio, kus_boot_key(set, paste0("p2:int", iv))))
  }))
}

# ---- 6. part 3 (Kedge against N and T) --------------------------------------------------------------------------------------------------

# E: wide frame of Kedge, N, T. Units: valid truth and finite scores of all three.
kus_edge_units <- function(E) E[E$truth_valid & is.finite(E$LS_Kedge) & is.finite(E$LS_N) & is.finite(E$LS_T), , drop = FALSE]
kus_edge_stat <- function(u, set, n_boot = KUS$n_boot) {
  cache <- ka4s_new_cache()
  do.call(rbind, lapply(c("N", "T"), function(other) {
    s <- u$LS_Kedge - u[[paste0("LS_", other)]]
    st <- ka4s_stat(u$base, s, s, kus_boot_key(set, "p3:main"), n_boot, KUS$conf, cache)
    enough <- st$n_base >= KUS$min_bases
    lo <- if (enough) st$lo else NA_real_; hi <- if (enough) st$hi else NA_real_
    per <- if (st$n_base) vapply(split(s, u$base), mean, 0) else numeric(0)
    data.frame(set = set, reading = "p3:main", comparison = paste0("Kedge-", other), n_units = nrow(u), n_bases = st$n_base, median = st$D, mean = if (length(per)) mean(per) else NA_real_,
               lo = lo, hi = hi, word = ka4s_place_word(st$n_base, st$lo, st$hi), stringsAsFactors = FALSE)
  }))
}

# ---- 7. part 4: the coupled landscapes read together --------------------------------------------------------------------------------------

# W: the gap experiment's wide frame (kl2g_wide) of the coupled data sets. Old bases only; all levels together become the set cpl_old15.
kus_cpl_old15 <- function(W) {
  k <- W$main_set %in% paste0("cpl_", KUS$levels) & W$seeds == "old"
  x <- W[k, , drop = FALSE]
  if (nrow(x)) x$main_set <- "cpl_old15"
  x
}
kus_part4 <- function(W, n_boot = KUS$n_boot) {
  S <- kus_cpl_old15(W)
  u <- kl2g_split_units(S)
  rd <- kl2g_readings("cpl_old15")
  rd <- rd[!(rd$reading %in% c("old15", "new10")), , drop = FALSE]
  cache <- ka4s_new_cache()
  sp <- list(); cm <- list()
  for (i in seq_len(nrow(rd))) {
    inside <- kl2g_in_reading(S, "cpl_old15", rd$col[i], rd$value[i])
    uu <- u[kl2g_in_reading(u, "cpl_old15", rd$col[i], rd$value[i]), , drop = FALSE]
    sp[[i]] <- kl2g_split_stat(uu, "cpl_old15", rd$reading[i], n_boot)
    cm[[i]] <- kl2g_compare_stat(uu, S[inside, , drop = FALSE], "cpl_old15", rd$reading[i], n_boot, cache)
  }
  # equal weight for every level a base has: value of a base = mean of its level means. The frozen split function on one made row per base gives the same resamples as the reading main.
  eq <- NULL; n_all <- 0L
  if (nrow(u)) {
    lv <- stats::aggregate(u[, c("a", "b", "c", "gap")], list(base = u$base, level = u$level), mean)
    pb <- stats::aggregate(lv[, c("a", "b", "c", "gap")], list(base = lv$base), mean)
    n_all <- sum(table(lv$base) == length(KUS$levels))
    eq <- kl2g_split_stat(pb, "cpl_old15", "main", n_boot)
    eq$word <- NULL
    eq$n_units <- nrow(u)
    eq$n_bases_all_five_levels <- n_all
  }
  list(split = do.call(rbind, sp), compare = do.call(rbind, cm), equal_levels = eq, units = u)
}

# ---- 8. part 5.1: by design and by horizon over training interval --------------------------------------------------------------------------

# The quantities on counted units (kl2g_counted): the three parts of T - K, T - K, K - N, K - Nmap, Kfill - K, Kfill - N.
kus_part5_units <- function(W) {
  u <- if (nrow(W)) W[kl2g_counted(W), , drop = FALSE] else W          # the frozen kl2g_lacking cannot take a frame without rows
  u$a <- u$LS_T - u$LS_Tstart; u$b <- u$LS_Tstart - u$LS_Tmap; u$c <- u$LS_Tmap - u$LS_K
  u$`T-K` <- u$LS_T - u$LS_K; u$`K-N` <- u$LS_K - u$LS_N; u$`K-Nmap` <- u$LS_K - u$LS_Nmap; u$`Kfill-K` <- u$LS_Kfill - u$LS_K; u$`Kfill-N` <- u$LS_Kfill - u$LS_N
  if (nrow(u) && max(abs(u$a + u$b + u$c - u$`T-K`)) > 1e-9) kus_defect("the three parts do not add up to the gap T - K (1e-9)")
  u
}
KUS_P5_VALUES <- c("a", "b", "c", "T-K", "K-N", "K-Nmap", "Kfill-K", "Kfill-N")
KUS_P2_VALUES <- c("level_part", "support_part", "values_part", "gap")
# `u`: units with base, design_id, horizon and the columns `values`. Table 1: the nine designs; table 2: the three bins. No word.
kus_part5 <- function(u, set, values) {
  designs <- paste0("T2-i", rep(1:3, each = 3L), "-d", 1:3)
  if (nrow(u)) { kus_interval_of(u$design_id); u$bin <- kus_bin_of(u$horizon, kus_interval_of(u$design_id)) } else u$bin <- character(0)
  one <- function(s, reading, v) cbind(data.frame(set = set, reading = reading, quantity = v, n_units = nrow(s), stringsAsFactors = FALSE),
                                       kus_summary(s$base, s[[v]], kus_boot_key(set, reading))[, c("n_bases", "median", "mean", "lo", "hi")])
  design <- do.call(rbind, lapply(designs, function(d) { s <- u[u$design_id == d, , drop = FALSE]; do.call(rbind, lapply(values, function(v) one(s, paste0("p5:design:", d), v))) }))
  bins <- do.call(rbind, lapply(KUS_BINS, function(b) { s <- u[u$bin == b, , drop = FALSE]; do.call(rbind, lapply(values, function(v) one(s, paste0("p5:bin:", b), v))) }))
  list(design = design, bins = bins)
}

# ---- 9. part 5.2: K_h ---------------------------------------------------------------------------------------------------------------------

# The K_h columns of the unit records: one row per data set and horizon, from the long `kh` tables (horizon, map, n_S, C, Kh, Kh_eq, n_nofinite).
kus_kh_wide <- function(recs) {
  one <- lapply(recs, function(r) {
    x <- r$kh
    if (is.null(x) || !nrow(x)) return(NULL)
    hz <- sort(unique(x$horizon))
    get <- function(map, col) { s <- x[x$map == map, , drop = FALSE]; s[[col]][match(hz, s$horizon)] }
    data.frame(dataset_id = r$dataset_id, horizon = hz, n_S_K = get("K", "n_S"), Kh_K = get("K", "Kh"), Kh_N_on_K = get("K", "Kh_eq"),
               Kh_fill = get("fill", "Kh"), Kh_N_on_fill = get("fill", "Kh_eq"), Kh_N = get("N", "Kh"),
               C_K = get("K", "C"), C_fill = get("fill", "C"), C_N = get("N", "C"), n_nofinite_K = get("K", "n_nofinite"), stringsAsFactors = FALSE)
  })
  one <- one[!vapply(one, is.null, NA)]
  if (!length(one)) return(NULL)
  do.call(rbind, one)
}
KUS_KH_COLS <- c("Kh_K", "Kh_N_on_K", "Kh_fill", "Kh_N_on_fill", "Kh_N")
KUS_C_COLS <- c("C_K", "C_fill", "C_N")
# `x`: counted units joined with kus_kh_wide (base, design_id, horizon and the K_h columns). Units whose S on K's map holds fewer than 2 karyotypes leave every K_h column (counted), not the C columns.
kus_kh_tables <- function(x, set) {
  x$bin <- if (nrow(x)) kus_bin_of(x$horizon, kus_interval_of(x$design_id)) else character(0)
  rd <- c(paste0("kh:day", KUS$horizons), paste0("kh:bin:", KUS_BINS))
  tab <- list(); ratio <- list(); out <- list()
  for (r in rd) {
    s <- if (startsWith(r, "kh:day")) x[x$horizon == as.numeric(sub("kh:day", "", r)), , drop = FALSE] else x[x$bin == sub("kh:bin:", "", r), , drop = FALSE]
    few <- !is.na(s$n_S_K) & s$n_S_K >= 2
    k <- s[few, , drop = FALSE]
    key <- kus_boot_key(set, r)
    for (v in c(KUS_KH_COLS, KUS_C_COLS)) {
      y <- if (v %in% KUS_KH_COLS) k else s
      for (w in c("mean", "median")) tab[[length(tab) + 1L]] <- cbind(data.frame(set = set, reading = r, quantity = v, of_a_base = w, n_units = sum(is.finite(y[[v]])), stringsAsFactors = FALSE),
                                                                      kus_summary(y$base, y[[v]], key, within = w)[, c("n_bases", "median", "mean", "lo", "hi")])
    }
    # ratio of a base: its mean Kh_K / its mean Kh_N_on_K, on the units where both exist
    k <- k[is.finite(k$Kh_K) & is.finite(k$Kh_N_on_K), , drop = FALSE]
    num <- tapply(k$Kh_K, k$base, mean); den <- tapply(k$Kh_N_on_K, k$base, mean)
    rat <- if (nrow(k)) as.numeric(num / den) else numeric(0)
    ok <- if (nrow(k)) as.numeric(den) > 0 else logical(0)
    ratio[[length(ratio) + 1L]] <- cbind(data.frame(set = set, reading = r, n_units = nrow(k), n_bases_without_ratio = sum(!ok), stringsAsFactors = FALSE),
                                         kus_summary(names(den)[ok], rat[ok], key)[, c("n_bases", "median", "mean", "lo", "hi")])
    out[[length(out) + 1L]] <- data.frame(set = set, reading = r, n_units = nrow(s), n_left_out_fewer_than_2 = sum(!few), n_nofinite_true_value = sum(s$n_nofinite_K, na.rm = TRUE), stringsAsFactors = FALSE)
  }
  list(kh = do.call(rbind, tab), ratio = do.call(rbind, ratio), left_out = do.call(rbind, out))
}

# ---- 10. the rows of gate G1 (spec 7) ----------------------------------------------------------------------------------------------------

# Rows 1 to 4 of one set from the gap experiment's split word and its word of Kfill against K. `told`: what is told when neither row 1 nor row 2 holds although the word is "mainly reach".
kus_g1_split_row <- function(split_word, kfill_word) {
  if (split_word == "mainly reach") {
    if (kfill_word == "better") return(1L)
    if (kfill_word %in% c("no difference", "worse", "behind")) return(2L)
    return(NA_integer_)
  }
  if (split_word == "mainly values") return(3L)
  if (split_word == "both, not separated") return(4L)
  NA_integer_
}
# `split`, `kfill`, `level`: named character by set (own_pool3, cpl_old15; for level: pilot_own_pool3, pilot_cpl_old15); `item2`: named numeric (own_pool3, cpl_old15) or NA.
kus_g1_rows <- function(split, kfill, level, item2) {
  rows <- list()
  add <- function(row, set, holds, value) rows[[length(rows) + 1L]] <<- data.frame(row = row, set = set, holds = holds, told = value, stringsAsFactors = FALSE)
  names_row <- c("1 lost cells, repair helps", "2 lost cells, repair does not help", "3 values", "4 both")
  for (s in c("own_pool3", "cpl_old15")) {
    r <- kus_g1_split_row(split[[s]], kfill[[s]])
    for (i in 1:4) add(names_row[i], s, if (identical(r, i)) "yes" else "no", sprintf("split word: %s; Kfill against K: %s", split[[s]], kfill[[s]]))
    if (split[[s]] == "mainly reach" && is.na(r)) add("neither row 1 nor row 2: tell Tao the value and its interval", s, "yes", sprintf("Kfill against K: %s", kfill[[s]]))
  }
  lw <- c(level[["pilot_own_pool3"]], level[["pilot_cpl_old15"]])
  add("5 level matters", "pilot_own_pool3 or pilot_cpl_old15", if (any(lw == "above 10%")) "yes" else "no", sprintf("level words: %s; %s", lw[1L], lw[2L]))
  v <- c(item2[["own_pool3"]], item2[["cpl_old15"]])
  add("6 F1c enters", "own_pool3 or cpl_old15", if (any(v >= KUS$item2_line, na.rm = TRUE)) "yes" else if (anyNA(v)) "not read" else "no",
      sprintf("item 2 medians: %s; %s", format(v[1L], digits = 17), format(v[2L], digits = 17)))
  do.call(rbind, rows)
}

# ---- 11. draws and failures --------------------------------------------------------------------------------------------------------------

kus_hash <- function(key, id) vapply(id, function(d) digest::digest(enc2utf8(paste0(key, d)), algo = "sha256", serialize = FALSE), "", USE.NAMES = FALSE)
# The remakes of N: `x`: dataset_id, pilot_set. The first three of each set by SHA-256 of UA|remake|<dataset_id>.
kus_remake_pick <- function(x, sets = unname(KUS$pilot_sets), n = KUS$n_remake_per_set) {
  out <- lapply(sets, function(s) {
    y <- x[x$pilot_set == s, , drop = FALSE]
    if (nrow(y) < n) kus_defect(sprintf("set %s holds %d filled slots; the remakes take %d", s, nrow(y), n))
    y[order(kus_hash(KUS$remake_key, y$dataset_id), method = "radix"), , drop = FALSE][seq_len(n), , drop = FALSE]
  })
  do.call(rbind, out)
}
# `x`: one row per planned data set and member: member, failed (no completed record, or no day with status ok). Above 5% (strictly, integer arithmetic).
kus_failures <- function(x, members = KUS$members) {
  out <- lapply(members, function(m) {
    f <- x$failed[x$member == m] %in% TRUE
    data.frame(member = m, n_planned = length(f), n_failed = sum(f), share = if (length(f)) sum(f) / length(f) else NA_real_,
               above_5pct = if (sum(f) * 100 > KUS$max_fail_percent * length(f)) "yes" else "no", stringsAsFactors = FALSE)
  })
  do.call(rbind, out)
}

# ---- 12. the files of each step ----------------------------------------------------------------------------------------------------------
# Sourced files of the gap experiment and of earlier stages (checked against the gap experiment's frozen list before they are sourced), by script. The two first are sourced by the boot guard line.
KUS_DEPS <- list(
  base = c("R/kn_boot_guard.R", "R/kn_guard.R", "R/kn_split_guard.R", "R/kn_run2_lib.R", "R/kn_l2d_gap_lib.R", "R/kn_l2d_gap_io.R", "R/kn_e2_lib.R"),
  fc = c("R/kn_e2_forecast.R", "R/kn_l2d_a4_units_lib_Ver2.R", "R/kn_l1e_fc_lib.R"),
  tables = c("R/kn_measures.R", "R/kn_forecast_measures.R", "R/kn_e4_lib.R", "R/kn_l2d_a4_units_lib_Ver2.R", "R/kn_l1e_fc_lib.R"),
  units = c("R/kn_measures.R", "R/kn_forecast_measures.R", "R/kn_e4_lib.R", "R/kn_l2d_a4_units_lib_Ver2.R", "R/kn_l1e_fc_lib.R"),
  score = c("R/kn_measures.R", "R/kn_forecast_measures.R", "R/kn_e4_lib.R", "R/kn_l2d_a4_units_lib_Ver2.R", "R/kn_l1e_fc_lib.R", "R/kn_l2d_a4_score_lib_Ver3.R",
            "R/kn_l2d_gap_check_lib.R", "R/kn_l2d_gap_score_lib_Ver2.R")
)
kus_deps <- function(mode) unique(c(KUS_DEPS$base, KUS_DEPS[[mode]]))
# The code files of a step (the code hash of a run record): UA's own files of the step and every sourced file.
kus_code_files <- function(mode) {
  own <- switch(mode, fc = "R/kn_ua_s1_task.R", tables = "R/kn_ua_s1_tables.R", units = "R/kn_ua_s1_units.R", score = "R/kn_ua_s1_score.R", stop("unknown mode ", mode))
  c(own, "R/kn_ua_s1_lib.R", "R/kn_ua_kh.R", "R/kn_ua_s1_io.R", kus_deps(mode))
}
kus_hash_files <- function(study, files) kn_run2_sha_text(vapply(file.path(study, files), function(f) digest::digest(file = f, algo = "sha256"), ""))
