# L2D_C.6bfix (begin; the header of Ver2)
# kn_l2d_cpl_prefit_Ver2.R -- Ver2 of R/kn_l2d_cpl_prefit.R (Ver1 is unchanged, sha256 c279540ccf9dba02aa5c88cf94808ef4e8a374855d6282914d7a875663894d4f), the fix round L2D_C.6bfix of audit L2D_C.6b (log/L2D_C.6b.md).
# Changes: finding 8 (summary takes --qual FILE, the qualification's qual_landscapes.tsv of step C.4, and joins its pi_add_near to prefit_axis.tsv as the column pi_add, so that the scorer's slopes against pi_add are made);
# finding 9 (--gate-after is refused: a gate "after the fits" computed on the pre-fit units was mislabelled; the gate after the fits is the scorer's, on stage 1's unit list after the fits); the stale name of the qualify file in a comment.
# Every changed line is marked `L2D_C.6bfix`; the marks of Ver1 stay.
# L2D_C.6bfix (end)
# kn_l2d_cpl_prefit.R -- the pre-fit unit step of stage C of line L2d: the pre-fit unit list, M3pre, the counts of r3 8.4, the gates "rises" and "spans" (step C.5, code C; L2D_C.5).
# Specification: design/D2d_COUPLING_r2.md (sha256 916a25e4fdc5d314021cfbafb3c8ee597ef00eae6e3fdd2024aa6962d32f7f6d) sections 10 and 11.6 to 11.8, 15.7; Tao at S-C0 (2026-12-20): "spans" bound 0.7,
# "rises" needs at least 5 bases with a slope, a miss of the gate is stop S-C2; PLAN_L2d_AMENDMENT_3_r3.md (sha256 fc19a493724ab69c3fc07dc2a222681824271f3236ca2a4216ac1ecc93fa9416) 8.4, 8.7 (row C.5).
#
# What it does: from the truth object of a data set (its nodes: counts at the two time points, true rates, multipliers) and nothing else (no fit record exists yet) it builds the list of units of stage 1
# (data set, major K, chromosome c) with the rules of stage 1 that need no fit (note 10.1), the true steps of the two sides, the classes of the sides, the levels of the majors, and from them M3pre
# (stage 1's m3_split and m3_slope, note 10.2) and the counts of 10.4. It CALLS stage 1's functions (l2d_skeleton, l2d_levels, l2d_split_levels, l2d_view, l2d_terms, l2d_agg, l2d_base_value,
# l2d_cell_stat of R/kn_l2d_lib_Ver3.R or of its marked copy R/kn_l2d_cpl_lib.R, which differs only in the group labels) and edits none.
#   Rule 2' (note 10.1): the domain is built from the node counts alone by a marked copy of the package's own domain lines (R/sparse-joint.R, karst at db9893c1: one_step_neighbours, sparse_joint_major,
#   sparse_joint_domain; the package exposes them as internal functions, which the study library of the Mac does not hold, so they are copied here as pure R and marked); major_frequency 0.01, major_count 3,
#   max_states 5000, min_cn 1, max_cn = the largest observed copy number + 1 (the defaults of fit_sparse_joint). The majors are stage 1's M_node (kl1e_major_node), never the domain's.
#   Rule 4 (the fit's prediction is finite) is switched off by handing l2d_skeleton() a prediction that is finite at every node, and the fitted steps of the unit table are the true steps, so that
#   stage 1's eligibility rules (in_m4, in_m2) reduce to what the counts and the truth decide (note 10.2: "level of a major from the true steps of its class none units").
#
#   Rscript R/kn_l2d_cpl_prefit_Ver2.R units   --datasets TABLE --truth-root DIR [--truth-layout cpl|run2] [--kind cpl|xw] [--part K --of N] --out DIR   # L2D_C.6bfix
#   Rscript R/kn_l2d_cpl_prefit_Ver2.R summary --out DIR [--of N] [--landscapes TABLE] [--qual TABLE] [--kind cpl|xw]   # L2D_C.6bfix
#     units    One part (data set i of the sorted list goes to part ((i - 1) mod N) + 1): the pre-fit units of each data set of TABLE (a table with a `split` column, read only through the split guard:
#              l2d_cpl_datasets.tsv for stage C; for the cross-check, a stage-2 task table of its data sets), written to <out>/parts/prefit_units_<K>.tsv.gz and prefit_ds_<K>.tsv.
#              --truth-layout cpl: <truth-root>/<generator>/<dataset_id>__truth.rds (step C.4's layout); run2: <truth-root>/truths/truth/<rate_id>/<dataset_id>__truth.rds (stage 2's).
#     summary  Reads the parts (no `split` column in them) and writes prefit_base.tsv, prefit_cell.tsv (M3pre per level, with its interval), prefit_counts.tsv (the counts of 10.4 and the count gate of 11.7),
#              prefit_gate.tsv and prefit_gate.txt (the gates of 11.6; --landscapes names the table that holds each landscape's axis value; --qual names qual_landscapes.tsv, whose pi_add_near becomes the column pi_add of prefit_axis.tsv) and   # L2D_C.6bfix
#              prefit_wavelength_bases.tsv for --kind xw (the bases with a value per wavelength, note 9).
# Setup order of rule 1 (PLAN_Ver5 5): kn_boot_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read.

