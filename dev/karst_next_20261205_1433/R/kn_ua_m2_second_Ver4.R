# kn_ua_m2_second.R -- line UA, module M2: the independent second program (step UA_M2.8S). Written from design/D_UA_M2_RUN_r4.md (43ff53bf...),
# D_UA_STAGE2B_r3.md part 3, D_UA_STAGE1_r4.md part 6 and log/UA_M2.3_formats_Ver3.md only; no file of the scorer was opened.
# Version 2 (brief briefs/UA_M2.8b_second_fix.md, 3cb96ae4...): majors from the pinned package's sparse_joint_domain (part `majors`, one R process per
# karst library, build id checked), the node rule beside; row names of m2_map_by and m2_fc_by; columns not compared.
# Version 3 (brief briefs/UA_M2.8c_second_fix.md, a9df5cdc...): meta `four` only with valid truth; new labels, the two old ones refused.
# Forecast readers, resampling and word rules follow R/kn_ua_s2b_second_Ver5.R (sha256 4d8682595a7575d448f8fa3ca52cdee41346ef2c15dd479bcc9e912008811f54);
# the record and score readers follow R/kn_l2d_gap_recompute_Ver2.R (sha256 2630172f6c25f7f97deccda916cbf041f7c2e86081d7af9e960b04ea553b6bcf).
# Taken from the study: l2d_skeleton, l2d_levels, l2d_view, l2d_majors, l2d_rec_status, l2d_has_prediction, l2d_pred_vec (kn_l2d_lib_Ver3.R);
# fm_boot_indices, fm_interval; the guards and the run2 record helpers. Not used: kax_*, kum_*, ka4s_*, kub22_*, km_fit_measures.
#
#   Rscript R/kn_ua_m2_second_Ver4.R majors --label L --pop own|cpl [--chunk K --of N]   (R_LIBS = the karst library of that population)
#   Rscript R/kn_ua_m2_second_Ver4.R map     --label L [--chunk K --of N]
#   Rscript R/kn_ua_m2_second_Ver4.R units   --label L
#   Rscript R/kn_ua_m2_second_Ver4.R tables  --label L
#   Rscript R/kn_ua_m2_second_Ver4.R compare --label L
# Run from the study folder. Output only under results_hpc/ua/L/second/. Nothing of the new form is printed.

UM <- list(
  days = c(11, 26, 70), sets = c("own_pool3", "cpl_old15", "bg-G", "bg-MG"), main = c("own_pool3", "cpl_old15"), controls = c("bg-G", "bg-MG"),
  n_boot = 10000L, min_base = 6L, min_units = 20L, margin = 0.10, slack = 1e-12,
  min_pairs = 20L, min_ds = 3L, min_nodes_base = 20L, label_main = "ua_s3m2_20261229", label_test = "ua_s3m2_20260102", labels_old = c("ua_s3m2_20261228", "ua_s3m2_20260101"),
  cells_fc = "results/qualification/truth_invalid_cells.tsv", cells_fc_sha = "cc84881a96a2258c1e7cf07b865ba5b0b3cd194c2b21b937bd51c259a5e19d6d",
  cells_map = "results/run2/truth_counts/truthfull/truth_cells.tsv", invalid_label = "truth-invalid at this design",
  u3_root = c(own = "results_hpc/l2d/l2d_a4own_20261223", cpl = "results_hpc/l2d/l2d_cpl_20261220"),
  layer_n = c(own_pool3 = 20L, cpl_old15 = 20L, `bg-G` = 10L, `bg-MG` = 10L),
  cells = c("event", "onesided", "event_loose"), count_cols = c("n_sign_den", "n_sign", "n_low_den", "n_low", "n_high"),
  libs = c("R/kn_split_guard.R", "R/kn_run2_lib.R", "R/kn_measures.R", "R/kn_forecast_measures.R", "R/kn_l1e_lib_Ver3.R",
           "R/kn_l2d_lib_Ver3.R", "R/kn_l2d_gap_lib.R", "R/kn_l2d_gap_io.R", "R/kn_e2_lib.R"))

um_stop <- function(...) stop(paste0(...), call. = FALSE)
um_row <- function(...) data.frame(..., stringsAsFactors = FALSE, check.names = FALSE)
um_bind <- function(x) { x <- Filter(function(z) !is.null(z) && nrow(z) > 0L, x); if (!length(x)) return(NULL); r <- do.call(rbind, x); rownames(r) <- NULL; r }
um_radix <- function(x) sort(unique(as.character(x)), method = "radix")
um_sha_text <- function(x) vapply(x, function(z) digest::digest(enc2utf8(z), algo = "sha256", serialize = FALSE), "", USE.NAMES = FALSE)
um_interval_of <- function(design_id) {
  if (!all(grepl("^T2-i[123]-d[123]$", design_id))) um_stop("not a two-time-point design")
  UM$days[as.integer(substr(design_id, 5L, 5L))]
}
# first n[set] data sets of every set by SHA-256 of UA|M2|second|<dataset_id>
um_layer_pick <- function(ids, sets, n = UM$layer_n) {
  o <- order(um_sha_text(paste0("UA|M2|second|", ids)), method = "radix")
  ids <- ids[o]; sets <- sets[o]
  unlist(lapply(names(n), function(s) utils::head(ids[sets == s], n[[s]])), use.names = FALSE)
}

# ---- files ---------------------------------------------------------------------------------------------------------------------
um_write <- function(x, f) {
  if (file.exists(f)) um_stop("refused: ", f, " exists")
  dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
  for (cn in names(x)) if (is.double(x[[cn]])) x[[cn]] <- ifelse(is.na(x[[cn]]), NA_character_, sprintf("%.17g", x[[cn]]))
  utils::write.table(x, f, sep = "\t", row.names = FALSE, quote = FALSE, na = "NA")
  invisible(f)
}
um_save <- function(x, f) {
  if (file.exists(f)) um_stop("refused: ", f, " exists")
  dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
  tmp <- paste0(f, ".tmp", Sys.getpid()); saveRDS(x, tmp); if (!file.rename(tmp, f)) um_stop("could not write ", f)
  invisible(f)
}
um_tsv <- function(f) utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character", na.strings = "NA", check.names = FALSE)
# a completed record (run record beside it, sha256 equal); NULL when not completed
um_completed <- function(f) {
  rf <- paste0(f, ".run.tsv")
  if (!file.exists(f) || !file.exists(rf)) return(NULL)
  sha <- kn_run2_record_value(kn_run2_read_record(rf), "result_sha256")
  if (is.na(sha)) return(NULL)
  got <- kn_run2_sha256(f)
  if (!identical(got, sha)) um_stop("a record differs from its run record: ", basename(f))
  list(rec = readRDS(f), sha = got)
}

# ---- the map: pairs, sides and faults -------------------------------------------------------------------------------------------
# state of one fit record: missing | fit_error | no_prediction | no_fit (form U3 without a fit object) | ok
um_fit_state <- function(r, form) {
  if (is.null(r)) return("missing")
  if (l2d_rec_status(r) != "ok") return("fit_error")
  if (!l2d_has_prediction(r)) return("no_prediction")
  if (form == "U3" && is.null(l2d_get(l2d_get(r, "state"), "fit"))) return("no_fit")
  "ok"
}
um_health_row <- function(r, state) {
  l <- if (is.null(r)) NULL else l2d_get(l2d_get(r, "extra"), "l2d")
  g <- function(x, d) if (is.null(x) || !length(x)) d else as.numeric(x[[1L]])
  sec <- if (is.null(r)) NA_real_ else g(l2d_get(r, "seconds"), NA_real_)
  um_row(status = state, convergence = if (is.null(r)) NA_real_ else g(l2d_get(r, "convergence"), NA_real_), seconds = sec,
         t_fit = sec - g(l2d_get(l, "seconds_post"), 0) - g(l2d_get(l, "seconds_checks"), 0))
}
um_forms <- c("U0_oracle", "U0_default", "U3_oracle", "U3_default")

# The four-set units of one data set. preds: named list of the four fitted vectors. Returns list(units (arm-free, four rule), n_left_out).
um_skeleton <- function(truth, domain, preds, n_major = NA_integer_) {
  # n_major of the pinned package: the first n_major labels of the domain. NA: the node rule (used by tests only; the map part always passes it)
  maj <- l2d_majors(domain, n_major, truth$nodes)
  sk <- l2d_skeleton(truth, domain, maj, preds, 11)      # dt enters only the secondary status, which is not read
  list(units = sk$units, n_left_out = sk$dropped[["pred_na"]], majors_check = maj$check)
}
# p, t at the side without cells of every one-sided unit of one arm, with the cells they belong to
um_sides <- function(u, pred, theta) {
  if (!nrow(u)) return(NULL)
  U <- u
  pK <- unname(pred[u$major]); U$p_gain <- unname(pred[u$gain_kary]) - pK; U$p_loss <- unname(pred[u$loss_kary]) - pK
  U$off_gain <- U$off_loss <- U$g_gain <- U$g_loss <- NA_real_
  lv <- l2d_levels(U, "primary", U$g_gain, U$g_loss)
  for (k in c("n_lev", "lev_fit", "levn_fit", "levg_fit", "lev_true")) U[[paste0(k, "_p")]] <- lv[[k]]
  for (k in c("levA_fit", "levB_fit", "levA_true", "levB_true")) U[[k]] <- NA_real_
  U$theta <- theta
  V <- l2d_view(U, "primary")
  um_row(major = u$major, chrom = u$chrom, onesided = V$onesided %in% TRUE, level = V$in_m4 %in% TRUE, marked = as.character(u$marked_side),
         p = V$p_unf, t = V$t_unf)
}
um_in_cell <- function(S, cell) switch(cell,
  event = S$onesided & S$level & S$marked %in% "informed",
  onesided = S$onesided & S$level,
  event_loose = S$onesided & S$marked %in% c("informed", "both"),
  um_stop("unknown cell"))
