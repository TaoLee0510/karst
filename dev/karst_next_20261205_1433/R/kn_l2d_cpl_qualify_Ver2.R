# kn_l2d_cpl_qualify_Ver2.R -- the truth-only qualification of stage C of line L2d (step C.4, code B; design/D2d_COUPLING_r2.md 916a25e4..., sections 11.2 to 11.5, 11.7, 7, 8; PLAN_L2d_AMENDMENT_3_r3.md 8.4).   # L2D_C.6afix
# Ver2 of R/kn_l2d_cpl_qualify.R (fix round L2D_C.6afix of audit L2D_C.6a; the first version is unchanged): no --card option (finding 2), the founder rule recomputed on the rebuilt landscape (4), the kernel loaded not compiled (5), a failed kn_q4_v4() fails the job (6), the other Ver2 file names.   # L2D_C.6afix
# New file. It reads the landscape table (through the split guard) and, for the data-set part, the populations and data sets of stage C (through the guard); it fits nothing and reads no real data.
# It is the FIRST computation of the gates. The second, independent computation of the coupling (note 11.2 (a), step C.8) is another agent's, written from section 2.2 alone; (a) here compares the
# constructor's stored value with the same measure recomputed by the compiled evaluator (code A's kn_cpl_check_coupling).
#
#   Rscript R/kn_l2d_cpl_qualify_Ver2.R task TABLE ROW                  one landscape (row `task` of l2d_cpl_landscapes.tsv): its measures; writes <root>/<landscape_id>__qual.rds (+ .run.tsv)   # L2D_C.6afix
#          root = KN_L2D_CPL_QUAL, else <KN_OUT>/l2d_cpl_qual                         (compute node: one task per landscape, array kn2_l2d_cpl_qual_arr)
#   Rscript R/kn_l2d_cpl_qualify_Ver2.R summary TABLE --root DIR --out DIR [--verdict FILE]     gates 11.2 to 11.5 over every landscape of TABLE (first line of the verdict PASS or FAIL)   # L2D_C.6afix
#   Rscript R/kn_l2d_cpl_qualify_Ver2.R dataset TABLE --populations DIR --out DIR       11.7: informativeness of the populations of stage C (no span check: that check reads a real-data card file and is not run in this line, Tao 2026-12-20; `--card` is refused)   # L2D_C.6afix
#   source("R/kn_l2d_cpl_qualify_Ver2.R")                                                              functions only   # L2D_C.6afix
#
# What each gate holds (note 11.2 to 11.5), with Tao's settings of S-C0 (KN_CPL_SETTINGS of R/kn_l2d_cpl_landscape.R):
#   11.2  per solved level (not `str`, not the twin, not the condition with the event), event-free: (a) cpl on the solve sample equals the stored value to 1e-9 and the set level to 0.001;
#         (b) cpl on an independent sample of 4,000 karyotypes under qual|<landscape_id>|abm_karst|cpl is within 0.03 of the set level; (c) ABM-alfak's style and rate formula within 0.001 of (b).
#         A miss of any part is stop S-C2 (Tao: also (a) and (c)).
#   11.3  step size, ratio to the same base's level -0.5: the median over bases per level within 0.95 to 1.05 (region and founder); every base's region ratio within 0.85 to 1.18; the founder ratio reported.
#   11.4  layer share on the independent sample within 0.03 of w (the chain levels and `str`); on the solve sample within 1e-9 (the code); on Omega_16 reported.
#   11.5  the study's own measures (landscape definition 9, R/kn_qualify.R) reported per landscape; two stops: the founder rule (share of the founder's neighbours with f <= 0 at most one half) and a
#         fitness of 10 per day or more anywhere in the samples.
#   7     the additive share (near region and Omega_16) and the continuation of the additive part pi_add: reported, no stop.
#   11.7  data-set qualification: informativeness (landscape definition 9.7) of every population at the reference design, the counts of informative landscapes per condition and generator by the study's
#         kn_q4_v4(); the counts gate on the pre-fit list (bases meeting the base rule for Cu at least 10 and one-sided units at least 200 per level; the twin only `open (counts)`) is
#         kn_l2d_cpl_count_gate(), which step C.5's pre-fit step feeds. The span check of design note 8.2 reads a card file (real-data summary): it is NOT part of this line (Tao, 2026-12-20, "3a"); no code here holds a path to a card.   # L2D_C.6afix
# Nothing here is chosen with a fit or forecast in view.

