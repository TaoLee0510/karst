# Version 3 (fix round L2D_1.5_fix): the Ver2 tests on the Ver3 files, a ctx group of two data sets with a major that has one (or two) units of class none in the end-to-end part, and section 12 (the split-level error).
# Version 2 (fix round of the audit log/L2D_1.4.md): the step-1.3 tests on the Ver2 files, join mode changed (finding 2), plus section 11 (one or more tests per finding).
#   L2D_OLD=1 runs section 11 against the Version 2 library R/kn_l2d_lib_Ver2.R (no driver sections): the tests of the fixes must fail there.
# Tests of the L2d stage-1 profile (R/kn_l2d_lib_Ver3.R, R/kn_l2d_profile_Ver3.R; design/D2d_PROFILE_r4.md, sha256 87f5c63d...).
#   Rscript R/tests/test_kn_l2d_profile_Ver3.R          (from anywhere; a few minutes; one R child process at a time)
# Works on SYNTHETIC worlds built in code (known coefficients, a fractional centre, a known birth rate and rate, no fit) and on a synthetic study folder
# written under a temporary directory; ids are made up ("l2dtest-..."). No population, data set, fit, score or design table of the study is read: the split
# guard is installed on a fixture design folder, and the end-to-end part of the driver runs in a copy of the code inside that temporary study.
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
tmp <- file.path(tempdir(), "l2d_test"); dir.create(tmp, recursive = TRUE)
suppressPackageStartupMessages(library(digest))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_d4_score_lib.R", "kn_d4_table_lib.R", "kn_d4b_score_lib.R", "kn_l1e_lib_Ver3.R", if (nzchar(Sys.getenv("L2D_OLD"))) "kn_l2d_lib_Ver2.R" else "kn_l2d_lib_Ver3.R"))
  source(file.path(study, "R", f))
KL2D_saved <- KL2D

fails <- 0L; n_ok <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
near <- function(a, b, tol = 1e-10) length(a) == length(b) && all(is.finite(a)) && all(is.finite(b)) && all(abs(a - b) <= tol)
defect_msg <- function(expr) tryCatch({ expr; "" }, error = function(e) conditionMessage(e))
is_defect <- function(expr) inherits(tryCatch({ expr; NULL }, error = function(e) e), "l2d_defect")
lab_of <- function(M) apply(M, 1L, paste, collapse = ".")

# ---- 0. The fixture design folder for the split guard (nothing of the study's own tables is read) --------------------------------------
fx_tables <- file.path(tmp, "design_tables"); dir.create(fx_tables)
wr <- function(df, f) utils::write.table(df, file.path(fx_tables, f), sep = "\t", quote = FALSE, row.names = FALSE)
wr(data.frame(population_id = c("l2dtest-pop-dev", "l2dtest-pop-sealed"), split = c("development", "sealed")), "populations.tsv")
wr(data.frame(dataset_id = c("l2dtest-001", "l2dtest-002", "l2dtest-003", "l2dtest-sealed-9"), split = c("development", "development", "development", "sealed")), "datasets.tsv")
wr(data.frame(bias_dataset_id = c("l2dtest-bias-1", "l2dtest-bias-sealed"), split = c("development", "sealed")), "datasets_bias.tsv")
wr(data.frame(landscape_id = c("l2dtest-land-1", "l2dtest-land-sealed"), split = c("development", "sealed")), "landscapes.tsv")

# ---- 1. Pure functions ------------------------------------------------------------------------------------------------------------------
cat("== 1. pure functions\n")
ok(near(l2d_stay(2, 0.1), 0.815) && near(l2d_stay(3, 0.1), 0.7425) && near(l2d_stay(0, 0.1), 1) && near(l2d_stay(1, 0.1), 0.9),
   "l2d_stay equals the hand values of the kernel's closed form (cn 2: 0.815, cn 3: 0.7425, cn 0: 1, cn 1: 0.9)")
ok(near(l2d_self(rbind(c(2, 2), c(3, 2)), 0.1), c(2 * 0.815^2 - 1, 2 * 0.7425 * 0.815 - 1)), "l2d_self is 2 P - 1 with P the product of the stay probabilities")
ok(identical(l2d_shift_labels(rbind(c(2, 2, 2), c(1, 3, 2)), c(2L, 3L), 1), c("2.3.2", "1.3.3")) && identical(l2d_shift_labels(rbind(c(2, 2)), 1L, -1), "1.2"), "l2d_shift_labels moves one copy of the named chromosome")
ok(identical(l2d_group_label(c("MD-G0p8-iso-x2", "MD-J3P4g-chr-x1p3", "MD-G0p8-ctx-x2", "G-w0p8", "MG-J3-P4-g", "G-w0p4", "MG-J3-P2-g", "N-flat")),
             c("iso", "chr", "ctx", "bg-G", "bg-MG", NA, NA, NA)), "groups: iso, chr, ctx and the two exact background conditions; other control and patchy conditions are not planned")
ok(identical(l2d_background(c("MD-G0p8-iso-x2", "MD-J3P4g-chr-x1p3", "G-w0p8", "MG-J3-P4-g", "N-flat")), c("G", "MG", "G", "MG", NA)), "background: G for G0p8 / G-w0p8, MG for J3P4g / MG-J3-P4-g, else NA")
k1 <- l2d_kappa(0, 1, 0.0144, 0.0098, NA)
ok(near(k1$kappa2, (0.0098^2 - 0.0144^2) / (0.0098^2 + 0.0144^2)) && near(k1$kappa2, -0.367, 1e-3), "kappa2 at x = 0 is the correlation of plan F2 (-0.367 at the median scales)")
ok(near(l2d_kappa(0.5, 1, 0.0144, 0.0098, 0)$kappa2, -0.351, 1e-3) && near(l2d_kappa(0.5, -1, 0.0144, 0.0098, 0)$kappa2, -1, 1e-3), "kappa2 at x = 0.5: -0.351 gain informed, -1 loss informed (the table of 1.5)")
kk <- l2d_kappa(0.1, 1, 0.0144, 0.0098, 0.01)
ok(kk$kappa3 > kk$kappa2 && kk$kappa2_lo <= kk$kappa2 && kk$kappa2 <= kk$kappa2_hi && kk$kappa0_hi >= 0, "kappa3 is smaller in size than kappa2 (the residual scale shrinks it); the hull holds the value; kappa0_hi >= 0")
ok(identical(l2d_row_rule(1.2, 1.1, 1.3, 8, 300), 1L) && identical(l2d_row_rule(0.8, 0.7, 0.9, 8, 300), 2L) && identical(l2d_row_rule(1.0, 0.9, 1.1, 8, 300), 3L) && identical(l2d_row_rule(1.2, 1.1, 1.3, 4, 300), 4L),
   "outcome rows on hand-made inputs: ratio 1.2 above 1 -> row 1; 0.8 below 1 -> row 2; 1.0 -> row 3; four bases -> row 4")
ok(identical(l2d_row_rule(1.2, 1.1, 1.3, 8, 199), 4L) && identical(l2d_row_rule(1.04, 1.01, 1.08, 8, 300), 3L) && identical(l2d_row_rule(1.2, 0.99, 1.3, 8, 300), 3L) && identical(l2d_row_rule(0.96, 0.9, 0.99, 8, 300), 3L) &&
     identical(l2d_row_rule(0.8, 0.7, 1.01, 8, 300), 3L) && identical(l2d_row_rule(1.05, 1.01, 1.2, 8, 300), 3L), "the rule is exact: 199 units -> row 4; 1.04 -> 3; interval not above 1 -> 3; 0.96 -> 3; interval not below 1 -> 3; 1.05 is not above 1.05")
# cell statistic: four bases give no median; five give the smallest and the largest value; the seed is km_seed(key)
c4 <- l2d_cell_stat(as.character(1:4), c(1, 2, 3, 4), "k4"); c5 <- l2d_cell_stat(as.character(1:5), c(5, 1, 3, 2, 4), "k5"); c7 <- l2d_cell_stat(as.character(1:7), c(1, 2, 3, 4, 5, 6, 7), "k7")
ok(c4$status == "insufficient" && is.na(c4$median) && is.na(c4$lo), "four bases: no median, no interval")
ok(c5$status == "ok" && c5$median == 3 && c5$lo == 1 && c5$hi == 5 && c5$n_base_lt10, "five bases: median 3 and the interval is the smallest and the largest base value; flagged lt10")
ok(c7$n_base_lt10 && c7$lo >= 1 && c7$hi <= 7 && c7$seed == km_seed("k7"), "seven bases: bootstrap interval inside the range; the seed is km_seed(key)")
ok(km_seed(KL2D$anchor_seeds[["cell"]]) == 688606296L && km_seed(KL2D$anchor_seeds[["cell_secondary"]]) == 163372293L, "the two anchor keys of 7.3 give the seeds 688606296 and 163372293 (shasum -a 256, first 8 hex digits, mod 2^31 - 1)")

# ---- 2. The synthetic world ---------------------------------------------------------------------------------------------------------
cat("== 2. synthetic world: known b, q, s, residuals, fractional centre, birth rate, rate\n")
NCHR <- 8L
fx_domain <- function() {                 # K0 first, then gain and loss of chromosome 1, 2, ...
  K0 <- rep(2L, NCHR); rows <- list(K0)
  for (cc in seq_len(NCHR)) { g <- K0; g[cc] <- 3L; l <- K0; l[cc] <- 1L; rows <- c(rows, list(g), list(l)) }
  do.call(rbind, rows)
}
FXM <- fx_domain(); FXL <- lab_of(FXM)
fx_idx <- function(kind, cc) match(lab_of(rbind(replace(rep(2L, NCHR), cc, if (kind == "g") 3L else 1L))), FXL)
# counts: a named list label -> c(count_t0, count_t1)
fx_counts <- function(inf = list(g1 = c(0, 20), g2 = c(10, 0), l3 = c(15, 15)), k0 = c(5000, 5000)) {
  v <- list(); v[[FXL[1L]]] <- k0
  for (nm in names(inf)) v[[FXL[fx_idx(substr(nm, 1L, 1L), as.integer(substring(nm, 2L)))]]] <- inf[[nm]]
  v
}
# g_fun(M, centre) -> absolute log birth rate of every domain state; rate_fun(M, g) -> true rate per day
fx_scores_g <- function(scores, sb, sq, se, s_shell, gK) function(M, centre) {
  dx <- sweep(M, 2L, centre); b <- sb^2 * colSums(scores * dx); q <- sq^2 * colSums(scores * dx^2)
  f <- rowSums(sweep(dx, 2L, b, "*") + sweep(dx^2, 2L, q, "*")) + s_shell * c(0, rep(1, nrow(M) - 1L)) + se^2 * scores
  gK + f - f[1L]
}
fx_coef_g <- function(b, q, s_shell, eps, gK) function(M, centre) {
  dx <- sweep(M, 2L, centre)
  f <- rowSums(sweep(dx, 2L, b, "*") + sweep(dx^2, 2L, q, "*")) + s_shell * c(0, rep(1, nrow(M) - 1L)) + eps
  gK + f - f[1L]
}
fx_world <- function(counts, g_fun, beta = 5e-4, B = 1, scales = c(dosage = 0.06, curvature = 0.04, residual = 0.03), id = "l2dtest-001", base = 1L,
                      cond = "MD-G0p8-iso-x2", rate_id = "lit1", seed = 1, group = NULL, mult = NULL, with_scales = TRUE, plug = FALSE, plug_acts = FALSE, rate_noise = 0.002, theta_fixed = NULL) {
  set.seed(seed)
  cnt0 <- cnt1 <- rep(0, length(FXL)); for (nm in names(counts)) { i <- match(nm, FXL); cnt0[i] <- counts[[nm]][1L]; cnt1[i] <- counts[[nm]][2L] }
  cd <- cnt0 + cnt1; centre <- colSums(FXM * cd) / sum(cd)
  g <- g_fun(FXM, centre); self <- l2d_self(FXM, beta); Fabs <- self * exp(g)
  rate <- 0.5 * (g - g[1L]) + stats::rnorm(length(g), 0, rate_noise)
  if (is.null(mult)) mult <- rep(1, length(FXL))
  nodes <- data.frame(karyotype = FXL, distance = ifelse(cd > 0, 0L, 1L), count_t0 = cnt0, count_t1 = cnt1, in_benchmark = TRUE, partner = FALSE, fitness = 0.6 + rate, rate = rate,
                      multiplier = mult, dominant = NA_integer_, stringsAsFactors = FALSE)
  grp <- if (is.null(group)) l2d_group_label(cond) else group
  tr <- list(dataset_id = id, population_id = "l2dtest-pop-dev", base_id = base, base_seed = base, condition_id = cond, set = "main", rate_level = rate_id, rate_id = rate_id, generator = "GRF-a",
             design_id = "T2-a", split = "development", beta_own = beta, group = grp, truth_valid = TRUE, scored_fit = TRUE, component_class = NULL, patches_crossed = NA, nodes = nodes)
  e <- km_edge_truth(tr); tr$summary <- list(theta = if (is.null(theta_fixed)) attr(e, "theta") else theta_fixed)
  pred <- data.frame(karyotype = FXL, fitness = Fabs - Fabs[1L], sd = NA_real_, stringsAsFactors = FALSE)
  sc <- if (with_scales) list(dosage = unname(scales[["dosage"]]), curvature = unname(scales[["curvature"]]), interaction = 0.2, residual = unname(scales[["residual"]])) else NULL
  mkrec <- function(variant, arm, extra) list(status = "ok", method = "karst", variant = variant, arm = arm, prediction = pred, prediction_on = "nodes", domain = FXL, beta_given = beta,
                                              fit_id = paste(id, "fit", "karst", arm, variant, sep = "__"), map = NULL, extra = extra)
  sc_all <- list(dosage = unname(scales[["dosage"]]), curvature = unname(scales[["curvature"]]), interaction = 0.2, residual = unname(scales[["residual"]]))
  fits <- list(oracle = mkrec("default", "oracle", list(scales = sc)), default = mkrec("default", "default", list(scales = sc)))
  pl <- NULL
  if (plug) pl <- mkrec("O-L1", "oracle", list(scales = sc_all, oracle = list(domain = list(n_major = 1L, birth_rate = B, reference = FXL[1L], n_states = length(FXL)), acts = c(`O-L1` = plug_acts))))
  row <- data.frame(dataset_id = id, base_seed = base, condition_id = cond, rate_id = rate_id, generator = "GRF-a", design_id = "T2-a", set = "main", split = "development",
                    population_id = "l2dtest-pop-dev", cutoff_day = 11, group = grp, background = l2d_background(cond), stringsAsFactors = FALSE)
  list(row = row, truth = tr, fits = fits, plug = list(oracle = pl, default = NULL), g = g, centre = centre, Fabs = Fabs, beta = beta, B = B, scales = scales, nodes = nodes)
}
fx_run <- function(w, target = NULL, dt = 11, valid = TRUE) l2d_dataset(w$row, w$truth, w$fits, w$plug, target, dt, valid)

