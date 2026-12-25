# fc part 7 (M6 interval keys): copy of part 8 that keeps the per-base values; then tries the key form of the brief.
# part 8: M6 (event chromosomes at the founder), from the units table. Event units are derived here from the multipliers
# and the informed flags, and checked against the units table's own column m6_case (primary status).
source("R/kn_l2d_s6_recompute_lib.R")
u <- rc_prep_units(rc_units())
m6 <- rc_read("l2d_s6_m6.tsv")
cn <- names(m6); cn[5:7] <- c("group_set", "arm2", "rate2"); cn[11] <- "scale"; setnames(m6, cn)
# founder events (unit at K0: is_founder), exactly one marked side whose multiplier is larger than the major's
u[, mg := gain_mult != major_mult]; u[, ml := loss_mult != major_mult]
u[, fav := fifelse(is_founder & mg & !ml & gain_mult > major_mult, "gain", fifelse(is_founder & ml & !mg & loss_mult > major_mult, "loss", NA_character_))]
ev <- function(st) {  # st: "primary" or "secondary"
  gi <- if (st == "primary") u$gain_obs else u$class_s %in% c("both", "gain_only")
  li <- if (st == "primary") u$loss_obs else u$class_s %in% c("both", "loss_only")
  finf <- ifelse(u$fav == "gain", gi, li); oinf <- ifelse(u$fav == "gain", li, gi)
  cs <- ifelse(is.na(u$fav), NA_character_, ifelse(finf & !oinf, "a", ifelse(!finf & oinf, "b", ifelse(finf & oinf, "both", "none"))))
  cs
}
u[, case_p := ev("primary")]; u[, case_s := ev("secondary")]
cat("derived primary case vs units column (all rows): differ in", sum(!((is.na(u$case_p) & is.na(u$m6_case)) | (!is.na(u$case_p) & !is.na(u$m6_case) & u$case_p == u$m6_case))), "of", nrow(u), "\n")
# uninformed side values for event units under each status
side_vals <- function(st) {
  gi <- if (st == "primary") u$gain_obs else u$class_s %in% c("both", "gain_only")
  g_unf <- !gi   # gain side uninformed
  p_unf <- ifelse(g_unf, u$p_gain, u$p_loss); t_unf <- ifelse(g_unf, u$t_gain, u$t_loss); o_unf <- ifelse(g_unf, u$off_gain, u$off_loss)
  p_inf <- ifelse(g_unf, u$p_loss, u$p_gain)
  lev <- if (st == "primary") u$lev_fit else u$lev_fit_s; levn <- if (st == "primary") u$levn_fit else u$levn_fit_s
  list(e0 = p_unf - t_unf, e0n = p_unf - o_unf - t_unf, e1 = lev - t_unf, e1n = levn - t_unf, U = p_unf - lev, I = p_inf - lev, has = is.finite(lev))
}
sv <- list(primary = side_vals("primary"), secondary = side_vals("secondary"))
rows <- vector("list", nrow(m6) %/% 1); k <- 0L
fr <- unique(m6[, .(stratum_set, arm, rate_set, form, group_set, arm2, rate2)])
out <- list(); pvl <- list()
for (i in seq_len(nrow(fr))) {
  f <- fr[i]
  ks <- u[[RC_STRAT[[f$stratum_set]]]] & u$arm == f$arm & u$form == f$form & u$rate_id %in% (if (f$rate_set == "lit1-3") c("lit1", "lit2", "lit3") else f$rate_set) &
    u$group == f$group_set & (f$rate2 == "lit1-3" | u$rate_id == f$rate2)
  for (st in c("primary", "secondary")) {
    cs <- if (st == "primary") u$case_p else u$case_s
    for (cse in c("a", "b", "both", "none")) {
      sel <- which(ks & !is.na(cs) & cs == cse & (if (cse %in% c("a", "b")) sv[[st]]$has else TRUE))
      if (cse %in% c("both", "none")) {
        out[[length(out) + 1L]] <- data.table(f, status = st, case = cse, predictor = NA_character_, scale = NA_character_, n = length(sel), n_base = uniqueN(u$base_id[sel]))
        next
      }
      for (pr in c("A0", "A1")) for (sc in c("raw", "n")) {
        e <- if (pr == "A0") (if (sc == "raw") sv[[st]]$e0[sel] else sv[[st]]$e0n[sel]) else (if (sc == "raw") sv[[st]]$e1[sel] else sv[[st]]$e1n[sel])
        th <- u$theta[sel]; b <- u$base_id[sel]
        pb <- if (length(sel)) tapply(e^2, b, function(z) sqrt(mean(z))) else numeric(0)
        ratio <- if (pr == "A0" && sc == "raw" && length(sel)) { r <- sv[[st]]$U[sel] / sv[[st]]$I[sel]; r <- r[is.finite(r)]; if (length(r)) median(r) else NA_real_ } else NA_real_
        nb <- length(pb); pv <- as.numeric(pb[order(as.integer(names(pb)))])
        lo <- hi <- NA_real_
        if (nb == 5L) { lo <- min(pv); hi <- max(pv) }
        pvl[[length(out) + 1L]] <- list(pv = pv, ids = as.integer(names(pb))[order(as.integer(names(pb)))])
        out[[length(out) + 1L]] <- data.table(f, status = st, case = cse, predictor = pr, scale = sc, n = length(sel), n_base = nb,
          mean_err = if (length(sel)) mean(e) else NA_real_, median_err = if (length(sel)) median(e) else NA_real_,
          rmse = if (length(sel)) sqrt(mean(e^2)) else NA_real_, share_low = if (length(sel)) mean(e <= -th) else NA_real_,
          share_high = if (length(sel)) mean(e >= th) else NA_real_, median_ratio = ratio,
          rmse_base_median = if (nb) median(pv) else NA_real_, lo = lo, hi = hi, pv_min = if (nb) min(pv) else NA_real_, pv_max = if (nb) max(pv) else NA_real_)
      }
    }
  }
}