KL2DP <- list(
  version = "L2d cpl pre-fit step Ver2 (design/D2d_COUPLING_r2.md 916a25e4)",   # L2D_C.6bfix
  note_sha256 = "916a25e4fdc5d314021cfbafb3c8ee597ef00eae6e3fdd2024aa6962d32f7f6d",
  amendment_sha256 = "fc19a493724ab69c3fc07dc2a222681824271f3236ca2a4216ac1ecc93fa9416",
  purpose = "L2d-cpl-prefit",
  levels = c("str", "m0p50", "m0p25", "p0p00", "p0p25"), twin = "hng",
  # the package's defaults of fit_sparse_joint (R/sparse-joint.R lines 994-998): the domain of rule 2'
  pkg = list(major_frequency = 0.01, major_count = 3, max_states = 5000, min_cn = 1L),
  min_bases = 10L, min_units = 200L,                     # 11.7 (r3 8.4): bases meeting the base rule for the sides of Cu, and one-sided units
  base_min_sides = 20L, base_min_ds = 3L,                # the base rule (profile note 4.0)
  rise_min_bases = 5L, base_lt10 = 10L, spans_bound = 0.7, end_min_bases = 5L, slope_min_levels = 3L,   # 11.6 with Tao's rulings at S-C0
  founder_cn = 2L, n_boot = 10000L,
  key_cell = "d1|table|l2d_cpl|prefit|%s|%s", key_cell_after = "d1|table|l2d_cpl|m3|%s|%s",             # 10.2, 15.7
  key_slope = "d1|table|l2d_cpl|gate|m3pre|slope", key_slope_after = "d1|table|l2d_cpl|gate|m3|slope",   # 15.7
  measures = c("m3_split", "m3_slope"),
  wavelengths = c("xw-0p2", "xw-0p4", "bg-G", "xw-1p6")
)

# ---- 1. The domain of rule 2' ---------------------------------------------------------------------------------------------------------------------
# MARKED COPY (pure R) of the package's own lines, R/sparse-joint.R of karst at db9893c1: one_step_neighbours (lines 8-23), sparse_joint_major (35-52) and sparse_joint_domain (64-79). The two compiled
# helpers of the package (parse_karyotypes, format_karyotypes) are the study's km_parse_karyotypes and km_format_karyotypes (the same text labels "2.2.3"). Changes: the names; nothing else.
kn_cpl_one_step <- function(K, min_cn, max_cn) {
  K <- as.matrix(K); n_chr <- ncol(K)
  out <- vector("list", 2L * n_chr)
  for (chr in seq_len(n_chr)) for (direction in c(-1L, 1L)) {
    moved <- K; moved[, chr] <- moved[, chr] + direction
    keep <- moved[, chr] >= min_cn & moved[, chr] <= max_cn
    out[[2L * (chr - 1L) + (direction + 3L) %/% 2L]] <- moved[keep, , drop = FALSE]
  }
  out <- do.call(rbind, out); storage.mode(out) <- "integer"
  out[!duplicated(km_format_karyotypes(out)), , drop = FALSE]
}
kn_cpl_major <- function(counts, major_frequency, major_count = 3, max_states = Inf, min_cn = 1L, max_cn = 8L) {
  share <- do.call(pmax, lapply(seq_len(ncol(counts)), function(k) counts[, k] / sum(counts[, k])))
  total <- rowSums(counts); labels <- rownames(counts)
  eligible <- share >= major_frequency & total >= major_count
  if (!any(eligible)) eligible <- total == max(total)
  tiers <- sort(unique(share[eligible]))
  domain_size <- function(threshold) {
    major <- labels[eligible & share >= threshold]
    length(union(major, km_format_karyotypes(kn_cpl_one_step(km_parse_karyotypes(major), min_cn, max_cn))))
  }
  tier <- 1L
  while (tier < length(tiers) && domain_size(tiers[tier]) > max_states) tier <- tier + 1L
  labels[eligible & share >= tiers[tier]]
}
# `counts`: integer matrix, rows named by karyotype labels, one column per time point (two here). Returns list(labels, n_major, majors, max_cn).
kn_cpl_domain <- function(counts, pkg = KL2DP$pkg) {
  observed_cn <- km_parse_karyotypes(rownames(counts))
  max_cn <- max(observed_cn) + 1L
  major_labels <- kn_cpl_major(counts, pkg$major_frequency, pkg$major_count, pkg$max_states, pkg$min_cn, max_cn)
  major <- km_parse_karyotypes(major_labels)
  labels <- union(major_labels, km_format_karyotypes(kn_cpl_one_step(major, pkg$min_cn, max_cn)))
  list(labels = labels, n_major = length(major_labels), majors = major_labels, max_cn = max_cn)
}
# The counts the package would see: the nodes that hold a cell at either time point, in node order (note 10.1: "recomputed from the node counts").
kn_cpl_counts_of_nodes <- function(nodes) {
  keep <- (nodes$count_t0 + nodes$count_t1) > 0
  m <- cbind(as.numeric(nodes$count_t0[keep]), as.numeric(nodes$count_t1[keep])); rownames(m) <- as.character(nodes$karyotype[keep]); colnames(m) <- c("t0", "t1")
  m
}