# scores of the three informed neighbours (chr1 gain, chr2 gain, chr3 loss) and K0 so that they sum to zero
delta <- c(g1 = 0.5, g2 = -0.4, l3 = 0.3)
scores <- rep(0, length(FXL)); for (nm in names(delta)) scores[fx_idx(substr(nm, 1L, 1L), as.integer(substring(nm, 2L)))] <- delta[[nm]]; scores[1L] <- -sum(delta)
GAM <- 0.05; SB <- 0.06; SQ <- 0.04; SE <- 0.03; SSH <- 0.02
wA <- fx_world(fx_counts(), fx_scores_g(scores, SB, SQ, SE, SSH, log(1) + GAM), beta = 5e-4, plug = TRUE, plug_acts = FALSE)
rA <- fx_run(wA)
UA <- rA$units[rA$units$arm == "oracle", ]
ok(rA$ds$kept && nrow(UA) == NCHR && rA$ds$n_triples == NCHR && rA$ds$n_units == NCHR, "fixture A: one major, 8 chromosomes, 8 units, every triple a unit")
ok(identical(UA$class_p, c("gain_only", "gain_only", "loss_only", rep("none", 5))), "classes by counts (primary): chr1 and chr2 gain only, chr3 loss only, the rest none")
ok(identical(UA$class_s[1:3], c("none", "none", "both")) || identical(UA$class_s[1:3], c("none", "none", "loss_only")), "the secondary status differs from the primary one (information above zero needs cells at both time points)")
cdA <- c(10000, rep(0, length(FXL) - 1L)); cdA[fx_idx("g", 1)] <- 20; cdA[fx_idx("g", 2)] <- 10; cdA[fx_idx("l", 3)] <- 30
ok(near(UA$x[1:3], 2 - (colSums(FXM * cdA) / sum(cdA))[1:3], 1e-12) && all(abs(UA$x[1:3]) > 1e-4) && all(abs(UA$x[1:3]) < 0.01), "x = K_c - centre_c with the fractional centre of the counts")
ok(all(UA$clean_pre == c(TRUE, TRUE, TRUE, rep(FALSE, 5))) && sum(UA$clean) == 3L, "clean units: the three one-sided units (8.2 (a), (b), (d) from counts; (c) from the steps)")
# true-gamma rebuild: route B at the true gamma equals the fixture's g steps (8.4); route B at another gamma does not
gstep_true <- function(w, U) list(gain = w$g[match(U$gain_kary, FXL)] - w$g[match(U$major, FXL)], loss = w$g[match(U$loss_kary, FXL)] - w$g[match(U$major, FXL)])
gt <- gstep_true(wA, UA); gg <- l2d_gsteps(UA, GAM); gg0 <- l2d_gsteps(UA, 0)
ok(near(gg$g_gain, gt$gain) && near(gg$g_loss, gt$loss), "route B at the true gamma rebuilds the fixture's steps on the log birth scale to 1e-10")
ok(!near(gg0$g_gain, gt$gain, 1e-6), "route B at another gamma does not (the unknown level matters)")
# Ug / Ig = kappa3 to 1e-10 for the clean one-sided units
lv <- l2d_levg(UA, gg$g_gain, gg$g_loss, "primary")
V <- l2d_view(UA, "primary"); i3 <- 1:3
g_inf <- ifelse(V$inf_side[i3] == "gain", gg$g_gain[i3], gg$g_loss[i3]); g_unf <- ifelse(V$inf_side[i3] == "gain", gg$g_loss[i3], gg$g_gain[i3])
Ig <- g_inf - lv[i3]; Ug <- g_unf - lv[i3]; d3 <- ifelse(V$inf_side[i3] == "gain", 1, -1)
k3 <- l2d_kappa(UA$x[i3], d3, SB, SQ, SE)$kappa3
ok(near(Ug / Ig, k3), "on the log birth scale Ug / Ig equals kappa3 to 1e-10 for the three clean one-sided units")
ok(near(Ig, (SB^2 + (1 + 2 * d3 * UA$x[i3])^2 * SQ^2 + SE^2) * delta), "Ig is (V + sigma_e^2) times the score, as 1.4 derives")
# detectors: the equality test fails for a swap of the sides, a level left out, a wrong chromosome pairing
det_k <- function(I, U, k) near(U / I, k)
ok(det_k(Ig, Ug, k3), "detector: the correct pairing passes")
ok(!det_k(Ug, Ig, k3), "a swap of the two sides makes the test fail (the slope becomes about 1/kappa)")
ok(!det_k(g_inf, g_unf, k3), "a level left out makes the test fail")
ok(!det_k(Ig, (g_unf - lv[i3])[c(2, 3, 1)], k3), "a wrong chromosome pairing makes the test fail")
# the check of 8.2 on the fixture: passes at some gamma, the band is `three`, attained near 1
ck <- l2d_check82(UA, c(dosage = SB, curvature = SQ, residual = SE))
ok(ck$verdict == "pass" && ck$band == "three" && ck$n_clean == 3L && is.finite(ck$gamma_pass), "check 8.2 on fixture A: pass, band three, 3 clean units, a gamma passes")
ok(abs(ck$attained - 1) < 0.05, sprintf("the check's `attained` (m2_g_clean / P3) is near 1 on the exact fixture (%.4f)", ck$attained))
pd <- rA$perds[rA$perds$arm == "oracle" & rA$perds$status == "primary", ]
ok(pd$scale_check == "pass" && pd$band == "three" && pd$n_clean == 3L && is.finite(pd$rho_F2) && near(pd$rho_F2, (SQ^2 - SB^2) / (SQ^2 + SB^2)), "the perds row carries the verdict, the band and rho_F2 of plan F2")
# a swap of the sides in the data: scores sit on the loss neighbour of the same chromosomes but the counts say gain -> the slope is about 1/kappa and 8.2 fails
sc_sw <- rep(0, length(FXL)); for (cc in 1:3) sc_sw[fx_idx("l", cc)] <- c(0.5, -0.4, 0.3)[cc]; sc_sw[1L] <- -sum(sc_sw)
wS <- fx_world(fx_counts(inf = list(g1 = c(0, 20), g2 = c(10, 0), g3 = c(15, 15))), fx_scores_g(sc_sw, SB, SQ, SE, SSH, GAM), plug = TRUE, id = "l2dtest-003")
rS <- fx_run(wS); ckS <- l2d_check82(rS$units[rS$units$arm == "oracle", ], c(dosage = SB, curvature = SQ, residual = SE))
ok(ckS$verdict == "fail" && abs(ckS$m2_g_clean) > 1, "the check of 8.2 fails when the scores sit on the other side than the counts (the slope is about 1/kappa)")
# G + L does not change with x (coefficients fixed, counts changed): 1.2
bb <- c(0.011, -0.007, 0.004, 0.002, -0.003, 0.005, 0.001, -0.002); qq <- c(0.003, 0.002, -0.004, 0.001, 0.002, -0.001, 0.003, 0.002); ee <- rep(0, length(FXL)); ee[1] <- 0.01; ee[2] <- 0.02; ee[3] <- -0.015
wX1 <- fx_world(fx_counts(inf = list(g1 = c(0, 20))), fx_coef_g(bb, qq, 0.02, ee, GAM)); wX2 <- fx_world(fx_counts(inf = list(g1 = c(1500, 2500), g2 = c(1000, 0))), fx_coef_g(bb, qq, 0.02, ee, GAM))
uX1 <- fx_run(wX1)$units; uX2 <- fx_run(wX2)$units; uX1 <- uX1[uX1$arm == "oracle", ]; uX2 <- uX2[uX2$arm == "oracle", ]
s1 <- l2d_gsteps(uX1, GAM); s2 <- l2d_gsteps(uX2, GAM)
ok(abs(uX1$x[1L] - uX2$x[1L]) > 0.05, "the two worlds have different offsets x on chromosome 1")
ok(near((s1$g_gain + s1$g_loss)[1:8], (s2$g_gain + s2$g_loss)[1:8]), "G + L on the log birth scale does not change with x (it is 2q + 2s + residuals)")
ok(!near((s1$g_gain - s1$g_loss)[1:2], (s2$g_gain - s2$g_loss)[1:2], 1e-6), "G - L does change with x (it is 2 (b + 2 x q))")

# ---- 3. Route A, the rate, the forms of M4 ------------------------------------------------------------------------------------------
cat("== 3. route A, a large rate, the forms of M4\n")
Fv_A <- stats::setNames(wA$fits$oracle$prediction$fitness, FXL)
self_of <- function(k) l2d_self_labels(k, wA$beta)
r0 <- l2d_route_a(data.frame(k = FXL, mean = wA$Fabs), Fv_A, FXL, FXL[1L], self_of, 1, FXL)
ok(!r0$ok && grepl("guard \\(a\\)", r0$why) && !KL2D$route_a_confirmed, "route A is not used: the package's map column is not self*exp(mode) (guard (a) fails by the package code)")
ra <- l2d_route_a(data.frame(k = FXL, mean = wA$Fabs), Fv_A, FXL, FXL[1L], self_of, 1, FXL, confirmed = TRUE)
ok(ra$ok, "route A with the guard (a) granted and a map that is the absolute fitness: guards (b) and (c) hold")
UA2 <- UA; Ac <- l2d_arm_cols(UA[, c("major", "gain_kary", "loss_kary")], Fv_A, wA$beta, 1, FXL, FXL, Fabs = ra$F)
UA2$A0 <- Ac$A0; UA2$fK_rel <- Ac$fK_rel
gA <- l2d_gsteps(UA2, 0.37)
ok(Ac$abs_route[1L] == "A" && near(gA$g_gain, gt$gain) && near(gA$g_loss, gt$loss), "route A rebuilds the fixture's steps on the log birth scale to 1e-10, whatever gamma")
ok(!l2d_route_a(data.frame(k = FXL, mean = wA$Fabs + c(0, 1e-6, rep(0, length(FXL) - 2L))), Fv_A, FXL, FXL[1L], self_of, 1, FXL, confirmed = TRUE)$ok, "guard (b): a map whose steps differ from the prediction's by 1e-6 is refused")
ok(!l2d_route_a(data.frame(k = FXL, mean = wA$Fabs + 1), Fv_A, FXL, FXL[1L], self_of, 1, FXL, confirmed = TRUE)$ok, "guard (c): a map on another level (steps equal, F_K far from self * B) is refused")
ok(!l2d_route_a(data.frame(k = FXL[-3L], mean = wA$Fabs[-3L]), Fv_A, FXL, FXL[1L], self_of, 1, FXL, confirmed = TRUE)$ok, "a map that does not cover the domain is refused")

