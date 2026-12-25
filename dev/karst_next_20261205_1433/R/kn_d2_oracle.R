# kn_d2_oracle.R -- what each oracle variant of package D gives the fit: its frames, built from the truth (step D2
# of karst_next; PLAN_Ver5 8.2; design/D1_MEASURES.md 3.1, 4.2; landscape/DEFINITION.md 7, 8; patches/NOTES_D2.md).
#
# Pure functions on objects already in memory. This file reads no file. The plug-in (R/kn_d2_fit.R) gets the data
# set and the population through the runner (ctx) and passes: the training counts, the truth object of
# design/RECORD_SPEC.md 3 (rebuilt in memory by kn_run2_truth_object(), the function that wrote the stored one), the
# landscape object and the true population at the first time point.
#
# Needs, loaded by R/kn_d2_plugins.R before this file: R/kn_d2_lib.R (KD2, kn_d2_options, kn_d2_frame_sha256),
# R/kn_run2_truth_lib.R (kn_run2_viable, kn_run2_true_rate, kn_run2_bounds, label helpers), the landscape evaluator
# (rv_landscape_parts, rv_grf_style), and the D2 oracle build of karst.
#
# Version 2 (2026-12-12, fix round after the D3 audit, log/D3_D2.md): F5 the scale of O-L3 is the spread of the
# one-step differences of the log birth rate on the model's scale, about the major's own level (version 1 divided the
# SD of the rate differences by the baseline); F4 the gap between the fitted and the true levels of the majors
# (kn_d2_major_gap); F6 the count of flagged states with a driver multiplier; F10 two stops. Version 1 is kept in
# log/D2_work/Ver1/R/ (sha256 9b5c9ab7...).
#
# Units. The truth is a rate per day (DEFINITION 7). The model's latent variable is a log birth rate whose level is
# set by the assumed baseline `birth_rate` (1 per day by default), not by the data: two time points identify
# differences of rates per day, not their level. So the truth is put on the model's scale with one anchor, the same
# for O-L3 and O-L4: THE REFERENCE STATE OF THE FIT (the state with the most cells) HAS THE BASELINE BIRTH RATE, and
# a karyotype with a true rate D per day above the reference's has the birth rate birth_rate + D, that is the log
# birth rate
#   gamma(D) = log(1 + D / birth_rate)        above the reference's (kn_d2_gamma; not defined when 1 + D / birth_rate <= 0).
# O-L4 gives gamma of each major (its shift). O-L3 gives the SD of gamma(neighbour) - gamma(major) over a major's
# one-step neighbours (its scale). What stays approximate is the anchor itself: the fitted birth rate of the reference
# state is close to the baseline, not equal to it (log/D3_D2.md, item 7: exp(g_ref) 0.977 to 0.979 on made-up counts).

# The model domain of the default KARST call on these counts, built by karst's own functions with the defaults of
# fit_sparse_joint() (R/kn_e2_fit.R calls it with counts, dt and beta only): labels (majors first), copy numbers,
# cells at the first time point and over the two, the reference state (most cells; the first when several tie), the
# parent of each state (sparse_joint_parent() of the oracle build), the step distance of each state from the
# reference state.
kn_d2_domain <- function(counts, dt, beta) {
  ns <- asNamespace("karst")
  data <- karst::prepare_karst_data(counts, dt = dt, beta = beta)
  f <- formals(karst::fit_sparse_joint)
  max_cn <- max(ns$parse_karyotypes(rownames(data$counts))) + 1L      # fit_sparse_joint(): max_cn = NULL
  dom <- ns$sparse_joint_domain(data$counts, eval(f$major_frequency), eval(f$major_count), eval(f$max_states),
                                as.integer(eval(f$min_cn)), as.integer(max_cn), NULL)
  total <- dom$y0 + dom$y1
  K <- dom$karyotypes
  storage.mode(K) <- "integer"
  reference <- which.max(total)
  list(labels = dom$labels, karyotypes = K, n_major = dom$n_major, y0 = dom$y0, total = total, reference = reference,
       parent = ns$sparse_joint_parent(dom, total),
       distance = as.integer(rowSums(abs(sweep(K, 2L, K[reference, ], "-")))),
       birth_rate = eval(f$birth_rate), depth0 = sum(data$counts[, 1L]))
}