.kn_l2d_cpl_need <- function(file, probe) if (!exists(probe, mode = "function")) source(file.path(Sys.getenv("KN_STUDY"), "R", file))
if (!nzchar(Sys.getenv("KN_STUDY"))) {
  f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(f) && file.exists(file.path(dirname(f), "kn_tables_lib.R"))) Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(f), "..")))
  else stop("kn_l2d_cpl_qualify_Ver2.R: KN_STUDY is not set", call. = FALSE)   # L2D_C.6afix
}
.kn_l2d_cpl_need("kn_l2d_cpl_tables_Ver2.R", "kn_l2d_cpl_landscape_from_row")   # L2D_C.6afix
.kn_l2d_cpl_need("kn_qualify.R", "kn_qualify_landscape")

KL2DQ <- list(
  version = "L2d cpl qualify Ver1 (design/D2d_COUPLING_r2.md 916a25e4)",
  tol_step_median = c(0.95, 1.05), tol_step_base = c(0.85, 1.18), tol_share_indep = 0.03, tol_share_solve = 1e-9,
  max_fitness = 10,                                  # 11.5: a fitness of 10 per day or more anywhere in the samples is a stop
  min_bases = 10L, min_units = 200L,                 # 11.7: the counts gate (r3 8.4)
  reference_level = "m0p50",
  informative_share = 0.01, reference_interval = 26, # 9.7: a karyotype other than the founder at 1% on a record day up to the last training day of the reference design T2-i2-d2 (T0 + 26)
  q_stops = c("S-C2")
)

