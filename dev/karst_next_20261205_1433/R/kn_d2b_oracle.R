# kn_d2b_oracle.R -- the corrected L1 oracle O-L1b: its frame, its record and its defect stops (step 1.3 of PLAN_Ver6
# 11.4; specification: design/D1b_OL1B.md, revision 1, sha256 c5bedc08..., sections 1, 3 and 5.1).
#
# Version 2 (fix round 1 after the audit of step 1.4, log/D2b_A.md): F9 kn_d2b_check_one_event. Version 1 is kept in
# log/D2b_work/before_fix1/R/ (sha256 91a5cd9b...).
#
# Pure functions on objects already in memory. This file reads no file. The plug-in (R/kn_d2b_fit.R) passes the
# training counts, the truth object (RECORD_SPEC 3, rebuilt in memory), the population's R landscape object, the
# generator, the generating rate, the condition id of the task row and (B7b) the true population at the first time point.
#
# Route (note 5.1, ruling 1 of log/D1b_R.md): no new patch and no new build. O-L1b gives O-L1's two arguments of the
# UNCHANGED stage-2 oracle build (residual_wide, residual_wide_sd; patches/d2/05_d2_OL1.patch) another list of labels.
# The stage-2 files R/kn_d2_*.R are not edited (brief D2b): this file and R/kn_d2b_fit.R add to them. Where the note
# says "in KD2" (patch_of, argument_of, options) the entries are in KD2B below, a copy of KD2 with O-L1b added; KD2
# itself is not changed, so O-L1 and every other stage-2 variant run exactly as in stage 2.
#
# Needs, loaded before this file (R/kn_d2b_plugins.R sources R/kn_d2_plugins.R first): R/kn_d2_lib.R (KD2,
# kn_d2_frame_sha256), R/kn_d2_oracle.R (kn_d2_domain, kn_d2_truth, kn_d2_domain_edges, kn_d2_frame_B7b),
# R/kn_measures.R (km_group_of), the landscape evaluator (rv_landscape_parts through kn_d2_truth).

KD2B <- list(
  version = "D2b Ver2",
  # fix round 1, F11: the record specification an O-L1b record follows (extra$record_spec; the runner's own top-level
  # stamp `record_spec` comes from KR2, which is frozen, and still names sections 10-12)
  record_spec = "design/RECORD_SPEC.md Ver1 + sections 10-13 (2026-12-13)",
  # fix round 1, ruling 1 of log/D2b_A.md: the verdict file of hpc/d2b_identity.sh and the files whose hashes it names
  gate = "log/gate_d2b_identity.txt",
  gate_files = c("R/kn_d2b_oracle.R", "R/kn_d2b_fit.R", "R/kn_d2b_plugins.R", "R/kn_d2b_identity.R"),
  # the two variants of O-L1b (note 3); in ids "O-L1b" and "O-L1b_B7b"
  variants = c("O-L1b", "O-L1b+B7b"),
  # the options a record names, in this order (KD2's with O-L1b after O-L1: `oracle$options` gains the name O-L1b)
  options = c("O-L1", "O-L1b", "O-L2", "O-L3", "O-L4", "B7b"),
  # O-L1b's patch is O-L1's (no new patch, note 1.4 and 5.1); its argument is O-L1's
  patch_of = c(KD2$patch_of, `O-L1b` = KD2$patch_of[["O-L1"]]),
  argument_of = c(KD2$argument_of, `O-L1b` = KD2$argument_of[["O-L1"]]),
  # the scale of a widened state: O-L1's (note 1.4)
  wide_sd = KD2$wide_sd,
  # the mark each L1 group carries (note 2; mark_expected of note 3)
  mark_of_group = c(chr = "chromosome", ctx = "context", iso = "isolated")
)