# a rate large enough that `off` is of the size of the steps
wL <- fx_world(fx_counts(), fx_scores_g(scores, SB, SQ, SE, SSH, GAM), beta = 0.02, plug = TRUE)
rL <- fx_run(wL); UL <- rL$units[rL$units$arm == "oracle", ]
ok(median(abs(c(UL$off_gain, UL$off_loss))) > 0.02 && median(abs(c(UL$p_gain, UL$p_loss))) < 0.12, sprintf("beta 0.02: the kernel term is of the size of the fitted steps (median |off| %.4f, median |p| %.4f)", median(abs(c(UL$off_gain, UL$off_loss))), median(abs(c(UL$p_gain, UL$p_loss)))))
ckL <- l2d_check82(UL, c(dosage = SB, curvature = SQ, residual = SE)); pdL <- rL$perds[rL$perds$arm == "oracle" & rL$perds$status == "primary", ]
ok(pdL$m2_slope < ckL$B_lo - 0.01 || pdL$m2_slope > ckL$B_hi + 0.01, sprintf("beta 0.02: the RAW slope %.3f leaves the band [%.3f, %.3f]", pdL$m2_slope, ckL$B_lo, ckL$B_hi))
ok(ckL$verdict == "pass" && ckL$m2_g_clean >= ckL$B_lo - 0.01 && ckL$m2_g_clean <= ckL$B_hi + 0.01, sprintf("beta 0.02: the log-scale slope %.3f stays inside the band (verdict %s, gamma %s)", ckL$m2_g_clean, ckL$verdict, ckL$gamma_pass))
ok(near(pdL$m2_net, pdL$m2_slope, 1) && abs(pdL$m2_net - pdL$m2_slope) > 1e-3, "beta 0.02: the net slope differs from the raw slope (the kernel term is taken out)")
# the forms of M4 (4.4): base rows with thresholds lowered for this fixture only
KL2D$min_units_base <- 1L; KL2D$min_ds_base <- 1L
sumL <- l2d_summarise(rL$units, strata = FALSE)
bv <- function(S, m, arm = "oracle") { b <- S$base; b <- b[b$group_set == "pool3" & b$arm == arm & b$rate_set == "lit1-3" & b$status == "primary" & b$unit_set == "all" & b$measure == m, ]; b$value }
ok(all(vapply(c("raw", "s", "n"), function(f) near(bv(sumL, paste0("A0_", f))^2, bv(sumL, paste0("A1_", f))^2 + bv(sumL, paste0("msU_", f)) - 2 * bv(sumL, paste0("cross_", f)), 1e-12), NA)), "A0^2 = A1^2 + msU - 2 cross in each form")
ok(near(bv(sumL, "msU_s"), bv(sumL, "msU_n"), 1e-14) && near(bv(sumL, "A0_raw"), bv(sumL, "A0_s"), 1e-14) && !near(bv(sumL, "A0_s"), bv(sumL, "A0_n"), 1e-6), "forms s and n share a0 - a1 (same msU); raw and s share a0; n has the link term out of a0")
ok(!near(bv(sumL, "ratio_raw"), bv(sumL, "ratio_s"), 1e-3) && !near(bv(sumL, "ratio_s"), bv(sumL, "ratio_n"), 1e-3) && !near(bv(sumL, "ratio_raw"), bv(sumL, "ratio_n"), 1e-3),
   sprintf("beta 0.02: ratio %.3f, ratio_s %.3f, ratio_n %.3f differ", bv(sumL, "ratio_raw"), bv(sumL, "ratio_s"), bv(sumL, "ratio_n")))
w0 <- fx_world(fx_counts(), fx_scores_g(scores, SB, SQ, SE, SSH, GAM), beta = 0, plug = TRUE); r0 <- fx_run(w0); sum0 <- l2d_summarise(r0$units, strata = FALSE)
ok(all(abs(r0$units$off_gain) < 1e-15) && near(bv(sum0, "ratio_raw"), bv(sum0, "ratio_s"), 1e-12) && near(bv(sum0, "ratio_s"), bv(sum0, "ratio_n"), 1e-12), "with no kernel term (beta 0) the three forms are the same")
KL2D <- KL2D_saved

# ---- 4. The level's own noise tilts the plain slope towards +1 and the split slope does not (4.3) ---------------------------------------------------
cat("== 4. level noise, hand computation of M2\n")
fx_units <- function(n, pg = 0, pl = 0, tg = 0, tl = 0, lev = 0, levt = 0, gi = TRUE, li = FALSE, ldA = NA_real_, ldB = NA_real_, ltA = NA_real_, ltB = NA_real_, major = "m", ds = "d", base = "b",
                     n_lev = 10L, theta = 0.01) {
  rp <- function(v) rep_len(v, n)
  U <- data.frame(dataset_id = rp(ds), base_id = rp(base), major = rp(major), chrom = seq_len(n), gain_obs = rp(gi), loss_obs = rp(li), gain_info = rp(gi), loss_info = rp(li), p_gain = rp(pg), p_loss = rp(pl),
                  off_gain = 0, off_loss = 0, g_gain = NA_real_, g_loss = NA_real_, t_gain = rp(tg), t_loss = rp(tl), gain_is_major = FALSE, loss_is_major = FALSE, n_lev_p = rp(n_lev), lev_fit_p = rp(lev),
                  levn_fit_p = rp(lev), levg_fit_p = NA_real_, lev_true_p = rp(levt), n_lev_s = rp(n_lev), lev_fit_s = rp(lev), levn_fit_s = rp(lev), levg_fit_s = NA_real_, lev_true_s = rp(levt),
                  levA_fit = rp(ldA), levB_fit = rp(ldB), levA_true = rp(ltA), levB_true = rp(ltB), theta = theta, is_founder = FALSE, gain_mult = 1, loss_mult = 1, major_mult = 1, x = 0, stringsAsFactors = FALSE)
  U
}
Uh <- fx_units(5, pg = c(0.10, 0.20, -0.05, 0.15, 0.30), pl = c(-0.02, -0.04, 0.01, -0.03, -0.06), lev = 0.01)
Vh <- l2d_view(Uh, "primary"); ph <- l2d_perds_row(Uh, Vh, "primary", c(dosage = NA_real_, curvature = NA_real_, residual = NA_real_), list(n_clean = 0L, verdict = "x"))
ok(near(ph$m2_slope, -0.2514851485148515, 1e-14) && ph$n_m2 == 5L && ph$n_gain_only == 5L && near(ph$share_one_sided, 1), "M2 equals the hand computation sum(U I) / sum(I^2) = -0.25148514851485 on five units")
ok(near(l2d_ratio(c(1, 2, 3), c(1, 1, 1), min_n = 3L), 2) && is.na(l2d_ratio(c(1, 2), c(1, 1))) && is.na(l2d_ratio(c(1, 2, 3), c(0, 0, 0))), "a slope needs three units and a positive denominator")
Uh2 <- fx_units(5, pg = c(0.10, 0.20, -0.05, 0.15, 0.30), pl = c(-0.02, -0.04, 0.01, -0.03, -0.06), lev = 0.01); Uh2$gain_is_major[1L] <- TRUE
ok(sum(l2d_view(Uh2, "primary")$in_m2) == 4L && sum(l2d_view(Uh2, "primary")$in_m4) == 5L, "D8: a unit whose informed side is a major is left out of M2 and M3 and stays in M4")
set.seed(11)
nm <- 500L; per <- 20L; rho <- -0.5; sa <- 0.02; se_lev <- 0.5 * sa
Lm <- stats::rnorm(nm, 0, 0.05); a_i <- stats::rnorm(nm * per, 0, sa); u_i <- rho * a_i + stats::rnorm(nm * per, 0, 0.5 * sa)
mj <- rep(seq_len(nm), each = per)
eC <- stats::rnorm(nm, 0, se_lev)[mj]; eA <- stats::rnorm(nm, 0, se_lev)[mj]; eB <- stats::rnorm(nm, 0, se_lev)[mj]
Un <- fx_units(nm * per, tg = Lm[mj] + a_i, tl = Lm[mj] + u_i, lev = 0, levt = Lm[mj] + eC, ldA = 0, ldB = 0, ltA = Lm[mj] + eA, ltB = Lm[mj] + eB, major = paste0("m", mj), ds = paste0("d", mj), base = paste0("b", mj %% 7L))
Un$chrom <- rep(seq_len(per), nm)
Tn <- l2d_terms(l2d_view(Un, "primary"))
plain <- l2d_ratio(Tn$m3_slope$a, Tn$m3_slope$b, Tn$m3_slope$e); split <- l2d_ratio(Tn$m3_split$a, Tn$m3_split$b, Tn$m3_split$e)
exp_plain <- (rho * sa^2 + se_lev^2) / (sa^2 + se_lev^2)
ok(sum(Tn$m3_slope$e) == 10000L, "10,000 fixture units")
ok(abs(plain - exp_plain) < 0.07 && plain > rho + 0.15, sprintf("the plain slope moves towards +1: %.3f (expected %.3f, truth %.1f)", plain, exp_plain, rho))
ok(abs(split - rho) < 0.05, sprintf("the split slope does not: %.3f (truth %.1f)", split, rho))
# the split level of 3.5: alternate halves, three sides per half, needs four units of class none
Us <- fx_units(5, gi = FALSE, li = FALSE, pg = c(1, 2, 3, 4, 5), pl = c(10, 20, 30, 40, 50), tg = c(1, 2, 3, 4, 5), tl = c(10, 20, 30, 40, 50)); Us$chrom <- c(5L, 2L, 4L, 1L, 3L)
sp <- l2d_split_levels(Us)
ord <- order(Us$chrom)
ok(identical(sp$lev_half[ord], c("A", "B", "A", "B", "A")), "the units of class none, by chromosome, go alternately to half A and half B")
sp_ok <- near(unique(sp$levA_fit), stats::median(c(Us$p_gain[order(Us$chrom)][c(1, 3, 5)], Us$p_loss[order(Us$chrom)][c(1, 3, 5)]))) && near(unique(sp$levB_fit), stats::median(c(Us$p_gain[order(Us$chrom)][c(2, 4)], Us$p_loss[order(Us$chrom)][c(2, 4)])))
ok(sp_ok, "each half's level is the median over both sides of its units")
sp3 <- l2d_split_levels(fx_units(3, gi = FALSE, li = FALSE))
ok(all(is.na(sp3$levA_fit)) && all(is.na(sp3$lev_half)), "three units of class none give no split level (half B has two sides)")

# ---- 5. Data set rows: drop reasons, triples, lone sides, scales, M6, M7 ----------------------------------------------------------------------------
cat("== 5. data set rows\n")
wD <- fx_world(fx_counts(), fx_scores_g(scores, SB, SQ, SE, SSH, GAM), plug = TRUE)
dr <- function(truth = wD$truth, fits = wD$fits, valid = TRUE) l2d_dataset(wD$row, truth, fits, wD$plug, NULL, 11, valid)$ds$drop_reason
f2 <- function(oracle = wD$fits$oracle, default = wD$fits$default) list(oracle = oracle, default = default)
mod <- function(r, ...) { a <- list(...); for (k in names(a)) r[[k]] <- a[[k]]; r }
ok(identical(dr(truth = NULL), "truth_error") && identical(dr(valid = FALSE), "truth_invalid") && identical(dr(fits = f2(oracle = NULL)), "fit_missing_oracle") && identical(dr(fits = f2(default = NULL)), "fit_missing_default") &&
     identical(dr(fits = f2(oracle = mod(wD$fits$oracle, status = "error"))), "fit_error_oracle") && identical(dr(fits = f2(default = mod(wD$fits$default, status = "error"))), "fit_error_default") &&
     identical(dr(fits = f2(default = mod(wD$fits$default, prediction = NULL))), "no_prediction"), "the seven drop reasons")
ok(identical(dr(fits = f2(oracle = NULL, default = NULL)), "fit_missing_oracle") && identical(dr(truth = NULL, valid = FALSE), "truth_error") && identical(dr(fits = f2(oracle = mod(wD$fits$oracle, status = "error"), default = NULL)), "fit_missing_default"),
   "the reasons are tried in the order of 2.3")
ok(is_defect(l2d_dataset(wD$row, wD$truth, f2(default = mod(wD$fits$default, domain = rev(FXL))), wD$plug, NULL, 11, TRUE)), "different domains in the two arms are a defect stop (D1e 3.2)")
ok(is_defect(l2d_dataset(wD$row, wD$truth, wD$fits, list(oracle = mod(wD$plug$oracle, extra = list(scales = NULL, oracle = list(domain = list(n_major = 1L, birth_rate = 0.5), acts = c(`O-L1` = FALSE))))), NULL, 11, TRUE)),
   "an oracle record with a birth rate other than the package default is a defect stop (3.4)")
# triples by reason and lone sides
wT <- fx_world(fx_counts(), fx_scores_g(scores, SB, SQ, SE, SSH, GAM), plug = TRUE, id = "l2dtest-002")
dom2 <- setdiff(FXL, FXL[fx_idx("g", 2)]); wT$fits$oracle$domain <- dom2; wT$fits$default$domain <- dom2; wT$plug$oracle$domain <- dom2
nd <- wT$truth$nodes; nd <- nd[nd$karyotype != FXL[fx_idx("l", 3)], ]; i4 <- match(FXL[fx_idx("g", 4)], nd$karyotype); nd$fitness[i4] <- -1; nd$rate[i4] <- NA_real_; wT$truth$nodes <- nd
for (a in c("oracle", "default")) { p <- wT$fits[[a]]$prediction; p$fitness[p$karyotype == FXL[fx_idx("g", 5)]] <- NA_real_; wT$fits[[a]]$prediction <- p }
rT <- fx_run(wT); dT <- rT$ds
ok(dT$n_drop_nb_not_in_domain == 1L && dT$n_drop_nb_not_node == 1L && dT$n_drop_nb_rate_na == 1L && dT$n_drop_pred_na == 1L && dT$n_drop_major_not_node == 0L && dT$n_drop_major_rate_na == 0L, "triples dropped, one per reason, in the order of 3.1")
ok(dT$n_units == 4L && dT$n_triples == 8L && dT$n_triples == dT$n_units + 4L, "22 x n_major = n_units + the dropped triples (here 8 = 4 + 4)")
ok(dT$n_lone_sides == 4L, "lone sides: the one neighbour that passes where the other fails (four triples, four lone sides)")
# scales: default, proxy, none; proxy_differs
sc3 <- c(dosage = SB, curvature = SQ, residual = SE)
wP <- fx_world(fx_counts(), fx_scores_g(scores, SB, SQ, SE, SSH, GAM), with_scales = FALSE, plug = TRUE, plug_acts = FALSE)
rP <- fx_run(wP)
ok(rP$ds$scale_src_oracle == "proxy" && isTRUE(near(rP$ds$sd_dosage_oracle, SB)) && rP$ds$proxy_differs_oracle == FALSE && rP$perds$band[1L] == "three" && unique(rP$units$scale_src[rP$units$arm == "oracle"]) == "proxy",
   "no scales in the default record: the oracle build with every option not acting and an equal prediction gives them (proxy)")