# counts of one cell from a side table
um_count <- function(S, cell, theta) {
  s <- S[um_in_cell(S, cell) & is.finite(S$p) & is.finite(S$t), , drop = FALSE]
  big <- abs(s$t) >= theta
  c(n_sign_den = sum(big), n_sign = sum(big & s$p * s$t < 0), n_low_den = nrow(s),
    n_low = sum(s$p - s$t <= -theta), n_high = sum(s$p - s$t >= theta))
}
um_fault_flags <- function(S, theta) {
  one <- function(cell, fault) {
    s <- S[um_in_cell(S, cell) & is.finite(S$p) & is.finite(S$t), , drop = FALSE]
    elig <- if (fault == "S") abs(s$t) >= theta else rep(TRUE, nrow(s))
    bad <- switch(fault, E = s$p - s$t <= -theta, S = s$p * s$t < 0, W = s$p - s$t <= -theta | s$p - s$t >= theta)
    list(key = paste(s$major, s$chrom, sep = "|")[elig], bad = bad[elig])
  }
  list(E = one("event", "E"), S = one("onesided", "S"), W = one("onesided", "W"))
}
# everything of the map for one data set from the four prediction vectors: counts and changes
um_map_dataset <- function(dataset_id, truth, domain, preds, theta, n_major = NA_integer_) {
  sk <- um_skeleton(truth, domain, preds, n_major)
  S <- lapply(preds, function(p) um_sides(sk$units, p, theta))
  counts <- list(); changes <- list()
  if (nrow(sk$units)) for (nm in names(preds)) {
    form <- sub("_.*", "", nm); arm <- sub(".*_", "", nm)
    for (cl in UM$cells) counts[[paste(nm, cl)]] <- cbind(um_row(dataset_id = dataset_id, arm = arm, form = form, cell = cl), t(um_count(S[[nm]], cl, theta)))
  }
  if (nrow(sk$units)) for (arm in c("oracle", "default")) {
    a <- um_fault_flags(S[[paste0("U0_", arm)]], theta); b <- um_fault_flags(S[[paste0("U3_", arm)]], theta)
    for (f in c("E", "S", "W")) {
      if (!identical(a[[f]]$key, b[[f]]$key)) um_stop("the two forms have other pairs: ", dataset_id)
      changes[[paste(arm, f)]] <- um_row(dataset_id = dataset_id, arm = arm, fault = f, n_elig = length(a[[f]]$bad), n_default = sum(a[[f]]$bad),
        n_new_form = sum(b[[f]]$bad), n_repaired = sum(a[[f]]$bad & !b[[f]]$bad), n_new = sum(!a[[f]]$bad & b[[f]]$bad))
    }
  }
  list(counts = um_bind(counts), changes = um_bind(changes), n_left_out = sk$n_left_out, n_units = nrow(sk$units), majors_check = sk$majors_check)
}

# ---- the map: tables ------------------------------------------------------------------------------------------------------------
um_row_stat <- function(M, fun) if (fun == "mean") rowMeans(M) else {
  n <- ncol(M); v <- t(M)
  s <- matrix(v[order(col(v), v, method = "radix")], nrow = n)
  (s[(n + 1L) %/% 2L, ] + s[n %/% 2L + 1L, ]) / 2
}
um_q <- function(x, conf) unname(fm_interval(x, conf))
# One reading. d: one row per data set: base, num0 (default), num1 (new form), den (pairs, equal in both forms).
um_reading <- function(d, key, conf) {
  d <- d[d$den > 0, , drop = FALSE]
  out <- um_row(n_bases = 0L, n_data_sets = 0L, n_pairs = 0L, share_default = NA_real_, share_g3 = NA_real_, diff_mean = NA_real_, conf = conf,
                lo = NA_real_, hi = NA_real_, diff_median = NA_real_, med_lo = NA_real_, med_hi = NA_real_)
  if (!nrow(d)) return(out)
  ids <- um_radix(d$base); f <- factor(as.character(d$base), levels = ids)
  sm <- function(v) as.vector(tapply(v, f, sum))
  den <- sm(d$den); nds <- as.vector(table(f))
  keep <- den >= UM$min_pairs & nds >= UM$min_ds
  if (!any(keep)) return(out)
  s0 <- (sm(d$num0) / den)[keep]; s1 <- (sm(d$num1) / den)[keep]; diff <- s1 - s0; bases <- ids[keep]
  out$n_bases <- length(bases); out$n_data_sets <- sum(nds[keep]); out$n_pairs <- as.integer(sum(den[keep]))
  out$share_default <- mean(s0); out$share_g3 <- mean(s1); out$diff_mean <- mean(diff); out$diff_median <- stats::median(diff)
  if (length(bases) >= UM$min_base) {
    idx <- fm_boot_indices(bases, key, UM$n_boot)$idx
    M <- matrix(diff[idx], nrow = nrow(idx))
    q <- um_q(um_row_stat(M, "mean"), conf); out$lo <- q[1L]; out$hi <- q[2L]
    q <- um_q(um_row_stat(M, "median"), 0.95); out$med_lo <- q[1L]; out$med_hi <- q[2L]
  }
  out
}
um_state1 <- function(r) if (r$n_bases < UM$min_base) "cannot pass" else
  if (r$hi < 0 && r$diff_mean <= -0.1 * r$share_default + UM$slack) "falls" else "not shown"
um_state2 <- function(r) if (r$n_bases < UM$min_base) "cannot be read" else
  if (r$lo > 0 && r$diff_mean > 0.01 + UM$slack) "rises" else "not shown to rise"

um_fault_cell <- c(E = "event", S = "onesided", W = "onesided")
# per data set numerators and denominators of one fault at one arm, from the counts (both forms)
um_num <- function(counts, meta, fault, arm, side = "both") {
  cl <- um_fault_cell[[fault]]
  x <- counts[counts$cell == cl & counts$arm == arm, , drop = FALSE]
  num <- switch(fault, E = x$n_low, S = x$n_sign, W = switch(side, both = x$n_low + x$n_high, low = x$n_low, high = x$n_high))
  den <- if (fault == "S") x$n_sign_den else x$n_low_den
  a <- x$form == "U0"; b <- x$form == "U3"
  i <- match(x$dataset_id[a], x$dataset_id[b])
  if (anyNA(i) || sum(a) != sum(b) || any(den[a] != den[b][i])) um_stop("the two forms do not hold the same pairs")
  d <- um_row(dataset_id = x$dataset_id[a], num0 = num[a], num1 = num[b][i], den = den[a])
  j <- match(d$dataset_id, meta$dataset_id)
  cbind(d, meta[j, c("set", "base", "rate_id", "group", "level"), drop = FALSE])
}
um_arm_of <- c(true = "oracle", default = "default")
um_m2_map <- function(counts, meta) {
  spec <- rbind(um_row(point = 1L, fault = c("E", "S", "S"), set = c("own_pool3", "own_pool3", "cpl_old15"), rate = c("true", "default", "default")),
                um_row(point = 2L, fault = c("E", "E", rep("S", 4), rep("W", 4)),
                       set = c("own_pool3", "own_pool3", rep(c("own_pool3", "own_pool3", "cpl_old15", "cpl_old15"), 2)),
                       rate = c("true", "default", rep(c("true", "default"), 4))))
  um_bind(lapply(seq_len(nrow(spec)), function(i) {
    s <- spec[i, ]
    d <- um_num(counts, meta, s$fault, um_arm_of[[s$rate]])
    r <- um_reading(d[d$set == s$set, , drop = FALSE], paste0("UA|3M2|map|", s$set), if (s$point == 1L) 1 - 0.1 / 6 else 0.995)
    cbind(s, r, state = if (s$point == 1L) um_state1(r) else um_state2(r), row.names = NULL)
  }))
}
um_m2_map_by <- function(counts, meta) {
  out <- list()
  one <- function(fault, set, rate, by, level, d) {
    out[[length(out) + 1L]] <<- cbind(um_row(fault = fault, set = set, rate = rate, by = by, level = level),
                                      um_reading(d, paste0("UA|3M2|map|", set), 0.95))
  }
  for (rate in c("true", "default")) for (fault in c("E", "S", "W")) for (set in UM$sets) {
    if (fault == "E" && set != "own_pool3") next
    d <- um_num(counts, meta, fault, um_arm_of[[rate]]); d <- d[d$set == set, , drop = FALSE]
    one(fault, set, rate, "all", "all", d)
    if (fault == "W") for (side in c("low", "high")) {
      e <- um_num(counts, meta, fault, um_arm_of[[rate]], side)
      one(fault, set, rate, "direction", side, e[e$set == set, , drop = FALSE])
    }
    cuts <- switch(set, own_pool3 = c(true_rate = "rate_id", class = "group"), cpl_old15 = c(coupling = "level", true_rate = "rate_id", class = "group"),
                   c(true_rate = "rate_id"))
    for (by in names(cuts)) for (v in um_radix(d[[cuts[[by]]]])) one(fault, set, rate, by, v, d[d[[cuts[[by]]]] %in% v, , drop = FALSE])
    if (set %in% UM$controls) one(fault, set, rate, "class", set, d)
  }
  um_bind(out)
}
um_m2_changes <- function(changes, meta) {
  x <- cbind(changes, set = meta$set[match(changes$dataset_id, meta$dataset_id)])
  out <- list()
  for (rate in c("true", "default")) for (fault in c("E", "S", "W")) for (set in UM$sets) {
    if (fault == "E" && set != "own_pool3") next
    y <- x[x$arm == um_arm_of[[rate]] & x$fault == fault & x$set == set, , drop = FALSE]
    out[[length(out) + 1L]] <- um_row(fault = fault, set = set, rate = rate, n_data_sets = sum(y$n_elig > 0), n_pairs = sum(y$n_elig),
      n_fault_default = sum(y$n_default), n_fault_g3 = sum(y$n_new_form), n_repaired = sum(y$n_repaired), n_new = sum(y$n_new))
  }
  um_bind(out)
}

