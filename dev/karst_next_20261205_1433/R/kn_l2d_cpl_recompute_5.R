# Independent re-computation: the curve readings (r3 8.6 items 1-5; COUPLING 14.2). L2D_C.14.
LEVELS <- c("str","m0p50","m0p25","p0p00","p0p25")
LEVEL_LABEL <- c(str = "str", m0p50 = "-0.5", m0p25 = "-0.25", p0p00 = "0", p0p25 = "+0.25")
# words along the curve from my cells (main cell of a level: common set, split none)
rc_curve_words <- function(cell, arm_i, cond = "cpl") {
  sfx <- if (cond == "cpl-chr") "_chr" else ""
  x <- cell[cell$arm == arm_i & unit_set == "common" & split_by == "none" & measure %in% c("Cu","Ci") & stratum_set %in% paste0(LEVELS, sfx)]
  x[, level_id := sub("_chr$", "", stratum_set)]
  x[, ratio := measure][, t := ifelse(ratio == "Cu", 0.05, 0.02)]
  x[, word := mapply(rc_word, median, lo, hi, t, n_base)]
  x[, sign_word := mapply(rc_sign, lo, hi, n_base)]
  x[, end_near_bound := mapply(rc_near, lo, hi, t)]
  x[, axis_label := LEVEL_LABEL[level_id]]
  x[, .(form, ratio, level_id, axis_label, arm, stratum_set, n_base, median, lo, hi, word, sign_word, t, end_near_bound)]
}
# the three sentences of reading 1 for one form and ratio; w, s = words and sign words in the order of LEVELS
rc_curve_sentence <- function(w, s, lab = LEVEL_LABEL) {
  n <- length(w)
  # pays from: the longest run of "help" ending at the top level
  pf <- NA; for (i in n:1) { if (!is.na(w[i]) && w[i] == "help") pf <- i else break }
  cu <- NA; for (i in 1:n) { if (!is.na(w[i]) && w[i] == "cost") cu <- i else break }
  a <- NA; for (i in 1:n) { if (!is.na(s[i]) && s[i] == "higher") a <- i else break }
  b <- NA; for (i in n:1) { if (!is.na(s[i]) && s[i] == "lower") b <- i else break }
  list(pays_from = if (is.na(pf)) NA_character_ else lab[pf], costs_up_to = if (is.na(cu)) NA_character_ else lab[cu],
       sign_a = if (is.na(a) || is.na(b)) NA_character_ else lab[a], sign_b = if (is.na(a) || is.na(b)) NA_character_ else lab[b])
}
# least-squares slope
rc_ls <- function(x, y) { if (length(x) < 3L || var(x) == 0) return(NA_real_); sum((x - mean(x)) * (y - mean(y))) / sum((x - mean(x))^2) }
rc_trend_word <- function(n, lo, hi) {
  if (n < 5L) return("too little to tell")
  if (hi < 0) "falls with weaker coupling" else if (lo > 0) "rises" else "no trend shown"
}
# trend within base for a table of per-base per-level values (cols base_id, level_id, y) against x (cols base_id, level_id, x)
rc_trend <- function(df, key) {
  s <- df[, .(slope = rc_ls(x, y), n = .N), by = base_id][n >= 3L & is.finite(slope)]
  ce <- rc_cell(s$slope, s$base_id, key)
  list(n_base = nrow(s), median = ce$median, lo = ce$lo, hi = ce$hi, seed = ce$seed, slopes = s)
}
