# L2D_C.F11 library 9: near-bound check with 200,000 resamples; 5.6 partial checks; identity; first lines; checks lines
source("R/kn_l2d_cpl_fc_recompute_8.R")

cell_vectors <- function(s, f, bm = "default", measure = "log_score") {
  mf <- s[[paste0(measure, "_", f)]]; md <- s[[paste0(measure, "_", bm)]]; mT <- s$log_score_T
  ev <- s$truth_valid & s[[paste0("ok_", f)]] & is.finite(mf) & s[[paste0("ok_", bm)]] & is.finite(md) & s$ok_T & is.finite(mT)
  list(dv = tapply((mf - md)[ev], s$base_id[ev], mean), gv = tapply((mT - md)[ev], s$base_id[ev], mean))
}
# rows of row F (and commonmargin) whose interval end lies within 0.005 of 0, -m or +m, re-judged with B resamples
near_bound_rowF <- function(w, rf, cm, B = 200000L, eps = 0.005) {
  out <- list(); sp <- split_defs(w)
  m0 <- unique(cm[, c("form", "m0")])
  cand <- rf[rf$n_base >= 6 & is.finite(rf$margin) & is.finite(rf$gamma_low) & rf$gamma_low > 0, ]
  for (i in seq_len(nrow(cand))) { r <- cand[i, ]
    bnds <- c(zero = 0, minus_m = -r$margin, plus_m = r$margin)
    ends <- c(low = r$D_low, high = r$D_high)
    near <- outer(ends, bnds, function(a, b) abs(a - b)) <= eps
    if (!any(near)) next
    z <- Filter(function(z) z[[1]] == r$split_by && z[[2]] == r$at, sp)[[1]]
    s <- w[z[[3]] & w$set == r$set, ]; v <- cell_vectors(s, r$form)
    key <- sprintf("L2F|boot|%s-U0|l2d_cpl|%s|oracle|lit2|%s|%s|log_score", r$form, r$set, r$split_by, r$at)
    n <- dg_cell(v$dv, v$gv, key, B = B)
    wd <- word_of(n$D, n$D_low, n$D_high, n$gamma, n$gamma_low, n$n_base)
    out[[length(out) + 1]] <- data.frame(where = "rowF", form = r$form, set = r$set, split_by = r$split_by, at = r$at, word_10000 = r$word, D_low = r$D_low, D_high = r$D_high, margin = r$margin,
      D_low_2e5 = n$D_low, D_high_2e5 = n$D_high, gamma_low_2e5 = n$gamma_low, word_2e5 = wd$word, same = identical(r$word, wd$word), stringsAsFactors = FALSE)
  }
  if (length(out)) do.call(rbind, out) else NULL
}
# sign word of a trend or a 5.6 total-error row
sign_word_of <- function(lo, hi, nb) if (nb < 6) "too little to tell" else if (hi < 0) "lower" else if (lo > 0) "higher" else "no difference shown"

build_identity <- function(p, cn, nplan) {
  a_ask <- nrow(p); a_fail <- sum(p$id_a == FALSE, na.rm = TRUE)
  b_ask <- sum(!is.na(p$id_b)); b_fail <- sum(p$id_b == FALSE, na.rm = TRUE)
  c_ask <- sum(!is.na(p$id_c)); c_fail <- sum(p$id_c == FALSE, na.rm = TRUE)
  d_ask <- sum(p$map_identical == TRUE, na.rm = TRUE)
  ons <- sum(p$one_sided == TRUE, na.rm = TRUE)
  tot <- tapply(cn$n, cn$form, sum)
  data.frame(item = c("D", "a", "b", "c", "one_sided", "classes_add_up"), compared = c(d_ask, a_ask, b_ask, c_ask, a_ask, length(tot)),
             failed = c(0L, a_fail, b_fail, c_fail, ons, sum(tot != nplan)), stringsAsFactors = FALSE)
}