wP2 <- wP; wP2$plug$oracle <- mod(wP$plug$oracle, extra = list(scales = list(dosage = SB, curvature = SQ, interaction = 0.2, residual = SE), oracle = list(domain = list(n_major = 1L, birth_rate = 1), acts = c(`O-L1` = TRUE))))
rP2 <- fx_run(wP2)
ok(rP2$ds$scale_src_oracle == "none" && rP2$ds$proxy_differs_oracle == FALSE && rP2$perds$band[1L] == "free" && all(is.na(rP2$units$kappa2)), "an option that acted: no proxy, no scales: the band is free and P2, P3 are NA")
wP3 <- wP; pp <- wP$plug$oracle$prediction; pp$fitness[3L] <- pp$fitness[3L] + 1e-6; wP3$plug$oracle$prediction <- pp
rP3 <- fx_run(wP3)
ok(rP3$ds$scale_src_oracle == "none" && rP3$ds$proxy_differs_oracle == TRUE, "a proxy whose prediction differs from the default's by 1e-6 is not used and is counted (proxy_differs)")
ok(rA$ds$scale_src_oracle == "default" && rA$perds$band[1L] == "three", "scales in the default record are used first")
wP4 <- fx_world(fx_counts(), fx_scores_g(scores, SB, SQ, SE, SSH, GAM), with_scales = FALSE, plug = TRUE); wP4$plug$oracle$extra$scales <- list(dosage = SB, curvature = SQ)
rP4 <- fx_run(wP4); ok(rP4$perds$band[1L] == "two" && is.na(rP4$perds$P3[1L]) && is.finite(rP4$perds$P2[1L]) && rP4$perds$scale_check[1L] == "pass", "two scales only: band two, P3 NA, the check passes")
# M6 at the founder
fx_mult <- function(...) { m <- rep(1, length(FXL)); a <- list(...); for (k in names(a)) m[fx_idx(substr(k, 1L, 1L), as.integer(substring(k, 2L)))] <- a[[k]]; m }
w6 <- function(mult, counts = fx_counts(), cond = "MD-G0p8-chr-x2") fx_run(fx_world(counts, fx_scores_g(scores, SB, SQ, SE, SSH, GAM), plug = TRUE, cond = cond, mult = mult))
r6a <- w6(fx_mult(g1 = 2)); u6a <- r6a$units[r6a$units$arm == "oracle", ]
ok(r6a$ds$m6_status == "ok" && r6a$ds$n_m6_units == 1L && identical(u6a$m6_case[1:3], c("a", NA, NA)) && u6a$marked_side[1L] == "informed", "M6: a larger multiplier at the informed gain neighbour of the founder is an event unit, case a")
r6b <- w6(fx_mult(l1 = 2)); u6b <- r6b$units[r6b$units$arm == "oracle", ]
ok(r6b$ds$m6_status == "ok" && u6b$m6_case[1L] == "b" && u6b$marked_side[1L] == "uninformed", "M6: the larger multiplier at the uninformed side with the other side informed is case b")
r6c <- w6(fx_mult(g1 = 2, l1 = 2)); ok(r6c$ds$m6_status == "no_marked_unit" && r6c$ds$n_both_marked == 1L, "M6: both sides marked is counted and left out")
r6d <- w6(fx_mult(g1 = 0.5)); ok(r6d$ds$m6_status == "no_marked_unit" && r6d$ds$n_marked_lower == 1L, "M6: a marked side with the smaller multiplier is counted and left out")
r6e <- w6(fx_mult()); ok(r6e$ds$m6_status == "no_marked_unit" && is.na(r6e$ds$n_marked_lower) == FALSE && r6e$ds$n_both_marked == 0L, "M6: no marked unit")
cnt_f <- list(); cnt_f[[FXL[fx_idx("g", 1)]]] <- c(5000, 5000)
r6f <- fx_run(fx_world(cnt_f, fx_scores_g(scores, SB, SQ, SE, SSH, GAM), cond = "MD-G0p8-chr-x2", mult = fx_mult(g1 = 2), plug = FALSE))
ok(r6f$ds$m6_status == "founder_not_major" && r6f$ds$n_units == 0L && is.null(r6f$units), "M6: the founder is not a major -> founder_not_major (and a data set with no unit is kept without rows)")
many <- fx_counts(inf = list(g1 = c(3, 3), g2 = c(0, 4), g3 = c(0, 4), g4 = c(0, 4), g5 = c(0, 4), g6 = c(0, 4)))
r6g <- fx_run(fx_world(many, fx_scores_g(scores, SB, SQ, SE, SSH, GAM), cond = "MD-G0p8-chr-x2", mult = fx_mult(g1 = 2), plug = TRUE))
ok(r6g$ds$m6_status == "no_level" && all(is.na(r6g$units$lev_fit_p)) && r6g$ds$n_m6_units == 0L, "M6: an event unit whose major has no level -> no_level (no_marked_unit is tested first)")
r6h <- fx_run(fx_world(many, fx_scores_g(scores, SB, SQ, SE, SSH, GAM), cond = "MD-G0p8-chr-x2", mult = fx_mult(), plug = TRUE))
ok(r6h$ds$m6_status == "no_marked_unit", "M6: with no marked unit and no level the status is no_marked_unit (the two never overlap)")
r6i <- fx_run(fx_world(fx_counts(), fx_scores_g(scores, SB, SQ, SE, SSH, GAM), cond = "MD-G0p8-iso-x2", mult = fx_mult(g1 = 2), plug = TRUE))
ok(is.na(r6i$ds$m6_status), "M6 is for chr and ctx only")

# M7: karyotypes that appear later
tgt <- function(U = FXL, h11 = NULL, h26 = NULL, out = 0, extra_on = NULL) {
  mk <- function(on, cells = 1000) list(target_day = 22, scored_forecast = TRUE, draw = c(x = 640), truth_on_U = on, truth_out_cells = out * cells, truth_out_karyotypes = if (out > 0) 3 else 0, S_size = 100, truth_cells = cells)
  list(dataset_id = "l2dtest-001", parent = c(x = 1), U = U, ref_set = NULL, f0 = NA_real_, horizons = list(`11` = mk(c(h11, extra_on)), `26` = mk(h26)))
}
sh <- function(d) { v <- c(d); v }
h11 <- c(200, 20, 1); names(h11) <- FXL[c(fx_idx("g", 4), fx_idx("g", 1), fx_idx("l", 6))]
h26 <- c(50, 5); names(h26) <- FXL[c(fx_idx("l", 5), fx_idx("g", 7))]
T7 <- tgt(h11 = h11, h26 = h26)
r7 <- fx_run(wA, target = T7); L7 <- r7$later[r7$later$arm == "oracle", ]
ok(nrow(L7) == 3L && setequal(L7$karyotype, FXL[c(fx_idx("g", 4), fx_idx("g", 1), fx_idx("l", 5))]), "M7: three of the candidate sides reach 1% at a horizon (g4 20%, g1 2%, l5 5%); a share of 0.1% and of 0.5% do not")
e7 <- L7[match(FXL[fx_idx("g", 4)], L7$karyotype), ]
p_step <- wA$fits$oracle$prediction$fitness[fx_idx("g", 4)] - wA$fits$oracle$prediction$fitness[1L]; t_step <- wA$nodes$rate[fx_idx("g", 4)] - wA$nodes$rate[1L]
th <- wA$truth$summary$theta
ok(near(e7$p_step, p_step) && near(e7$t_step, t_step) && e7$low_A0 == ((p_step - t_step) <= -th) && e7$class == "none" && e7$side == "gain" && near(e7$max_share, 0.2) && e7$horizon == "11" && near(e7$theta, th),
   "M7: the fitted and the true step, the class, the share, the horizon and the wrongly-low flag are those of the hand computation")
ok(e7$low_A1 == ((e7$lev_fit - t_step) <= -th) && e7$low_A0n == (((p_step - e7$off) - t_step) <= -th) && near(e7$off, wA$B * (l2d_self_labels(FXL[fx_idx("g", 4)], wA$beta) - l2d_self_labels(FXL[1L], wA$beta))), "M7: A1 uses the major's level; the net form takes the kernel term out")
g1r <- L7[match(FXL[fx_idx("g", 1)], L7$karyotype), ]; ok(g1r$class == "gain_only" && g1r$class_sec == "none" && g1r$c0 == 0 && g1r$c1 == 20, "M7: an informed side with no cell at one time point is a candidate; its class is that of its unit")
ok(r7$ds$m7_n_cand == 15L && r7$ds$m7_outside_node == 0L && r7$ds$m7_outside_not_node == 0L && r7$ds$m7_undetermined == 0L, "M7 counts: fifteen candidate sides (16 sides, one with cells at both time points), nothing outside")
T7b <- tgt(U = setdiff(FXL, FXL[fx_idx("l", 8)]), h11 = c(h11, `4.2.2.2.2.2.2.2` = 30), h26 = h26, out = 0.2)
r7b <- fx_run(wA, target = T7b)
ok(r7b$ds$m7_undetermined == 1L && r7b$ds$m7_outside_not_node == 1L, "M7: a candidate outside U is undetermined when the cells outside U reach 1% (its label is not in the record); a karyotype in U with a share, no cell and no side is counted (not a node)")
ok(is.null(fx_run(wA, target = NULL)$later) && !fx_run(wA, target = NULL)$ds$has_target && is.na(fx_run(wA, target = NULL)$ds$m7_n_cand), "no target record: no M7 rows, has_target FALSE")

# check-only counts
co <- l2d_checkonly_dataset(wA$row, wA$truth, wA$fits, wA$plug, NULL, 11, TRUE)
ok(co$kept && co$n_units == 8L && co$n_one_sided == 3L && co$n_clean_cand == 3L && co$n_clean_cand_level == 3L && co$one_major && co$has_scales_oracle && co$scale_src_oracle == "default" && !co$has_target && !co$map_covers_oracle &&
     near(co$beta_given_oracle, 5e-4) && co$median_abs_off_oracle > 0 && co$median_abs_off_oracle < 0.01, "check-only counts: units, one-sided units, clean candidates, scales, beta, off, map, target")
ok(!l2d_checkonly_dataset(wA$row, NULL, wA$fits, wA$plug, NULL, 11, TRUE)$kept, "check-only: a dropped data set has no counts")
ok(near(l2d_checkonly_dataset(wL$row, wL$truth, wL$fits, wL$plug, NULL, 11, TRUE)$share_off_gt_001B_oracle, 1), "check-only item 5: at beta 0.02 every unit side has |off| above 0.01 B")

# the planned rows
mkt <- function(ids, cond, rate = "lit1", variants = c("default", "O-L1"), arms = c("oracle", "default")) {
  do.call(rbind, lapply(ids, function(i) do.call(rbind, lapply(variants, function(v) do.call(rbind, lapply(if (v == "default") arms else "oracle", function(a) {
    ar <- if (rate == "r1") "both" else a
    data.frame(dataset_id = i, row_id = paste(i, "fit", "karst", ar, v, sep = "__"), method = "karst", arm = ar, variant = v, rate_id = rate, condition_id = cond, base_seed = 7L, generator = "GRF-a", design_id = "T2-a",
               set = "main", split = "development", population_id = "l2dtest-pop-dev", cutoff_day = 11L, n_tp = 2L, kind = "fit", stringsAsFactors = FALSE)
  }))))))
}
tb <- rbind(mkt("l2dtest-p1", "MD-G0p8-iso-x2"), mkt("l2dtest-p2", "G-w0p8"), mkt("l2dtest-p3", "MG-J3-P4-g", rate = "r1"), mkt("l2dtest-p4", "G-w0p4"), mkt("l2dtest-p5", "MD-J3P4g-chr-x1p3", variants = "O-L1"), mkt("l2dtest-p6", "MD-J3P4g-ctx-x2", rate = "lit4"))
Pn <- l2d_plan(list(tb))
ok(setequal(Pn$ds$dataset_id, c("l2dtest-p1", "l2dtest-p2", "l2dtest-p3")) && setequal(Pn$ds$group[match(c("l2dtest-p1", "l2dtest-p2", "l2dtest-p3"), Pn$ds$dataset_id)], c("iso", "bg-G", "bg-MG")),
   "plan: iso, chr, ctx and the two exact background conditions with a default fit at lit1-3 or r1; other controls, lit4 and data sets with no default row are not planned")
ok(setequal(unique(Pn$plan$view[Pn$plan$dataset_id == "l2dtest-p3"]), "both") && setequal(unique(Pn$plan$view[Pn$plan$dataset_id == "l2dtest-p1"]), c("oracle", "default")) && Pn$ds$background[Pn$ds$dataset_id == "l2dtest-p3"] == "MG", "plan: r1 rows are the view both; lit rows the views oracle and default; the background is read from the condition id")
ok(identical(Pn$plan$row_id[Pn$plan$dataset_id == "l2dtest-p1" & Pn$plan$view == "oracle" & Pn$plan$variant == "default"], "l2dtest-p1__fit__karst__oracle__default"), "plan: the row id is the fit id of RECORD_SPEC 1")