# ---- guardrails -----------------------------------------------------------------------------------------------------------------
um_per_base_median <- function(v, base) stats::median(as.numeric(tapply(v, factor(base, levels = um_radix(base)), mean)))
um_gr_row <- function(id, measure, set, rate, distance, value, bound, sense, n_bases, n_data_sets) {
  state <- if (n_bases < UM$min_base || !is.finite(value)) "cannot be read" else {
    broken <- if (sense == "<=") value > bound + UM$slack else value < bound - UM$slack
    if (broken) "broken" else "holds"
  }
  um_row(id = id, measure = measure, set = set, rate = rate, role = if (rate == "true") "rule" else "beside", distance = distance,
         value = value, bound = bound, sense = sense, n_bases = as.integer(n_bases), n_data_sets = as.integer(n_data_sets), state = state)
}
# paired rows (data set) of the two forms: dscores of one set and arm, valid truth, both fits ok
um_pairs_ds <- function(dscores, set, arm) {
  x <- dscores[dscores$set == set & dscores$arm == arm & dscores$truth_valid %in% TRUE & dscores$status %in% "ok", , drop = FALSE]
  a <- x[x$form == "U0", , drop = FALSE]; b <- x[x$form == "U3", , drop = FALSE]
  if (anyDuplicated(a$dataset_id) || anyDuplicated(b$dataset_id)) um_stop("dscores give a data set twice")
  ids <- intersect(a$dataset_id, b$dataset_id)
  list(a = a[match(ids, a$dataset_id), , drop = FALSE], b = b[match(ids, b$dataset_id), , drop = FALSE])
}
um_ratio_bases <- function(P, d) {
  n <- P$a[[paste0("n_nodes_d", d)]]; r0 <- P$a[[paste0("rmse_d", d)]]; r1 <- P$b[[paste0("rmse_d", d)]]
  ok <- is.finite(n) & is.finite(r0) & is.finite(r1)
  none <- list(value = NA_real_, n_bases = 0L, n_data_sets = 0L)
  if (!any(ok)) return(none)
  base <- as.character(P$a$base[ok]); ids <- um_radix(base); f <- factor(base, levels = ids)
  N <- as.vector(tapply(n[ok], f, sum)); s1 <- as.vector(tapply(n[ok] * r1[ok]^2, f, sum)); s0 <- as.vector(tapply(n[ok] * r0[ok]^2, f, sum)); nds <- as.vector(table(f))
  keep <- N >= UM$min_nodes_base & nds >= UM$min_ds & s0 > 0
  if (!any(keep)) return(none)
  list(value = stats::median(sqrt(s1[keep] / s0[keep])), n_bases = sum(keep), n_data_sets = sum(nds[keep]))
}
um_paired_value <- function(P, column, how = c("difference", "ratio")) {
  how <- match.arg(how)
  x0 <- P$a[[column]]; x1 <- P$b[[column]]
  ok <- is.finite(x0) & is.finite(x1) & (how == "difference" | x0 > 0)
  if (!any(ok)) return(list(value = NA_real_, n_bases = 0L, n_data_sets = 0L))
  v <- if (how == "difference") x1[ok] - x0[ok] else x1[ok] / x0[ok]
  base <- as.character(P$a$base[ok])
  list(value = um_per_base_median(v, base), n_bases = length(unique(base)), n_data_sets = sum(ok))
}
# health: dataset_id, set, base, arm, form, status, convergence, t_fit (tried data sets only)
um_nc <- function(health, set, arm) {
  h <- health[health$set == set & health$arm == arm, , drop = FALSE]
  a <- h[h$form == "U0", , drop = FALSE]; b <- h[h$form == "U3", , drop = FALSE]
  b <- b[match(a$dataset_id, b$dataset_id), , drop = FALSE]
  if (anyNA(b$dataset_id)) um_stop("a tried data set has one form only")
  if (any(c(a$status, b$status) == "missing")) um_stop("a fit record is missing on a data set on which both forms were tried")
  nb <- length(unique(a$base)); n <- nrow(a)
  fail <- sum(b$status != "ok") - sum(a$status != "ok")
  share <- function(x) { ok <- x$status == "ok"; if (any(ok)) sum(x$convergence[ok] %in% 1) / sum(ok) else NA_real_ }
  both <- a$status == "ok" & b$status == "ok" & is.finite(a$t_fit) & is.finite(b$t_fit)
  list(failed = list(value = if (n) fail else NA_real_, n_bases = nb, n_data_sets = n),
       code1 = list(value = share(b) - share(a), n_bases = nb, n_data_sets = n),
       time = list(value = if (any(both)) stats::median(b$t_fit[both] / a$t_fit[both]) else NA_real_,
                   n_bases = length(unique(a$base[both])), n_data_sets = sum(both)))
}
um_m2_guardrails <- function(dscores, health) {
  out <- list()
  add <- function(id, measure, set, rate, distance, v, bound, sense)
    out[[length(out) + 1L]] <<- um_gr_row(id, measure, set, rate, distance, v$value, bound, sense, v$n_bases, v$n_data_sets)
  for (rate in c("true", "default")) {
    arm <- um_arm_of[[rate]]
    for (set in UM$main) {
      P <- um_pairs_ds(dscores, set, arm)
      for (d in 0:2) add("N-a", "error ratio", set, rate, d, um_ratio_bases(P, d), 1.02, "<=")
      add("N-a", "rank correlation", set, rate, 0L, um_paired_value(P, "spearman_d0"), -0.01, ">=")
      for (d in 0:2) add("N-a", "coverage", set, rate, d, um_paired_value(P, paste0("coverage95_d", d)), -0.02, ">=")
      Q <- lapply(P, function(z) z[z$interval %in% 11, , drop = FALSE])
      for (d in 0:2) add("N-b", "error ratio", set, rate, d, um_ratio_bases(Q, d), 1.02, "<=")
      add("N-b", "one-step sign accuracy", set, rate, 1L, um_paired_value(Q, "edge_sign_accuracy_d1"), -0.01, ">=")
      h <- um_nc(health, set, arm)
      add("N-c", "failed fits", set, rate, NA_integer_, h$failed, 0, "<=")
      add("N-c", "share of code 1", set, rate, NA_integer_, h$code1, 0.05, "<=")
      add("N-c", "time ratio", set, rate, NA_integer_, h$time, 2, "<=")
    }
    for (set in UM$controls) {
      P <- um_pairs_ds(dscores, set, arm)
      add("N-d", "one-step error relative to zero", set, rate, 1L, um_paired_value(P, "edge_rmse_rel_zero_d1", "ratio"), 1.02, "<=")
      add("N-d", "share of steps called large", set, rate, NA_integer_, um_paired_value(P, "det_share_called_base"), 0.01, "<=")
    }
  }
  um_bind(out)
}

# ---- the measures of one fit (second computation of the dscores columns that the guardrails read) ------------------------------
um_steps <- function(kary) {      # pairs (from, to) of rows one copy apart, "to" one copy above
  k <- do.call(rbind, lapply(strsplit(as.character(kary), ".", fixed = TRUE), as.integer))
  lab <- as.character(kary)
  um_bind(lapply(seq_len(ncol(k)), function(j) {
    m <- k; m[, j] <- m[, j] + 1L
    to <- match(do.call(paste, c(as.data.frame(m), sep = ".")), lab)
    ok <- which(!is.na(to))
    if (length(ok)) data.frame(from = ok, to = to[ok]) else NULL
  }))
}
um_measures <- function(truth, prediction) {
  nodes <- truth$nodes
  fit <- stats::setNames(as.numeric(prediction$fitness), as.character(prediction$karyotype))
  psd <- stats::setNames(as.numeric(prediction$sd), as.character(prediction$karyotype))
  out <- list()
  # edges with a cell at one end at least: the call rule and the share of base edges called large
  e <- um_steps(nodes$karyotype)
  seen <- nodes$distance == 0
  e <- e[seen[e$from] | seen[e$to], , drop = FALSE]
  base_edge <- nodes$in_benchmark[e$from] & nodes$in_benchmark[e$to]
  dp <- unname(fit[as.character(nodes$karyotype[e$to])] - fit[as.character(nodes$karyotype[e$from])])
  dr <- nodes$rate[e$to] - nodes$rate[e$from]
  adr <- abs(dr[base_edge & is.finite(dr)])
  out$theta <- if (length(adr)) max(3 * stats::median(adr), 0.005) else NA_real_
  adp <- abs(dp[base_edge & is.finite(dp)])
  theta_p <- if (length(adp)) max(3 * stats::median(adp), 0.005) else NA_real_
  called <- is.finite(dp) & is.finite(theta_p) & abs(dp) >= theta_p
  use <- base_edge & is.finite(dp) & is.finite(dr) & is.finite(out$theta)
  out$det_share_called_base <- if (sum(use) >= 5L) mean(called[use]) else NA_real_
  # benchmark nodes with a finite true rate
  b <- nodes[nodes$in_benchmark & is.finite(nodes$rate), , drop = FALSE]
  for (d in 0:2) for (nm in c("n_nodes", "rmse", "spearman", "coverage95", "edge_sign_accuracy", "edge_rmse_rel_zero"))
    out[[paste0(nm, "_d", d)]] <- if (nm == "n_nodes") 0L else NA_real_
  if (!nrow(b) || !any(b$distance == 0)) return(as.data.frame(out))
  n_cells <- b$count_t0 + b$count_t1
  el <- b$distance == 0 & n_cells >= 5
  if (!any(el)) el <- b$distance == 0
  w <- ifelse(el, n_cells, 0); w <- w / sum(w)
  p <- unname(fit[as.character(b$karyotype)]); s <- unname(psd[as.character(b$karyotype)])
  av <- is.finite(p)
  tr <- b$rate - sum(w * b$rate)
  if (all(av[w > 0])) { pr <- p - sum((w * p)[w > 0]); pr[!av] <- 0 } else { pr <- rep(0, nrow(b)); av[] <- FALSE }
  has_sd <- av & is.finite(s) & s > 0
  half <- stats::qnorm(0.975) * s
  be <- um_steps(b$karyotype)
  if (is.null(be)) be <- data.frame(from = integer(0), to = integer(0))
  ed <- pmax(b$distance[be$from], b$distance[be$to])
  et <- tr[be$to] - tr[be$from]; ep <- pr[be$to] - pr[be$from]
  for (d in 0:2) {
    u <- b$distance == d; n <- sum(u)
    out[[paste0("n_nodes_d", d)]] <- n
    if (!n) next
    if (n >= 5L) {
      out[[paste0("rmse_d", d)]] <- sqrt(mean((pr[u] - tr[u])^2))
      x <- pr[u]; y <- tr[u]
      out[[paste0("spearman_d", d)]] <- if (stats::sd(x) == 0 && stats::sd(y) > 0) 0 else
        if (stats::sd(x) == 0 || stats::sd(y) == 0) NA_real_ else stats::cor(x, y, method = "spearman")
    }
    ok <- u & has_sd
    if (sum(ok) >= 5L) out[[paste0("coverage95_d", d)]] <- mean(tr[ok] >= pr[ok] - half[ok] & tr[ok] <= pr[ok] + half[ok])
    eu <- ed == d
    if (sum(eu) >= 5L) {
      r0 <- sqrt(mean(et[eu]^2))
      out[[paste0("edge_rmse_rel_zero_d", d)]] <- if (r0 > 0) sqrt(mean((ep[eu] - et[eu])^2)) / r0 else NA_real_
    }
    inf <- eu & et != 0
    if (sum(inf) >= 5L) out[[paste0("edge_sign_accuracy_d", d)]] <- mean(sign(ep[inf]) == sign(et[inf]))
  }
  as.data.frame(out)
}