# ---- 1. measures on one landscape ---------------------------------------------------------------------------------------------------------------
# bounds of a landscape object as kn_cpl_measure() takes them
.kq_bounds <- function(x, C = KN_CPL$n_chr) list(lo = if (length(x$min_cn)) pmax(1L, as.integer(x$min_cn)) else rep(1L, C), hi = if (length(x$max_cn)) pmin(8L, as.integer(x$max_cn)) else rep(8L, C))
# fitness steps at the karyotypes of X: list(F0, FG, FL) with NA where a neighbour is outside the bounds (code A's .cpl_eval_at)
.kq_eval <- function(x, X, style = 0L) { b <- .kq_bounds(x); .cpl_eval_at(x, X, style, b$lo, b$hi) }
# 11.3: the one-step standard deviation of fitness: the root of ms(), the mean of the squared steps of the sides of the sample after the mean of the steps of the same karyotype is taken off
kn_l2d_cpl_step_sd <- function(x, X, style = 0L) { e <- .kq_eval(x, X, style); sqrt(.cpl_ms(e$FG - e$F0, e$FL - e$F0)) }
# 11.4 and 4.3: the layer's share of the one-step variance, B, the whole, and the cross term, on the karyotypes X. The layer's steps are those of the stored table (tau already in it).
kn_l2d_cpl_share <- function(x, X, style = 0L) {
  b <- if (identical(x$family, "V")) x$background else x
  eb <- .kq_eval(b$background, X, style); ew <- .kq_eval(b, X, style)
  lay <- .cpl_layer_eval(b$cpl_table, X)
  B <- .cpl_ms(eb$FG - eb$F0, eb$FL - eb$F0)
  Lt <- .cpl_ms(lay$dG, lay$dL)
  whole <- .cpl_ms(ew$FG - ew$F0, ew$FL - ew$F0)
  list(share = Lt / (Lt + B), ms_background = B, ms_layer = Lt, ms_whole = whole, cross = (whole - Lt - B) / (Lt + B), ratio_to_study_background = whole / (B / (1 - b$cpl_share)))
}
# 7: the additive share and the continuation pi_add, in true rates, on the karyotypes X (a sample of a region): a side is a step to a neighbour inside the bounds with f > 0 at both ends.
# gamma[c, j] (c = chromosome, j = 1..7) is the mean signed step "up from j copies" (a gain from j, or minus a loss from j + 1); a sum over chromosomes of free functions predicts +gamma[c, j] for a
# gain from j copies and -gamma[c, j - 1] for a loss from j copies (22 x 7 free numbers). gamma is estimated on one half of the karyotypes (odd, even by order) and scored on the other; both ways round.
kn_l2d_cpl_additive <- function(x, X, generator = "abm_karst") {
  style <- .cpl_style(generator); e <- .kq_eval(x, X, style)
  r0 <- .cpl_rate(e$F0, generator); g <- .cpl_rate(e$FG, generator) - r0; l <- .cpl_rate(e$FL, generator) - r0   # n x 22: NA where a side is missing or f <= 0
  n <- nrow(X); C <- ncol(X)
  sides <- function(rows) {            # one row per side: chromosome, j (the lower copy number of the step), signed step "up" (gain: g; loss: -l), the step as the walker took it
    out <- list()
    for (dir in c("gain", "loss")) {
      s <- if (dir == "gain") g[rows, , drop = FALSE] else l[rows, , drop = FALSE]
      idx <- which(is.finite(s), arr.ind = TRUE)
      if (!nrow(idx)) next
      cn <- X[rows, , drop = FALSE][idx]
      out[[dir]] <- data.frame(ch = idx[, 2L], j = if (dir == "gain") cn else cn - 1L, s = s[idx], up = if (dir == "gain") s[idx] else -s[idx], dir = dir, stringsAsFactors = FALSE)
    }
    do.call(rbind, out)
  }
  est <- function(sd) { gm <- matrix(NA_real_, C, 7L); a <- stats::aggregate(up ~ ch + j, sd, mean); gm[cbind(a$ch, a$j)] <- a$up; gm }
  pred <- function(sd, gm) { v <- gm[cbind(sd$ch, sd$j)]; v[is.na(v)] <- 0; ifelse(sd$dir == "gain", v, -v) }
  odd <- seq(1L, n, by = 2L); even <- seq(2L, n, by = 2L)
  sa <- sides(odd); sb <- sides(even)
  r2 <- function(train, test) { if (is.null(train) || is.null(test) || nrow(test) < 2L) return(NA_real_); p <- pred(test, est(train)); 1 - sum((test$s - p)^2) / sum((test$s - mean(test$s))^2) }
  share <- mean(c(r2(sa, sb), r2(sb, sa)), na.rm = TRUE)
  gm <- est(sides(seq_len(n)))
  # pi_add: over the units with two sides (x_c with a gain and a loss inside the bounds), the correlation of gamma[c, x_c] with gamma[c, x_c - 1]
  u <- which(is.finite(g) & is.finite(l), arr.ind = TRUE)
  pi_add <- NA_real_
  if (nrow(u) >= 5L) { cn <- X[u]; a <- gm[cbind(u[, 2L], pmin(cn, 7L))]; b <- gm[cbind(u[, 2L], pmax(cn - 1L, 1L))]; ok <- is.finite(a) & is.finite(b) & cn >= 2L & cn <= 7L
                       if (sum(ok) >= 5L && stats::sd(a[ok]) > 0 && stats::sd(b[ok]) > 0) pi_add <- stats::cor(a[ok], b[ok]) }
  c(additive_share = share, pi_add = pi_add, n_sides = nrow(sides(seq_len(n))))
}
# 11.5 and 11.3: fitness facts of the samples: share of sides with f <= 0, the largest fitness, the share of the founder's neighbours with f <= 0
.kq_facts <- function(x, X, style = 0L) {
  e <- .kq_eval(x, X, style)
  side <- c(e$FG, e$FL); ok <- !is.na(side)
  c(share_side_f_le0 = mean(side[ok] <= 0), max_fitness = max(c(e$F0, side[ok]), na.rm = TRUE), share_f0_le0 = mean(e$F0 <= 0))
}

