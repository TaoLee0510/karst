# Version 2 (fix round L2D_1.5_diag_fix after the audit log/L2D_1.5_diag_audit.md): F1 (m2_split_level NA unless its denominator is positive) and F2
# (m2_g0, viol_g0 NA when gamma 0 gives no result). Nothing else is changed. The first file R/kn_l2d_diag_8p2.R is kept unchanged.
# kn_l2d_diag_8p2.R -- diagnosis of the failed check 8.2 of run l2d_20261217b (line L2d, step 1.5; brief briefs/L2D_1.5_diag.md).
# Written by L2D_1.5_diag. NOT RUN by its author: the main session has it audited first (PLAN_Ver5 section 5, rule 10).
#
# Reads ONLY the L2d group outputs of one label (l2d_perds.tsv.gz, l2d_units.tsv.gz), each through the split guard
# (l2d_read_dev_tsv -> kn_dev_rows). Reads no fit record, no truth object, no target record, no task table. Makes no fit, predicts nothing.
# Uses no truth column of the units table (t_*, lev_true_*, I_true, U_true, err_*, theta are not printed and enter no number).
# Recomputes the 8.2 check from the stored unit columns with the audited functions of R/kn_l2d_lib_Ver3.R (l2d_check82, l2d_gsteps,
# l2d_levg, l2d_view, l2d_kappa) and prints, for every failing (data set, arm): route, gamma grid result, the band's terms per clean
# unit, M2 on the clean units, the number of clean units, x, the scale source; and, for every checked (data set, arm), the margin.
#
#   Rscript R/kn_l2d_diag_8p2.R [--label l2d_20261217b] [--groups iso,chr,ctx] [--out DIR]
#     --out  the results root (default <KN_STUDY>/results_hpc/l2d); output folder <out>/<label>/diag_8p2/ (never overwritten)
#
# Setup in the order of rule 1 (PLAN_Ver5 5): kn_guard first (kn_boot_guard.R), sources, kn_split_guard_start() LAST; liveness checked
# after the setup and before each read loop (rule 2). No worker process, no setwd, no link (rules 6, 7).
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))                               # (2) sources (no package is loaded)
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))
source(file.path(KN_STUDY, "R", "kn_d4_score_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d4_table_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d4b_score_lib.R"))
source(file.path(KN_STUDY, "R", "kn_l1e_lib_Ver3.R"))
source(file.path(KN_STUDY, "R", "kn_l2d_lib_Ver3.R"))
kn_split_guard_start()                                                              # (3) LAST setup step
kn_run2_assert_guard()
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)   # rule 2

a <- commandArgs(trailingOnly = TRUE)
bad <- a[grepl("^--", a) & !(a %in% c("--label", "--groups", "--out"))]
if (length(bad)) stop("unknown option: ", bad[1L], call. = FALSE)
opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
label <- opt("--label", "l2d_20261217b")
if (!grepl("^[A-Za-z0-9_.-]+$", label)) stop("bad --label", call. = FALSE)
groups <- strsplit(opt("--groups", "iso,chr,ctx"), ",", fixed = TRUE)[[1L]]
if (!all(groups %in% KL2D$groups)) stop("--groups must be among ", paste(KL2D$groups, collapse = ","), call. = FALSE)
out_root <- { o <- opt("--out"); if (is.null(o)) file.path(KN_STUDY, "results_hpc", "l2d") else if (grepl("^/", o)) o else file.path(KN_STUDY, o) }
odir <- file.path(out_root, label, "diag_8p2")
if (dir.exists(odir)) stop("the output folder exists: ", odir, " (never overwritten)", call. = FALSE)