# ---- forecast ---------------------------------------------------------------------------------------------------------------------
um_cells_index <- function(cells) {
  cells <- cells[cells$rate_set == "main" & cells$measure %in% paste0("forecast_h", 1:3), , drop = FALSE]
  stats::setNames(as.character(cells$label), paste(cells$condition_id, cells$design_id, cells$generator, cells$measure, sep = "\r"))
}
um_truth_valid <- function(rec, cells) vapply(seq_along(UM$days), function(j) {
  tv <- rec$truth_valid
  if (!is.null(tv)) { v <- unname(tv[as.character(UM$days[j])]); if (length(v) == 1L && !is.na(v)) return(isTRUE(as.logical(v))) }
  k <- paste(rec$condition_id, rec$design_id, rec$generator, paste0("forecast_h", j), sep = "\r")
  if (!k %in% names(cells)) um_stop("a unit has no row in the cells file")
  !identical(unname(cells[k]), UM$invalid_label)
}, logical(1L))
um_nosuffix <- function(a) sub("\\+default$", "", a)
# the members of one unit record with validity; arm without "+default"
um_unit_members <- function(rec, cells) {
  m <- as.data.frame(rec$members, stringsAsFactors = FALSE)
  m$arm <- um_nosuffix(as.character(m$arm)); m$engine <- as.character(m$engine); m$status <- as.character(m$status)
  m <- m[m$engine == "abm5", , drop = FALSE]
  if (anyDuplicated(paste(m$arm, m$horizon))) um_stop("two member rows of one arm and day: ", rec$dataset_id)
  for (cn in c("per_major", "d_true", "d_all", "d_own", "d_still", "d_true_own", "d_score")) if (is.null(m[[cn]])) m[[cn]] <- NA_real_
  tv <- um_truth_valid(rec, cells)
  sc <- vapply(UM$days, function(d) any(m$scored[m$horizon == d] %in% TRUE), logical(1L))
  um_row(dataset_id = as.character(rec$dataset_id), horizon = m$horizon, arm = m$arm,
         valid = (tv & sc)[match(m$horizon, UM$days)], cnt = m$status %in% "ok" & is.finite(m$log_score) & !(m$fm_ok %in% FALSE),
         log_score = m$log_score, per_major = m$per_major, d_true = m$d_true, d_own = m$d_own, d_all = m$d_all, d_still = m$d_still,
         d_true_own = m$d_true_own)
}
# one set at one rate: unit table and one aligned member frame per arm
um_wide <- function(long, meta, set) {
  ids <- meta$dataset_id[meta$set == set]
  m <- long[long$dataset_id %in% ids, , drop = FALSE]
  if (!nrow(m)) return(NULL)
  k <- paste(m$dataset_id, m$horizon, sep = "\r")
  u <- m[!duplicated(k), c("dataset_id", "horizon", "valid")]
  uk <- paste(u$dataset_id, u$horizon, sep = "\r")
  o <- order(uk, method = "radix"); u <- u[o, ]; uk <- uk[o]
  j <- match(u$dataset_id, meta$dataset_id)
  u <- cbind(u, meta[j, c("base", "rate_id", "group", "level", "event", "half"), drop = FALSE])
  A <- lapply(stats::setNames(nm = um_radix(m$arm)), function(a) {
    s <- m[m$arm == a, , drop = FALSE]
    s <- s[match(uk, paste(s$dataset_id, s$horizon, sep = "\r")), , drop = FALSE]
    s$has <- !is.na(s$dataset_id); s$cnt <- s$cnt %in% TRUE
    s
  })
  list(u = u, A = A, set = set)
}
um_has <- function(W, a) if (!is.null(W$A[[a]])) W$A[[a]]$cnt else rep(FALSE, nrow(W$u))
um_refs <- function(rate) if (rate == "true") c("K0", "N", "T") else c("K0", "N")
um_units <- function(W, arms, rate) {
  keep <- W$u$valid %in% TRUE
  for (z in unique(c(arms, um_refs(rate)))) keep <- keep & um_has(W, z)
  which(keep)
}
um_key <- function(set, rate, a, b = NULL, suffix = "") {
  s <- if (rate == "default") "+default" else ""
  paste0("UA|3M2|", set, "|abm5|", a, s, if (!is.null(b)) paste0("-", b, s), suffix)
}
# median over bases of base means of each column of x, one draw for all columns
um_stat <- function(x, base, key) {
  k <- length(x); na <- rep(NA_real_, k)
  if (!length(base)) return(list(n_base = 0L, value = na, lo = na, hi = na))
  ids <- um_radix(base); f <- factor(as.character(base), levels = ids)
  means <- lapply(x, function(v) as.numeric(tapply(v, f, mean)))
  value <- vapply(means, stats::median, 0); lo <- hi <- na
  if (length(ids) >= UM$min_base) {
    idx <- fm_boot_indices(ids, key, UM$n_boot)$idx
    for (j in seq_len(k)) { q <- um_q(um_row_stat(matrix(means[[j]][idx], nrow = nrow(idx)), "median"), 0.95); lo[j] <- q[1L]; hi[j] <- q[2L] }
  }
  list(n_base = length(ids), value = unname(value), lo = lo, hi = hi)
}
um_word <- function(n_base, D, lo, hi, gamma, g_lo) {
  if (n_base < UM$min_base || !isTRUE(is.finite(lo)) || !isTRUE(is.finite(hi))) return("not read")
  m <- UM$margin * gamma
  if (isTRUE(g_lo > 0)) {
    if (D > m && lo > 0) return("better")
    if (D < -m && hi < 0) return("worse")
    if (lo >= -m && hi <= m) return("no difference")
  }
  if (lo > 0) return("ahead")
  if (hi < 0) return("behind")
  "not decided"
}
# log score a - b on the units i, with the possible gain T - b at the true rate
um_compare_arms <- function(W, rate, a, b, i, key) {
  d <- if (length(i)) W$A[[a]]$log_score[i] - W$A[[b]]$log_score[i] else numeric(0)
  g <- if (rate == "true" && length(i)) W$A[["T"]]$log_score[i] - W$A[[b]]$log_score[i] else NULL
  s <- um_stat(if (is.null(g)) list(d) else list(d, g), W$u$base[i], key)
  gam <- if (is.null(g)) c(NA_real_, NA_real_, NA_real_) else c(s$value[2L], s$lo[2L], s$hi[2L])
  um_row(n_units = length(i), n_base = s$n_base, D = s$value[1L], lo = s$lo[1L], hi = s$hi[1L], gamma = gam[1L], g_lo = gam[2L], g_hi = gam[3L],
         word = um_word(s$n_base, s$value[1L], s$lo[1L], s$hi[1L], gam[1L], gam[2L]))
}
um_m2_fc <- function(Ws) {
  out <- list()
  for (rate in c("true", "default")) for (set in UM$sets) {
    W <- Ws[[rate]][[set]]
    if (is.null(W)) next
    main <- set %in% UM$main
    r <- um_compare_arms(W, rate, "G3", "F1b-m", um_units(W, c("G3", "F1b-m"), rate), um_key(set, rate, "G3", "F1b-m"))
    state <- if (!main) NA_character_ else if (rate == "true") {
      if (r$word == "not read") "cannot be read" else if (r$word %in% c("worse", "behind")) "broken" else "holds"
    } else if (!is.finite(r$hi)) "cannot be read" else if (r$hi < 0) "broken" else "holds"
    out[[length(out) + 1L]] <- cbind(um_row(kind = "log_score", set = set, rate = rate, role = if (main) "rule" else "beside", arm = "G3", ref = "F1b-m"),
                                     r, n_missing = NA_integer_, share = NA_real_, state = state)
    v <- W$u$valid %in% TRUE & um_has(W, "F1b-m")
    miss <- sum(v & !um_has(W, "G3")); n <- sum(v)
    state <- if (!n) "cannot be read" else if (20 * miss > n) "broken" else "holds"
    out[[length(out) + 1L]] <- um_row(kind = "records", set = set, rate = rate, role = "rule", arm = "G3", ref = "F1b-m", n_units = n,
      n_base = length(unique(W$u$base[v])), D = NA_real_, lo = NA_real_, hi = NA_real_, gamma = NA_real_, g_lo = NA_real_, g_hi = NA_real_,
      word = NA_character_, n_missing = miss, share = if (n) miss / n else NA_real_, state = state)
  }
  um_bind(out)
}
um_spearman <- function(x, y) {
  if (length(x) < 3L || all(x == x[1L])) return(NA_real_)
  if (all(y == y[1L])) return(0)
  stats::cor(rank(x), rank(y))
}
# selection signal: mean over the days of rho(d_true, d_own) of a, minus that of b when given
um_signal <- function(base, day, x1, p1, x2 = NULL, p2 = NULL, key) {
  two <- !is.null(x2)
  ok <- is.finite(x1) & is.finite(p1)
  if (two) ok <- ok & is.finite(x2) & is.finite(p2)
  base <- as.character(base)[ok]; day <- day[ok]; x1 <- x1[ok]; p1 <- p1[ok]; x2 <- x2[ok]; p2 <- p2[ok]
  out <- list(n_units = length(base), n_base = length(unique(base)), value = NA_real_, lo = NA_real_, hi = NA_real_)
  if (out$n_base < UM$min_base || any(vapply(UM$days, function(h) sum(day == h) < UM$min_units, NA))) return(out)
  value <- function(r) {
    d <- vapply(UM$days, function(h) {
      i <- r[day[r] == h]
      a <- um_spearman(x1[i], p1[i])
      if (two) a - um_spearman(x2[i], p2[i]) else a
    }, 0)
    if (all(is.finite(d))) mean(d) else NA_real_
  }
  out$value <- value(seq_along(base))
  if (!is.finite(out$value)) return(out)
  bi <- fm_boot_indices(base, key, UM$n_boot)
  rows <- split(seq_along(base), factor(base, levels = bi$base))
  q <- um_q(apply(bi$idx, 1L, function(ix) value(unlist(rows[ix], use.names = FALSE))), 0.95)
  out$lo <- q[1L]; out$hi <- q[2L]
  out
}
# an arm whose distances are missing for more than 5% of its valid units on a day is not read
um_lost_distance <- function(W, a) {
  s <- W$A[[a]]
  miss <- s$cnt & !(is.finite(s$d_true) & is.finite(s$d_all) & is.finite(s$d_own) & is.finite(s$d_still) & is.finite(s$d_true_own))
  any(vapply(UM$days, function(h) { v <- W$u$valid %in% TRUE & s$has & W$u$horizon == h; any(v) && 100 * sum(miss[v]) > 5 * sum(v) }, NA))
}
# a list of (by, one level per unit); `class` may stand twice
um_cuts <- function(W) {
  u <- W$u; set <- W$set; cuts <- list()
  add <- function(by, v) cuts[[length(cuts) + 1L]] <<- list(by = by, v = as.character(v))
  add("day", u$horizon); add("true_rate", u$rate_id)
  if (set == "own_pool3") { add("class", u$group); add("class", paste0(u$group, ":", u$rate_id)) }
  if (set %in% UM$controls) { add("class", rep(set, nrow(u))); add("class", paste0(set, ":", u$rate_id)) }
  if (set == "cpl_old15") { add("coupling", u$level); add("class", paste0(u$level, ":event_", u$event)) }
  if (set %in% UM$main) add("half", ifelse(u$half %in% "heldout", "other", u$half))
  cuts
}
um_m2_fc_by <- function(Ws) {
  out <- list()
  add <- function(set, rate, by, level, measure, arm, ref, n_units, n_base, value, lo, hi, gamma = NA_real_, g_lo = NA_real_, g_hi = NA_real_, word = NA_character_)
    out[[length(out) + 1L]] <<- um_row(set = set, rate = rate, by = by, level = level, measure = measure, arm = arm, ref = ref, n_units = n_units,
      n_base = n_base, value = value, lo = lo, hi = hi, gamma = gamma, g_lo = g_lo, g_hi = g_hi, word = word)
  ls_row <- function(W, rate, a, b, i, by, level) {
    key <- um_key(W$set, rate, a, b, if (by == "all") "" else paste0("|", by, ":", level))
    r <- um_compare_arms(W, rate, a, b, i, key)
    add(W$set, rate, by, level, "log_score", a, b, r$n_units, r$n_base, r$D, r$lo, r$hi, r$gamma, r$g_lo, r$g_hi, r$word)
  }
  for (rate in c("true", "default")) for (set in UM$sets) {
    W <- Ws[[rate]][[set]]
    if (is.null(W)) next
    refs <- um_refs(rate)
    for (a in c("G3", "F1b-m")) for (b in c("N", "K0", if (rate == "true") "T")) ls_row(W, rate, a, b, um_units(W, c(a, b), rate), "all", "all")
    i <- um_units(W, c("G3", "F1b-m"), rate)
    ls_row(W, rate, "G3", "F1b-m", i, "all", "all")
    cuts <- um_cuts(W)
    for (z in cuts) for (lv in um_radix(z$v)) ls_row(W, rate, "G3", "F1b-m", i[z$v[i] == lv], z$by, lv)
    arms <- intersect(c("G3", "F1b-m", "K0", "N"), names(W$A))
    bad <- vapply(stats::setNames(nm = arms), function(a) um_lost_distance(W, a), NA)
    sig <- function(a, b = NULL) {
      j <- um_units(W, c(a, b), rate)
      s <- um_signal(W$u$base[j], W$u$horizon[j], W$A[[a]]$d_true[j], W$A[[a]]$d_own[j],
                     if (is.null(b)) NULL else W$A[[b]]$d_true[j], if (is.null(b)) NULL else W$A[[b]]$d_own[j], um_key(set, rate, a, b, "|sel"))
      if (any(bad[c(a, b)])) s$value <- s$lo <- s$hi <- NA_real_
      add(set, rate, "all", "all", "selection_signal", a, if (is.null(b)) "-" else b, s$n_units, s$n_base, s$value, s$lo, s$hi)
    }
    for (a in arms) sig(a)
    if (all(c("G3", "F1b-m") %in% arms)) sig("G3", "F1b-m")
    # error at frequent karyotypes: G3 and F1b-m paired on the units where both have a value; K0 and N alone
    if (all(c("G3", "F1b-m") %in% arms)) {
      j <- um_units(W, c("G3", "F1b-m"), rate); j <- j[is.finite(W$A[["G3"]]$per_major[j]) & is.finite(W$A[["F1b-m"]]$per_major[j])]
      for (p in list(c("G3", "F1b-m"), c("F1b-m", "G3"))) {
        v <- if (length(j)) um_per_base_median(W$A[[p[1L]]]$per_major[j], as.character(W$u$base[j])) else NA_real_
        add(set, rate, "all", "all", "error_frequent", p[1L], p[2L], length(j), length(unique(W$u$base[j])), v, NA_real_, NA_real_)
      }
    }
    for (a in setdiff(arms, c("G3", "F1b-m"))) {
      j <- um_units(W, a, rate); j <- j[is.finite(W$A[[a]]$per_major[j])]
      v <- if (length(j)) um_per_base_median(W$A[[a]]$per_major[j], as.character(W$u$base[j])) else NA_real_
      add(set, rate, "all", "all", "error_frequent", a, "-", length(j), length(unique(W$u$base[j])), v, NA_real_, NA_real_)
    }
  }
  um_bind(out)
}
um_log_score <- function(truth_on_U, q, S, truth_out, eps = 0.01) {
  total <- sum(truth_on_U) + truth_out
  if (is.null(q) || !length(q) || !(total > 0) || !(sum(q[is.finite(q)]) > 0) || S < 1) return(NA_real_)
  q <- q[is.finite(q)]
  p <- unname(q[match(names(truth_on_U), names(q))]) / sum(q); p[is.na(p)] <- 0
  (sum(as.numeric(truth_on_U) * log((1 - eps) * p + eps / S)) + truth_out * log(eps / S)) / total
}
um_day_score <- function(rec, target, h) {
  h <- as.character(h)
  if (is.null(rec) || is.null(target)) return(NA_real_)
  th <- target$horizons[[h]]
  if (is.null(th) || !isTRUE(th$scored_forecast) || h %in% as.character(target$unscored_horizons)) return(NA_real_)
  if (!identical(unname(rec$status[h]), "ok")) return(NA_real_)
  um_log_score(th$truth_on_U, rec$q[[h]], th$S_size, th$truth_out_cells)
}