# All the measures of one landscape row: the coupling (11.2; gated for the solved levels, event-free), the step size (11.3), the share (11.4), the additive share (7), the facts (11.5) and,
# when own = TRUE, the study's own measures of landscape definition 9 for both generators (kn_qualify_landscape). `n_qual` and `own_args` let a test make it small.
kn_l2d_cpl_qualify_landscape <- function(row, n_qual = KN_CPL$n_qual, own = TRUE, own_args = list(), n_omega16 = n_qual) {
  x <- kn_l2d_cpl_landscape_from_row(row)
  b <- if (identical(x$family, "V")) x$background else x
  lid <- as.character(row$landscape_id); W <- KN_CPL$region_W
  kind <- b$cpl_kind
  out <- list(landscape_id = lid, condition_id = as.character(row$condition_id), base_seed = as.integer(row$base_seed), group = as.character(row$group),
              cpl_level_id = as.character(row$cpl_level_id), cpl_event = as.character(row$cpl_event), cpl_family = as.character(row$cpl_family),
              set_level = if (identical(kind, "chain")) b$cpl_level else NA_real_, cpl_axis = b$cpl_axis, phi = b$cpl_phi, tau = b$cpl_tau, cpl_stored = b$solve$measured)
  # coupling: the solve sample and the independent sample (11.2 a, b, c). The gate rows exist for solved levels without the event; the others are reported.
  Xs <- kn_cpl_region(b$solve$n_solve, b$solve$region_W, b$solve$key)
  Xq <- kn_cpl_region(n_qual, W, kn_cpl_qual_key(lid))
  m_s <- kn_cpl_measure(x, Xs, "abm_karst"); m_q <- kn_cpl_measure(x, Xq, "abm_karst"); m_qa <- kn_cpl_measure(x, Xq, "abm_alfak", KN_CPL$beta_alfak)
  out <- c(out, list(cpl_solve_sample = m_s[["cpl"]], cpl_indep = m_q[["cpl"]], cpl_indep_alfak = m_qa[["cpl"]], cpl_slope_indep = m_q[["cpl_slope"]], cpl_cor_indep = m_q[["cpl_cor"]],
                     var_ratio_indep = m_q[["var_ratio"]], n_units_indep = m_q[["n_units"]]))
  gated <- identical(kind, "chain") && identical(as.character(row$cpl_event), "none")
  if (gated) { ck <- kn_cpl_check_coupling(x, lid, n_qual = n_qual); out$coupling_check <- ck; out$coupling_stop <- attr(ck, "stop") }
  # step size (11.3): region (independent sample) and founder (its 44 steps)
  k0 <- matrix(KN_CPL$founder_cn, 1L, KN_CPL$n_chr)
  out$step_sd_region <- kn_l2d_cpl_step_sd(x, Xq); out$step_sd_founder <- kn_l2d_cpl_step_sd(x, k0)
  # share (11.4): the solve sample (the code), the independent sample (the gate), Omega_16 (reported)
  sh_s <- kn_l2d_cpl_share(x, Xs); sh_q <- kn_l2d_cpl_share(x, Xq)
  X16 <- kn_cpl_region(n_omega16, 16L, paste0(kn_cpl_qual_key(lid), "|omega16")); sh_16 <- kn_l2d_cpl_share(x, X16)
  out <- c(out, list(share_solve = sh_s$share, share_indep = sh_q$share, share_omega16 = sh_16$share, share_target = b$cpl_share, cross_term_indep = sh_q$cross,
                     ratio_to_study_background = sh_q$ratio_to_study_background, cpl_omega16 = kn_cpl_measure(x, X16, "abm_karst")[["cpl"]]))
  # additive share (7), near region and Omega_16, true rates, ABM-Karst
  ad4 <- kn_l2d_cpl_additive(x, Xq); ad16 <- kn_l2d_cpl_additive(x, X16)
  out <- c(out, list(additive_share_near = ad4[["additive_share"]], pi_add_near = ad4[["pi_add"]], additive_share_omega16 = ad16[["additive_share"]], pi_add_omega16 = ad16[["pi_add"]]))
  # facts (11.5)
  # 11.5 founder rule (finding 4): recomputed on the rebuilt landscape, never read back from the row: on the family-C object `b` and, for a condition with the event, on the whole object `x` (the V object); the gate acts on the larger of the two, the stored value is reported beside them   # L2D_C.6afix
  fds_C <- kn_founder_dead_share(b); fds_V <- if (identical(x$family, "V")) kn_founder_dead_share(x) else fds_C   # L2D_C.6afix
  fq <- .kq_facts(x, Xq); f16 <- .kq_facts(x, X16)
  out <- c(out, list(share_side_f_le0_near = fq[["share_side_f_le0"]], share_side_f_le0_omega16 = f16[["share_side_f_le0"]], max_fitness = max(fq[["max_fitness"]], f16[["max_fitness"]]),
                     founder_dead_share_stored = b$cpl_founder_dead_share,   # L2D_C.6afix
                     founder_dead_share_C = fds_C, founder_dead_share_V = fds_V, founder_dead_share = max(fds_C, fds_V)))   # L2D_C.6afix
  if (own) {   # the study's own measures, both generators, as R/kn_qualify.R makes them (peaks with the layer of `str` run to the edge of the copy numbers: said in the report)
    dom <- function(style) function(K) as.integer(rv_landscape_parts(x, matrix(as.integer(K), ncol = KN_CPL$n_chr), style)$dominant)
    inner <- kn_l2d_cpl_inner_mixture(x)
    out$own <- do.call(rbind, lapply(c("abm_karst", "abm_alfak"), function(g) {
      ls <- kn_qual_from_rv(x, lid, g, gate = "softmax", J = as.integer(inner$J), dom = dom(rv_grf_style(g)), wavelengths = inner$wavelengths, eta = 0.5)
      do.call(kn_qualify_landscape, c(list(ls), own_args))
    }))
  }
  out$n_qual <- n_qual
  out
}
# the one-row table of the scalar measures of a result (for the summary)
kn_l2d_cpl_qual_row <- function(res) {
  keep <- res[!(names(res) %in% c("coupling_check", "own", "coupling_stop"))]
  r <- as.data.frame(keep, stringsAsFactors = FALSE)
  ck <- res$coupling_check
  if (!is.null(ck)) for (p in ck$part) { r[[paste0("diff_", p)]] <- ck$diff[ck$part == p]; r[[paste0("pass_", p)]] <- ck$pass[ck$part == p] } else for (p in c("a_stored", "a_set", "b", "c")) { r[[paste0("diff_", p)]] <- NA_real_; r[[paste0("pass_", p)]] <- NA }
  r$coupling_stop <- if (is.null(res$coupling_stop)) NA_character_ else res$coupling_stop
  r
}