# Truth of karyotypes (integer matrix): the true rate per day, exactly as the truth object computes its `rate` column
# (kn_run2_truth_object: NA when not viable for the generator or when the fitness is not above 0), and the driver
# multiplier (1 without a driver layer).
kn_d2_truth <- function(K, landscape, generator, beta_own) {
  parts <- rv_landscape_parts(landscape, K, rv_grf_style(generator))
  fitness <- ifelse(kn_run2_viable(K, landscape, generator), parts$fitness, NA_real_)
  list(rate = kn_run2_true_rate(fitness, generator, beta_own), multiplier = as.numeric(parts$multiplier))
}
kn_d2_true_rate <- function(K, landscape, generator, beta_own) kn_d2_truth(K, landscape, generator, beta_own)$rate

# The log birth rate, above the reference state's, that a true rate has on the model's scale (Units, above).
kn_d2_gamma <- function(rate, rate_reference, birth_rate) {
  x <- 1 + (rate - rate_reference) / birth_rate
  out <- rep(NA_real_, length(x))
  ok <- is.finite(x) & x > 0
  out[ok] <- log(x[ok])
  out
}

# The pairs of domain states one copy apart: lo = k, hi = k plus one copy of one chromosome (row indices).
kn_d2_domain_edges <- function(dom) {
  index <- stats::setNames(seq_along(dom$labels), dom$labels)
  K <- dom$karyotypes
  rows <- lapply(seq_len(ncol(K)), function(chr) {
    M <- K
    M[, chr] <- M[, chr] + 1L
    up <- unname(index[kn_run2_stt_format_karyotypes(M)])
    keep <- which(!is.na(up))
    cbind(lo = keep, hi = up[keep])
  })
  do.call(rbind, rows)
}

# O-L1. The karyotypes at the far end of a large step.
#   step        two states of the domain one copy apart, at least one of them observed (a cell at a time point), both
#               with a true rate (D1 3.1: an edge has an observed end; a rate is missing when f <= 0)
#   large       |true rate difference| >= theta, the large-step threshold of the data set (D1 3.1; the truth
#               object's summary$theta)
#   far end     the end farther, in steps, from the reference state of the fit. The two ends of a step differ by
#               exactly one in that distance, so the far end is unique. The reference state is never a far end.
# Returns the labels (sorted) and the counts behind them; `multiplier` (the driver multiplier of each state, optional)
# gives n_wide_driver, the flagged states that carry a driver multiplier other than 1 (D3 F6).
kn_d2_frame_L1 <- function(dom, rate, theta, multiplier = NULL) {
  e <- kn_d2_domain_edges(dom)
  observed <- dom$total > 0
  dr <- rate[e[, "hi"]] - rate[e[, "lo"]]
  step <- (observed[e[, "lo"]] | observed[e[, "hi"]]) & is.finite(dr)
  large <- step & is.finite(theta) & abs(dr) >= theta
  far <- ifelse(dom$distance[e[, "hi"]] > dom$distance[e[, "lo"]], e[, "hi"], e[, "lo"])
  wide <- sort(unique(far[large]))
  list(wide = sort(dom$labels[wide], method = "radix"), theta = theta, n_pairs = nrow(e), n_steps = sum(step), n_large = sum(large),
       n_wide = length(wide), n_wide_major = sum(wide <= dom$n_major), n_wide_observed = sum(observed[wide]),
       n_wide_driver = if (is.null(multiplier)) NA_integer_ else sum(multiplier[wide] != 1))
}