# ---- 6. The four outcome rows from units (5.2) ------------------------------------------------------------------------------------------------
cat("== 6. outcome rows from units
")
fx_many <- function(n_ds, n_base) {
  L <- lapply(seq_len(n_ds), function(i) fx_run(fx_world(fx_counts(), fx_scores_g(scores, SB, SQ, SE, SSH, GAM), id = sprintf("l2dtest-q%03d", i), base = 1L + (i %% n_base), plug = TRUE, seed = i))$units)
  U <- do.call(rbind, L); U$base_id <- paste0("b", U$base_id); U
}
craft <- function(U, kind) {
  V <- l2d_view(U, "primary"); os <- V$onesided & is.finite(V$lev_fit); dU <- V$U_fit
  e <- switch(kind, row1 = 2 * dU, row2 = -(2 / 3) * dU, row3 = -dU / 2)       # err_A1 = lev - t = e  =>  t_unf = lev - e
  tu <- V$lev_fit - e
  gain <- os & V$inf_side == "gain"; loss <- os & V$inf_side == "loss"
  U$t_loss[gain] <- tu[gain]; U$t_gain[loss] <- tu[loss]
  U
}
U70 <- fx_many(70L, 7L)
out_of <- function(U, form = "raw") { S <- l2d_summarise(U, strata = FALSE); o <- S$outcome; o[o$group_set == "pool3" & o$arm == "oracle" & o$rate_set == "lit1-3" & o$status == "primary" & o$unit_set == "all" & o$form == form, ] }
o1 <- out_of(craft(U70, "row1")); o2 <- out_of(craft(U70, "row2")); o3 <- out_of(craft(U70, "row3"))
ok(o1$row == 1L && near(o1$median, 1.5, 1e-9) && o1$n_base == 7L && o1$n_units >= 200L && o1$lo > 1, sprintf("outcome row 1 from units: ratio %.4f, 7 bases, %d one-sided units", o1$median, o1$n_units))
ok(o2$row == 2L && near(o2$median, 0.5, 1e-9) && o2$hi < 1, sprintf("outcome row 2 from units: ratio %.4f", o2$median))
ok(o3$row == 3L && near(o3$median, 1, 1e-9), sprintf("outcome row 3 from units: ratio %.4f", o3$median))
o4 <- out_of(craft(U70[U70$base_id %in% c("b1", "b2", "b3", "b4"), ], "row1"))
ok(o4$row == 4L && o4$n_base == 4L, "outcome row 4 from units: four base landscapes with a value")
o4b <- out_of(craft(fx_many(56L, 7L), "row1")); ok(o4b$row == 4L && o4b$n_units < 200L && o4b$n_base == 7L, sprintf("outcome row 4 from units: seven bases but %d one-sided units (under 200)", o4b$n_units))
S70 <- l2d_summarise(craft(U70, "row1"), strata = FALSE)
ok(all(S70$outcome$row[S70$outcome$status == "primary" & S70$outcome$unit_set == "all" & S70$outcome$arm == "oracle" & S70$outcome$group_set == "pool3"] %in% 1:4) && any(S70$cell$role == "main") && sum(S70$outcome$role == "main") == 1L,
   "one main row (pool3, oracle, lit1-3, primary, all units, form raw); every other cell is beside")
ok(all(S70$cell$seed == vapply(S70$cell$key, km_seed, 0L)), "every cell row carries km_seed(key)")
KL2D$min_units_base <- 1L; KL2D$min_ds_base <- 1L
Sst <- l2d_summarise(craft(fx_many(14L, 7L), "row1"), strata = TRUE); KL2D <- KL2D_saved
ok(all(c("all", "rate_id", "generator", "inf_side", "n_lev", "absx", "marked_side", "inf_count", "n_major_class", "dt", "background") %in% Sst$cell$stratum), "strata of 5.3 are written beside (one at a time)")

# ---- 7. Checks 8.1 and 8.3, the tables ----------------------------------------------------------------------------------------------------------
cat("== 7. checks of step 1.5 and the tables\n")
fill <- function(l) { l <- Filter(Negate(is.null), l); cols <- unique(unlist(lapply(l, names))); do.call(rbind, lapply(l, function(x) { for (c in setdiff(cols, names(x))) x[[c]] <- NA; x[, cols, drop = FALSE] })) }
E1 <- rA$edges; EG <- unique(E1[E1$arm == "oracle", c("dataset_id", "lo", "hi", "dr")]); EP <- rbind(data.frame(E1[, c("dataset_id", "lo", "hi", "arm", "dp")], variant = "default"), data.frame(E1[E1$arm == "oracle", c("dataset_id", "lo", "hi", "arm", "dp")], variant = "O-L1"))
gof <- c(`l2dtest-001` = "iso")
c1 <- l2d_check81(E1, EG, EP, gof)
ok(all(c1$verdict == "pass") && all(c1$n_shared_dr > 0) && all(c1$n_shared_dp > 0) && all(c1$n_bad_dr == 0L) && all(c1$n_bad_dp == 0L), "8.1: the edges of the units agree with the edge tables to 1e-12 (dr and dp, both arms)")
EGb <- EG; EGb$dr[3L] <- EGb$dr[3L] + 1e-9; ok(any(l2d_check81(E1, EGb, EP, gof)$verdict == "fail"), "8.1: a difference of 1e-9 in the true step is a failure")
EPb <- EP; EPb$dp[EPb$variant == "default"][2L] <- EPb$dp[EPb$variant == "default"][2L] + 1e-9; ok(any(l2d_check81(E1, EG, EPb, gof)$verdict == "fail"), "8.1: a difference of 1e-9 in the fitted step is a failure")
EPn <- EP; EPn$dp[EPn$variant == "default"][2L] <- NA_real_; ok(any(l2d_check81(E1, EG, EPn, gof)$n_bad_dp > 0L), "8.1: a value missing on one side only is a failure")
EGz <- EG; EGz$lo <- paste0(EGz$lo, "x"); ok(all(l2d_check81(E1, EGz, EP, gof)$verdict == "fail:no_shared_edge"), "8.1: no shared edge in a group the tables hold is a failure (a stop)")
EGo <- EG; EGo$dataset_id <- "l2dtest-other"; ok(all(l2d_check81(E1, EGo, EP, c(`l2dtest-001` = "bg-G"))$verdict == "not_applied"), "8.1: a group the tables do not hold (a background group) is not_applied, never pass")
ok(near(abs(E1$dr[E1$arm == "oracle"][1L]), abs(rA$units$t_gain[1L])) && E1$lo[1L] == rA$units$major[1L] && E1$hi[1L] == rA$units$gain_kary[1L], "the gain edge is (lo = K, hi = N+) with dr = t_gain; the loss edge (lo = N-, hi = K) has dr = -t_loss")
DSall <- fill(list(rA$ds, rT$ds, rS$ds)); Uall <- fill(list(rA$units, rT$units, rS$units)); PDall <- fill(list(rA$perds, rT$perds, rS$perds))
c3 <- l2d_check83(DSall, Uall, PDall, NULL)
ok(all(c3$pass) && nrow(c3) >= 7L, sprintf("8.3: every count holds on three data sets (%d checks)", nrow(c3)))
d2 <- DSall; d2$n_units[1L] <- d2$n_units[1L] + 1L; ok(!all(l2d_check83(d2, Uall, PDall, NULL)$pass), "8.3: a wrong unit count is caught")
u2 <- Uall; u2$err_A1s[1L] <- u2$err_A1s[1L] + 1e-6; ok(!all(l2d_check83(DSall, u2, PDall, NULL)$pass), "8.3: a broken pair of forms s and n is caught")
u3 <- Uall[Uall$arm == "oracle" | Uall$dataset_id != "l2dtest-001", ]; ok(!all(l2d_check83(DSall, u3, PDall, NULL)$pass), "8.3: units that differ between the two arms are caught")
b3 <- Sst$base; ok(all(l2d_check83(DSall, NULL, NULL, b3)$pass[-(1:3)]) && sum(grepl("A0\\^2", l2d_check83(DSall, NULL, NULL, b3)$check)) == 3L, "8.3: the identity of M4 holds on every base row, in each form")
b4 <- b3; i <- which(b4$measure == "A0_raw")[1L]; b4$value[i] <- b4$value[i] * 1.001; ok(!all(l2d_check83(DSall, NULL, NULL, b4)$pass), "8.3: a base row that breaks the identity is caught")
CT <- l2d_counts_table(DSall, Uall)
ok(CT$value[CT$item == "planned" & CT$group == "iso" & CT$rate_id == "lit1"] == 3L && CT$value[CT$item == "kept" & CT$group == "iso" & CT$rate_id == "lit1"] == 3L && CT$value[CT$item == "units" & CT$group == "iso" & CT$rate_id == "lit1"] == 20L,
   "counts table: planned 3, kept 3, 20 units (8 + 4 + 8)")
# the M6 and M7 tables
U6 <- fill(list(r6a$units, r6b$units)); U6$base_id <- as.character(U6$base_id)
M6 <- l2d_m6_table(U6); m6a <- M6[M6$group_set == "chr" & M6$arm == "oracle" & M6$rate_set == "lit1-3" & M6$status == "primary" & M6$case == "a" & M6$predictor == "A0" & M6$form == "raw", ]
ok(nrow(m6a) == 1L && m6a$n == 1L && near(m6a$mean_err, r6a$units$err_A0[r6a$units$arm == "oracle"][1L]) && near(m6a$rmse, abs(m6a$mean_err)), "M6 table: case a at the founder, predictor A0, raw form: the error of the event unit")
m6b <- M6[M6$group_set == "chr" & M6$arm == "oracle" & M6$rate_set == "lit1-3" & M6$status == "primary" & M6$case == "b" & M6$predictor == "A1" & M6$form == "n", ]
ok(nrow(m6b) == 1L && near(m6b$mean_err, r6b$units$err_A1n[r6b$units$arm == "oracle"][1L]), "M6 table: case b, predictor A1, net form")
M7 <- l2d_m7_table(r7$later, r7$ds)
m7n <- M7[M7$group_set == "iso" & M7$arm == "oracle" & M7$rate_set == "lit1-3" & M7$status == "primary" & M7$class == "none", ]; m7a <- M7[M7$group_set == "iso" & M7$arm == "oracle" & M7$rate_set == "lit1-3" & M7$status == "primary" & M7$class == "all", ]
m7s <- M7[M7$group_set == "iso" & M7$arm == "oracle" & M7$rate_set == "lit1-3" & M7$status == "secondary" & M7$class == "all", ]
ok(m7n$n == 2L && m7a$n == 2L && m7s$n == 3L && near(m7a$share_low_A0, mean(r7$later$low_A0[r7$later$arm == "oracle" & r7$later$c0 + r7$later$c1 == 0])), "M7 table: primary candidates are the sides with no cell (two), secondary the sides with a cell at one time point only (three); the share wrongly low is the mean of the flags")

# ---- 8. The guard is used for every read; no refit; static checks -------------------------------------------------------------------------------------
cat("== 8. guard, no refit, static checks\n")
sent <- file.path(tmp, "l2dtest-001__sentinel.rds"); saveRDS(list(x = 1), sent); sent_t <- file.path(tmp, "l2dtest-001__tab.tsv"); utils::write.table(data.frame(dataset_id = "l2dtest-001", split = "development"), sent_t, sep = "\t", quote = FALSE, row.names = FALSE)
gz <- file.path(tmp, "l2dtest-001__tab.tsv.gz"); l2d_write_tsv(data.frame(dataset_id = "l2dtest-001", split = "development", v = 1.5), gz)
msg <- function(expr) tryCatch({ expr; "no error" }, error = function(e) conditionMessage(e))
ok(!isTRUE(kn_split_guard_active()), "the split guard is not active yet")
ok(grepl("split guard is not active", msg(l2d_read_rds(sent))) && grepl("split guard is not active", msg(l2d_read_dev_tsv(sent_t))) && grepl("split guard is not active", msg(l2d_header(gz))) &&
     grepl("split guard is not active", msg(l2d_load_dataset(wA$row, data.frame(dataset_id = "x", view = "oracle", variant = "default", row_id = "x", stringsAsFactors = FALSE), tmp))),
   "without the guard every reader stops before it touches a file")
kn_split_guard_start(NULL, tables_dir = fx_tables)
ok(isTRUE(kn_split_guard_active()), "the split guard is active (fixture design tables)")
ok(identical(l2d_read_rds(sent)$x, 1) && nrow(l2d_read_dev_tsv(sent_t)) == 1L && "split" %in% l2d_header(gz) && near(l2d_read_dev_tsv(gz)$v, 1.5), "with the guard the readers read a development file")
sealed_rds <- file.path(tmp, "l2dtest-sealed-9__truth.rds"); saveRDS(list(x = 2), sealed_rds)
cls <- function(expr) { e <- tryCatch({ expr; NULL }, error = function(e) e); if (is.null(e)) "none" else class(e)[1L] }
ok(cls(l2d_read_rds(sealed_rds)) == "kn_sealed_split_read" && cls(l2d_read_dev_tsv(file.path(tmp, "l2dtest-sealed-9.tsv"))) == "kn_sealed_split_read" && cls(l2d_header(file.path(tmp, "l2dtest-sealed-9__e.tsv.gz"))) == "kn_sealed_split_read",
   "a read of a sealed id is refused by every reader (the file exists, the guard stops first)")
mixed <- file.path(tmp, "l2dtest-mixed.tsv"); utils::write.table(data.frame(dataset_id = c("l2dtest-001", "l2dtest-sealed-9"), split = c("development", "sealed"), v = 1:2), mixed, sep = "\t", quote = FALSE, row.names = FALSE)
ok(identical(l2d_read_dev_tsv(mixed)$dataset_id, "l2dtest-001"), "a table with both halves gives its development rows only")
nosplit <- file.path(tmp, "l2dtest-nosplit.tsv"); utils::write.table(data.frame(dataset_id = "l2dtest-001", v = 1), nosplit, sep = "\t", quote = FALSE, row.names = FALSE)
ok(is_defect(l2d_read_dev_tsv(nosplit)), "a table with no split column is refused")
lie <- file.path(tmp, "l2dtest-lie.tsv"); utils::write.table(data.frame(dataset_id = "l2dtest-sealed-9", split = "development"), lie, sep = "\t", quote = FALSE, row.names = FALSE)
ok(grepl("sealed id", msg(l2d_read_dev_tsv(lie))), "a row labelled development that names a sealed id is refused")
# a synthetic run2 tree: the loader reads truth, fits, plug-in, target
run2 <- file.path(tmp, "run2"); put <- function(f, x) { dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); saveRDS(x, f); writeLines("ok", paste0(f, ".run.tsv")) }
idd <- "l2dtest-001"
put(kd4_truth_file(run2, list(rate_id = "lit1", dataset_id = idd)), list(dataset_id = idd, status = "ok", truth = wA$truth))
put(l2d_fit_file(run2, "lit1", wA$fits$oracle$fit_id), wA$fits$oracle); put(l2d_fit_file(run2, "lit1", wA$fits$default$fit_id), wA$fits$default); put(l2d_fit_file(run2, "lit1", wA$plug$oracle$fit_id), wA$plug$oracle)
dir.create(dirname(l2d_target_file(run2, "lit1", idd)), recursive = TRUE); saveRDS(T7, l2d_target_file(run2, "lit1", idd))
prA <- data.frame(dataset_id = idd, view = c("oracle", "default", "oracle"), variant = c("default", "default", "O-L1"), row_id = c(wA$fits$oracle$fit_id, wA$fits$default$fit_id, wA$plug$oracle$fit_id), stringsAsFactors = FALSE)
ld <- l2d_load_dataset(wA$row, prA, run2)
ok(!is.null(ld$truth$truth) && !is.null(ld$fits$oracle) && !is.null(ld$fits$default) && !is.null(ld$plug$oracle) && is.null(ld$plug$default) && !is.null(ld$target) && ld$n_plugin_reads[["oracle"]] == 1L, "the loader reads the truth, both default records, the plug-in record and the target record")
ok(identical(ld$fits$oracle$fit_id, wA$fits$oracle$fit_id) && identical(l2d_dataset(wA$row, ld$truth$truth, ld$fits, ld$plug, ld$target, 11, TRUE)$units$g_gain, rA$units$g_gain), "the records read back give the same units as the records in memory")
put(kd4_truth_file(run2, list(rate_id = "lit1", dataset_id = "l2dtest-sealed-9")), list(dataset_id = "l2dtest-sealed-9", status = "ok", truth = wA$truth))
rowS <- wA$row; rowS$dataset_id <- "l2dtest-sealed-9"
ok(cls(l2d_load_dataset(rowS, prA, run2)) == "kn_sealed_split_read", "the loader stops at a sealed data set (the truth path names a sealed id)")
ld0 <- l2d_load_dataset(wA$row, prA[prA$variant == "default" & prA$view == "oracle", ], run2, read_target = FALSE)
ok(is.null(ld0$fits$default) && is.null(ld0$plug$oracle) && is.null(ld0$target) && !is.null(ld0$fits$oracle), "a missing record is NULL")
# every reader function of the lib calls kn_run2_assert_guard() before it reads
fns <- ls(pattern = "^l2d_", envir = globalenv()); fns <- fns[vapply(fns, function(n) is.function(get(n, envir = globalenv())), NA)]
readers <- c("readRDS(", "read.delim(", "readLines(", "scan(", "read.table(", "read.csv(")
bad <- character(0); n_read <- 0L
for (n in fns) {
  txt <- paste(deparse(get(n, envir = globalenv())), collapse = "\n"); pos <- vapply(readers, function(r) { p <- regexpr(r, txt, fixed = TRUE)[1L]; if (p < 0) Inf else p }, 0)
  if (any(is.finite(pos))) {
    n_read <- n_read + 1L; g <- regexpr("kn_run2_assert_guard()", txt, fixed = TRUE)[1L]
    if (g < 0 || g > min(pos[is.finite(pos)])) bad <- c(bad, n)
  }
}
ok(n_read >= 3L && !length(bad), sprintf("every function of the lib that reads calls kn_run2_assert_guard() before its first reader (%d readers; offenders: %s)", n_read, paste(bad, collapse = " ")))
lib_txt <- readLines(file.path(study, "R", "kn_l2d_lib_Ver3.R")); drv_txt <- readLines(file.path(study, "R", "kn_l2d_profile_Ver3.R"))
strip <- function(x) { x <- sub("(?<![\"'])#.*$", "", x, perl = TRUE); x[nzchar(trimws(x))] }
lib_c <- strip(lib_txt); drv_c <- strip(drv_txt)
src_i <- grep("^(source|library|suppressPackageStartupMessages)\\(", drv_c); sg <- grep("kn_split_guard_start\\(", drv_c); bg <- grep("^source\\(.*kn_boot_guard\\.R", drv_c)
ok(length(bg) == 1L && bg < min(src_i[src_i != bg]) && min(sg) > max(src_i) && !any(grepl("kn_guard_install\\(", drv_c)), "driver set-up order (rule 1): kn_boot_guard first, then packages and sources, kn_split_guard_start() after every library() and source(); no later kn_guard_install()")
ok(any(grepl("kn_split_guard_active\\(\\)", drv_c[min(sg):length(drv_c)])) && sum(grepl("kn_run2_assert_guard\\(\\)", drv_c)) >= 6L, "the driver checks liveness after the set-up and before each read loop (rule 2)")
rd_i <- grep("l2d_load_dataset\\(|l2d_read_dev_tsv\\(|l2d_header\\(|read\\.delim\\(", drv_c); as_i <- grep("kn_run2_assert_guard\\(\\)", drv_c)
ok(all(rd_i > min(sg)), "no read in the driver before the guard is set up")
ok(!any(grepl("setwd\\(|file\\.symlink|Sys\\.setenv\\(KN_EXTRA|\\bsystem2?\\(|\\bpipe\\(|\\burl\\(|mclapply|parLapply|makeCluster|callr|fread\\(", c(lib_c, drv_c))), "rules 6 and 7: no setwd, no link, no shell, no pipe, no url, no worker process, no fread")
forbidden <- c("fit_sparse_joint", "as_alfak", "prepare_karst_data", "predict(", "nlminb", "optim(", "optimize(", "uniroot(", "karst::", "library(karst", "sparse_joint_rebuild", "lm(", "glm(", "predict.")
hit <- vapply(forbidden, function(f) any(grepl(f, c(lib_c, drv_c), fixed = TRUE)), NA)
ok(!any(hit), sprintf("no refit: neither the lib nor the driver calls a fit or a prediction function (%s)", paste(names(hit)[hit], collapse = " ")))
ok(!any(grepl("kn_d2_oracle|kn_e2_fit|kn_d2_fit|kn_run2_task|plugin_run|\\$run\\(|\\$predict\\(", c(lib_c, drv_c))), "no plug-in runner is called")