# ---- 2. the gates over all landscapes (11.2 to 11.5) --------------------------------------------------------------------------------------------
# rows: the rows of kn_l2d_cpl_qual_row() of every landscape of the table. Returns list(gates = one row per gate and group, stop = TRUE when a stop applies, rows = rows with the ratios).
kn_l2d_cpl_qual_gates <- function(rows, settings = KN_CPL_SETTINGS, kq = KL2DQ) {
  g <- list(); add <- function(gate, group, detail, pass, stop = TRUE, value = NA_real_) g[[length(g) + 1L]] <<- data.frame(gate = gate, group = group, detail = detail, value = value, pass = isTRUE(pass), stop_if_missed = stop, stringsAsFactors = FALSE)
  free <- rows$cpl_event == "none"
  # 11.2: per solved level, event-free
  s <- rows[free & rows$cpl_family == "fam-S" & rows$cpl_level_id %in% c("m0p50", "m0p25", "p0p00", "p0p25"), , drop = FALSE]
  for (i in seq_len(nrow(s))) for (p in c("a_stored", "a_set", "b", "c")) {
    ok <- isTRUE(s[[paste0("pass_", p)]][i])
    stop_it <- if (p %in% c("a_stored", "a_set", "c")) isTRUE(settings$miss_of_a_or_c_is_stop) else TRUE
    add(paste0("11.2 ", p), s$landscape_id[i], sprintf("diff %.3g", s[[paste0("diff_", p)]][i]), ok, stop_it, s[[paste0("diff_", p)]][i])
  }
  # 11.3: ratio to the same base's level -0.5 (event-free); the condition with the event is read against the same level without it
  ref <- rows[free & rows$cpl_level_id == kq$reference_level, c("base_seed", "step_sd_region", "step_sd_founder")]
  names(ref) <- c("base_seed", "ref_region", "ref_founder")
  rows <- merge(rows, ref, by = "base_seed", all.x = TRUE, sort = FALSE)
  free <- rows$cpl_event == "none"                                  # merge() re-orders the rows
  rows$step_ratio_region <- rows$step_sd_region / rows$ref_region; rows$step_ratio_founder <- rows$step_sd_founder / rows$ref_founder
  e <- rows[free & rows$cpl_family == "fam-S" & rows$cpl_level_id != kq$reference_level, , drop = FALSE]
  for (lv in unique(e$cpl_level_id)) {
    d <- e[e$cpl_level_id == lv, ]
    for (w in c("region", "founder")) { m <- stats::median(d[[paste0("step_ratio_", w)]], na.rm = TRUE); add(paste0("11.3 median ", w), lv, sprintf("median %.4f over %d bases", m, nrow(d)), m >= kq$tol_step_median[1L] && m <= kq$tol_step_median[2L], TRUE, m) }
    r <- d$step_ratio_region; add("11.3 every base, region", lv, sprintf("range %.4f to %.4f", min(r), max(r)), all(r >= kq$tol_step_base[1L] & r <= kq$tol_step_base[2L]), TRUE, max(abs(r - 1)))
  }
  # 11.4: share on the independent sample (chain levels and `str`, event-free), on the solve sample (the code)
  sh <- rows[free & rows$cpl_family == "fam-S", , drop = FALSE]
  for (i in seq_len(nrow(sh))) {
    add("11.4 share, independent sample", sh$landscape_id[i], sprintf("%.4f against %.4f", sh$share_indep[i], sh$share_target[i]), abs(sh$share_indep[i] - sh$share_target[i]) <= kq$tol_share_indep, TRUE, sh$share_indep[i] - sh$share_target[i])
    add("11.4 share, solve sample", sh$landscape_id[i], sprintf("%.3g", sh$share_solve[i] - sh$share_target[i]), abs(sh$share_solve[i] - sh$share_target[i]) <= kq$tol_share_solve, TRUE, sh$share_solve[i] - sh$share_target[i])
  }
  # 11.5: the two stops, for every landscape of the table (the twin and the conditions with the event too)
  for (i in seq_len(nrow(rows))) {
    add("11.5 founder rule", rows$landscape_id[i], sprintf("share %.3f (recomputed on the rebuilt landscape%s)", rows$founder_dead_share[i], if ("founder_dead_share_stored" %in% names(rows)) sprintf("; stored %.3f", rows$founder_dead_share_stored[i]) else ""), isTRUE(rows$founder_dead_share[i] <= KN_CPL$reject_share), TRUE, rows$founder_dead_share[i])   # L2D_C.6afix
    if ("founder_dead_share_stored" %in% names(rows))   # L2D_C.6afix  the stored value must be what the rebuilt family-C object gives (a defect of the code otherwise)
      add("11.5 founder share, stored equals recomputed", rows$landscape_id[i], sprintf("stored %.6f, recomputed %.6f", rows$founder_dead_share_stored[i], rows$founder_dead_share_C[i]), isTRUE(abs(rows$founder_dead_share_stored[i] - rows$founder_dead_share_C[i]) <= 1e-9), TRUE, rows$founder_dead_share_stored[i] - rows$founder_dead_share_C[i])   # L2D_C.6afix
    add("11.5 fitness below 10 per day", rows$landscape_id[i], sprintf("largest %.3f", rows$max_fitness[i]), isTRUE(rows$max_fitness[i] < kq$max_fitness), TRUE, rows$max_fitness[i])
  }
  gates <- do.call(rbind, g)
  list(gates = gates, stop = any(!gates$pass & gates$stop_if_missed), rows = rows)
}
# 11.7 counts gate on the pre-fit list (step C.5 feeds it): counts has one row per level of the main cell with
#   level_id, n_bases_cu (bases that meet the base rule for the sides of Cu), n_onesided (one-sided units).
# A level below the bounds is stop S-C2; for the twin (level_id "hng") a miss only makes its rows `open (counts)`.
kn_l2d_cpl_count_gate <- function(counts, kq = KL2DQ) {
  stopifnot(all(c("level_id", "n_bases_cu", "n_onesided") %in% names(counts)))
  ok <- counts$n_bases_cu >= kq$min_bases & counts$n_onesided >= kq$min_units
  twin <- counts$level_id == KL2DC$twin
  data.frame(level_id = counts$level_id, n_bases_cu = counts$n_bases_cu, n_onesided = counts$n_onesided, pass = ok,
             outcome = ifelse(ok, "ok", ifelse(twin, "open (counts)", "stop S-C2")), stringsAsFactors = FALSE)
}