# ---- verdict (spec part 5) ------------------------------------------------------------------------------------------------------
um_verdict <- function(map, guard, fc) {
  p1 <- map[map$point == 1, , drop = FALSE]; p2 <- map[map$point == 2, , drop = FALSE]
  g <- guard[guard$role == "rule", , drop = FALSE]; f <- fc[fc$role == "rule", , drop = FALSE]
  tag <- function(x, cols) if (nrow(x)) do.call(paste, c(x[cols], sep = " ")) else character(0)
  broken <- c(tag(p2[p2$state == "rises", ], c("fault", "set", "rate")), tag(g[g$state == "broken", ], c("id", "measure", "set")),
              tag(f[f$state == "broken", ], c("kind", "set", "rate")))
  unread <- c(tag(p2[p2$state == "cannot be read", ], c("fault", "set", "rate")), tag(g[g$state == "cannot be read", ], c("id", "measure", "set")),
              tag(f[f$state == "cannot be read", ], c("kind", "set", "rate")))
  falls <- tag(p1[p1$state == "falls", ], c("fault", "set", "rate"))
  v <- if (length(broken)) "does not pass" else if (!length(falls)) "does not pass" else if (length(unread)) "not decided" else "passes on development data"
  list(verdict = v, broken = broken, unread = unread, falls = falls)
}
um_verdict_table <- function(V) {
  x <- rbind(um_row(item = "verdict", value = V$verdict),
             if (length(V$broken)) um_row(item = "broken", value = V$broken), if (length(V$unread)) um_row(item = "cannot be read", value = V$unread),
             if (length(V$falls)) um_row(item = "falls", value = V$falls))
  cbind(order = seq_len(nrow(x)), x)
}

# ---- comparison -------------------------------------------------------------------------------------------------------------------
UM_KEYS <- list(m2_map = c("point", "fault", "set", "rate"), m2_map_by = c("fault", "set", "rate", "by", "level"), m2_changes = c("fault", "set", "rate"),
                m2_guardrails = c("id", "set", "rate", "bound", "distance"), m2_fc = c("kind", "set", "rate", "arm", "ref"),
                m2_fc_by = c("set", "rate", "by", "level", "measure", "arm", "ref"), m2_verdict = "item")
UM_TOL <- list(m2_map = c(1e-9, 1e-9), m2_map_by = c(1e-9, 1e-9), m2_changes = c(1e-9, 1e-9), m2_guardrails = c(1e-9, 1e-9),
               m2_fc = c(1e-12, 1e-9), m2_fc_by = c(1e-12, 1e-9), m2_verdict = c(0, 0))
UM_ENDS <- c("lo", "hi", "g_lo", "g_hi", "med_lo", "med_hi")
um_norm_key <- function(table, col, x, id = NULL) {
  x <- trimws(as.character(x)); x[is.na(x) | x == "NA"] <- ""
  if (col %in% c("arm", "ref")) x <- um_nosuffix(x)
  if (col == "bound") x <- sprintf("%.6g", suppressWarnings(as.numeric(x)))
  if (col == "distance") x <- ifelse(id %in% c("N-c", "N-d"), "", x)
  x
}
um_keys_of <- function(table, d) {
  if (!nrow(d)) return(character(0))
  do.call(paste, c(lapply(UM_KEYS[[table]], function(k) um_norm_key(table, k, d[[k]], d$id)), sep = "|"))
}
um_num_of <- function(x) suppressWarnings(as.numeric(ifelse(is.na(x) | x == "", "NA", x)))
# mine, theirs: character tables. Returns counts and the largest difference; no value.
um_compare_table <- function(name, mine, theirs) {
  if (name == "m2_verdict") { mine <- mine[mine$item == "verdict", , drop = FALSE]; theirs <- theirs[theirs$item == "verdict", , drop = FALSE] }
  res <- um_row(table = name, rows = 0L, differ = 0L, largest = 0, only_theirs = 0L, only_mine = 0L, only_mine_beside = 0L, columns_missing = 0L, duplicated = 0L)
  if (!all(UM_KEYS[[name]] %in% names(theirs))) { res$columns_missing <- sum(!UM_KEYS[[name]] %in% names(theirs)); res$only_theirs <- nrow(theirs); return(res) }
  a <- um_keys_of(name, mine); b <- um_keys_of(name, theirs)
  res$duplicated <- sum(duplicated(a)) + sum(duplicated(b))
  res$only_theirs <- sum(!b %in% a)
  beside <- switch(name, m2_map_by = rep(TRUE, nrow(mine)), m2_fc_by = rep(TRUE, nrow(mine)), m2_fc = mine$role %in% "beside", rep(FALSE, nrow(mine)))
  res$only_mine <- sum(!a %in% b & !beside); res$only_mine_beside <- sum(!a %in% b & beside)
  i <- which(a %in% b); j <- match(a[i], b); res$rows <- length(i)
  text_skip <- c(UM_KEYS[[name]], "order", "measure", "distance")
  if (name == "m2_fc_by") text_skip <- setdiff(text_skip, "measure")
  cols <- setdiff(names(mine), text_skip)
  res$columns_missing <- sum(!cols %in% names(theirs))
  bad <- rep(FALSE, length(i))
  for (cn in intersect(cols, names(theirs))) {
    x <- mine[[cn]][i]; y <- theirs[[cn]][j]
    x[x %in% ""] <- NA; y[y %in% ""] <- NA
    # not compared: the state of control rows of m2_fc (no rule), the word of selection-signal rows of m2_fc_by
    skip <- if (name == "m2_fc" && cn == "state") mine$role[i] %in% "beside" else
      if (name == "m2_fc_by" && cn == "word") mine$measure[i] %in% "selection_signal" else rep(FALSE, length(i))
    x[skip] <- NA; y[skip] <- NA
    num <- all(is.na(x) | !is.na(um_num_of(x))) && all(is.na(y) | !is.na(um_num_of(y)))
    if (num) {
      x <- um_num_of(x); y <- um_num_of(y)
      d <- ifelse(is.na(x) & is.na(y), 0, ifelse(is.na(x) | is.na(y), Inf, ifelse(x == y, 0, abs(x - y))))
      if (length(d)) res$largest <- max(res$largest, d)
      bad <- bad | d > UM_TOL[[name]][if (cn %in% UM_ENDS) 2L else 1L]
    } else {
      x <- sub(", size open$", "", x); y <- sub(", size open$", "", y)
      bad <- bad | !((is.na(x) & is.na(y)) | (!is.na(x) & !is.na(y) & x == y))
    }
  }
  res$differ <- sum(bad)
  res
}
um_agrees <- function(r) sum(r$differ, r$only_theirs, r$only_mine, r$columns_missing, r$duplicated) == 0
# counts and changes of the map records against mine: rows, rows that differ, largest count difference
um_compare_counts <- function(mine, theirs, keys, cols) {
  all <- um_radix(c(do.call(paste, c(mine[keys], sep = "|")), do.call(paste, c(theirs[keys], sep = "|"))))
  get <- function(d) {
    m <- match(all, do.call(paste, c(d[keys], sep = "|")))
    v <- as.matrix(d[, cols, drop = FALSE])[m, , drop = FALSE]; v[is.na(v)] <- 0
    v
  }
  d <- abs(get(mine) - get(theirs))
  um_row(rows = length(all), differ = sum(rowSums(d) > 0), largest = if (length(d)) max(d) else 0)
}