# The options of an O-L1b variant: a named logical over KD2B$options. Only the two names of note 3; any other name is an
# error (the stage-2 variants are D2's, R/kn_d2_lib.R kn_d2_options). O-L1 and O-L1b are never on together (note 1.4).
kn_d2b_options <- function(variant) {
  stopifnot(is.character(variant), length(variant) == 1L)
  if (!(variant %in% KD2B$variants)) stop("not an O-L1b variant: ", variant, call. = FALSE)
  on <- stats::setNames(rep(FALSE, length(KD2B$options)), KD2B$options)
  on[["O-L1b"]] <- TRUE
  on[["B7b"]] <- identical(variant, "O-L1b+B7b")
  kn_d2b_check_options(on)
  on
}
kn_d2b_check_options <- function(on) {
  if (isTRUE(on[["O-L1"]]) && isTRUE(on[["O-L1b"]])) stop("O-L1 and O-L1b are both on (they are never on together, design/D1b_OL1B.md 1.4)", call. = FALSE)
  invisible(TRUE)
}

# The `patch_sha256` of an O-L1b record: "<option>:<sha256 of the option's patch file>" for each option set, in the order
# of KD2B$options, joined by ";" (as kn_d2_patch_sha256). O-L1b names O-L1's patch file.
kn_d2b_patch_sha256 <- function(variant, identity) {
  on <- kn_d2b_options(variant)
  opt <- names(on)[on]
  paste(paste0(opt, ":", unname(identity$patches[KD2B$patch_of[opt]])), collapse = ";")
}

# The kind of mark of an R landscape object (note 3, `mark_kind`; log/D1b_R.md F1: the fields of the R object, not the
# drv_iso_* names of the C++ interface): "none" when the family is not "V"; else "chromosome" when any(drv_ctx == 0),
# "context" when any(drv_ctx == 1), "isolated" when iso_threshold > 0, joined by "+" in this order.
# A "V" landscape with none of the three gives NA (a defect: the plug-in stops).
kn_d2b_mark_kind <- function(landscape) {
  if (!identical(landscape$family, "V")) return("none")
  ctx <- landscape$drv_ctx
  iso <- landscape$iso_threshold
  k <- c(chromosome = any(ctx == 0L), context = any(ctx == 1L), isolated = length(iso) == 1L && is.finite(iso) && iso > 0)
  if (!any(k)) return(NA_character_)
  paste(names(k)[k], collapse = "+")
}
# The mark the condition's group carries (note 3, `mark_expected`): chr, ctx, iso by km_group_of; NA for every other
# condition (O-L1b is not defined there).
kn_d2b_mark_expected <- function(condition_id) unname(KD2B$mark_of_group[km_group_of(condition_id)])

# The checks of note 1.1 on the driver multiplier D(k) of the domain states (stops with a defect, as for the rates):
#   * where a state is a node of the truth object, its multiplier equals truth$nodes$multiplier (exactly, NA pattern too);
#   * the multiplier at each end of a step (`ends`, row indices) is finite and above 0.
kn_d2b_check_multiplier <- function(dom, multiplier, truth, ends) {
  if (length(multiplier) != length(dom$labels)) stop("the driver multiplier has another length than the domain", call. = FALSE)
  if (is.null(truth$nodes$multiplier)) stop("the truth object's node table has no multiplier column", call. = FALSE)
  at <- match(dom$labels, truth$nodes$karyotype)
  same <- !is.na(at)
  nm <- as.numeric(truth$nodes$multiplier[at[same]])
  mine <- multiplier[same]
  if (!identical(is.na(nm), is.na(mine)) || any(nm != mine, na.rm = TRUE))
    stop("the driver multipliers of the domain states differ from the truth object's node table", call. = FALSE)
  m <- multiplier[ends]
  if (any(!is.finite(m) | m <= 0)) stop(sum(!is.finite(m) | m <= 0), " end(s) of a step have a driver multiplier that is not finite or not above 0", call. = FALSE)
  invisible(TRUE)
}