# O-L3. True rates of the one-step neighbours of each major inside the bounds of DEFINITION 9.0 (the neighbour set of
# rug_r, DEFINITION 8; the bound is tested on the changed chromosome, as R/kn_qualify.R does). `owner`: the major.
kn_d2_neighbour_rates <- function(dom, landscape, generator, beta_own) {
  major <- seq_len(dom$n_major)
  K <- dom$karyotypes[major, , drop = FALSE]
  b <- kn_run2_bounds(landscape, ncol(K))
  rows <- list(); owner <- list()
  for (chr in seq_len(ncol(K))) for (d in c(-1L, 1L)) {
    M <- K
    M[, chr] <- M[, chr] + d
    keep <- M[, chr] >= b$lo[chr] & M[, chr] <= b$hi[chr]
    if (!any(keep)) next
    rows[[length(rows) + 1L]] <- M[keep, , drop = FALSE]
    owner[[length(owner) + 1L]] <- major[keep]
  }
  if (!length(rows)) return(list(rate = numeric(0), owner = integer(0)))
  N <- do.call(rbind, rows)
  storage.mode(N) <- "integer"
  list(rate = kn_d2_true_rate(N, landscape, generator, beta_own), owner = unlist(owner))
}
# Per major, from its neighbours' true rates (`nb`: rate, owner):
#   rug_r    the true local one-step SD per day of DEFINITION 8: SD (denominator count - 1) of r(k') - r(k) over the
#            neighbours with a true rate; missing when the major has none or fewer than 2 such neighbours
#   level    the major's birth rate on the model's scale: birth_rate + r(major) - r(reference)
#   scale    the same spread on the model's scale: SD of log((level + r(k') - r(major)) / level), that is of
#            gamma(k') - gamma(major), over the neighbours whose birth rate on that scale is above 0; missing without a
#            true rate of the major or of the reference, when the level is not above 0, or with fewer than 2 neighbours.
#            To first order in the differences it is rug_r / level (the form D3 F5 asks for).
kn_d2_local <- function(dom, rate, nb) {
  major <- seq_len(dom$n_major)
  r_ref <- rate[[dom$reference]]
  rows <- lapply(major, function(m) {
    d <- nb$rate[nb$owner == m] - rate[[m]]
    d <- d[is.finite(d)]
    level <- dom$birth_rate + (rate[[m]] - r_ref)
    g <- if (is.finite(level) && level > 0) { x <- level + d; log(x[x > 0] / level) } else numeric(0)
    data.frame(karyotype = dom$labels[[m]], rug_r = if (length(d) < 2L) NA_real_ else stats::sd(d), level = level,
               scale = if (length(g) < 2L) NA_real_ else stats::sd(g), n_neighbours = length(d), n_used = length(g), stringsAsFactors = FALSE)
  })
  do.call(rbind, rows)
}
# The frame of `neighbourhood_scale`: each major with a scale (kn_d2_local), not below KD2$scale_floor.
kn_d2_frame_L3 <- function(dom, local) {
  ok <- is.finite(local$scale)
  frame <- data.frame(karyotype = local$karyotype[ok], sd = pmax(local$scale[ok], KD2$scale_floor), stringsAsFactors = FALSE)
  list(frame = frame, n_major = nrow(local), n_listed = sum(ok), n_floor = sum(local$scale[ok] < KD2$scale_floor), local = local)
}

# O-L4. The frame of `parent_shift`: each major with its true log birth rate minus the reference state's, on the
# model's scale: gamma = log(1 + (r_major - r_reference) / birth_rate). A major without a true rate, or with a rate so
# far below the reference's that the argument of the log is not above 0, is not listed. Without a true rate of the
# reference state nothing is listed.
kn_d2_frame_L4 <- function(dom, rate) {
  major <- seq_len(dom$n_major)
  shift <- kn_d2_gamma(rate[major], rate[[dom$reference]], dom$birth_rate)
  ok <- is.finite(shift)
  frame <- data.frame(karyotype = dom$labels[major][ok], shift = shift[ok], stringsAsFactors = FALSE)
  # the states the template will centre on a parent: not a major, not the reference state, the parent listed
  centred <- seq_along(dom$labels) > dom$n_major & seq_along(dom$labels) != dom$reference & dom$parent %in% major[ok]
  list(frame = frame, n_major = length(major), n_listed = sum(ok), n_centred = sum(centred),
       reference = dom$labels[[dom$reference]], reference_is_major = dom$reference <= dom$n_major)
}