# ---- set-up, labels, gate ----------------------------------------------------------------------------------------------------------
um_setup <- function(study, guard = TRUE) {
  suppressPackageStartupMessages(library(digest))
  if (guard) source(file.path(study, "R", "kn_boot_guard.R"), local = FALSE)
  for (f in UM$libs) sys.source(file.path(study, f), envir = globalenv())
  if (guard) { kl2g_guard(study); kn_split_guard_start(); if (!isTRUE(kn_split_guard_active())) um_stop("the split guard is not active") }
  invisible(TRUE)
}
um_gate <- function(study, label) {
  if (!grepl("^ua_s3m2_[0-9]{8}$", label)) um_stop("refused: not a label of this module")
  if (label %in% UM$labels_old) um_stop("refused: an old label of this module, never scored")
  if (label == UM$label_test) return(invisible("test"))
  f <- file.path(study, "log", "gate_ua_m2_open_Ver2.txt")
  if (!file.exists(f)) um_stop("refused: log/gate_ua_m2_open_Ver2.txt is missing")
  l <- readLines(f, warn = FALSE)
  if (!length(l) || trimws(l[1L]) != "PASS" || !any(grepl(label, l, fixed = TRUE))) um_stop("refused: the opening gate does not name this label")
  invisible("main")
}
um_root <- function(study, label) file.path(study, "results_hpc", "ua", label)

# ---- the fit domain: the pinned package (stage 1 part 6) -----------------------------------------------------------------------
um_pkg_load <- function() {
  if (!requireNamespace("karst", quietly = TRUE)) um_stop("karst is not installed under R_LIBS")
  invisible(loadNamespace("karst"))
}
# the arguments of the fit: share 0.01, count 3, at most 5,000 states, copy numbers 1 to the largest observed + 1
um_pkg <- function() {
  ns <- asNamespace("karst")
  f <- formals(karst::fit_sparse_joint)
  got <- c(eval(f$major_frequency), eval(f$major_count), eval(f$max_states), eval(f$min_cn))
  if (!isTRUE(all(got == c(0.01, 3, 5000, 1)))) um_stop("the package's defaults of the domain arguments are others")
  list(build_id = kn_e2_build_id("karst"), domain = function(counts, dt) {
    data <- karst::prepare_karst_data(counts, dt = dt)
    max_cn <- max(ns$parse_karyotypes(rownames(data$counts))) + 1L
    d <- ns$sparse_joint_domain(data$counts, 0.01, 3, 5000, 1L, as.integer(max_cn), NULL)
    list(labels = d$labels, n_major = d$n_major, dropped = d$dropped)
  })
}
# one data set: NULL unless both U0 records are ok
um_majors_one <- function(study, row, pkg) {
  files <- um_fit_files(study, row)
  recs <- lapply(files[c("U0_oracle", "U0_default")], function(f) um_completed(f)$rec)
  if (!all(vapply(recs, um_fit_state, "", form = "U0") == "ok")) return(NULL)
  ds <- kl2g_read_counts(row$data_root, study, row$generator, row$dataset_id)
  d <- pkg$domain(ds$counts, um_interval_of(row$design_id))
  n <- as.integer(d$n_major)
  if (length(n) != 1L || is.na(n) || n < 1L) um_stop("the package gives no major: ", row$dataset_id)
  majors <- as.character(d$labels[seq_len(n)])
  for (a in names(recs)) {
    r <- recs[[a]]; dom <- as.character(unlist(r$domain))
    if (!identical(as.character(r$extra$build$build_id), pkg$build_id)) um_stop("the karst library of R_LIBS is not the build of the stored fit: ", row$dataset_id, " ", a)
    if (!setequal(d$labels, dom)) um_stop(sprintf("%s %s: the domain of the package differs from the record's (%d and %d states)", row$dataset_id, a, length(d$labels), length(dom)))
    stored <- l2d_get(l2d_get(l2d_get(r, "state"), "fit"), "dropped")
    if (!is.null(stored) && !setequal(as.character(stored), as.character(d$dropped))) um_stop("the dropped karyotypes of the stored fit differ: ", row$dataset_id)
    if (!setequal(utils::head(dom, n), majors)) um_stop("the first labels of the record's domain are not the majors: ", row$dataset_id)
  }
  um_row(dataset_id = row$dataset_id, pop = row$pop, n_major = n, data_sha = ds$sha, build_id = pkg$build_id)
}
um_majors_file <- function(root, chunk, of, pop) file.path(root, "second", "majors", sprintf("chunk_%d_of_%d_%s.rds", chunk, of, pop))
um_chunk_rows <- function(tab, chunk, of) {
  if (!(chunk >= 1L && chunk <= of)) um_stop("--chunk K --of N needs 1 <= K <= N")
  tab[((seq_len(nrow(tab)) - 1L) %% of) + 1L == chunk, , drop = FALSE]
}
um_part_majors <- function(study, label, pop, chunk, of, pkg) {
  root <- um_root(study, label)
  if (!pop %in% c("own", "cpl")) um_stop("--pop own|cpl")
  f <- um_majors_file(root, chunk, of, pop)
  # written whole or not at all (um_save), so a file of an earlier try of this chunk is kept; the map part checks it against the records
  if (file.exists(f)) { cat("majors file exists, kept\n"); return(invisible(0L)) }
  mine <- um_chunk_rows(um_map_table(root), chunk, of)
  mine <- mine[mine$pop == pop, , drop = FALSE]
  res <- um_bind(lapply(seq_len(nrow(mine)), function(i) um_majors_one(study, mine[i, , drop = FALSE], pkg)))
  um_save(list(majors = res, pop = pop, chunk = chunk, of = of, build_id = pkg$build_id), f)
  cat(sprintf("majors chunk %d of %d, %s: %d data sets\n", chunk, of, pop, if (is.null(res)) 0L else nrow(res)))
}

um_map_table <- function(root) um_bind(lapply(c("own", "cpl"), function(p) {
  t <- kl2g_read_table(file.path(root, "tables", paste0("tasks_ua_m2_map_", p, ".tsv")))
  t$pop <- p
  t[, c("pop", "dataset_id", "rate_id", "base_seed", "condition_id", "design_id", "generator", "set", "group", "level", "event",
        "fit_oracle", "fit_default", "fit_root", "truth_root", "data_root"), drop = FALSE]
}))
um_u3_file <- function(study, pop, rate_id, dataset_id, arm)
  kn_run2_out_file(file.path(study, UM$u3_root[[pop]]), list(kind = "fit", method = "karst", rate_id = rate_id, row_id = paste0(dataset_id, "__fit__karst__", arm, "__L2d-U3")))