# ---- 2. The pre-fit units of one data set ----------------------------------------------------------------------------------------------------------
# The columns of the unit frame of stage 1 that the fitted values would fill, filled with what the truth gives (see the header): the fitted steps are the true steps, the offsets are 0, the steps on the
# log scale are not defined (NA; M3 does not use them), the threshold theta is a constant (the low/high flags of M4 are not used here).
kn_cpl_fill_fitted <- function(u) {
  u$p_gain <- u$t_gain; u$p_loss <- u$t_loss; u$off_gain <- 0; u$off_loss <- 0; u$g_gain <- NA_real_; u$g_loss <- NA_real_; u$theta <- 1
  u
}
# `row`: one row (dataset_id, base_seed, group, condition_id, generator, rate_id, design_id, cpl_level_id). `truth`: the truth list (nodes, summary), `dt`: the interval in days.
# Returns list(ds = one row of counts and flags, units = the units with the columns of l2d_view() and their keys).
kn_cpl_prefit_dataset <- function(row, truth, dt) {
  nodes <- truth$nodes; lab <- as.character(nodes$karyotype)
  counts <- kn_cpl_counts_of_nodes(nodes)
  dom <- kn_cpl_domain(counts)
  mn <- kl1e_major_node(nodes)
  maj <- list(use = mn, node = mn, rec = NULL, check = "prefit")
  F1 <- stats::setNames(rep(1, length(lab)), lab)                       # finite at every node: rule 4 is off
  sk <- l2d_skeleton(truth, dom$labels, maj, list(prefit = F1), dt)
  u <- sk$units
  ds <- data.frame(dataset_id = row$dataset_id, base_id = as.character(row$base_seed), group = row$group, level_id = row$cpl_level_id, generator = row$generator, condition_id = row$condition_id,
                   rate_id = row$rate_id, design_id = row$design_id, dt = dt, n_node = length(lab), n_domain = length(dom$labels), n_major = length(mn), n_major_domain = dom$n_major,
                   majors_equal_domain = setequal(mn, dom$majors), n_triples = sk$n_triples, n_units = nrow(u), n_dropped = sum(sk$dropped), ref = sk$ref,
                   ref_is_founder = isTRUE(all(as.integer(strsplit(sk$ref, ".", fixed = TRUE)[[1L]]) == KL2DP$founder_cn)), stringsAsFactors = FALSE)
  if (!nrow(u)) return(list(ds = ds, units = NULL))
  U <- kn_cpl_fill_fitted(u)
  gg <- list(g_gain = rep(NA_real_, nrow(U)), g_loss = rep(NA_real_, nrow(U)))
  lp <- l2d_levels(U, "primary", gg$g_gain, gg$g_loss)
  for (k in c("n_lev", "lev_fit", "levn_fit", "levg_fit", "lev_true")) U[[paste0(k, "_p")]] <- lp[[k]]
  U <- cbind(U, l2d_split_levels(U), stringsAsFactors = FALSE)
  V <- l2d_view(U, "primary")
  cn <- km_parse_karyotypes(U$major)[cbind(seq_len(nrow(U)), U$chrom)]
  rc <- as.integer(strsplit(sk$ref, ".", fixed = TRUE)[[1L]])[U$chrom]
  keys <- data.frame(dataset_id = row$dataset_id, base_id = as.character(row$base_seed), group = row$group, level_id = row$cpl_level_id, generator = row$generator, major = U$major, chrom = U$chrom,
                     at_hinge = cn == rc, n_major = length(mn), stringsAsFactors = FALSE)
  list(ds = ds, units = cbind(keys, V, stringsAsFactors = FALSE))
}