# The gap between the fitted and the true levels of the majors (D3 F4; recorded for every oracle fit). For each major
# with a shift (the majors O-L4 lists) other than the reference state:
#   gap = (fitted log birth rate of the major - fitted log birth rate of the reference state) - shift.
# `log_birth`: the fit's posterior mean of the log birth rate of each state, in the order of the domain.
# n_listed counts the majors with a shift, the reference state included when it is a major. With one major there is
# no gap (n_gap 0): O-L4 then uses no truth.
kn_d2_major_gap <- function(dom, rate, log_birth) {
  major <- seq_len(dom$n_major)
  shift <- kn_d2_gamma(rate[major], rate[[dom$reference]], dom$birth_rate)
  use <- is.finite(shift) & major != dom$reference
  gap <- abs((log_birth[major] - log_birth[[dom$reference]]) - shift)[use]
  list(n_major = length(major), n_listed = sum(is.finite(shift)), n_gap = sum(use),
       median_abs = if (length(gap)) stats::median(gap) else NA_real_, max_abs = if (length(gap)) max(gap) else NA_real_,
       reference_is_major = dom$reference <= dom$n_major)
}

# O-L2. The chromosomes of the landscape's chromosome events (DEFINITION 6 (a)), 1-based: the driver layer's event
# chromosomes that are not context events. None for a landscape without a driver layer or without such an event.
kn_d2_event_chromosomes <- function(landscape) {
  if (!identical(landscape$family, "V") || !length(landscape$drv_chr)) return(integer(0))
  sort(unique(as.integer(landscape$drv_chr[landscape$drv_ctx == 0L])))
}

# B7b. The full initial-state oracle of the "beyond the prior" study (its PLAN_Ver4.md, variant table, row B7b;
# R/bp_variants.R: bp_b7_frame, bp_b7b_frame), as a frame of `initial_prior_override` over the states of the domain:
#   a state present in the true population at the first time point:  mean log(true frequency x cells sampled then), sd 0.1
#   a state absent from it:  mean log(0.5 x cells sampled then / true population size then), sd 1
# `snapshot`: the true population at the first time point (named cells). `depth0`: the cells sampled at the first
# time point, all karyotypes. Karyotypes outside the domain are not listed: the patch ignores them.
# Stops when a state with cells at the first time point is not in the snapshot (D3 F10): the cells were drawn from that
# population, so this can only be another day's snapshot or another way of writing the labels.
kn_d2_frame_B7b <- function(dom, snapshot, depth0) {
  if (is.null(snapshot) || !length(snapshot) || !is.numeric(snapshot) || sum(snapshot) <= 0) stop("no true population at the first time point", call. = FALSE)
  n0 <- sum(snapshot)
  cells <- unname(snapshot[dom$labels])
  cells[is.na(cells)] <- 0
  present <- cells > 0
  if (any(dom$y0 > 0 & !present)) {
    stop(sum(dom$y0 > 0 & !present), " state(s) with cells at the first time point are not in the true population of that day (first: ",
         dom$labels[dom$y0 > 0 & !present][[1L]], ")", call. = FALSE)
  }
  mean <- rep(log(KD2$b7b_absent_cells * depth0 / n0), length(cells))
  mean[present] <- log(cells[present] / n0 * depth0)
  frame <- data.frame(karyotype = dom$labels, mean = mean, sd = ifelse(present, KD2$b7b_sd_present, KD2$b7b_sd_absent), stringsAsFactors = FALSE)
  list(frame = frame, n_present = sum(present), n_absent = sum(!present), n_present_major = sum(present[seq_len(dom$n_major)]),
       population_size = n0, depth0 = depth0)
}