my <- rbindlist(out, fill = TRUE); my[, ri := .I]
K <- c("stratum_set", "arm", "rate_set", "form", "group_set", "arm2", "rate2", "status", "case", "predictor", "scale")
my[is.na(predictor), predictor := "<NA>"]; my[is.na(scale), scale := "<NA>"]
st <- copy(m6); st[is.na(predictor), predictor := "<NA>"]; st[is.na(scale), scale := "<NA>"]
m <- merge(my, st, by = K, suffixes = c(".m", ".s"))
tg <- m[n_base.m > 5 & !is.na(lo.s)]
cat("targets (n_base > 5 with a stored interval):", nrow(tg), "\n")
# candidate keys: d1|table|l2d_s6|cell|<stratum>|<arm>|<rate set>|<unit set>|<split>|<level>|<form>|<measure>
cands <- list(
  A = function(r) c(r$status, r$group_set, r$rate2, r$form, paste(r$case, r$predictor, r$scale, sep = "_")),
  B = function(r) c(r$status, "group", r$group_set, r$form, paste(r$case, r$predictor, r$scale, sep = "_")),
  C = function(r) c("m6", r$group_set, r$status, r$form, paste(r$case, r$predictor, r$scale, sep = "_")),
  D = function(r) c(r$status, r$group_set, r$case, r$form, paste(r$predictor, r$scale, sep = "_")),
  E = function(r) c(r$status, r$group_set, r$case, r$form, paste0("rmse_", r$predictor, "_", r$scale)),
  F = function(r) c("event", r$group_set, r$case, r$form, paste(r$predictor, r$scale, "rmse", sep = "_")),
  G = function(r) c(r$status, r$group_set, r$rate2, r$form, paste0("m6_", r$case, "_", r$predictor, "_", r$scale)),
  H = function(r) c(r$status, "group_set", r$group_set, r$form, paste(r$case, r$predictor, r$scale, sep = "_")),
  I = function(r) c("m6", "group", r$group_set, r$form, paste(r$status, r$case, r$predictor, r$scale, sep = "_")),
  J = function(r) c(r$status, "case", r$case, r$form, paste(r$predictor, r$scale, sep = "_")))

fkA <- function(r, wrong = FALSE) paste(c("d1|table|l2d_s6|cell", r$stratum_set, r$arm, r$rate_set, c(r$status, r$group_set, r$rate2, r$form, paste(r$case, r$predictor, r$scale, sep = "_"))), collapse = "|")
res <- list()
for (j in seq_len(nrow(tg))) {
  r <- tg[j]; pv <- pvl[[r$ri]]$pv; ids <- pvl[[r$ri]]$ids
  b <- rc_boot(pv, ids, fkA(r)); w <- rc_boot(pv, ids, paste0("wrong|", j))
  res[[j]] <- data.table(n_base = r$n_base.m, lo_mine = b$lo, hi_mine = b$hi, lo_st = r$lo.s, hi_st = r$hi.s, lo_wrongkey = w$lo, hi_wrongkey = w$hi)
}
R <- rbindlist(res)
cat("M6 intervals with n_base > 5:", nrow(R), "\n")
cat("  key form of the brief (columns: status, group_set, rate set of the cell, form, case_predictor_scale): lo differs", sum(abs(R$lo_mine - R$lo_st) > 1e-9), " hi differs", sum(abs(R$hi_mine - R$hi_st) > 1e-9), "\n")
cat("  an unrelated key (control): lo differs", sum(abs(R$lo_wrongkey - R$lo_st) > 1e-9), " hi differs", sum(abs(R$hi_wrongkey - R$hi_st) > 1e-9), "\n")
print(R[, .N, by = n_base][order(n_base)])
fwrite(R[, .(n_base, lo_mine, lo_st, hi_mine, hi_st, lo_wrongkey, hi_wrongkey)], file.path(RC_OUT, "parts", "fc7_m6_intervals.tsv"), sep = "\t")