# O-L1b. The odd ends of the large steps (note 1.2):
#   step         two states of the domain one copy apart, at least one observed, both with a true rate (as O-L1)
#   large        |true rate difference| >= theta (as O-L1)
#   marked       a state whose driver multiplier is not 1 (exact comparison)
#   event step   a step whose two ends have different multipliers (exact)
#   odd step     a large event step (a step with a defined odd end)
#   odd end      each marked end of an odd step; the widened states are the odd ends
# `multiplier`: D(k) of each domain state (kn_d2_truth()$multiplier). The checks of note 1.1 are the caller's
# (kn_d2b_check_multiplier, before this call); the bounds of note 1.4 are checked here and stop with a defect.
# Returns the fields of note 3 that come from the frame (mark_kind, mark_expected, wide_sd and acts are added by
# kn_d2b_oracle).
kn_d2b_frame_L1b <- function(dom, rate, theta, multiplier) {
  e <- kn_d2_domain_edges(dom)
  lo <- e[, "lo"]; hi <- e[, "hi"]
  observed <- dom$total > 0
  dr <- rate[hi] - rate[lo]
  step <- (observed[lo] | observed[hi]) & is.finite(dr)
  large <- step & is.finite(theta) & abs(dr) >= theta
  marked <- !is.na(multiplier) & multiplier != 1
  event <- step & multiplier[lo] != multiplier[hi]        # the ends of a step are finite (checked before), so no NA here
  event[!step] <- FALSE
  odd <- large & event
  wide <- sort(unique(c(lo[odd & marked[lo]], hi[odd & marked[hi]])))
  out <- list(wide = sort(dom$labels[wide], method = "radix"), theta = theta, n_pairs = nrow(e), n_steps = sum(step), n_large = sum(large),
              n_event_steps = sum(event), n_odd_steps = sum(odd), n_odd_two = sum(odd & marked[lo] & marked[hi]),
              n_large_unmarked = sum(large & !marked[lo] & !marked[hi]),
              n_large_same = sum(large & marked[lo] & marked[hi] & !event),
              n_wide = length(wide), n_wide_marked = sum(marked[wide]), n_wide_major = sum(wide <= dom$n_major),
              n_wide_observed = sum(observed[wide]), n_wide_up = sum(multiplier[wide] > 1), n_wide_down = sum(multiplier[wide] < 1),
              n_marked = sum(marked), n_marked_observed = sum(marked & observed),
              reference_marked = marked[[dom$reference]], reference_wide = dom$reference %in% wide)
  kn_d2b_check_bounds(out)
  out
}
# The bounds of note 1.4 on a frame's counts (stops with a defect): every widened state is marked; at most two widened
# states per odd step; no more widened states than marked ones.
kn_d2b_check_bounds <- function(x) {
  if (x$n_wide_marked != x$n_wide) stop("O-L1b widened a state without the mark (n_wide_marked ", x$n_wide_marked, " != n_wide ", x$n_wide, ")", call. = FALSE)
  if (x$n_wide > x$n_odd_steps + x$n_odd_two) stop("O-L1b widened more states (", x$n_wide, ") than n_odd_steps + n_odd_two (", x$n_odd_steps + x$n_odd_two, ")", call. = FALSE)
  if (x$n_wide > x$n_marked) stop("O-L1b widened more states (", x$n_wide, ") than are marked (", x$n_marked, ")", call. = FALSE)
  invisible(TRUE)
}
# Fix round 1 (log/D2b_A.md F9): in chr and ctx the multiplier is D in {1, m} with m > 1 (note 1.4: one event), so no
# step has two odd ends and no widened state has a multiplier below 1. A failure is a defect stop (the landscape is not
# what its group says). Not checked in iso (m and 1/m).
kn_d2b_check_one_event <- function(x, mark_kind) {
  if (!(mark_kind %in% c("chromosome", "context"))) return(invisible(TRUE))
  if (x$n_odd_two != 0L) stop("O-L1b in a ", mark_kind, " landscape found ", x$n_odd_two, " step(s) with two odd ends (one event: D in {1, m})", call. = FALSE)
  if (x$n_wide_down != 0L) stop("O-L1b in a ", mark_kind, " landscape widened ", x$n_wide_down, " state(s) with a multiplier below 1 (one event: D in {1, m}, m > 1)", call. = FALSE)
  invisible(TRUE)
}