# ---- 3. data-set qualification: informativeness of the populations (9.7) -------------------------------------------------------------------------
# A population is informative at the reference design when a karyotype other than the founder holds at least 1% of the cells on some record day up to T0 + 26 (the last training day of T2-i2-d2).
kn_l2d_cpl_pop_informative <- function(pop, kq = KL2DQ) {
  t0 <- as.integer(pop$row$t0); last <- t0 + kq$reference_interval
  days <- suppressWarnings(as.numeric(names(pop$snapshots)))
  founder <- paste(rep(KN_CPL$founder_cn, KN_CPL$n_chr), collapse = ".")
  inf <- FALSE
  for (i in which(is.finite(days) & days <= last)) {
    s <- pop$snapshots[[i]]; if (!length(s) || sum(s) <= 0) next
    sh <- s / sum(s); if (any(sh[names(s) != founder] >= kq$informative_share)) { inf <- TRUE; break }
  }
  i_last <- which(days == max(days[is.finite(days) & days <= last]))[1L]; sl <- pop$snapshots[[i_last]]
  data.frame(population_id = pop$row$population_id, condition_id = pop$row$condition_id, generator = pop$row$generator, landscape_id = pop$row$landscape_id, rate_id = pop$row$rate_id,
             base_seed = pop$row$base_seed, group = pop$row$group, cpl_level_id = pop$row$cpl_level_id, informative = inf, first_invalid_day = pop$first_invalid_day,
             extinct_by_last_training_day = !(length(sl) > 0L && sum(sl) > 0), stringsAsFactors = FALSE)
}