um_fit_files <- function(study, row) {
  u0 <- function(id) kn_run2_out_file(kl2g_abs(row$fit_root, study), list(kind = "fit", method = "karst", rate_id = row$rate_id, row_id = id))
  c(U0_oracle = u0(row$fit_oracle), U0_default = u0(row$fit_default),
    U3_oracle = um_u3_file(study, row$pop, row$rate_id, row$dataset_id, "oracle"),
    U3_default = um_u3_file(study, row$pop, row$rate_id, row$dataset_id, "default"))
}
um_truth_of <- function(study, row) {
  r <- um_completed(file.path(kl2g_abs(row$truth_root, study), "truths", "truth", row$rate_id, paste0(row$dataset_id, "__truth.rds")))
  if (is.null(r)) return(NULL)
  t <- r$rec
  if (!is.null(t$status) && !identical(as.character(t$status), "ok")) return(NULL)
  T_ <- if (!is.null(t$truth$nodes)) t$truth else t
  if (is.null(T_$nodes)) return(NULL)
  if (is.null(T_$summary)) T_$summary <- t$summary
  T_
}
um_cell_invalid <- function(row, cells) {
  k <- cells$measure == "fit" & cells$condition_id == row$condition_id & cells$design_id == row$design_id & cells$generator == row$generator &
    cells$rate_set == if (row$rate_id == "r1") "r1 control" else "main"
  if (sum(k) != 1L) um_stop("truth_cells.tsv: not one row for a data set")
  cells$label[k] == UM$invalid_label
}
um_map_one <- function(study, row, cells, majors = NULL) {
  files <- um_fit_files(study, row)
  read <- lapply(files, um_completed)
  recs <- lapply(read, function(z) z$rec)
  for (n in names(recs)) if (!is.null(recs[[n]]$dataset_id) && !identical(as.character(recs[[n]]$dataset_id), row$dataset_id)) um_stop("a fit record holds another data set")
  state <- vapply(um_forms, function(n) um_fit_state(recs[[n]], sub("_.*", "", n)), "")
  truth <- um_truth_of(study, row)
  valid <- !is.null(truth) && isTRUE(truth$truth_valid)
  if (valid && row$pop == "own") valid <- !um_cell_invalid(row, cells)
  status <- if (is.null(truth)) "truth_error" else if (!valid) "truth_invalid" else "ok"
  four <- status == "ok" && all(state == "ok")      # the record's meaning: valid truth and four ok fits
  tried <- row$pop == "cpl" || (status == "ok" && all(state[c("U0_oracle", "U0_default")] == "ok"))
  if (tried && any(state == "missing")) um_stop("a fit record is missing on a data set on which both forms were tried: ", row$dataset_id)
  meta <- um_row(dataset_id = row$dataset_id, pop = row$pop, set = row$set, base = as.character(row$base_seed), rate_id = row$rate_id,
                 interval = um_interval_of(row$design_id), group = as.character(row$group), level = as.character(row$level),
                 status = status, four = four, tried = tried)
  health <- um_bind(lapply(um_forms, function(n) cbind(um_row(dataset_id = row$dataset_id, set = row$set, base = as.character(row$base_seed),
                    arm = sub(".*_", "", n), form = sub("_.*", "", n)), um_health_row(recs[[n]], state[[n]]))))
  shas <- um_bind(lapply(um_forms, function(n) if (is.null(read[[n]])) NULL else um_row(dataset_id = row$dataset_id, what = paste0("fit_", n), sha256 = read[[n]]$sha)))
  res <- list(meta = meta, health = health, shas = shas, counts = NULL, changes = NULL, left = NULL)
  if (status == "ok" && four) {
    dom <- lapply(recs, function(r) as.character(unlist(r$domain)))
    theta <- as.numeric(truth$summary$theta)
    if (length(theta) != 1L || !is.finite(theta)) um_stop("the truth object has no threshold: ", row$dataset_id)
    mj <- majors[majors$dataset_id %in% row$dataset_id, , drop = FALSE]
    if (is.null(mj) || nrow(mj) != 1L) um_stop("no majors of the package for a data set: ", row$dataset_id)
    m <- um_map_dataset(row$dataset_id, truth, dom$U0_oracle, lapply(recs, l2d_pred_vec), theta, mj$n_major)
    res$counts <- m$counts; res$changes <- m$changes
    res$left <- um_row(dataset_id = row$dataset_id, n_left_out = m$n_left_out, n_units = m$n_units,
                       domain_differs = !all(vapply(dom, identical, NA, dom$U0_oracle)),
                       majors_differ = m$majors_check != "equal")
  }
  res
}
# where ua_m2_inputs.tsv names a U3 fit record of a data set, it must be the file this program reads, with that sha256
um_check_u3_paths <- function(study, root, tab) {
  f <- file.path(root, "tables", "ua_m2_inputs.tsv")
  if (!file.exists(f)) return(invisible(0L))
  inp <- kl2g_read_plain(f)
  inp <- inp[inp$role %in% c("g3_fit_true", "g3_fit_default") & inp$dataset_id %in% tab$dataset_id, , drop = FALSE]
  for (k in seq_len(nrow(inp))) {
    row <- tab[tab$dataset_id == inp$dataset_id[k], , drop = FALSE]
    mine <- um_u3_file(study, row$pop, row$rate_id, row$dataset_id, if (inp$role[k] == "g3_fit_true") "oracle" else "default")
    theirs <- if (grepl("^/", inp$file[k])) inp$file[k] else file.path(study, inp$file[k])
    if (!identical(normalizePath(mine, mustWork = FALSE), normalizePath(theirs, mustWork = FALSE))) um_stop("another U3 fit file than in ua_m2_inputs.tsv: ", row$dataset_id)
    if (file.exists(mine) && !identical(kn_run2_sha256(mine), inp$sha256[k])) um_stop("a U3 fit record differs from ua_m2_inputs.tsv: ", row$dataset_id)
  }
  cat(sprintf("U3 fit records checked against ua_m2_inputs.tsv: %d\n", nrow(inp)))
  invisible(nrow(inp))
}
um_part_map <- function(study, label, chunk, of) {
  root <- um_root(study, label)
  tab <- um_map_table(root)
  if (anyDuplicated(tab$dataset_id)) um_stop("the map tables give a data set twice")
  mine <- um_chunk_rows(tab, chunk, of)
  majors <- um_bind(lapply(c("own", "cpl"), function(p) {
    g <- um_majors_file(root, chunk, of, p)
    if (!file.exists(g)) um_stop("the majors part of this chunk is missing (", p, "): run `majors` first")
    readRDS(g)$majors
  }))
  if (!all(tab$set %in% UM$sets)) um_stop("a set name of the map tables is unknown")
  um_check_u3_paths(study, root, mine)
  cells <- kl2g_read_plain(file.path(study, UM$cells_map))
  f <- file.path(root, "second", "map", sprintf("chunk_%d_of_%d.rds", chunk, of))
  if (file.exists(f)) um_stop("refused: ", f, " exists")
  res <- lapply(seq_len(nrow(mine)), function(i) um_map_one(study, mine[i, , drop = FALSE], cells, majors))
  out <- lapply(stats::setNames(nm = c("meta", "health", "shas", "counts", "changes", "left")), function(n) um_bind(lapply(res, `[[`, n)))
  out$chunk <- chunk; out$of <- of
  um_save(out, f)
  cat(sprintf("map chunk %d of %d: %d data sets, %d with valid truth and four fits; majors of the package and of the node rule differ in %d\n", chunk, of, nrow(mine), sum(out$meta$status == "ok" & out$meta$four), sum(out$left$majors_differ)))
}
um_map_chunks <- function(root) {
  fs <- list.files(file.path(root, "second", "map"), pattern = "^chunk_[0-9]+_of_[0-9]+\\.rds$", full.names = TRUE)
  if (!length(fs)) um_stop("no map chunk")
  of <- unique(sub(".*_of_([0-9]+)\\.rds$", "\\1", fs))
  if (length(of) != 1L || length(fs) != as.integer(of)) um_stop("the map chunks are not complete")
  ch <- lapply(fs, readRDS)
  lapply(stats::setNames(nm = c("meta", "health", "shas", "counts", "changes", "left")), function(n) um_bind(lapply(ch, `[[`, n)))
}
um_map_records <- function(root) {
  fs <- unlist(lapply(c("own", "cpl"), function(p) list.files(file.path(root, "map_units_u1", p), pattern = "^task_[0-9]+\\.rds$", full.names = TRUE)))
  if (!length(fs)) um_stop("no map record")
  recs <- lapply(fs, function(f) { r <- um_completed(f); if (is.null(r)) um_stop("a map record is not completed: ", basename(f)); r$rec })
  lapply(stats::setNames(nm = c("meta", "counts", "changes", "dscores", "inputs")), function(n) um_bind(lapply(recs, function(r) as.data.frame(r[[n]], stringsAsFactors = FALSE))))
}

# ---- forecast files ---------------------------------------------------------------------------------------------------------------
um_unit_table <- function(root, rate) {
  t <- kl2g_read_table(file.path(root, "tables", paste0("tasks_ua_s2a2_units", if (rate == "default") "_default" else "", ".tsv")))
  if (anyDuplicated(t$dataset_id)) um_stop("the unit table gives a data set twice")
  if (!all(t$pilot_set %in% UM$sets)) um_stop("a set name of the unit table is unknown")
  if (!all(t$ua_half %in% c("pilot", "heldout"))) um_stop("an unknown half in the unit table")
  t
}
um_fc_meta <- function(t) um_row(dataset_id = t$dataset_id, set = t$pilot_set, base = as.character(t$base_seed), rate_id = t$rate_id,
                                 group = as.character(t$group), level = as.character(t$level), event = as.character(t$event), half = as.character(t$ua_half))
um_unit_records <- function(root, rate, ids) {
  dir <- file.path(root, if (rate == "true") "units_u1" else "units_u1_default")
  fs <- list.files(dir, pattern = "units\\.rds$", recursive = TRUE, full.names = TRUE)
  if (!length(fs)) um_stop("no unit record in ", dir)
  recs <- lapply(fs, function(f) { r <- um_completed(f); if (is.null(r)) um_stop("a unit record is not completed: ", basename(f)); r$rec })
  names(recs) <- vapply(recs, function(r) as.character(r$dataset_id), "")
  if (anyDuplicated(names(recs)) || !setequal(names(recs), ids)) um_stop("the unit records and the unit table name other data sets")
  recs
}
um_part_units <- function(study, label) {
  root <- um_root(study, label)
  stored <- kl2g_read_plain(file.path(root, "tables", "ua_m2_stored.tsv"))
  tt <- um_unit_table(root, "true")
  pick <- um_layer_pick(tt$dataset_id, tt$pilot_set)
  out <- file.path(root, "second", "layer_fc.tsv")
  if (file.exists(out)) um_stop("refused: ", out, " exists")
  acc <- list()
  for (rate in c("true", "default")) {
    tab <- if (rate == "true") tt else um_unit_table(root, rate)
    recs <- um_unit_records(root, rate, tab$dataset_id)
    sfx <- if (rate == "default") "__default" else ""
    for (d in pick) {
      row <- tab[tab$dataset_id == d, , drop = FALSE]
      tr <- tt[tt$dataset_id == d, , drop = FALSE]
      target <- um_completed_or_plain(file.path(kl2g_abs(tr$target_root, study), "forecasts", "ref_true_landscape", tr$rate_id, paste0(d, "__fc_targets.rds")))
      g3f <- file.path(root, if (rate == "true") "forecasts" else file.path("forecasts_default", "default"), "G3", row$rate_id, paste0(d, "__fc__ua__G3__abm5", sfx, ".rds"))
      s <- stored[stored$dataset_id == d & stored$ua_fit == rate & stored$kind == "fc", , drop = FALSE]
      if (nrow(s) != 1L) um_stop("ua_m2_stored.tsv: not one forecast row for a data set")
      fm <- um_completed(if (grepl("^/", s$file)) s$file else file.path(study, s$file))
      if (is.null(fm) || !identical(fm$sha, s$sha256)) um_stop("a stored forecast record is missing or differs from the table")
      g3 <- um_completed(g3f)
      mem <- as.data.frame(recs[[d]]$members, stringsAsFactors = FALSE)
      for (arm in c("G3", "F1b-m")) {
        rec <- if (arm == "G3") g3$rec else fm$rec
        if (!is.null(rec$dataset_id) && !identical(as.character(rec$dataset_id), d)) um_stop("a forecast record holds another data set")
        m <- mem[um_nosuffix(as.character(mem$arm)) == arm & mem$engine == "abm5", , drop = FALSE]
        theirs <- m$log_score[match(UM$days, m$horizon)]
        mine <- vapply(UM$days, function(h) um_day_score(rec, target, h), 0)
        one <- is.na(mine) != is.na(theirs); both <- !is.na(mine) & !is.na(theirs)
        diff <- abs(mine[both] - theirs[both])
        acc[[length(acc) + 1L]] <- um_row(set = row$pilot_set, rate = rate, arm = arm, n = 3L, n_one_side = sum(one), n_over = sum(diff > 1e-12), largest = max(0, diff))
      }
    }
  }
  x <- um_bind(acc)
  s <- um_bind(lapply(split(x, paste(x$set, x$rate, x$arm)), function(z) um_row(set = z$set[1L], rate = z$rate[1L], arm = z$arm[1L], n = sum(z$n),
                      n_one_side = sum(z$n_one_side), n_over = sum(z$n_over), largest = max(z$largest))))
  um_write(s, out)
  cat(sprintf("forecast layer: data sets %d; values %d; over 1e-12 %d; one side only %d\n", length(pick), sum(s$n), sum(s$n_over), sum(s$n_one_side)))
}
um_completed_or_plain <- function(f) {
  if (!file.exists(f)) return(NULL)
  r <- if (file.exists(paste0(f, ".run.tsv"))) um_completed(f)$rec else NULL
  if (is.null(r)) readRDS(f) else r
}