say <- function(...) cat(sprintf(...), "\n", sep = "")
tau <- KL2D$tau; delta <- KL2D$delta
say("L2d diagnosis of check 8.2, label %s, groups %s, %s", label, paste(groups, collapse = " "), format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"))
say("lib %s; delta %.3g tau %.3g; gamma grid %s .. %s (%d values); route A confirmed: %s", KL2D$version, delta, tau,
    min(KL2D$gamma_grid), max(KL2D$gamma_grid), length(KL2D$gamma_grid), KL2D$route_a_confirmed)

# The violation of the band for one gamma: > 0 outside (how far, in slope units, beyond the tolerance), <= 0 inside.
viol <- function(r) max(r$B_lo - tau - r$m2, r$m2 - r$B_hi - tau)

# The 8.2 check of one (data set, arm), per gamma, with the clean units' terms (the same arithmetic as l2d_check82's inner function).
detail <- function(U, gam) {
  sd <- c(dosage = U$sd_dosage[1L], curvature = U$sd_curv[1L], residual = U$sd_resid[1L])
  band <- if (all(is.finite(sd))) "three" else if (all(is.finite(sd[1:2]))) "two" else "free"
  V <- l2d_view(U, "primary")
  cand <- which(U$clean_pre & V$in_m2)
  if (length(cand) < 3L) return(NULL)
  gg <- l2d_gsteps(U, gam); lg <- l2d_levg(U, gg$g_gain, gg$g_loss, "primary")
  gain <- V$inf_side[cand] == "gain"
  gi <- ifelse(gain, gg$g_gain[cand], gg$g_loss[cand]); gu <- ifelse(gain, gg$g_loss[cand], gg$g_gain[cand])
  I <- gi - lg[cand]; Ug <- gu - lg[cand]; ok <- is.finite(I) & is.finite(Ug)
  if (sum(ok) < 3L || !(sum(I[ok]^2) > 0)) return(NULL)
  i <- cand[ok]; I <- I[ok]; Ug <- Ug[ok]; gn <- gain[ok]; d <- ifelse(gn, 1, -1); x <- U$x[i]
  w <- I^2 / sum(I^2)
  if (band == "free") {
    k2 <- rep(NA_real_, length(i)); k3 <- k2
    lo <- rep(-1, length(i)); r <- function(xx) (1 - 2 * d * xx) / (1 + 2 * d * xx); hi <- pmax(0, r(x - delta), r(x), r(x + delta))
  } else {
    kp <- l2d_kappa(x, d, sd[["dosage"]], sd[["curvature"]], if (band == "three") sd[["residual"]] else 0, delta)
    kk2 <- l2d_kappa(x, d, sd[["dosage"]], sd[["curvature"]], 0, delta)
    k2 <- kk2$kappa2; k3 <- if (band == "three") kp$kappa3 else rep(NA_real_, length(i))
    if (band == "three") { lo <- pmin(0, kp$kappa3_lo); hi <- pmax(0, kp$kappa3_hi) } else { lo <- pmin(0, kk2$kappa2_lo); hi <- pmax(0, kk2$kappa2_hi) }
  }
  # the level's own spread and alternative levels at each clean unit's major (log birth scale, this gamma)
  cls <- l2d_class(U, "primary"); sel <- which(cls == "none" & !U$gain_is_major & !U$loss_is_major)
  lev_stats <- lapply(U$major[i], function(m) {
    j <- sel[U$major[sel] == m]; j <- j[order(U$chrom[j])]
    v <- c(gg$g_gain[j], gg$g_loss[j]); v <- v[is.finite(v)]
    A <- j[seq_along(j) %% 2L == 1L]; B <- j[seq_along(j) %% 2L == 0L]
    vA <- c(gg$g_gain[A], gg$g_loss[A]); vB <- c(gg$g_gain[B], gg$g_loss[B])
    c(n = length(v), med = l2d_med(v), mean = if (length(v)) mean(v) else NA_real_,
      q25 = if (length(v)) unname(stats::quantile(v, 0.25)) else NA_real_, q75 = if (length(v)) unname(stats::quantile(v, 0.75)) else NA_real_,
      levA = if (sum(is.finite(vA)) >= KL2D$min_half_sides) l2d_med(vA) else NA_real_, levB = if (sum(is.finite(vB)) >= KL2D$min_half_sides) l2d_med(vB) else NA_real_)
  })
  LS <- do.call(rbind, lev_stats)
  gi_raw <- gi[ok]; gu_raw <- gu[ok]
  KM <- km_parse_karyotypes(U$major[i]); kc <- KM[cbind(seq_len(length(i)), U$chrom[i])]
  kc_none_med <- vapply(seq_along(i), function(z) { j <- sel[U$major[sel] == U$major[i[z]]]; if (length(j)) stats::median(km_parse_karyotypes(U$major[i[z]])[1L, U$chrom[j]]) else NA_real_ }, 0)
  units <- data.frame(major = U$major[i], chrom = U$chrom[i], inf_side = ifelse(gn, "gain", "loss"), kc = kc, kc_none_med = kc_none_med, x = x,
                      inf_c0 = ifelse(gn, U$gain_c0[i], U$loss_c0[i]), inf_c1 = ifelse(gn, U$gain_c1[i], U$loss_c1[i]),
                      p_inf = ifelse(gn, U$p_gain[i], U$p_loss[i]), p_unf = ifelse(gn, U$p_loss[i], U$p_gain[i]),
                      self_major = U$self_major[i], self_inf = ifelse(gn, U$self_gain[i], U$self_loss[i]), self_unf = ifelse(gn, U$self_loss[i], U$self_gain[i]),
                      FK = U$A0[i] * exp(gam) + U$fK_rel[i], g_inf = gi_raw, g_unf = gu_raw, levg = lg[i], n_lev_sides = LS[, "n"],
                      lev_q25 = LS[, "q25"], lev_q75 = LS[, "q75"], lev_mean = LS[, "mean"], levA_g = LS[, "levA"], levB_g = LS[, "levB"],
                      Ig = I, Ug = Ug, ratio = Ug / I, w = w, kappa2 = k2, kappa3 = k3, lo = lo, hi = hi,
                      unit_out = (Ug / I < lo - tau) | (Ug / I > hi + tau), stringsAsFactors = FALSE)
  m2 <- sum(Ug * I) / sum(I^2)
  # alternative forms on the same clean units (diagnostic only; none is a rule of the note)
  Im <- gi_raw - LS[, "mean"]; Um <- gu_raw - LS[, "mean"]
  IA <- gi_raw - LS[, "levA"]; IB <- gi_raw - LS[, "levB"]; UB <- gu_raw - LS[, "levB"]; eS <- is.finite(IA) & is.finite(IB) & is.finite(UB)
  loo <- vapply(seq_along(I), function(z) sum(Ug[-z] * I[-z]) / sum(I[-z]^2), 0)
  list(gamma = gam, band = band, m2 = m2, B_lo = sum(w * lo), B_hi = sum(w * hi), P2 = if (band == "free") NA_real_ else sum(w * k2),
       P3 = if (band == "three") sum(w * k3) else NA_real_, n = length(i), units = units,
       alt = c(m2_mean_level = if (all(is.finite(Im))) sum(Um * Im) / sum(Im^2) else NA_real_,
               m2_split_level = if (sum(eS) >= 3L && sum(IA[eS] * IB[eS]) > 0) sum(UB[eS] * IA[eS]) / sum(IA[eS] * IB[eS]) else NA_real_,   # Ver2 (F1): NA unless the denominator is positive, as l2d_ratio
               m2_median_ratio = stats::median(Ug / I), loo_min = min(loo), loo_max = max(loo),
               share_w_units_out = sum(w[units$unit_out]), sum_Ig2 = sum(I^2), max_w = max(w)))
}

ALL <- list(); FAILU <- list(); FAILD <- list()
for (g in groups) {
  kn_run2_assert_guard(); if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active", call. = FALSE)   # rule 2, before the read loop
  fp <- file.path(out_root, label, g, "l2d_perds.tsv.gz"); fu <- file.path(out_root, label, g, "l2d_units.tsv.gz")
  if (!file.exists(fp) || !file.exists(fu)) { say("group %s: output missing", g); next }
  PD <- l2d_read_dev_tsv(fp); UU <- l2d_read_dev_tsv(fu)
  p <- PD[PD$status == "primary" & PD$scale_check %in% c("pass", "fail"), , drop = FALSE]
  say("\n==== group %s: checked (data set, arm) %d, failed %d", g, nrow(p), sum(p$scale_check == "fail"))
  print(table(arm = p$arm, band = p$band, verdict = p$scale_check))
  print(table(rate = p$rate_id, verdict = p$scale_check))
  key <- paste(UU$dataset_id, UU$arm)
  for (k in seq_len(nrow(p))) {
    r <- p[k, ]; U <- UU[key == paste(r$dataset_id, r$arm), , drop = FALSE]
    ck <- l2d_check82(U, c(dosage = U$sd_dosage[1L], curvature = U$sd_curv[1L], residual = U$sd_resid[1L]))
    gams <- if (identical(U$abs_route[1L], "A")) 0 else KL2D$gamma_grid
    D <- lapply(gams, function(gm) detail(U, gm)); D <- Filter(Negate(is.null), D)
    if (!length(D)) { say("%s arm %s: stored %s but no gamma gives >= 3 clean units here", r$dataset_id, r$arm, r$scale_check); next }
    v <- vapply(D, viol, 0); best <- D[[which.min(v)]]
    i0 <- which(vapply(D, `[[`, 0, "gamma") == 0); d0 <- if (length(i0)) D[[i0[1L]]] else NULL   # Ver2 (F2): no fallback to the best gamma
    ALL[[length(ALL) + 1L]] <- data.frame(group = g, dataset_id = r$dataset_id, split = r$split, base_id = r$base_id, rate_id = r$rate_id, arm = r$arm,
      verdict_stored = r$scale_check, verdict_recomputed = ck$verdict, band = best$band, scale_src = U$scale_src[1L], abs_route = U$abs_route[1L],
      n_major = U$n_major[1L], major_check = U$major_check[1L], beta_given = U$beta_given[1L], dt = U$dt[1L],
      sd_dosage = U$sd_dosage[1L], sd_curv = U$sd_curv[1L], sd_resid = U$sd_resid[1L], n_clean = best$n,
      m2_g0 = if (is.null(d0)) NA_real_ else d0$m2, m2_min_grid = min(vapply(D, `[[`, 0, "m2")), m2_max_grid = max(vapply(D, `[[`, 0, "m2")),
      best_gamma = best$gamma, m2_best = best$m2, B_lo_best = best$B_lo, B_hi_best = best$B_hi, P2_best = best$P2, P3_best = best$P3,
      viol_best = min(v), viol_g0 = if (is.null(d0)) NA_real_ else viol(d0), attained = r$attained, t(best$alt), stringsAsFactors = FALSE)
    if (identical(r$scale_check, "fail") || !identical(r$scale_check, ck$verdict)) {
      say("\n-- FAIL %s arm %s (rate %s, base %s): stored %s, recomputed %s; band %s, scale_src %s, route %s; n_major %s (%s); beta %.3g, dt %s",
          r$dataset_id, r$arm, r$rate_id, r$base_id, r$scale_check, ck$verdict, best$band, U$scale_src[1L], U$abs_route[1L], U$n_major[1L], U$major_check[1L], U$beta_given[1L], U$dt[1L])
      say("   scales: dosage %.4g curvature %.4g residual %.4g", U$sd_dosage[1L], U$sd_curv[1L], U$sd_resid[1L])
      say("   gamma grid: m2 from %.4f to %.4f; least violation %.4f at gamma %.2f (m2 %.4f, band [%.4f, %.4f], P2 %.4f, P3 %.4f); at gamma 0: m2 %.4f, violation %.4f",
          min(vapply(D, `[[`, 0, "m2")), max(vapply(D, `[[`, 0, "m2")), min(v), best$gamma, best$m2, best$B_lo, best$B_hi, best$P2, best$P3, if (is.null(d0)) NA_real_ else d0$m2, if (is.null(d0)) NA_real_ else viol(d0))
      say("   alternative forms at that gamma: %s", paste(sprintf("%s %.4g", names(best$alt), best$alt), collapse = ", "))
      say("   clean units at that gamma:"); print(best$units, digits = 4, row.names = FALSE)
      FAILU[[length(FAILU) + 1L]] <- cbind(data.frame(group = g, dataset_id = r$dataset_id, split = r$split, arm = r$arm, gamma = best$gamma, stringsAsFactors = FALSE), best$units)
    }
  }
  rm(PD, UU)
}
A <- do.call(rbind, ALL)
if (is.null(A)) stop("no checked data set found", call. = FALSE)
say("\n==== all groups: stored vs recomputed verdict"); print(table(stored = A$verdict_stored, recomputed = A$verdict_recomputed))
say("==== violation at the best gamma (> 0 = outside), quantiles 0 .5 .9 .99 1, by group, arm, band")
qs <- function(z) paste(signif(stats::quantile(z, c(0, 0.5, 0.9, 0.99, 1), na.rm = TRUE), 3), collapse = " ")
for (s in split(A, list(A$group, A$arm, A$band), drop = TRUE)) say("  %s %s %s (n %d, fail %d): viol %s | attained %s | m2 range over grid (max-min) %s",
  s$group[1L], s$arm[1L], s$band[1L], nrow(s), sum(s$verdict_stored == "fail"), qs(s$viol_best), qs(s$attained), qs(s$m2_max_grid - s$m2_min_grid))
say("==== n_clean of failed vs passed"); print(table(verdict = A$verdict_stored, n_clean = cut(A$n_clean, c(2, 3, 4, 6, 10, 20, Inf))))
say("==== failed (data set, arm): the alternative forms against the band")
print(A[A$verdict_stored == "fail", c("group", "dataset_id", "arm", "rate_id", "band", "scale_src", "n_clean", "best_gamma", "m2_best", "B_lo_best", "B_hi_best", "P3_best",
                                         "viol_best", "m2_mean_level", "m2_split_level", "m2_median_ratio", "loo_min", "loo_max", "share_w_units_out", "max_w")], digits = 4, row.names = FALSE)
dir.create(odir, recursive = TRUE, showWarnings = FALSE)
l2d_write_tsv(A, file.path(odir, "diag_8p2_checked.tsv"))
if (length(FAILU)) l2d_write_tsv(do.call(rbind, FAILU), file.path(odir, "diag_8p2_failing_units.tsv"))
say("\nwritten: %s", odir)
