# kn_ua_f1c.R -- the offsets of start option F1c (design/D_UA_STAGE2A_r3.md 3). Pure functions; reads nothing. needs_truth = FALSE: it never opens a population, a target record or U.
# A new file of line UA, step 2A.2 part A. Needs R/kn_ua_s2a_lib.R (kua2_defect).
#
# eta(k) = sum_c b1_c (k_c - x_c) + sum_c b2_c (k_c - x_c)^2;  o_i = eta(k_i) - sum_D c_j eta(k_j) / sum_D c_j  (c: cells at the start).
# D: karyotypes of P0 that are off R_d and dropped (a training cell, outside the fit domain). F1c = F1b if D has at most one member or the fit has no observed_level.
# Birth rate exp(observed_level + o_i), net rate (2 P_i - 1) b_i - F, value (net + level) / v_i. Against F1b the value therefore moves by
#   delta_i = (2 P_i - 1) (exp(observed_level + o_i) - exp(observed_level)) / v_i,
# the same at mean_g0 and at mean_model and in every draw.

# Dosage (b1) and curvature (b2) coefficients: groups 1 and 2 of sparse_joint_design (intercept, p dosage, p curvature, shell).
kua2_design_coef <- function(coefficients, centre) {
  p <- length(centre)
  if (length(coefficients) != 2L * p + 2L) kua2_defect(sprintf("the trend has %d coefficients, not %d for %d chromosomes", length(coefficients), 2L * p + 2L, p))
  list(b1 = as.numeric(coefficients[1L + seq_len(p)]), b2 = as.numeric(coefficients[1L + p + seq_len(p)]))
}
kua2_eta <- function(keys, b1, b2, centre) {
  parts <- strsplit(as.character(keys), ".", fixed = TRUE)
  if (any(lengths(parts) != length(centre))) kua2_defect("a karyotype has another number of chromosomes than the trend's centre")
  k <- matrix(as.numeric(unlist(parts, use.names = FALSE)), ncol = length(centre), byrow = TRUE)
  dx <- sweep(k, 2L, centre, "-")
  as.numeric(dx %*% b1 + (dx^2) %*% b2)
}

# `bundle`: nodes (k, on_p0, on_rd, dropped, cells_p0, self, v), trend (coefficients, centre), observed_level (NULL or named log_birth). `offset_on = FALSE`: the offset switched off.
# Returns list(delta: one number per node (0 outside D), o: offsets named by karyotype (D), D, applied, reason, max_abs_offset).
kua2_f1c_offsets <- function(bundle, offset_on = TRUE) {
  n <- bundle$nodes
  isD <- n$on_p0 & !n$on_rd & n$dropped
  D <- n$k[isD]
  delta <- numeric(nrow(n))
  none <- function(reason) list(delta = delta, o = stats::setNames(numeric(length(D)), D), D = D, applied = FALSE, reason = reason, max_abs_offset = 0)
  if (!isTRUE(offset_on)) return(none("switched off"))
  if (length(D) <= 1L) return(none("at most one dropped karyotype off R_d"))
  if (is.null(bundle$observed_level)) return(none("the fit has no observed_level"))
  cc <- n$cells_p0[isD]
  if (any(!(cc > 0))) kua2_defect("a dropped starting karyotype has no starting cell")
  co <- kua2_design_coef(bundle$trend$coefficients, bundle$trend$centre)
  eta <- kua2_eta(D, co$b1, co$b2, bundle$trend$centre)
  o <- eta - sum(cc * eta) / sum(cc)
  lvl <- unname(bundle$observed_level[["log_birth"]])
  delta[isD] <- (2 * n$self[isD] - 1) * (exp(lvl + o) - exp(lvl)) / n$v[isD]
  list(delta = delta, o = stats::setNames(o, D), D = D, applied = TRUE, reason = "", max_abs_offset = max(abs(o)))
}
# The draws of F1c: the F1b draws plus the same fixed amount per node.
kua2_f1c_draws <- function(draws, offsets) draws + offsets$delta