# ---- 4. the script ------------------------------------------------------------------------------------------------------------------------
if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  opt <- function(name, default = NULL) { i <- match(paste0("--", name), args); if (is.na(i) || i == length(args)) default else args[i + 1L] }
  if (any(grepl("^--card", args))) stop("--card is refused: the span check reads a real-data card file and is not run in this line (Tao, 2026-12-20, 3a); no option names a card", call. = FALSE)   # L2D_C.6afix  finding 2
  if (length(args) < 2L) stop("usage: kn_l2d_cpl_qualify_Ver2.R task|summary|dataset TABLE ...", call. = FALSE)   # L2D_C.6afix
  mode <- args[[1L]]; table_rel <- args[[2L]]
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_cpl_task_common_Ver2.R"))                # (1) the guard, the patched code and library, the simulators   # L2D_C.6afix
  source(file.path(KN_STUDY, "R", "kn_split_guard.R"))                                       # (2) sources
  source(file.path(KN_STUDY, "R", "kn_l2d_cpl_landscape.R"))
  source(file.path(KN_STUDY, "R", "kn_l2d_cpl_tables_Ver2.R"))   # L2D_C.6afix
  source(file.path(KN_STUDY, "R", "kn_qualify.R"))
  source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
  source(file.path(KN_STUDY, "R", "kn_run2_truth_lib.R"))
  source(file.path(KN_STUDY, "R", "kn_l2d_cpl_truth_task_Ver2.R"))      # kn_l2d_cpl_inner_mixture; defines functions only when sourced   # L2D_C.6afix
  kn_l2d_cpl_load_kernel()
  table_file <- if (grepl("^/", table_rel)) table_rel else file.path(KN_STUDY, table_rel)
  if (!file.exists(table_file)) stop("no such table: ", table_rel, call. = FALSE)
  design_tabs <- Sys.getenv("KN_CPL_DESIGN_DIR", ""); tdir <- if (nzchar(design_tabs)) design_tabs else NULL
  tab <- kn_split_guard_start(table_file, tables_dir = tdir)                                 # (3) kn_split_guard_start(): LAST setup step
  q_root <- Sys.getenv("KN_L2D_CPL_QUAL", file.path(KN_OUT, "l2d_cpl_qual"))
  if (mode == "task") {
    row_n <- as.integer(args[[3L]])
    if (is.na(row_n) || !(row_n %in% tab$task)) stop("no task ", args[[3L]], " in ", table_rel, call. = FALSE)
    row <- tab[tab$task == row_n, , drop = FALSE]
    out <- file.path(q_root, paste0(row$landscape_id, "__qual.rds"))
    info <- kn_run_info(paste0(row$landscape_id, "__qual"), NA, script = file.path(KN_STUDY, "R", "kn_l2d_cpl_qualify_Ver2.R"), inputs = character(0),   # L2D_C.6afix
                        extra = list(row_md5 = digest::digest(paste(unlist(row), collapse = "|"), algo = "md5", serialize = FALSE), table_sha256 = row$table_sha256,
                                     qualify_sha256 = digest::digest(file = file.path(KN_STUDY, "R", "kn_l2d_cpl_qualify_Ver2.R"), algo = "sha256"),   # L2D_C.6afix
                                     measure_sha256 = Sys.getenv("KN_CPL_MEASURE_SHA256")))   # L2D_C.6afix
    info <- rbind(info, data.frame(item = c("table", "row"), value = c(table_rel, row_n)))
    if (kn_run_begin(out, info) == "exists") { cat(sprintf("EXISTS, not rerun (record matches): %s\n", row$landscape_id)); quit(status = 0L) }
    t0 <- proc.time()[["elapsed"]]
    nq <- as.integer(opt("n-qual", KN_CPL$n_qual))     # production: 4,000 and the study's own measures; a smaller sample or --no-own is for tests, and the summary then refuses the verdict
    res <- kn_l2d_cpl_qualify_landscape(row, n_qual = nq, own = !("--no-own" %in% args))
    res$seconds <- proc.time()[["elapsed"]] - t0; res$peak_memory_mb <- kn_peak_memory_mb(); res$code_hash <- kn_code_hash(file.path(KN_STUDY, "R", "kn_l2d_cpl_qualify_Ver2.R"))   # L2D_C.6afix
    kn_atomic_rds(res, out); kn_run_complete(out)
    cat(sprintf("%s: qualified in %.0f s; cpl indep %.4f (set %s); share %.3f; largest f %.2f\n", row$landscape_id, res$seconds, res$cpl_indep, format(res$set_level), res$share_indep, res$max_fitness))
  } else if (mode == "summary") {
    root <- opt("root", q_root); outd <- opt("out"); if (is.null(outd)) stop("--out DIR is required", call. = FALSE)
    dir.create(outd, recursive = TRUE, showWarnings = FALSE)
    files <- file.path(root, paste0(tab$landscape_id, "__qual.rds"))
    miss <- !file.exists(files) | !file.exists(paste0(files, ".run.tsv"))
    verdict <- opt("verdict", file.path(outd, "qual_verdict.txt"))
    if (any(miss)) { writeLines(c("FAIL", sprintf("%d of %d landscapes have no completed qualification result", sum(miss), nrow(tab))), verdict); cat("FAIL: results missing\n"); quit(status = 1L) }
    res <- lapply(files, readRDS)
    small <- any(vapply(res, function(r) !identical(as.integer(r$n_qual), KN_CPL$n_qual) || is.null(r$own), NA))
    if (small && !("--small-ok" %in% args)) { writeLines(c("FAIL", "a result is not of production size (4,000 karyotypes, the study's own measures): not a verdict"), verdict); cat("FAIL: not production size\n"); quit(status = 1L) }
    rows <- do.call(rbind, lapply(res, kn_l2d_cpl_qual_row))
    gt <- kn_l2d_cpl_qual_gates(rows)
    utils::write.table(gt$gates, file.path(outd, "qual_gates.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
    utils::write.table(gt$rows, file.path(outd, "qual_landscapes.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
    own <- do.call(rbind, lapply(res, function(r) if (is.null(r$own)) NULL else r$own))
    if (!is.null(own)) utils::write.table(own, file.path(outd, "qual_own_measures.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
    ok <- !gt$stop
    lines <- c(if (ok) "PASS" else "FAIL", sprintf("landscapes %d; gates %d; missed %d (stop S-C2 on %d)", nrow(tab), nrow(gt$gates), sum(!gt$gates$pass), sum(!gt$gates$pass & gt$gates$stop_if_missed)),
               sprintf("qual_gates.tsv sha256 %s", digest::digest(file = file.path(outd, "qual_gates.tsv"), algo = "sha256")))
    writeLines(lines, verdict); cat(lines, sep = "\n")
    quit(status = if (ok) 0L else 1L)
  } else if (mode == "dataset") {
    pops_dir <- opt("populations"); outd <- opt("out"); if (is.null(pops_dir) || is.null(outd)) stop("--populations DIR and --out DIR are required", call. = FALSE)
    dir.create(outd, recursive = TRUE, showWarnings = FALSE)
    ptab <- kn_split_guard_start(file.path(dirname(table_file), KL2DC$files[["populations"]]), tables_dir = tdir)
    files <- file.path(pops_dir, ptab$generator, paste0(ptab$population_id, ".rds"))
    ok_f <- file.exists(files) & file.exists(paste0(files, ".run.tsv"))
    source(file.path(KN_STUDY, "R", "kn_pilot_lib.R")); source(file.path(KN_STUDY, "R", "kn_rules_v4.R"))
    inf <- do.call(rbind, lapply(files[ok_f], function(f) kn_l2d_cpl_pop_informative(readRDS(f))))
    if (is.null(inf)) stop("no completed population found in ", pops_dir, call. = FALSE)
    q4_err <- NULL   # L2D_C.6afix
    q4 <- tryCatch(kn_q4_v4(inf), error = function(e) { q4_err <<- conditionMessage(e); data.frame(note = q4_err, stringsAsFactors = FALSE) })     # per condition x generator: informative landscapes of 15 (ABM-Karst) or 5 (ABM-alfak)   # L2D_C.6afix
    utils::write.table(inf, file.path(outd, "qual_populations.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
    utils::write.table(q4, file.path(outd, "qual_informative_counts.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
    cat(sprintf("populations found %d of %d; informative %d\n", sum(ok_f), nrow(ptab), sum(inf$informative)))
    if (!is.null(q4_err)) { cat("FAIL: the informativeness count kn_q4_v4() failed: ", q4_err, "\n", sep = ""); quit(status = 1L) }   # L2D_C.6afix  finding 6: a failed count fails the job (the error table above is kept)
    cat("span check: not part of this line (Tao, 2026-12-20, 3a)\n")   # L2D_C.6afix
  } else stop("unknown mode ", mode, call. = FALSE)
}
