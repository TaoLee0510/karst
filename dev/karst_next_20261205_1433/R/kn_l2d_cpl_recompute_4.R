# Independent re-computation: words, sign words, rows (r3 6.4; U3U4 14.3). L2D_C.14.
rc_word <- function(med, lo, hi, t, n) {
  if (is.na(n) || n < 5L || is.na(med) || is.na(lo) || is.na(hi)) return("open")
  if (med > 1 + t && lo > 1) return("cost")
  if (med < 1 - t && hi < 1) return("help")
  if (lo >= 1 - t && hi <= 1 + t) return("none")
  "open"
}
rc_sign <- function(lo, hi, n) {
  if (is.na(n) || n < 5L || is.na(lo)) return("too little to tell")
  if (lo > 1) "higher" else if (hi < 1) "lower" else "no difference shown"
}
rc_near <- function(lo, hi, t) {
  if (is.na(lo) || is.na(hi)) return(FALSE)
  b <- c(1 - t, 1, 1 + t)
  any(abs(lo - b) < 0.005) || any(abs(hi - b) < 0.005)
}
# the words table from my cells
rc_words <- function(cell) {
  x <- cell[measure %in% c("Cu","Cu_n","Ci","Ci_n")]
  x[, ratio := sub("_n$", "", measure)][, scale := ifelse(grepl("_n$", measure), "net", "raw")]
  x[, t := ifelse(ratio == "Cu", 0.05, 0.02)]
  x[, word := mapply(rc_word, median, lo, hi, t, n_base)]
  x[, end_near_bound := mapply(rc_near, lo, hi, t)]
  x[, .(stratum_set, arm, rate_set, unit_set, split_by, level, form, ratio, scale, median, lo, hi, t, n_base, word, end_near_bound)]
}

# planned fits per (stratum set, arm, form) from the fits table
rc_health <- function(fits) {
  f <- copy(fits)
  f[, form_u := ifelse(form == "U4", setting, form)]
  f[, sset := ifelse(cond_group == "cpl-chr", paste0(level_id, "_chr"), level_id)]
  f[, err := status == "error"]
  h <- f[, .(n_planned = .N, n_ok = sum(status == "ok"), n_error_recorded = sum(status == "error"),
             n_failed_final = sum(!(file_state %in% c("ok")) & status != "error"), n_not_complete = sum(file_state != "ok")),
         by = .(stratum_set = sset, arm, form = form_u)]
  h[, share_failed := (n_error_recorded + n_failed_final) / n_planned]
  h
}
rc_row_of <- function(wCu, wCi, nCu, nCi, n_one, share_failed, strict) {
  if (is.na(share_failed)) share_failed <- 0
  if (share_failed > 0.05) return(c("fail", NA))
  if (is.na(nCu) || is.na(nCi) || nCu < 10L || nCi < 10L || is.na(n_one) || n_one < 200L) return(c("open", "counts"))
  if ((wCu == "cost" || wCi == "cost") && wCu != "help" && wCi != "help") return(c("cost", NA))
  if ((wCu == "help" || wCi == "help") && wCu != "cost" && wCi != "cost") return(c("help", NA))
  if ((wCu == "cost" && wCi == "help") || (wCu == "help" && wCi == "cost")) return(c("mixed", NA))
  if (!strict) { if (wCu == "none" && wCi %in% c("none", "open")) return(c("none", NA)) }
  else { if (wCu == "none" && wCi == "none") return(c("none", NA)) }
  c("open", "other")
}