# Everything an O-L1b variant gives the fit (the counterpart of kn_d2_oracle for the two O-L1b variants).
#   variant        "O-L1b" or "O-L1b+B7b"
#   counts, dt, beta   the training counts (two time points), the interval and the rate given to the fit
#   truth          the truth object of the data set (RECORD_SPEC 3); summary$theta is the large-step threshold
#   landscape, generator, beta_own   the population's R landscape object, its generator and its generating rate
#   condition_id   the task row's condition (mark_expected)
#   snapshot0      the true population at the first time point (B7b only; may be NULL otherwise)
# Stops (a defect of the plug-in or its inputs; no record is written) on: a condition outside chr, ctx, iso; a mark of the
# landscape that is not the condition's; the checks of note 1.1; the bounds of note 1.4; O-L1 with O-L1b; and (fix round 1,
# F9) in chr and ctx a step with two odd ends or a widened state with a multiplier below 1.
# Returns `args`, `info`, `frame_sha256`, `domain`, `rate` as kn_d2_oracle does, and `multiplier`.
kn_d2b_oracle <- function(variant, counts, dt, beta, truth, landscape, generator, beta_own, condition_id, snapshot0 = NULL) {
  on <- kn_d2b_options(variant)
  # the mark (note 3, F1): from the R landscape object, cross-checked with the condition's group
  mark_expected <- kn_d2b_mark_expected(condition_id)
  if (length(mark_expected) != 1L || is.na(mark_expected))
    stop("O-L1b is not defined for condition ", condition_id, " (group ", km_group_of(condition_id), "; defined in chr, ctx, iso only)", call. = FALSE)
  mark_kind <- kn_d2b_mark_kind(landscape)
  if (is.na(mark_kind)) stop("the landscape has a driver layer with none of the three kinds of mark", call. = FALSE)
  if (!identical(mark_kind, mark_expected)) stop("mark mismatch: the landscape carries '", mark_kind, "', the condition ", condition_id, " expects '", mark_expected, "'", call. = FALSE)
  # domain and truth: the same steps as kn_d2_oracle (R/kn_d2_oracle.R), with the multiplier kept
  dom <- kn_d2_domain(counts, dt, beta)
  tr <- kn_d2_truth(dom$karyotypes, landscape, generator, beta_own)
  rate <- tr$rate
  multiplier <- tr$multiplier
  at <- match(dom$labels, truth$nodes$karyotype)
  same <- !is.na(at)
  if (!any(same)) stop("no state of the domain is a node of the truth object", call. = FALSE)
  node_rate <- truth$nodes$rate[at[same]]
  if (!identical(is.na(node_rate), is.na(rate[same])) || any(node_rate != rate[same], na.rm = TRUE)) {
    stop("the true rates of the domain states differ from the truth object's node table", call. = FALSE)
  }
  # note 1.1: the multiplier against the node table, and finite and above 0 at every end of a step
  e <- kn_d2_domain_edges(dom)
  observed <- dom$total > 0
  step <- (observed[e[, "lo"]] | observed[e[, "hi"]]) & is.finite(rate[e[, "hi"]] - rate[e[, "lo"]])
  kn_d2b_check_multiplier(dom, multiplier, truth, unique(c(e[step, "lo"], e[step, "hi"])))
  args <- list(); sha <- list()
  info <- list(variant = variant, options = on, version = KD2B$version, d2_version = KD2$version,
               domain = list(n_states = length(dom$labels), n_major = dom$n_major, reference = dom$labels[[dom$reference]],
                             n_in_node_table = sum(same), n_true_rate = sum(is.finite(rate)), birth_rate = dom$birth_rate))
  l1b <- kn_d2b_frame_L1b(dom, rate, truth$summary$theta, multiplier)
  kn_d2b_check_one_event(l1b, mark_kind)
  if (length(l1b$wide)) { args$residual_wide <- l1b$wide; args$residual_wide_sd <- KD2B$wide_sd; sha$`O-L1b` <- kn_d2_frame_sha256(l1b$wide) }
  info$`O-L1b` <- c(l1b, list(mark_kind = mark_kind, mark_expected = mark_expected, wide_sd = KD2B$wide_sd, acts = l1b$n_wide > 0L))
  if (on[["B7b"]]) {
    b <- kn_d2_frame_B7b(dom, snapshot0, dom$depth0)
    args$initial_prior_override <- b$frame
    sha$B7b <- kn_d2_frame_sha256(b$frame)
    info$B7b <- c(b[setdiff(names(b), "frame")], list(sd_present = KD2$b7b_sd_present, sd_absent = KD2$b7b_sd_absent,
                                                        absent_cells = KD2$b7b_absent_cells, acts = TRUE))
  }
  info$acts <- vapply(names(on)[on], function(o) isTRUE(info[[o]]$acts), NA)
  list(args = args, info = info, frame_sha256 = unlist(sha), domain = dom, rate = rate, multiplier = multiplier)
}