# Everything a variant gives the fit.
#   variant     an oracle variant name (kn_d2_options)
#   counts, dt, beta   the training counts (two time points), the interval and the missegregation rate given to the fit
#   truth       the truth object of the data set (RECORD_SPEC 3); its summary$theta is the large-step threshold
#   landscape, generator, beta_own   the population's landscape object, its generator and its generating rate
#   snapshot0   the true population at the first time point (B7b only; may be NULL otherwise)
# Returns `args` (the arguments added to the default call; an option that has nothing to act on adds none), `info`
# (what was done, for the fit record), `frame_sha256` (of each frame given; B7b's is the record's frame hash), and
# `domain` and `rate` (the domain and the true rate of its states, for the checks and the gap after the fit).
kn_d2_oracle <- function(variant, counts, dt, beta, truth, landscape, generator, beta_own, snapshot0 = NULL) {
  on <- kn_d2_options(variant)
  dom <- kn_d2_domain(counts, dt, beta)
  tr <- kn_d2_truth(dom$karyotypes, landscape, generator, beta_own)
  rate <- tr$rate
  # the same truth as the truth object's node table, where a state is a node of it; at least one state must be one
  # (the observed karyotypes are nodes: no match at all is another data set's object or another way of writing labels; D3 F10)
  at <- match(dom$labels, truth$nodes$karyotype)
  same <- !is.na(at)
  if (!any(same)) stop("no state of the domain is a node of the truth object", call. = FALSE)
  node_rate <- truth$nodes$rate[at[same]]
  if (!identical(is.na(node_rate), is.na(rate[same])) || any(node_rate != rate[same], na.rm = TRUE)) {
    stop("the true rates of the domain states differ from the truth object's node table", call. = FALSE)
  }
  args <- list(); sha <- list()
  info <- list(variant = variant, options = on, version = KD2$version,
               domain = list(n_states = length(dom$labels), n_major = dom$n_major, reference = dom$labels[[dom$reference]],
                             n_in_node_table = sum(same), n_true_rate = sum(is.finite(rate)), birth_rate = dom$birth_rate))
  if (on[["O-L1"]]) {
    l1 <- kn_d2_frame_L1(dom, rate, truth$summary$theta, tr$multiplier)
    if (length(l1$wide)) { args$residual_wide <- l1$wide; args$residual_wide_sd <- KD2$wide_sd; sha$`O-L1` <- kn_d2_frame_sha256(l1$wide) }
    info$`O-L1` <- c(l1, list(wide_sd = KD2$wide_sd, acts = length(l1$wide) > 0L))
  }
  if (on[["O-L2"]]) {
    chr <- kn_d2_event_chromosomes(landscape)
    if (length(chr)) { args$driver_chromosomes <- chr; sha$`O-L2` <- digest::digest(paste(chr, collapse = ","), algo = "sha256", serialize = FALSE) }
    info$`O-L2` <- list(chromosomes = chr, acts = length(chr) > 0L)
  }
  if (on[["O-L3"]]) {
    l3 <- kn_d2_frame_L3(dom, kn_d2_local(dom, rate, kn_d2_neighbour_rates(dom, landscape, generator, beta_own)))
    if (nrow(l3$frame)) { args$neighbourhood_scale <- l3$frame; sha$`O-L3` <- kn_d2_frame_sha256(l3$frame) }
    info$`O-L3` <- c(l3, list(scale_floor = KD2$scale_floor, acts = nrow(l3$frame) > 0L))
  }
  if (on[["O-L4"]]) {
    l4 <- kn_d2_frame_L4(dom, rate)
    acts <- nrow(l4$frame) > 0L && l4$n_centred > 0L
    if (acts) { args$parent_shift <- l4$frame; sha$`O-L4` <- kn_d2_frame_sha256(l4$frame) }
    info$`O-L4` <- c(l4, list(acts = acts))
  }
  if (on[["B7b"]]) {
    b <- kn_d2_frame_B7b(dom, snapshot0, dom$depth0)
    args$initial_prior_override <- b$frame
    sha$B7b <- kn_d2_frame_sha256(b$frame)
    info$B7b <- c(b[setdiff(names(b), "frame")], list(sd_present = KD2$b7b_sd_present, sd_absent = KD2$b7b_sd_absent,
                                                        absent_cells = KD2$b7b_absent_cells, acts = TRUE))
  }
  info$acts <- vapply(names(on)[on], function(o) isTRUE(info[[o]]$acts), NA)
  list(args = args, info = info, frame_sha256 = unlist(sha), domain = dom, rate = rate)
}