# ---- 3. M3pre per cell, the counts, the gates ------------------------------------------------------------------------------------------------------
# The base values and the cell value of stage 1's m3_split and m3_slope on the rows `ix` of the unit frame UV (the columns of l2d_view(); l2d_terms() is stage 1's own). Returns
# list(base = data.frame(measure, base_id, value, n_units, n_datasets), cell = data.frame(measure, n_base, n_base_lt10, median, lo, hi, key, seed, status)).
kn_cpl_m3_cell <- function(UV, level, key_fmt = KL2DP$key_cell) {
  vcols <- setdiff(names(UV), c("dataset_id", "base_id", "group", "level_id", "generator", "major", "chrom", "at_hinge", "n_major"))
  V <- UV[, vcols, drop = FALSE]
  T <- l2d_terms(V)
  bl <- sort(unique(as.character(UV$base_id)), method = "radix"); bc <- match(as.character(UV$base_id), bl); dc <- match(UV$dataset_id, unique(UV$dataset_id)); nb <- length(bl)
  ix <- seq_len(nrow(UV))
  base <- list(); cell <- list()
  for (me in KL2DP$measures) {
    t <- T[[me]]
    ag <- l2d_agg(ix, t$e, list(a = t$a, b = t$b), bc, dc, nb)
    bv <- l2d_base_value(ag, me, T)
    key <- sprintf(key_fmt, level, me)
    cs <- if (is.null(bv)) l2d_cell_stat(character(0), numeric(0), key) else l2d_cell_stat(bl[bv$base], bv$value, key)
    if (!is.null(bv)) base[[length(base) + 1L]] <- data.frame(measure = me, base_id = bl[bv$base], value = bv$value, n_units = bv$n_units, n_datasets = bv$n_datasets, stringsAsFactors = FALSE)
    cell[[length(cell) + 1L]] <- data.frame(measure = me, n_base = cs$n_base, n_base_lt10 = cs$n_base_lt10, median = cs$median, lo = cs$lo, hi = cs$hi, key = cs$key, seed = cs$seed, status = cs$status, stringsAsFactors = FALSE)
  }
  list(base = if (length(base)) do.call(rbind, base) else NULL, cell = do.call(rbind, cell))
}
# The counts of 10.4 for the rows of one cell. `off_hinge`: only the one-sided units off the hinge (the twin's count, note 11.7). Bases meeting the base rule (at least 20 sides from at least 3 data sets) for
# the sides of Cu (the uninformed sides of one-sided units: one per unit) and of Ci (every informed side: one per one-sided unit, two per unit with both sides informed), the one-sided units in the bases
# with a Cu value, the units with both sides informed per data set, the share of one-sided units at the hinge, and the share of data sets whose most abundant karyotype is the founder (`ds`: their rows).
kn_cpl_counts <- function(UV, ds, off_hinge = FALSE) {
  os <- UV$cls %in% c("gain_only", "loss_only"); both <- UV$cls == "both"
  sel <- os & (!off_hinge | !UV$at_hinge)
  per_base <- function(rows, n_sides) {
    if (!any(rows)) return(list(n_bases = 0L, units_in_bases = 0L, bases = character(0)))
    b <- as.character(UV$base_id[rows]); d <- UV$dataset_id[rows]; w <- n_sides[rows]
    S <- tapply(w, b, sum); nd <- tapply(d, b, function(z) length(unique(z)))
    ok <- names(S)[S >= KL2DP$base_min_sides & nd[names(S)] >= KL2DP$base_min_ds]
    list(n_bases = length(ok), units_in_bases = NA_integer_, bases = ok)
  }
  cu <- per_base(sel, rep(1L, nrow(UV)))
  ci_rows <- (UV$cls %in% c("gain_only", "loss_only", "both")) & (!off_hinge | !UV$at_hinge)
  ci <- per_base(ci_rows, ifelse(both, 2L, 1L))
  n_os_in <- if (cu$n_bases) sum(sel & as.character(UV$base_id) %in% cu$bases) else 0L
  nb_ds <- tapply(both, UV$dataset_id, sum)
  data.frame(n_bases_cu = cu$n_bases, n_bases_ci = ci$n_bases, n_onesided = n_os_in, n_onesided_all = sum(sel), n_both_units = sum(both), n_datasets = length(unique(UV$dataset_id)),
             both_per_dataset_median = if (length(nb_ds)) stats::median(as.numeric(nb_ds)) else NA_real_, both_per_dataset_mean = if (length(nb_ds)) mean(as.numeric(nb_ds)) else NA_real_,
             share_onesided_at_hinge = if (any(os)) mean(UV$at_hinge[os]) else NA_real_, share_datasets_ref_founder = if (!is.null(ds) && nrow(ds)) mean(ds$ref_is_founder %in% TRUE) else NA_real_,
             off_hinge = off_hinge, stringsAsFactors = FALSE)
}
# The count gate of 11.7: at least 10 bases meeting the base rule for the sides of Cu and at least 200 one-sided units, else stop S-C2; for the hinge twin a miss makes its rows `open (counts)` and is
# no stop. `counts`: columns level_id, n_bases_cu, n_onesided (as kn_l2d_cpl_count_gate() of R/kn_l2d_cpl_qualify_Ver2.R takes them).   # L2D_C.6bfix
kn_cpl_count_gate <- function(counts) {
  stopifnot(all(c("level_id", "n_bases_cu", "n_onesided") %in% names(counts)))
  ok <- counts$n_bases_cu >= KL2DP$min_bases & counts$n_onesided >= KL2DP$min_units
  twin <- counts$level_id == KL2DP$twin
  data.frame(level_id = counts$level_id, n_bases_cu = counts$n_bases_cu, n_onesided = counts$n_onesided, pass = ok, outcome = ifelse(ok, "ok", ifelse(twin, "open (counts)", "stop S-C2")), stringsAsFactors = FALSE)
}
# Per-base least-squares slope of the base's values against the axis values (note 11.6, 14.1): `base_id`, `level_id`, `value`, and the table `axis` (base_id, level_id, axis). A base has a slope with a
# value at KL2DP$slope_min_levels levels or more (and a non-constant axis). Returns data.frame(base_id, slope, n_levels).
kn_cpl_base_slopes <- function(vals, axis, min_levels = KL2DP$slope_min_levels) {
  m <- match(paste(vals$base_id, vals$level_id), paste(axis$base_id, axis$level_id))
  d <- data.frame(base_id = as.character(vals$base_id), x = axis$axis[m], y = vals$value, stringsAsFactors = FALSE)
  d <- d[is.finite(d$x) & is.finite(d$y), , drop = FALSE]
  out <- lapply(split(d, d$base_id), function(z) {
    if (nrow(z) < min_levels || stats::var(z$x) <= 0) return(NULL)
    data.frame(base_id = z$base_id[1L], slope = unname(stats::cov(z$x, z$y) / stats::var(z$x)), n_levels = nrow(z), stringsAsFactors = FALSE)
  })
  out <- Filter(Negate(is.null), out)
  if (!length(out)) return(data.frame(base_id = character(0), slope = numeric(0), n_levels = integer(0), stringsAsFactors = FALSE))
  r <- do.call(rbind, out); r[order(r$base_id, method = "radix"), , drop = FALSE]
}
# The two conditions of 11.6 (and 11.8, with the keys of 15.7) on the base values of m3_split. `base`: rows (level_id, base_id, value) for the event-free levels; `axis`: (base_id, level_id, axis) with the
# axis value of every base and level (the set level, or the landscape's measured coupling for `str`). Returns list(rises, spans, counts, verdict, text).
#   Rises: the median over bases of the per-base slope has a 95% interval (10,000 resamples of whole bases) wholly above 0; at least 5 bases must have a slope; with 5 to 9: n_base_lt10 = TRUE.
#   Spans: the cell value at +0.25 minus the cell value at `str` is at least 0.7 of the difference of their axis values (the axis value of `str` is the median over bases of the measured coupling);
#          each of the two cells needs at least 5 bases with a value.
#   Counts: fewer than 5 bases with a slope, or an end cell with fewer than 5 bases: stop S-C2, reported as a shortfall of counts, apart from a miss of the realised coupling.
kn_cpl_gate_m3 <- function(base, axis, after = FALSE, bound = KL2DP$spans_bound) {
  levs <- KL2DP$levels
  sl <- kn_cpl_base_slopes(base, axis)
  key <- if (after) KL2DP$key_slope_after else KL2DP$key_slope
  cs <- if (nrow(sl)) l2d_cell_stat(sl$base_id, sl$slope, key) else l2d_cell_stat(character(0), numeric(0), key)
  n_slope <- nrow(sl)
  rises_ok <- n_slope >= KL2DP$rise_min_bases && is.finite(cs$lo) && cs$lo > 0
  cellv <- function(l) { v <- base$value[base$level_id == l & is.finite(base$value)]; list(n = length(v), median = if (length(v)) stats::median(v) else NA_real_) }
  top <- cellv("p0p25"); bot <- cellv("str")
  ax <- function(l) { a <- axis$axis[axis$level_id == l & is.finite(axis$axis)]; if (length(a)) stats::median(a) else NA_real_ }
  ax_top <- ax("p0p25"); ax_bot <- ax("str")
  need <- bound * (ax_top - ax_bot)
  diff_v <- top$median - bot$median
  counts_short <- n_slope < KL2DP$rise_min_bases || top$n < KL2DP$end_min_bases || bot$n < KL2DP$end_min_bases
  spans_ok <- !counts_short && is.finite(diff_v) && is.finite(need) && diff_v >= need
  verdict <- if (counts_short) "MISS (counts)" else if (rises_ok && spans_ok) "PASS" else "MISS (coupling)"
  list(rises = data.frame(n_base_slope = n_slope, n_base_lt10 = n_slope >= KL2DP$rise_min_bases && n_slope < KL2DP$base_lt10, median_slope = cs$median, lo = cs$lo, hi = cs$hi, key = cs$key, seed = cs$seed, pass = rises_ok, stringsAsFactors = FALSE),
       spans = data.frame(value_top = top$median, n_base_top = top$n, value_str = bot$median, n_base_str = bot$n, axis_top = ax_top, axis_str = ax_bot, difference = diff_v, required = need, bound = bound, pass = spans_ok, stringsAsFactors = FALSE),
       counts = data.frame(n_base_slope = n_slope, n_base_top = top$n, n_base_str = bot$n, shortfall = counts_short, stringsAsFactors = FALSE),
       slopes = sl, verdict = verdict,
       text = sprintf("%s: rises %s (median slope %.4f [%.4f, %.4f], %d bases with a slope); spans %s (%.4f against %.4f required = %.2f x %.4f); counts %s", verdict,
                      if (rises_ok) "yes" else "no", cs$median, cs$lo, cs$hi, n_slope, if (spans_ok) "yes" else "no", diff_v, need, bound, ax_top - ax_bot, if (counts_short) "SHORT (stop S-C2, a shortfall of counts)" else "ok"))
}
# L2D_C.6bfix (begin; finding 8: pi_add joined)
# The axis table (note 14.1) from the landscape table of step C.4 (a table with a `split` column: the caller reads it through the guard): the event-free landscapes of the five levels, the column cpl_axis
# of each (the set level for the solved levels, the measured coupling for `str`). With `qual` (the qualification's qual_landscapes.tsv: columns landscape_id and pi_add_near; a plain table) the column pi_add is the landscape's
# pi_add_near (note 14.2 item 4: the slopes beside, against the quantity that pi-hat estimates); a landscape without a row of `qual` has NA, and a `qual` that lacks a landscape of the axis table is a stop.
kn_cpl_axis_table <- function(landscapes, qual = NULL) {
  x <- landscapes[landscapes$cpl_level_id %in% KL2DP$levels & !grepl("-chr-", landscapes$condition_id, fixed = TRUE), , drop = FALSE]
  x <- x[is.na(x$cpl_event) | x$cpl_event %in% c("", "none"), , drop = FALSE]
  out <- data.frame(base_id = as.character(x$base_seed), level_id = x$cpl_level_id, axis = as.numeric(x$cpl_axis), stringsAsFactors = FALSE)
  if (!is.null(qual)) {
    if (!all(c("landscape_id", "pi_add_near") %in% names(qual))) stop("stop: the qualification table lacks landscape_id or pi_add_near", call. = FALSE)
    m <- match(as.character(x$landscape_id), as.character(qual$landscape_id))
    if (anyNA(m)) stop(sprintf("stop: %d landscape(s) of the axis table have no row in the qualification table (e.g. %s)", sum(is.na(m)), paste(utils::head(as.character(x$landscape_id)[is.na(m)], 3L), collapse = ", ")), call. = FALSE)
    out$pi_add <- as.numeric(qual$pi_add_near[m])
  }
  out
}
# L2D_C.6bfix (end)

