# L2D_C.F11 library 7: trend table and trend sentences (5.4)
source("R/kn_l2d_cpl_fc_recompute_6.R")
KR$span <- KR$axis[["p0p25"]] - KR$axis[["str"]]
KR$axis_lab <- c(cpl = "realised coupling at the frequent karyotypes", "cpl-chr" = "coupling of the level, measured without events")
KR$own_str <- "m0p50 -0.650; m0p25 -0.079; p0p00 -0.098; p0p25 -0.018"
build_trend_table <- function(trs) {
  out <- list()
  for (t in trs) {
    grp <- t$group; lab <- KR$axis_lab[[grp]]; own <- if (grp == "cpl-chr") KR$own_str else NA_character_
    mk <- function(trend, x, key, ch = TRUE, lost_share = NA_real_, lost = NA_character_) {
      wd <- slope_word(x$low, x$high)
      data.frame(form = t$form, group = grp, trend = trend, axis_label = lab, axis_own_event_medians = own, n = x$n, slope = x$slope, low = x$low, high = x$high, word = wd, code = word_code(wd),
                 change_first_to_last = if (ch) x$slope * KR$span else NA_real_, change_low = if (ch) x$low * KR$span else NA_real_, change_high = if (ch) x$high * KR$span else NA_real_,
                 lost_share = lost_share, lost_by_level = lost, key = key, seed = km_seed(key), stringsAsFactors = FALSE)
    }
    out[[length(out) + 1]] <- mk("trend1", t$t1, t$key1)
    out[[length(out) + 1]] <- mk("paired", t$tp, paste0(t$key1, "|paired"))
    x2 <- t$t2; if (is.na(x2$slope) && x2$n >= 3 && !is.na(x2$lost_share) && x2$lost_share > 0.05) { x2$low <- NA_real_; x2$high <- NA_real_ }
    out[[length(out) + 1]] <- mk("trend2", x2, t$key2, ch = FALSE, lost_share = x2$lost_share, lost = x2$lost_by_level)
    out[[length(out) + 1]] <- data.frame(form = t$form, group = grp, trend = "trend1_set_level", axis_label = NA_character_, axis_own_event_medians = own, n = NA_integer_, slope = NA_real_, low = NA_real_, high = NA_real_,
        word = NA_character_, code = NA_character_, change_first_to_last = NA_real_, change_low = NA_real_, change_high = NA_real_, lost_share = NA_real_, lost_by_level = NA_character_,
        key = paste0(t$key1, "|set"), seed = km_seed(paste0(t$key1, "|set")), stringsAsFactors = FALSE)
  }
  do.call(rbind, out)
}
d_at <- function(rf, f, set) { r <- rf[rf$form == f & rf$set == set & rf$split_by == "none", ]; list(word = if (r$D_high < 0) "below 0" else if (r$D_low > 0) "above 0" else "not resolved", lo = r$D_low) }
trend_sentence <- function(f, grp, tt, rf) {
  a <- tt[tt$form == f & tt$group == grp & tt$trend == "trend1", ]; p <- tt[tt$form == f & tt$group == grp & tt$trend == "paired", ]; b <- tt[tt$form == f & tt$group == grp & tt$trend == "trend2", ]
  chr <- grp == "cpl-chr"; sfx <- if (chr) "_chr" else ""
  s1 <- paste0("str", sfx); s5 <- paste0("p0p25", sfx)
  d1 <- d_at(rf, f, s1); d5 <- d_at(rf, f, s5)
  dtxt <- sprintf("D is %s at `%s` (about -0.59) and %s at `%s` (about +0.05).", d1$word, s1, d5$word, s5)
  axtxt <- if (chr) paste0(" The axis is the coupling of the level, measured without events; the event condition's own medians stand beside, not in the order of the levels (", gsub("; ", ", ", KR$own_str), "; str none), and no trend is read on them.") else ""
  phrase <- if (chr) "the coupling of the level, measured without events" else "the realised coupling"
  X <- function(w) if (w == "in favour of the form") "in favour of" else "against"
  fn <- paste0("`", f, "`: ")
  wa <- a$word; wp <- p$word; wb <- b$word
  gloss <- function(w) paste0("as ", phrase, " weakens from about -0.6 to about +0.05.")
  if (wa == "too little to tell") { rule <- 1; txt <- paste0("Too little to tell in nat per cell. Trend 2: ", wb, ".") }
  else if (wp == "too little to tell") { rule <- 2; txt <- sprintf("The trend cannot be checked on the same data sets. No direction is stated. Trend 1: %s [%s, %s] nat per cell per unit of coupling.", sg(a$slope), sg(a$low), sg(a$high)) }
  else if (wa != wp) { rule <- 3; txt <- sprintf("The trend depends on which data sets are compared. No direction is stated. Trend 1: %s [%s, %s] nat per cell per unit of coupling; on the same data sets: %s [%s, %s] nat per cell per unit of coupling.", sg(a$slope), sg(a$low), sg(a$high), sg(p$slope), sg(p$low), sg(p$high)) }
  else if (wa != "no trend shown") {
    gl <- if (wa == "in favour of the form" && d5$lo > 0) " The form gains." else if (wa == "against the form" && d5$word == "below 0") " The form loses." else ""
    if (wb == "too little to tell") { rule <- 4; txt <- sprintf("In nat per cell the difference changes %s the form. Relative to the headroom it is too little to tell, %s%s", X(wa), gloss(), gl) }
    else if (wb == wa) { rule <- 5; txt <- sprintf("The difference changes %s the form, in nat per cell and relative to the headroom, %s%s", X(wa), gloss(), gl) }
    else if (wb == "no trend shown") { rule <- 7; txt <- sprintf("The difference in nat per cell changes with the level. Relative to the headroom no trend is shown.%s", gl) }
    else { rule <- 6; txt <- "The two scales disagree. No direction is stated." }
    txt <- paste0(txt, "")
  } else {
    if (wb == "too little to tell") { rule <- 8; txt <- "In nat per cell no trend is shown. Relative to the headroom it is too little to tell." }
    else if (wb == "no trend shown") { rule <- 10; txt <- "No trend is shown." }
    else { rule <- 9; txt <- sprintf("Relative to the headroom the difference changes %s the form. In nat per cell no trend is shown.", X(wb)) }
  }
  data.frame(form = f, group = grp, kind = "trend", rule = rule, text = paste0(fn, txt, " ", dtxt, axtxt), stringsAsFactors = FALSE)
}
