# L2D_C.F11 library 5: row F, levels, common margin, trends, sentences (5.2, 5.4, 5.5)
source("R/kn_l2d_cpl_fc_recompute_3.R")
sg <- function(x, d = 3) as.character(signif(x, d))
pos_word <- function(lo, hi) if (is.na(lo) || is.na(hi)) NA_character_ else if (hi < 0) "below 0" else if (lo > 0) "above 0" else "across 0"

word_of <- function(D, lo, hi, g, glo, nb) {
  # S4 10.1: tested in this order
  if (is.na(nb) || nb < 6) return(list(word = "no word", margin = NA_real_))
  m <- 0.10 * g   # the margin is tabled wherever Gamma-hat exists; it is used only where Gamma's interval lies above 0
  if (!(is.finite(glo) && glo > 0)) return(list(word = "open", margin = m))
  wd <- if (D < -m && hi < 0) "cost" else if (D > m && lo > 0) "help" else if (lo >= -m && hi <= m) "none" else "open"
  list(word = wd, margin = m)
}
label_F <- function(nb, glo, lo, hi, m) {
  if (nb < 6) return("not evaluable")
  if (!(is.finite(glo) && glo > 0)) return("no headroom")
  if (lo > 0) return("better")
  if (hi < 0) return("worse")
  if (lo >= -m && hi <= m) return("no change")
  "unclear"
}
row_sentence <- function(f, row, word, D, lo, hi, g, glo, ratio, rlo, rhi, share) {
  fn <- paste0("`", f, "`")
  if (row == "fail") return(sprintf("%s gives no forecast in %s%% of the cases where `U0` does. The forecast row is not read.", fn, sg(100 * share)))
  if (row == "open (counts)") return("Too little to tell.")
  if (word == "cost") return(sprintf("%s costs in forecasts: the log score falls by %s [%s, %s] nat per cell, which is %s%% [%s%%, %s%%] of the headroom.", fn, sg(D), sg(lo), sg(hi), sg(100 * ratio), sg(100 * rlo), sg(100 * rhi)))
  if (word == "help") return(sprintf("%s helps in forecasts on these simulations: %s [%s, %s], %s%% [%s%%, %s%%] of the headroom. The simulator holds no general direction, so this is a property of its landscapes.", fn, sg(D), sg(lo), sg(hi), sg(100 * ratio), sg(100 * rlo), sg(100 * rhi)))
  if (word == "none") return("No material difference in forecasts: the change is within one tenth of the headroom.")
  sprintf("Too little to tell within the margin: %s [%s, %s] nat per cell; its interval lies %s; headroom %s.", sg(D), sg(lo), sg(hi), pos_word(lo, hi), if (is.finite(glo) && glo > 0) sg(g) else "none measured")
}

# unit-level data for row F's fail columns, per cell
fail_counts <- function(s, f) {
  ls_d <- s$log_score_default; ls_f <- s[[paste0("log_score_", f)]]
  den <- s$truth_valid & s$ok_default & is.finite(ls_d)
  num <- den & !(s[[paste0("ok_", f)]] & is.finite(ls_f))
  c(den = sum(den), num = sum(num))
}

build_rowF <- function(w, cells) {
  out <- list()
  cl <- cells[cells$measure == "log_score", ]
  sp <- split_defs(w)
  for (i in seq_len(nrow(cl))) {
    r <- cl[i, ]; f <- sub("-U0$", "", r$pair)
    z <- Filter(function(z) z[[1]] == r$split_by && z[[2]] == r$at, sp)[[1]]
    s <- w[z[[3]] & w$set == r$set, ]
    fc <- fail_counts(s, f)
    share <- if (fc[["den"]] > 0) fc[["num"]] / fc[["den"]] else NA_real_
    wd <- word_of(r$D, r$D_low, r$D_high, r$gamma, r$gamma_low, r$n_base)
    row <- if (!is.na(share) && share > 0.05) "fail" else if (r$n_base < 6) "open (counts)" else wd$word
    word <- wd$word
    sent <- row_sentence(f, row, word, r$D, r$D_low, r$D_high, r$gamma, r$gamma_low, r$ratio, r$ratio_low, r$ratio_high, share)
    hr <- is.finite(r$gamma_low) && r$gamma_low > 0
    out[[i]] <- data.frame(form = f, member = r$member, set = r$set, group = r$group, level = r$level, axis = r$axis, axis_label = r$axis_label, axis_own_event = r$axis_own_event,
      split_by = r$split_by, at = r$at, main = r$main, n_fail_den = fc[["den"]], n_fail_num = fc[["num"]], share_no_forecast = if (is.na(share)) 0 else share, n_not_complete = 0L,
      n_base = r$n_base, fewer_than_10_bases = r$fewer_than_10_bases, D = r$D, D_low = r$D_low, D_high = r$D_high, gamma = r$gamma, gamma_low = r$gamma_low, gamma_high = r$gamma_high,
      margin = wd$margin, ratio = r$ratio, ratio_low = r$ratio_low, ratio_high = r$ratio_high, word = word, row = row, sentence = sent,
      label_F = label_F(r$n_base, r$gamma_low, r$D_low, r$D_high, wd$margin),
      within_margin = if (r$n_base < 6 || !hr) FALSE else (r$D_low >= -wd$margin && r$D_high <= wd$margin),
      headroom = if (r$n_base < 6) FALSE else hr, stringsAsFactors = FALSE)
  }
  do.call(rbind, out)
}

# per-set main-cell unit frame for form f
main_units <- function(w, f, set) {
  s <- w[w$set == set, ]
  ev <- s$truth_valid & s$ok_default & s[[paste0("ok_", f)]] & s$ok_T & is.finite(s$log_score_default) & is.finite(s[[paste0("log_score_", f)]]) & is.finite(s$log_score_T)
  s <- s[ev, ]
  data.frame(base_id = s$base_id, dataset_id = s$dataset_id, generator = s$generator, design_id = s$design_id, horizon = s$horizon,
             d = s[[paste0("log_score_", f)]] - s$log_score_default, g = s$log_score_T - s$log_score_default,
             start_T = s$start_share_T, start_def = s$start_share_default, cov_T = s$coverage_T, cov_def = s$coverage_default, stringsAsFactors = FALSE)
}
