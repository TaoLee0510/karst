# kn_ua_kh.R -- K_h and C_M of design/D_UA_STAGE1_r4.md 5.2 (the file named in its 8.4). Pure functions; reads nothing.
# Sourced by R/kn_ua_s1_lib.R.
#
# For a map M with values v, true values f (division rates, ref_set field `fitness`), true cell shares w on day h
# (truth_on_U / truth_cells) and S = karyotypes of M with w > 0:
#   K_h = log sum(w~ exp(h e)) - h sum(w~ e),  e = v - f,  w~ = w / sum_S w,  C_M = sum_S w.

# log(sum(exp(a))) without overflow.
kus_logsumexp <- function(a) { m <- max(a); m + log(sum(exp(a - m))) }

# K_h from shares w, errors e (same order, shares need not sum to 1) and horizon h. NA for an empty set.
kus_kh_value <- function(w, e, h) {
  if (!length(w)) return(NA_real_)
  wt <- w / sum(w)
  kus_logsumexp(log(wt) + h * e) - h * sum(wt * e)
}

# One map on one day. `map`: data frame k, mean. `truth_on_U`: named true counts; `truth_cells`: their total with the cells outside U;
# `f`: named true values; `h`: day. A karyotype with true cells but without a finite true value is left out of S and counted.
# Kh_eq: the value of equal fitness on the same S (e = -f; K_h does not change with a constant added to all values).
kus_kh_map <- function(map, truth_on_U, truth_cells, f, h) {
  k <- as.character(map$k)
  w <- stats::setNames(numeric(length(k)), k)
  hit <- intersect(k, names(truth_on_U))
  w[hit] <- as.numeric(truth_on_U[hit]) / truth_cells
  v <- stats::setNames(as.numeric(map$mean), k)
  on <- k[w[k] > 0]
  fv <- stats::setNames(as.numeric(f)[match(on, names(f))], on)
  nofin <- on[!is.finite(fv)]
  S <- on[is.finite(fv)]
  C <- sum(w[S])
  e <- v[S] - fv[S]
  list(n_S = length(S), C = C, Kh = kus_kh_value(w[S], e, h), Kh_eq = kus_kh_value(w[S], -fv[S], h), n_nofinite = length(nofin))
}