# ---- 11. The fixes of the audit round (log/L2D_1.4.md); each test fails on the step-1.3 code (L2D_OLD=1) ----------------------------------------------------
cat("== 11. fix round\n")
# finding 1 (must fix): 8.3 compares the oracle arm with the default arm explicitly; an r1 data set (arm both) that sorts first is no defect
wR1 <- fx_world(fx_counts(), fx_scores_g(scores, SB, SQ, SE, SSH, GAM), beta = 5e-5, plug = TRUE, id = "l2dtest-001", rate_id = "r1")
rR1 <- fx_run(wR1)
ok(all(rR1$units$arm == "both") && nrow(rR1$units) == NCHR, "fix 1 set-up: the r1 world gives one set of unit rows with the arm both")
DS1 <- fill(list(rR1$ds, rA$ds)); U1 <- fill(list(rR1$units, rA$units)); PD1 <- fill(list(rR1$perds, rA$perds)); DS1$dataset_id[1L] <- "l2dtest-002"; U1$dataset_id[U1$arm == "both"] <- "l2dtest-002"; PD1$dataset_id[PD1$arm == "both"] <- "l2dtest-002"
ok(U1$arm[1L] == "both", "fix 1 set-up: the r1 rows come first")
c83f <- l2d_check83(DS1, U1, PD1, NULL)
ok(all(c83f$pass), "fix 1: 8.3 passes when an r1 data set sorts first (the old code compared its rows with the lit oracle rows)")
U1b <- U1; U1b$class_p[U1b$arm == "default"][1L] <- "both"
ok(!all(l2d_check83(DS1, U1b, PD1, NULL)$pass), "fix 1: 8.3 still fails when the two arms of a lit data set differ")
U1c <- rbind(U1, U1[U1$arm == "both", ][1L, ]); ok(!all(l2d_check83(DS1, U1c, PD1, NULL)$pass), "fix 1: 8.3 fails when an r1 data set holds a unit key twice")
# finding 2: 8.1 cannot end as not applied or dr-only where O-L1e holds the group
gofI <- c(`l2dtest-001` = "iso")
EGnone <- EG; EGnone$dataset_id <- "l2dtest-other"
ok(all(l2d_check81(E1, EGnone, EP, gofI)$verdict == "fail:no_data_set_in_common"), "fix 2: no data set of an iso group in l1e_edges is a stop (was not_applied)")
EPmis <- EP; EPmis$arm <- "x"
ok(all(grepl("^fail", l2d_check81(E1, EG, EPmis, gofI)$verdict)) && all(l2d_check81(E1, EG, EPmis, gofI)$verdict == "fail:no_shared_dp_edge"), "fix 2: no shared fitted step although l1e_edge_pred holds rows of the group is a stop (was pass on dr alone)")
EPoth <- EP; EPoth$dataset_id <- "l2dtest-other"
ok(all(l2d_check81(E1, EG, EPoth, gofI)$verdict == "pass"), "fix 2: if l1e_edge_pred holds no row of the group at all, dr alone decides (nothing to compare)")
E1na <- E1; E1na$dr[2L] <- NA_real_
r_na <- tryCatch(l2d_check81(E1na, EG, EP, gofI), error = function(e) e)
ok(!inherits(r_na, "error") && any(r_na$verdict == "fail") && sum(r_na$n_bad_dr) >= 1L, "fix 2: an NA step is reported as a failure, not an error")
gofB <- c(`l2dtest-001` = "bg-G"); ok(all(l2d_check81(E1, EGo, EP, gofB)$verdict == "not_applied"), "fix 2: a background group, which O-L1e does not hold, stays not_applied")
# finding 3: M7 uses the horizons whose truth is scored
T7s <- T7; T7s$horizons[["26"]]$scored_forecast <- FALSE
r7s <- fx_run(wA, target = T7s); L7s <- r7s$later[r7s$later$arm == "oracle", ]
ok(nrow(L7s) == 2L && !(FXL[fx_idx("l", 5)] %in% L7s$karyotype), "fix 3: a karyotype that reaches 1% only at a horizon flagged not scored does not appear later")
ok(r7s$ds$m7_horizons_used == 1L && r7s$ds$m7_horizons_dropped == 1L && r7$ds$m7_horizons_used == 2L && r7$ds$m7_horizons_dropped == 0L, "fix 3: the horizons used and left out are counted per data set")
# finding 4: the secondary status uses its own level for A1 in M7
Lm <- r7$later; Ls <- r7$later[r7$later$arm == "oracle", ]
ok(!is.null(Ls$low_A1_s) && !is.null(Ls$lev_fit_s) && all(is.finite(Ls$lev_fit_s)), "fix 4: the M7 rows carry the secondary level and the A1 flags from it")
UAo <- rA$units[rA$units$arm == "oracle", ]; sec_none <- UAo$class_s == "none" & !UAo$gain_is_major & !UAo$loss_is_major
ok(near(Ls$lev_fit_s[1L], stats::median(c(UAo$p_gain[sec_none], UAo$p_loss[sec_none]))) && !near(Ls$lev_fit_s[1L], Ls$lev_fit[1L], 1e-9), "fix 4: the secondary level is the median over the units of class none under the secondary definition (not the primary level)")
Lm$low_A1_s[Lm$arm == "oracle"] <- !Lm$low_A1[Lm$arm == "oracle"]; Lm$low_A1n_s[Lm$arm == "oracle"] <- !Lm$low_A1n[Lm$arm == "oracle"]
M7f <- l2d_m7_table(Lm, r7$ds); sel7 <- function(st) M7f[M7f$group_set == "iso" & M7f$arm == "oracle" & M7f$rate_set == "lit1-3" & M7f$status == st & M7f$class == "all", ]
Lo <- Lm[Lm$arm == "oracle", ]
ok(near(sel7("secondary")$share_low_A1, mean(Lo$low_A1_s, na.rm = TRUE)) && near(sel7("primary")$share_low_A1, mean(Lo$low_A1[Lo$c0 + Lo$c1 == 0], na.rm = TRUE)) && near(sel7("secondary")$share_low_A1n, mean(Lo$low_A1n_s, na.rm = TRUE)),
   "fix 4: the secondary rows of the M7 table take A1 from the secondary flags, the primary rows from the primary ones")