um_part_tables <- function(study, label) {
  root <- um_root(study, label); out <- file.path(root, "second")
  have <- list.files(out, pattern = "^m2_.*\\.tsv$")
  if (length(have)) um_stop("refused: tables are there already in ", out)
  C <- um_map_chunks(root)
  tab <- um_map_table(root)
  if (!setequal(C$meta$dataset_id, tab$dataset_id) || anyDuplicated(C$meta$dataset_id)) um_stop("the map chunks do not hold the data sets of the map tables")
  R <- um_map_records(root)
  counts <- C$counts; meta <- C$meta
  health <- C$health[C$health$dataset_id %in% meta$dataset_id[meta$tried], , drop = FALSE]
  map <- um_m2_map(counts, meta); by <- um_m2_map_by(counts, meta); ch <- um_m2_changes(C$changes, meta)
  guard <- um_m2_guardrails(R$dscores, health)
  # forecast
  cf <- file.path(study, UM$cells_fc)
  if (!identical(kn_run2_sha256(cf), UM$cells_fc_sha)) um_stop("the cells file differs from its frozen sha256")
  cells <- um_cells_index(kl2g_read_plain(cf))
  Ws <- lapply(stats::setNames(nm = c("true", "default")), function(rate) {
    t <- um_unit_table(root, rate); m <- um_fc_meta(t)
    recs <- um_unit_records(root, rate, t$dataset_id)
    long <- um_bind(lapply(recs, um_unit_members, cells = cells))
    lapply(stats::setNames(nm = UM$sets), function(s) um_wide(long, m, s))
  })
  fc <- um_m2_fc(Ws); fcby <- um_m2_fc_by(Ws)
  V <- um_verdict(map, guard, fc)
  # the measures of 60 data sets from fit record and truth object
  el <- meta[meta$status == "ok", , drop = FALSE]
  pick <- um_layer_pick(el$dataset_id, el$set)
  cellsm <- kl2g_read_plain(file.path(study, UM$cells_map))
  layer <- um_bind(lapply(pick, function(d) {
    row <- tab[tab$dataset_id == d, , drop = FALSE]
    truth <- um_truth_of(study, row); files <- um_fit_files(study, row)
    um_bind(lapply(um_forms, function(n) {
      r <- um_completed(files[[n]])
      if (is.null(r) || um_fit_state(r$rec, sub("_.*", "", n)) != "ok") return(NULL)
      cbind(um_row(dataset_id = d, arm = sub(".*_", "", n), form = sub("_.*", "", n)), um_measures(truth, r$rec$prediction))
    }))
  }))
  um_save(layer, file.path(out, "layer_measures.rds"))
  for (n in c("map", "by", "ch", "guard", "fc", "fcby")) {
    name <- c(map = "m2_map", by = "m2_map_by", ch = "m2_changes", guard = "m2_guardrails", fc = "m2_fc", fcby = "m2_fc_by")[[n]]
    um_write(get(n), file.path(out, paste0(name, ".tsv")))
  }
  um_write(um_verdict_table(V), file.path(out, "m2_verdict.tsv"))
  cat(sprintf("tables written; rows: map %d, map_by %d, changes %d, guardrails %d, fc %d, fc_by %d; measures of %d data sets\n",
              nrow(map), nrow(by), nrow(ch), nrow(guard), nrow(fc), nrow(fcby), length(pick)))
}
um_part_compare <- function(study, label) {
  root <- um_root(study, label); out <- file.path(root, "second"); score <- file.path(root, "score_m2")
  if (!all(file.exists(file.path(score, c("m2_manifest.tsv", "m2_verdict.tsv"))))) um_stop("refused: score_m2/ is not finished")
  res <- um_bind(lapply(names(UM_KEYS), function(n) {
    f <- file.path(score, paste0(n, ".tsv")); g <- file.path(out, paste0(n, ".tsv"))
    if (!file.exists(f)) um_stop("the scorer's table is missing: ", n)
    um_compare_table(n, um_tsv(g), um_tsv(f))
  }))
  um_write(res, file.path(out, "compare.tsv"))
  print(res, row.names = FALSE)
  # the keys (no value) of the rows that stand on one side only
  one <- um_bind(lapply(names(UM_KEYS), function(n) {
    a <- um_keys_of(n, um_tsv(file.path(out, paste0(n, ".tsv")))); b <- um_keys_of(n, um_tsv(file.path(score, paste0(n, ".tsv"))))
    if (n == "m2_verdict") { a <- a[a == "verdict"]; b <- b[b == "verdict"] }
    rbind(if (any(!a %in% b)) um_row(table = n, side = "only mine", key = a[!a %in% b]), if (any(!b %in% a)) um_row(table = n, side = "only theirs", key = b[!b %in% a]))
  }))
  if (!is.null(one)) um_write(one, file.path(out, "compare_keys.tsv"))
  # map records against my counts
  C <- um_map_chunks(root); R <- um_map_records(root)
  their <- R$counts[R$counts$rule == "four" & R$counts$nodes == "study", , drop = FALSE]
  ck <- um_compare_counts(C$counts, their, c("dataset_id", "arm", "form", "cell"), UM$count_cols)
  chk <- um_compare_counts(C$changes, R$changes, c("dataset_id", "arm", "fault"), c("n_elig", "n_default", "n_new_form", "n_repaired", "n_new"))
  i <- match(C$meta$dataset_id, R$meta$dataset_id)
  meta_bad <- sum(is.na(i)) + sum(C$meta$status[!is.na(i)] != R$meta$status[i[!is.na(i)]]) + sum(C$meta$four[!is.na(i)] != (R$meta$four[i[!is.na(i)]] %in% TRUE))
  s <- R$inputs[R$inputs$what %in% paste0("fit_", um_forms), , drop = FALSE]
  j <- match(paste(C$shas$dataset_id, C$shas$what), paste(s$dataset_id, s$what))
  sha_bad <- sum(C$shas$sha256[!is.na(j)] != s$sha256[j[!is.na(j)]]); sha_n <- sum(!is.na(j))
  # measures of the layer
  L <- readRDS(file.path(out, "layer_measures.rds"))
  k <- match(paste(L$dataset_id, L$arm, L$form), paste(R$dscores$dataset_id, R$dscores$arm, R$dscores$form))
  cols <- setdiff(names(L), c("dataset_id", "arm", "form"))
  m_bad <- sum(is.na(k)); m_n <- 0L; m_max <- 0
  for (cn in cols) {
    x <- as.numeric(L[[cn]][!is.na(k)]); y <- as.numeric(R$dscores[[cn]][k[!is.na(k)]])
    d <- ifelse(is.na(x) & is.na(y), 0, ifelse(is.na(x) | is.na(y), Inf, ifelse(x == y, 0, abs(x - y))))
    m_n <- m_n + length(d); m_bad <- m_bad + sum(d > 1e-9); if (length(d)) m_max <- max(m_max, d)
  }
  fcl <- um_tsv(file.path(out, "layer_fc.tsv"))
  fc_bad <- sum(as.numeric(fcl$n_over), as.numeric(fcl$n_one_side))
  extra <- um_row(check = c("counts of the map records", "changes of the map records", "meta status and four", "fit record sha256",
                            "measures of the layer", "forecast scores of the layer", "domain differs between the four records (data sets)",
                            "majors of the package and of the node rule differ (data sets)"),
                  rows = c(ck$rows, chk$rows, nrow(C$meta), sha_n, m_n, sum(as.numeric(fcl$n)), nrow(C$left), nrow(C$left)),
                  differ = c(ck$differ, chk$differ, meta_bad, sha_bad, m_bad, fc_bad, sum(C$left$domain_differs), sum(C$left$majors_differ)),
                  largest = c(ck$largest, chk$largest, NA, NA, m_max, max(as.numeric(fcl$largest)), NA, NA))
  um_write(extra, file.path(out, "compare_records.tsv"))
  print(extra, row.names = FALSE)
  ok <- um_agrees(res) && sum(extra$differ[1:6]) == 0
  cat(if (ok) "agrees\n" else "does not agree\n")
}

um_main <- function(args) {
  what <- args[1L]
  opt <- list(label = NA_character_, chunk = "1", of = "1", pop = NA_character_)
  i <- 2L
  while (i <= length(args)) {
    n <- sub("^--", "", args[i])
    if (!n %in% names(opt) || i == length(args)) um_stop("unknown option ", args[i])
    opt[[n]] <- args[i + 1L]; i <- i + 2L
  }
  if (!isTRUE(what %in% c("majors", "map", "units", "tables", "compare")) || is.na(opt$label)) um_stop("usage: majors|map|units|tables|compare --label L [--pop own|cpl] [--chunk K --of N]")
  study <- normalizePath(getwd())
  um_gate(study, opt$label)
  if (what == "majors") um_pkg_load()      # before the guard starts
  um_setup(study)
  switch(what, majors = um_part_majors(study, opt$label, opt$pop, as.integer(opt$chunk), as.integer(opt$of), um_pkg()), map = um_part_map(study, opt$label, as.integer(opt$chunk), as.integer(opt$of)), units = um_part_units(study, opt$label),
         tables = um_part_tables(study, opt$label), compare = um_part_compare(study, opt$label))
  invisible(TRUE)
}
if (sys.nframe() == 0L) um_main(commandArgs(trailingOnly = TRUE))