# ---- 4. The jobs (run as a script) -----------------------------------------------------------------------------------------------------------------
kn_cpl_prefit_args <- function(a) {
  opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
  list(mode = a[1L], datasets = opt("--datasets"), truth_root = opt("--truth-root"), layout = opt("--truth-layout", "cpl"), kind = opt("--kind", "cpl"), part = as.integer(opt("--part", 1L)), of = as.integer(opt("--of", 1L)),
       out = opt("--out"), landscapes = opt("--landscapes"), qual = opt("--qual"), after = "--gate-after" %in% a, supersede = any(a %in% c("--supersede", "--force")))   # L2D_C.6bfix
}
kn_cpl_truth_file <- function(root, row, layout) {
  if (identical(layout, "cpl")) file.path(root, row$generator, paste0(row$dataset_id, "__truth.rds"))
  else if (identical(layout, "run2")) kn_run2_out_file(root, list(kind = "truth", method = "truth", rate_id = row$rate_id, row_id = paste0(row$dataset_id, "__truth")))
  else stop("--truth-layout must be cpl or run2", call. = FALSE)
}
kn_cpl_wtab <- function(x, f) { dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); con <- if (grepl("\\.gz$", f)) gzfile(f, "wt") else file(f, "wt"); utils::write.table(x, con, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA"); close(con); invisible(f) }
kn_cpl_rtab <- function(f) {
  kn_run2_assert_guard()
  hd <- { con <- if (grepl("\\.gz$", f)) gzfile(f, "rt") else file(f, "rt"); x <- readLines(con, n = 1L); close(con); strsplit(x, "\t", fixed = TRUE)[[1L]] }
  cc <- rep(NA_character_, length(hd)); names(cc) <- hd; txt <- c("dataset_id", "base_id", "level_id", "major", "ref", "group", "generator", "condition_id", "rate_id", "design_id"); cc[intersect(txt, hd)] <- "character"
  con <- if (grepl("\\.gz$", f)) gzfile(f, "rt") else file(f, "rt"); on.exit(close(con))
  utils::read.delim(con, stringsAsFactors = FALSE, quote = "", comment.char = "", na.strings = "NA", colClasses = cc)
}

kn_cpl_prefit_main <- function(argv, tab = NULL, landscapes = NULL) {
  A <- kn_cpl_prefit_args(argv)
  say <- function(...) cat(sprintf(...), "\n", sep = "")
  if (isTRUE(A$supersede) || nzchar(Sys.getenv("KN_SUPERSEDE", ""))) stop("refused: --supersede, --force and KN_SUPERSEDE are not accepted: a label is never overwritten", call. = FALSE)
  if (is.na(A$mode) || !(A$mode %in% c("units", "summary"))) stop("usage: kn_l2d_cpl_prefit_Ver2.R units|summary ...", call. = FALSE)   # L2D_C.6bfix
  if (isTRUE(A$after)) stop("refused: --gate-after is not an option of the pre-fit step (the gate after the fits is the scorer's, on stage 1's unit list after the fits; this step only has the pre-fit units)", call. = FALSE)   # L2D_C.6bfix (finding 9)
  if (is.null(A$out)) stop("--out is required", call. = FALSE)
  kn_run2_assert_guard()
  if (A$mode == "units") {
    if (is.null(A$datasets) || is.null(A$truth_root)) stop("--datasets and --truth-root are required for units", call. = FALSE)
    ds <- tab[order(tab$dataset_id, method = "radix"), , drop = FALSE]
    if (!("group" %in% names(ds))) ds$group <- l2d_group_label(ds$condition_id)
    if (identical(A$kind, "xw")) ds <- ds[ds$group %in% KL2DP$wavelengths & ds$rate_id %in% c("lit1", "lit2", "lit3") & (!("n_tp" %in% names(ds)) | ds$n_tp == 2L), , drop = FALSE]
    if (!("cpl_level_id" %in% names(ds))) ds$cpl_level_id <- ds$group
    ds <- ds[!is.na(ds$group) & (ds$n_tp == 2L | !("n_tp" %in% names(ds))), , drop = FALSE]
    mine <- ds[((seq_len(nrow(ds)) - 1L) %% A$of) + 1L == A$part, , drop = FALSE]
    say("pre-fit units part %d of %d: %d of %d data sets", A$part, A$of, nrow(mine), nrow(ds))
    U <- list(); D <- list(); lost <- character(0)
    for (i in seq_len(nrow(mine))) {
      kn_run2_assert_guard()
      row <- mine[i, , drop = FALSE]
      f <- kn_cpl_truth_file(A$truth_root, row, A$layout)
      if (!(file.exists(f) && file.exists(paste0(f, ".run.tsv")))) { lost <- c(lost, row$dataset_id); next }
      rec <- readRDS(f)
      if (is.null(rec$truth) || is.null(rec$truth$nodes) || !isTRUE(rec$truth$truth_valid)) { lost <- c(lost, row$dataset_id); next }
      dt <- as.numeric(row$cutoff_day) - as.numeric(row$t0)
      if (!is.finite(dt) || !(dt %in% KL1E$dts)) stop(sprintf("%s: dt = cutoff_day - t0 = %s is not one of 11, 26, 70", row$dataset_id, format(dt)), call. = FALSE)
      r <- kn_cpl_prefit_dataset(row, rec$truth, dt)
      D[[length(D) + 1L]] <- r$ds
      if (!is.null(r$units)) U[[length(U) + 1L]] <- r$units
      rm(rec)
    }
    p <- file.path(A$out, "parts")
    if (length(D)) kn_cpl_wtab(do.call(rbind, D), file.path(p, sprintf("prefit_ds_%03d.tsv", A$part)))
    if (length(U)) kn_cpl_wtab(do.call(rbind, U), file.path(p, sprintf("prefit_units_%03d.tsv.gz", A$part)))
    if (length(lost)) kn_cpl_wtab(data.frame(dataset_id = lost, stringsAsFactors = FALSE), file.path(p, sprintf("prefit_lost_%03d.tsv", A$part)))
    say("part %d written: %d data sets read, %d without a usable truth object", A$part, length(D), length(lost))
    return(invisible(0L))
  }
  # summary
  n_parts <- A$of
  want <- c(sprintf("prefit_ds_%03d.tsv", seq_len(n_parts)))
  miss <- want[!file.exists(file.path(A$out, "parts", want))]
  if (length(miss)) stop(sprintf("stop: the summary needs all %d parts and %d file(s) are missing (%s)", n_parts, length(miss), paste(utils::head(miss, 4L), collapse = ", ")), call. = FALSE)
  rd <- function(pat) { fs <- sort(list.files(file.path(A$out, "parts"), pattern = pat, full.names = TRUE)); l <- lapply(fs, kn_cpl_rtab); l <- Filter(function(z) nrow(z) > 0L, l); if (length(l)) do.call(rbind, l) else NULL }
  DS <- rd("^prefit_ds_"); UV <- rd("^prefit_units_")
  if (is.null(DS) || is.null(UV)) stop("no pre-fit parts found under ", file.path(A$out, "parts"), call. = FALSE)
  for (cn in c("onesided", "in_m4", "in_m2", "inf_is_major", "gain_is_major", "loss_is_major", "both_marked", "marked_lower", "at_hinge")) if (cn %in% names(UV)) UV[[cn]] <- UV[[cn]] %in% c(TRUE, "TRUE")
  key_fmt <- if (A$after) KL2DP$key_cell_after else KL2DP$key_cell
  sets <- if (A$kind == "xw") KL2DP$wavelengths else c(KL2DP$levels, KL2DP$twin)
  set_of <- function(x) if (A$kind == "xw") x$group else x$level_id
  cell_rows <- list(); base_rows <- list(); count_rows <- list()
  for (g in if (A$kind == "xw") KL2DP$wavelengths else c("cpl", "cpl-chr", "cpl-hng")) {
    pass_ds <- DS$group == g; if (!any(pass_ds)) next
    for (s in unique(set_of(DS[pass_ds, , drop = FALSE]))) {
      d <- DS[pass_ds & set_of(DS) == s, , drop = FALSE]; u <- UV[UV$dataset_id %in% d$dataset_id, , drop = FALSE]
      if (!nrow(u)) next
      lvl <- if (g == "cpl-chr") paste0(s, "_chr") else s
      m <- kn_cpl_m3_cell(u, lvl, key_fmt)
      cell_rows[[length(cell_rows) + 1L]] <- cbind(data.frame(group = g, level_id = s, stringsAsFactors = FALSE), m$cell)
      if (!is.null(m$base)) base_rows[[length(base_rows) + 1L]] <- cbind(data.frame(group = g, level_id = s, stringsAsFactors = FALSE), m$base)
      count_rows[[length(count_rows) + 1L]] <- cbind(data.frame(group = g, level_id = s, n_lost_to_drop = sum(d$n_dropped), stringsAsFactors = FALSE), kn_cpl_counts(u, d, off_hinge = identical(g, "cpl-hng")))
    }
  }
  cell <- do.call(rbind, cell_rows); base <- do.call(rbind, base_rows); counts <- do.call(rbind, count_rows)
  kn_cpl_wtab(base, file.path(A$out, "prefit_base.tsv")); kn_cpl_wtab(cell, file.path(A$out, "prefit_cell.tsv"))
  gate_tab <- NULL
  if (A$kind == "cpl") {
    cc <- counts[counts$group %in% c("cpl", "cpl-hng"), , drop = FALSE]
    gate_tab <- kn_cpl_count_gate(data.frame(level_id = cc$level_id, n_bases_cu = cc$n_bases_cu, n_onesided = cc$n_onesided))
    counts <- merge(counts, gate_tab[, c("level_id", "pass", "outcome")], by = "level_id", all.x = TRUE, sort = FALSE)
    counts$pass[!(counts$group %in% c("cpl", "cpl-hng"))] <- NA; counts$outcome[!(counts$group %in% c("cpl", "cpl-hng"))] <- NA
  }
  kn_cpl_wtab(counts, file.path(A$out, "prefit_counts.tsv"))
  lines <- character(0)
  if (A$kind == "cpl") {
    if (is.null(landscapes)) stop("--landscapes (the landscape table of step C.4) is required for the gate", call. = FALSE)
    qual <- if (!is.null(A$qual)) kn_cpl_rtab(if (grepl("^/", A$qual)) A$qual else file.path(Sys.getenv("KN_STUDY"), A$qual)) else NULL   # L2D_C.6bfix
    ax <- kn_cpl_axis_table(landscapes, qual)   # L2D_C.6bfix
    b <- base[base$group == "cpl" & base$measure == "m3_split", c("base_id", "level_id", "value"), drop = FALSE]
    g <- kn_cpl_gate_m3(b, ax, after = A$after)
    kn_cpl_wtab(cbind(condition = "rises", g$rises), file.path(A$out, "prefit_gate_rises.tsv")); kn_cpl_wtab(cbind(condition = "spans", g$spans), file.path(A$out, "prefit_gate_spans.tsv"))
    kn_cpl_wtab(g$slopes, file.path(A$out, "prefit_gate_slopes.tsv")); kn_cpl_wtab(ax, file.path(A$out, "prefit_axis.tsv"))   # the axis table of note 14.1, read by the scorer
    kn_cpl_wtab(data.frame(level_id = gate_tab$level_id, n_bases_cu = gate_tab$n_bases_cu, n_onesided = gate_tab$n_onesided, pass = gate_tab$pass, outcome = gate_tab$outcome, stringsAsFactors = FALSE), file.path(A$out, "prefit_gate_counts.tsv"))
    lines <- c(sprintf("gate %s of note 11.%s: %s", if (A$after) "after the fits" else "before the fits", if (A$after) "8" else "6", g$text),
               sprintf("count gate (11.7): %s", paste(sprintf("%s %s", gate_tab$level_id, gate_tab$outcome), collapse = "; ")),
               if (any(gate_tab$outcome == "stop S-C2")) "STOP S-C2: a level has fewer than 10 bases meeting the base rule for the sides of Cu or fewer than 200 one-sided units" else "count gate: no stop")
  } else {
    wb <- counts[, c("group", "level_id", "n_bases_cu", "n_bases_ci", "n_onesided", "n_datasets", "n_lost_to_drop")]
    kn_cpl_wtab(wb, file.path(A$out, "prefit_wavelength_bases.tsv"))
    lines <- sprintf("cross-check: %s", paste(sprintf("%s %d bases with a Cu value (%d one-sided units)", wb$level_id, wb$n_bases_cu, wb$n_onesided), collapse = "; "))
  }
  writeLines(lines, file.path(A$out, if (A$after) "prefit_gate_after.txt" else "prefit_gate.txt"))
  for (l in lines) say("%s", l)
  invisible(if (A$kind == "cpl" && (g$verdict != "PASS" || any(gate_tab$outcome == "stop S-C2"))) 1L else 0L)
}

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_cpl_prefit_Ver2.R")) {   # L2D_C.6bfix
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_d4_score_lib.R", "kn_d4_table_lib.R", "kn_d4b_score_lib.R", "kn_l1e_lib_Ver3.R", "kn_l2d_cpl_lib.R"))
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    argv <- commandArgs(trailingOnly = TRUE)
    opt <- function(k) if (k %in% argv) argv[match(k, argv) + 1L] else NULL
    abs_path <- function(p) if (is.null(p)) NULL else if (grepl("^/", p)) p else file.path(Sys.getenv("KN_STUDY"), p)
    f_ds <- abs_path(opt("--datasets")); f_ls <- abs_path(opt("--landscapes"))
    tab <- if (!is.null(f_ds) && identical(argv[1L], "units")) kn_split_guard_start(f_ds) else NULL       # (3) the guard, LAST: the data-set table through it
    ls <- if (!is.null(f_ls) && identical(argv[1L], "summary")) kn_split_guard_start(f_ls) else NULL
    if (is.null(tab) && is.null(ls)) kn_split_guard_start()
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    quit(status = kn_cpl_prefit_main(argv, tab, ls))
  }
})