# finding 5: Slurm output, submission log and job ids under log/L2d_<date>/
sub2 <- readLines(file.path(study, "hpc", "l2d_profile_submit_Ver3.sh"))
code2 <- sub2[!grepl("^\\s*#", sub2)]
ok(any(grepl("log/L2d_", code2)) && !any(grepl("log/l2d/|log/l2d_submissions|log/l2d_jobs|\\blog/l2d\\b", code2)) && any(grepl("slurm/", code2)) && any(grepl("submissions", code2)) && any(grepl("jobs.tsv", code2)), "fix 5: the submitter writes Slurm output, the submission log and the job ids under log/L2d_<date>/ (slurm/, submissions/, jobs.tsv)")
ok(any(grepl("BASH_REMATCH", code2)) && any(grepl("l2d_\\(\\[0-9\\]\\{8\\}\\)", code2)), "fix 5: <date> is the date of the label l2d_<date>")
# finding 6: the package kernel comparison runs before the guard starts
drv2 <- strip(readLines(file.path(study, "R", "kn_l2d_profile_Ver3.R")))
ok(min(grep("requireNamespace\\(\"karst\"", drv2)) < min(grep("kn_split_guard_start\\(", drv2)), "fix 6: requireNamespace(\"karst\") comes before kn_split_guard_start() in the driver (rule 1)")
# ---- 12. The split-level error of run 25475818 (log/L2D_1.5_fix.md) ---------------------------------------------------------------------------------------
cat("== 12. split levels on short inputs\n")
# cause: seq(2L, length(i), by = 2L) stops with "wrong sign in 'by' argument" when a major has exactly one unit of class none
sl_ok <- function(n) {
  Us <- fx_units(n, gi = FALSE, li = FALSE, pg = seq_len(n), pl = 10 * seq_len(n), tg = seq_len(n), tl = 10 * seq_len(n))
  r <- tryCatch(l2d_split_levels(Us), error = function(e) e)
  if (inherits(r, "error")) return(FALSE)
  ord <- seq_len(n); A <- ord[ord %% 2L == 1L]; B <- ord[ord %% 2L == 0L]
  has <- 2L * length(A) >= KL2D$min_half_sides && 2L * length(B) >= KL2D$min_half_sides
  if (!has) return(all(is.na(r$levA_fit)) && all(is.na(r$lev_half)))
  md <- function(j, a, b) stats::median(c(Us[[a]][j], Us[[b]][j]))
  near(unique(r$levA_fit), md(A, "p_gain", "p_loss")) && near(unique(r$levB_fit), md(B, "p_gain", "p_loss")) && identical(r$lev_half, ifelse(ord %% 2L == 1L, "A", "B"))
}
ok(isTRUE(sl_ok(1L)), "split levels: a major with ONE unit of class none gives no split level and no error (Ver2: wrong sign in 'by' argument)")
for (n in 2:9) ok(isTRUE(sl_ok(n)), sprintf("split levels: %d units of class none (no level below four units; halves A = odd, B = even ranks from four)", n))
ok(nrow(l2d_split_levels(fx_units(5)[0, ])) == 0L, "split levels: no unit at all")
# the same shape through the whole data set function: informed neighbours on 7, 6, 5 or 0 chromosomes leave 1, 2, 3 or 8 units of class none (and 8 informed leaves none)
for (k in c(0L, 1L, 4L, 5L, 6L, 7L, 8L)) {
  inf <- stats::setNames(lapply(seq_len(k), function(i) c(0, 4)), sprintf("g%d", seq_len(k)))
  r <- tryCatch(fx_run(fx_world(fx_counts(inf = inf), fx_scores_g(scores, SB, SQ, SE, SSH, GAM), plug = TRUE)), error = function(e) e)
  ok(!inherits(r, "error") && r$ds$n_units == 8L && sum(r$units$class_p[r$units$arm == "oracle"] == "none") == NCHR - k, sprintf("l2d_dataset runs with %d informed chromosomes (%d units of class none)", k, NCHR - k))
}
r7i <- fx_run(fx_world(fx_counts(inf = stats::setNames(lapply(1:7, function(i) c(0, 4)), paste0("g", 1:7))), fx_scores_g(scores, SB, SQ, SE, SSH, GAM), plug = TRUE))
ok(all(is.na(r7i$units$levA_fit)) && all(is.na(r7i$units$lev_fit_p)) && r7i$units$n_lev_p[1L] == 2L, "one unit of class none: n_lev 2, no level, no split level")
# two majors, one of them with a single unit of class none
# (the other pattern checks: no seq(..., length(x), by = ...) and no 1:length(), 1:nrow(), 1:ncol() in the code)
lib3 <- strip(readLines(file.path(study, "R", "kn_l2d_lib_Ver3.R"))); drv3 <- strip(readLines(file.path(study, "R", "kn_l2d_profile_Ver3.R")))
ok(!any(grepl("seq\\([^)]*length\\(|seq\\([^)]*nrow\\(|[^A-Za-z_.0-9]1:(length|nrow|ncol|n)\\b|\\bseq\\([^)]*by\\s*=", c(lib3, drv3)) & !grepl("seq\\(0, p, by = 2\\)|seq\\(-15, 15\\)", c(lib3, drv3))),
   "no `seq(a, length(x), by = ...)`, `1:length(x)`, `1:nrow(x)` or `1:n` in the Ver3 code (the one `seq(0, p, by = 2)` has p >= 0 by its guard)")
ok(!any(grepl("seq\\(2L, length", c(lib3, drv3))), "the failing call of Ver2 is gone")
if (nzchar(Sys.getenv("L2D_OLD"))) { cat(sprintf("\n%d passed, %d failed (old library: the fix tests are expected to fail)\n", n_ok, fails)); quit(status = 0L) }

# ---- 9. The driver end to end, in a synthetic study ---------------------------------------------------------------------------------------------------
cat("== 9. the driver, end to end, in a synthetic study folder (copy of the code; no real table)\n")
S <- file.path(tmp, "study"); for (d in c("R", "isolation", "design/tables", "tasks", "results/run2")) dir.create(file.path(S, d), recursive = TRUE)
for (f in c("kn_guard.R", "kn_boot_guard.R", "kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_d4_score_lib.R", "kn_d4_table_lib.R", "kn_d4b_score_lib.R", "kn_l1e_lib_Ver3.R", "kn_l2d_lib_Ver3.R", "kn_l2d_profile_Ver3.R"))
  file.copy(file.path(study, "R", f), file.path(S, "R", f))
utils::write.table(data.frame(root = "/l2dtest/never/sealed/root", kind = "real", reason = "test"), file.path(S, "isolation", "SEALED.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
RUN2 <- file.path(S, "results", "run2")
put2 <- function(f, x) { dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); saveRDS(x, f); writeLines("ok", paste0(f, ".run.tsv")) }
task_rows <- list(); ds_ids <- character(0); WORLDS <- list()
add_world <- function(w, drop_default = FALSE, plug_rec = TRUE, r1 = FALSE) {
  id <- w$row$dataset_id; rate <- w$row$rate_id
  put2(kd4_truth_file(RUN2, list(rate_id = rate, dataset_id = id)), list(dataset_id = id, status = "ok", truth = w$truth))
  mk <- function(rec, arm) { rec$arm <- arm; rec$fit_id <- paste(id, "fit", "karst", arm, rec$variant, sep = "__"); rec }
  arms <- if (r1) "both" else c("oracle", "default")
  for (a in arms) {
    if (a == "default" && drop_default) next
    rec <- mk(if (a == "both") w$fits$oracle else w$fits[[a]], a); put2(l2d_fit_file(RUN2, rate, rec$fit_id), rec)
  }
  if (plug_rec) { pr <- mk(w$plug$oracle, if (r1) "both" else "oracle"); put2(l2d_fit_file(RUN2, rate, pr$fit_id), pr) }
  tr <- function(variant, arm) data.frame(dataset_id = id, row_id = paste(id, "fit", "karst", arm, variant, sep = "__"), method = "karst", arm = arm, variant = variant, rate_id = rate, condition_id = w$row$condition_id,
                                          base_seed = as.integer(w$row$base_seed), generator = "GRF-a", design_id = "T2-a", set = "main", split = "development", population_id = "l2dtest-pop-dev", cutoff_day = 11L, n_tp = 2L, kind = "fit", stringsAsFactors = FALSE)
  for (a in arms) task_rows[[length(task_rows) + 1L]] <<- cbind(tr("default", a), tab = "base")
  if (plug_rec) task_rows[[length(task_rows) + 1L]] <<- cbind(tr("O-L1", if (r1) "both" else "oracle"), tab = "d4")
  ds_ids <<- c(ds_ids, id)
}
mkw <- function(id, base, cond, seed, rate_id = "lit1", cnt = fx_counts(), mult = NULL) { w <- fx_world(cnt, fx_scores_g(scores, SB, SQ, SE, SSH, GAM), id = id, base = base, cond = cond, seed = seed, plug = TRUE, rate_id = rate_id, mult = mult, beta = if (rate_id == "r1") 5e-5 else 5e-4); w$plug$oracle$extra$oracle$domain$n_major <- 1L; w }
for (i in 1:70) { WORLDS[[sprintf("l2dtest-e%03d", i)]] <- w <- mkw(sprintf("l2dtest-e%03d", i), 1L + (i %% 7L), "MD-G0p8-iso-x2", i); add_world(w) }
WORLDS[["l2dtest-e071"]] <- w <- mkw("l2dtest-e071", 3L, "MD-J3P4g-iso-x1p3", 71L); add_world(w, drop_default = TRUE)
for (i in 1:2) { w <- mkw(sprintf("l2dtest-e10%d", i), 1L + i, "MD-G0p8-chr-x2", 100L + i, mult = fx_mult(g1 = 2)); WORLDS[[w$row$dataset_id]] <- w; add_world(w) }
for (i in 1:2) { w <- mkw(sprintf("l2dtest-e20%d", i), 4L + i, "G-w0p8", 200L + i); WORLDS[[w$row$dataset_id]] <- w; add_world(w) }
for (i in 1:2) { w <- mkw(sprintf("l2dtest-e40%d", i), 5L + i, "MD-G0p8-ctx-x2", 400L + i, cnt = fx_counts(inf = stats::setNames(lapply(seq_len(8L - i), function(j) c(0, 4)), paste0("g", seq_len(8L - i))))); WORLDS[[w$row$dataset_id]] <- w; add_world(w) }   # Version 3: a major with 1 and 2 units of class none
w <- mkw("l2dtest-e301", 5L, "MD-G0p8-iso-x2", 301L, rate_id = "r1"); WORLDS[["l2dtest-e301"]] <- w; add_world(w, r1 = TRUE)
# a sealed data set in the task table (its files do not exist: the guard would stop a read)
sealed_row <- task_rows[[1L]]; sealed_row$dataset_id <- "l2dtest-esealed"; sealed_row$row_id <- "l2dtest-esealed__fit__karst__oracle__default"; sealed_row$split <- "sealed"; task_rows[[length(task_rows) + 1L]] <- sealed_row
TR <- do.call(rbind, task_rows)
wrt <- function(df, f) utils::write.table(df, file.path(S, f), sep = "\t", quote = FALSE, row.names = FALSE)
cols <- setdiff(names(TR), "tab")
wrt(TR[TR$tab == "base", cols], "tasks/tasks_run2_fit_baseline.tsv"); wrt(TR[TR$tab == "d4", cols], "tasks/tasks_run2_fit_d4.tsv"); wrt(TR[0, cols], "tasks/tasks_d4b_fit_ol1b.tsv")
wrt(data.frame(dataset_id = c(ds_ids, "l2dtest-esealed"), split = c(rep("development", length(ds_ids)), "sealed"), t0 = 0L, cutoff_day = 11L, stringsAsFactors = FALSE), "design/tables/datasets.tsv")
wrt(data.frame(population_id = c("l2dtest-pop-dev", "l2dtest-pop-sealed"), split = c("development", "sealed")), "design/tables/populations.tsv")
wrt(data.frame(bias_dataset_id = c("l2dtest-bias-1", "l2dtest-bias-sealed"), split = c("development", "sealed")), "design/tables/datasets_bias.tsv")
wrt(data.frame(landscape_id = c("l2dtest-land-1", "l2dtest-land-sealed"), split = c("development", "sealed")), "design/tables/landscapes.tsv")
conds <- unique(vapply(WORLDS, function(w) w$row$condition_id, ""))
wrt(do.call(rbind, lapply(conds, function(cn) data.frame(condition_id = cn, design_id = "T2-a", generator = "GRF-a", measure = "fit", rate_set = c("main", "r1 control"), label = "ok"))), "tasks/truth_cells.tsv")
drv <- function(args) { o <- suppressWarnings(system2("Rscript", c(file.path(S, "R", "kn_l2d_profile_Ver3.R"), args), stdout = TRUE, stderr = TRUE, env = c(paste0("KN_OUT=", file.path(S, "results"))))); list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), out = o) }
tabs <- c("--baseline", "tasks/tasks_run2_fit_baseline.tsv", "--d4", "tasks/tasks_run2_fit_d4.tsv", "--ol1b", "tasks/tasks_d4b_fit_ol1b.tsv", "--truth-cells", "tasks/truth_cells.tsv")
show <- function(r, n = 10) if (r$status != 0L) cat(paste0("   | ", utils::tail(r$out, n)), sep = "\n")
LAB <- "l2d_20261299"; RES <- file.path(S, "results_hpc", "l2d", LAB)
rc <- drv(c("--mode", "check", tabs, "--label", LAB)); show(rc)
ok(rc$status == 0L && file.exists(file.path(RES, "check", "l2d_checkonly.tsv")) && file.exists(file.path(RES, "check", "manifest.tsv")), "driver --mode check runs and writes l2d_checkonly.tsv and the manifest")
CO <- utils::read.delim(file.path(RES, "check", "l2d_checkonly.tsv"), stringsAsFactors = FALSE)
gv <- function(item, g, name, arm = "all", r = "lit1") { v <- CO$value[CO$item == item & CO$group == g & CO$name == name & CO$arm == arm & CO$rate_id == r]; if (length(v)) v[1L] else NA_character_ }
ok(gv(0, "iso", "planned") == "71" && gv(0, "iso", "kept") == "70" && gv(0, "iso", "dropped_fit_missing_default") == "1" && gv(3, "iso", "units") == "560" && gv(2, "iso", "kept_data_sets_with_one_major") == "70" && gv(2, "iso", "clean_candidates_total") == "210",
   "check-only counts: 71 planned, 70 kept, 1 dropped (default-arm record missing), 560 units, 70 one-major data sets, 210 clean candidates")
ok(gv(1, "iso", "default_records_with_scales", "oracle") == "70" && gv(4, "bg-G", "km_group_of_returns", "all", "all") == "ctrl" && gv(4, "bg-MG", "km_group_of_returns", "all", "all") == "patchy" && gv(4, "bg-G", "planned_data_sets_with_a_default_fit", "all", "all") == "2" && gv(8, "iso", "kept_data_sets_with_a_target_record") == "0",
   "check-only items 1, 4 and 8 (scales, the background conditions and what km_group_of returns for them, no target record in this world)")
rg <- list(); for (g in c("iso", "chr", "ctx", "bg-G", "bg-MG")) { rg[[g]] <- drv(c("--mode", "group", tabs, "--label", LAB, "--group", g)); show(rg[[g]]) }
ok(all(vapply(rg, function(r) r$status, 0L) == 0L), "driver --mode group runs for all five groups (empty groups too)")
iso_dir <- file.path(RES, "iso")
ok(all(file.exists(file.path(iso_dir, c("l2d_datasets.tsv", "l2d_units.tsv.gz", "l2d_perds.tsv.gz", "l2d_edges.tsv.gz", "checks.txt", "manifest.tsv")))), "the group folder holds the data set, unit, perds and edge tables, checks.txt and the manifest")
DSe <- l2d_read_dev_tsv(file.path(iso_dir, "l2d_datasets.tsv")); Ue <- l2d_read_dev_tsv(file.path(iso_dir, "l2d_units.tsv.gz"))
ok(nrow(DSe) == 72L && sum(DSe$kept) == 71L && sum(DSe$drop_reason %in% "fit_missing_default") == 1L && !any(grepl("esealed", c(DSe$dataset_id, Ue$dataset_id))), "iso: 72 data sets (71 at lit1, 1 at r1), 71 kept, 1 dropped; the sealed row of the task table was never read")
w5 <- WORLDS[["l2dtest-e005"]]; mem5 <- fx_run(w5)$units; mem5 <- mem5[mem5$arm == "oracle", ]; Ue5 <- Ue[Ue$dataset_id == "l2dtest-e005" & Ue$arm == "oracle", ]
ok(nrow(Ue5) == 8L && near(Ue5$p_gain, mem5$p_gain, 1e-12) && near(Ue5$g_loss, mem5$g_loss, 1e-12) && near(Ue5$lev_fit_p, mem5$lev_fit_p, 1e-12) && identical(Ue5$class_p, mem5$class_p) && near(Ue5$x, mem5$x, 1e-12),
   "the unit table written by the driver equals the units of the same world in memory (to 1e-12)")
ck_txt <- readLines(file.path(iso_dir, "checks.txt")); if (!(!any(grepl("FAIL|STOP|defect", ck_txt)) && any(grepl("8.3 .*PASS", ck_txt)) && any(grepl("8.2 coverage: n_checked 141 ", ck_txt)))) cat(paste0("   | ", ck_txt[grepl("8\\.[23]|FAIL|STOP", ck_txt)]), sep = "\n"); ok(!any(grepl("FAIL|STOP|defect", ck_txt)) && any(grepl("8.3 .*PASS", ck_txt)) && any(grepl("8.2 coverage: n_checked 141 ", ck_txt)), "checks.txt of the iso group: every 8.3 check passes, 8.2 checked 71 data sets in two arms and the r1 data set (141 verdicts), no failure")
r1u <- Ue[Ue$dataset_id == "l2dtest-e301", ]; ok(nrow(r1u) == 8L && all(r1u$arm == "both") && DSe$fit_id_oracle[DSe$dataset_id == "l2dtest-e301"] == DSe$fit_id_default[DSe$dataset_id == "l2dtest-e301"], "an r1 data set has one set of unit rows with the arm both")
ra <- drv(c("--mode", "assemble", "--label", LAB)); show(ra, 14)
SUM <- file.path(RES, "summary")
ok(ra$status == 0L && all(file.exists(file.path(SUM, c("l2d_base.tsv.gz", "l2d_cell.tsv", "l2d_outcome.tsv", "l2d_m6.tsv", "l2d_counts.tsv", "l2d_checks83.tsv", "checks.txt", "manifest.tsv")))), "driver --mode assemble writes the base, cell, outcome, M6, counts and check tables")
OUT <- utils::read.delim(file.path(SUM, "l2d_outcome.tsv"), stringsAsFactors = FALSE); mo <- OUT[OUT$role == "main", ]
ok(nrow(mo) == 1L && mo$group_set == "pool3" && mo$arm == "oracle" && mo$rate_set == "lit1-3" && mo$form == "raw" && mo$row %in% 1:4 && mo$n_base >= 5L, sprintf("one main outcome row on the pooled iso, chr and ctx units: row %d, ratio %.4f, %d bases, %d units", mo$row, mo$median, mo$n_base, mo$n_units))
c83 <- utils::read.delim(file.path(SUM, "l2d_checks83.tsv"), stringsAsFactors = FALSE); ok(all(c83$pass), "assembled 8.3 checks all pass, including the identity of M4 on every base row")
CEL <- utils::read.delim(file.path(SUM, "l2d_cell.tsv"), stringsAsFactors = FALSE)
ok(all(CEL$seed == vapply(CEL$key, km_seed, 0L)) && any(CEL$stratum == "background"), "cell rows carry their seeds; the strata are written")
M6e <- utils::read.delim(file.path(SUM, "l2d_m6.tsv"), stringsAsFactors = FALSE); ok(any(M6e$case == "a" & M6e$group_set == "chr" & M6e$n >= 2L), "M6 rows for the chr group (two event units)")
asm_txt <- readLines(file.path(SUM, "checks.txt")); ok(any(grepl("^outcome \\(main cell", asm_txt)) && any(grepl("scales were not part|F2 was checked|n_checked per group", asm_txt)), "the assembly log states the outcome row and the coverage of 8.2 in words")
ra2 <- drv(c("--mode", "assemble", "--label", LAB)); ok(ra2$status != 0L && any(grepl("output folder exists", ra2$out)), "an output folder is never overwritten")
# 8.1 against synthetic edge tables made from the groups' own edges (Version 2: a driver group whose tables are missing is a stop)
mk_l1e <- function(g, label = "l1e_t", pred_bad = FALSE) {
  Ed <- l2d_read_dev_tsv(file.path(RES, g, "l2d_edges.tsv.gz")); L1 <- file.path(S, "results", "run2", "l1e", label, g); dir.create(L1, recursive = TRUE, showWarnings = FALSE)
  Eo <- unique(Ed[, c("dataset_id", "lo", "hi", "chromosome", "base", "dr")]); Eo <- Eo[abs(Eo$dr) > stats::quantile(abs(Eo$dr), 0.5), ]
  l2d_write_tsv(data.frame(split = "development", Eo, theta = 0.01), file.path(L1, "l1e_edges.tsv.gz"))
  Ep <- Ed[abs(Ed$dr) > stats::quantile(abs(Ed$dr), 0.5), c("dataset_id", "lo", "hi", "arm", "dp")]; if (pred_bad) Ep$dp[5L] <- Ep$dp[5L] + 1e-6
  l2d_write_tsv(data.frame(split = "development", Ep, variant = "default", fit_id = "x"), file.path(L1, "l1e_edge_pred.tsv.gz")); L1
}
Ed <- l2d_read_dev_tsv(file.path(iso_dir, "l2d_edges.tsv.gz")); L1 <- mk_l1e("iso")
rj0 <- drv(c("--mode", "join", "--label", LAB, "--l1e-label", "l1e_t"))
ok(rj0$status == 1L && any(grepl("group chr: O-L1e's edge tables are missing", rj0$out)), "Version 2, finding 2: a driver group (chr) whose O-L1e tables are missing is a stop (exit 1), not not_applied")
unlink(file.path(RES, "join"), recursive = TRUE); invisible(mk_l1e("chr")); invisible(mk_l1e("ctx"))
rj <- drv(c("--mode", "join", "--label", LAB, "--l1e-label", "l1e_t")); show(rj)
EC <- utils::read.delim(file.path(RES, "join", "l2d_edge_check.tsv"), stringsAsFactors = FALSE)
ok(rj$status == 0L && all(EC$verdict[EC$group %in% c("iso", "chr") & !is.na(EC$arm)] == "pass") && sum(EC$n_shared_dr[EC$group == "iso" & !is.na(EC$arm)]) > 100L && EC$verdict[EC$group == "bg-G"] == "not_applied", "driver --mode join: iso and chr edges agree with the edge tables (pass); the background group, not held by O-L1e, is not applied")
unlink(file.path(RES, "join"), recursive = TRUE)
rjw <- drv(c("--mode", "join", "--label", LAB, "--l1e-label", "l1e_wrong"))
ok(rjw$status == 1L, "Version 2, finding 2: a wrong --l1e-label (no table at all) is a stop, not a pass")
unlink(file.path(RES, "join"), recursive = TRUE)
invisible(mk_l1e("iso", pred_bad = TRUE))
rj2 <- drv(c("--mode", "join", "--label", LAB, "--l1e-label", "l1e_t"))
ok(rj2$status == 1L && any(grepl("fail", rj2$out)), "driver --mode join: a difference of 1e-6 in one fitted step is a stop (exit 1)")

# ---- 10. The static checks of rule 8 on this line's own files --------------------------------------------------------------------------------------------
cat("== 10. static checks (rule 8) on the files of this step\n")
own_r <- file.path(study, "R", c("kn_l2d_lib_Ver3.R", "kn_l2d_profile_Ver3.R")); own_all <- c(own_r, file.path(study, "R", "tests", "test_kn_l2d_profile_Ver3.R"), file.path(study, "hpc", c("l2d_profile_job_Ver3.sh", "l2d_profile_submit_Ver3.sh")))
o2 <- suppressWarnings(system2("Rscript", c(file.path(study, "R", "kn_split_guard_check.R"), own_r), stdout = TRUE, stderr = TRUE)); st2 <- if (is.null(attr(o2, "status"))) 0L else attr(o2, "status")
ok(st2 == 0L && any(grepl("scanned 2 R file\\(s\\); 2 read populations or data sets; 2 call the guard; 0 do not", o2)), paste("split-guard static check:", paste(o2, collapse = " ")))
o1 <- suppressWarnings(system2("bash", c(file.path(study, "scripts", "kn_static_check.sh"), own_all), stdout = TRUE, stderr = TRUE)); st1 <- if (is.null(attr(o1, "status"))) 0L else attr(o1, "status")
ok(st1 == 0L, paste("scripts/kn_static_check.sh on the lib, the driver, this test and the two HPC scripts: exit", st1, paste(utils::tail(o1, 2), collapse = " ")))
o3 <- suppressWarnings(system2("bash", c("-n", file.path(study, "hpc", "l2d_profile_job_Ver3.sh")), stdout = TRUE, stderr = TRUE)); o4 <- suppressWarnings(system2("bash", c("-n", file.path(study, "hpc", "l2d_profile_submit_Ver3.sh")), stdout = TRUE, stderr = TRUE))
ok(is.null(attr(o3, "status")) && is.null(attr(o4, "status")), "bash -n: both HPC scripts parse")
sub_txt <- readLines(file.path(study, "hpc", "l2d_profile_submit_Ver3.sh")); job_txt <- readLines(file.path(study, "hpc", "l2d_profile_job_Ver3.sh"))
ok(any(grepl("--qos=xxlarge", sub_txt)) && any(grepl("--array=1-5", sub_txt)) && any(grepl("kn2_l2d_", sub_txt)) && any(grepl("--qos=small --time=3-00:00:00", sub_txt)) && any(grepl("results_hpc/l2d", sub_txt)) && any(grepl("log/L2d", sub_txt)) && !any(grepl("^\\s*sbatch|\\bsrun\\b|ssh ", job_txt)),
   "HPC scripts: qos xxlarge, an array of five, job names kn2_l2d_*, the add-hours monitor in qos small for 3 days, results under results_hpc/l2d, logs under log/L2d_<date>; the job script submits nothing")
KL2D <- KL2D_saved
cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
if (fails > 0L) quit(status = 1L)
