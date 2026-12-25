# Tests for R/kn_qualify.R (package C4) on constructed landscapes with known answers:
# flat, one wavelength, two hand-made patches, a single isolated peak (and a cone with one
# peak); plus the hand-computable pieces (seeds, decomposition, kurtosis, patch size, rules),
# exact agreement with the copied 10_landscape_metrics.R and with the C1 prototype.
# Truth only: fitness functions written here; no file of data is read.
#
#   Rscript R/tests/test_kn_qualify.R        (from the study folder or anywhere)
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
repo <- normalizePath(file.path(study, "..", ".."))
code_rc <- file.path(repo, "benchmark", "benchmark_rc", "Code")
source(file.path(study, "R", "kn_guard.R"))
kn_guard_install(file.path(study, "isolation", "SEALED.tsv"), allowed = c(study, code_rc))
source(file.path(study, "R", "kn_qualify.R"))
source(file.path(code_rc, "review", "sim", "landscape", "landscape.R"))   # rv_grf_centroids, rv_one_step (pure R)

fails <- 0L
ok <- function(cond, msg) { cat(if (isTRUE(cond)) "PASS " else "FAIL ", msg, "\n", sep = ""); if (!isTRUE(cond)) fails <<- fails + 1L }
near <- function(a, b, tol = 1e-12) isTRUE(all(abs(a - b) <= tol))
k0 <- rep(2L, 22L)
same_row <- function(K, k) rowSums(K != matrix(k, nrow(K), length(k), byrow = TRUE)) == 0L
l1 <- function(K, k) rowSums(abs(K - matrix(k, nrow(K), length(k), byrow = TRUE)))
sines <- function(K, cen, lambda) {
  sq <- outer(rowSums(K^2), rowSums(cen^2), "+") - 2 * K %*% t(cen)
  rowSums(sin(sqrt(pmax(sq, 0)) / lambda))
}
started <- proc.time()[["elapsed"]]

# ---- 0. seeds (DEFINITION 12, Example E) -----------------------------------------------------
ok(kn_q_seed("ls|160001|0|J") == 575436360 && kn_q_seed("ls|160001|0|comp|1") == 2008053222 &&
   kn_q_seed("ls|160001|0|gate|1") == 1960479034 && kn_q_seed("drv|160001|iso") == 86145781,
   "kn_q_seed reproduces the seeds of Example E")

# ---- 1. hand-computable pieces -------------------------------------------------------------------
a1 <- kn_q_anova(cbind(c(0, 0, 0, 0), c(1, 1, 1, 1)))
ok(near(a1[["v_between"]], 0.5) && near(a1[["v_within"]], 0) && near(a1[["share"]], 1), "anova: two constant neighbourhoods 0 and 1: V_B 0.5, V_W 0, S 1")
a2 <- kn_q_anova(cbind(c(0, 2, 0, 2), c(1, 3, 1, 3)))
ok(near(a2[["v_between"]], (2 - 4 / 3) / 4) && near(a2[["v_within"]], 4 / 3) && near(a2[["share"]], (1 / 6) / (1 / 6 + 4 / 3)),
   "anova: MSB 2, MSW 4/3 -> V_B 1/6, V_W 4/3, S 1/9")
a3 <- kn_q_anova(cbind(c(0, 2, 0, 2), c(0, 2, 0, 2), c(NA, 1, 1, 1)))
ok(a3[["n_nbhd"]] == 2 && near(a3[["v_between"]], 0) && near(a3[["v_within"]], 4 / 3), "anova: a neighbourhood with a missing value is dropped; equal means give V_B 0")
ok(near(kn_q_anova(matrix(5, 4, 10))[["share"]], 0) && kn_q_anova(matrix(5, 4, 10))[["v_between"]] == 0, "anova: constant l gives V_B = V_W = 0 and S = 0")
t1 <- kn_q_tail_stats(c(-1, 1, -1, 1))
ok(near(t1[["kurtosis"]], -2) && near(t1[["share_3med"]], 0), "kurtosis of +-1 is -2 (excess, moments of denominator N)")
t2 <- kn_q_tail_stats(c(rep(0, 98), 10, -10))
ok(near(t2[["kurtosis"]], 50 - 3) && is.na(t2[["share_3med"]]) && near(t2[["share_neutral"]], 0.98),
   "kurtosis of 98 zeros and +-10 is 47; share_3med NA when median |e| = 0 (C6 ruling); share_neutral 0.98")
t4 <- kn_q_tail_stats(c(rep(1e-17, 50), rep(-1e-17, 50), 3e-17), fitness_scale = 0.5)
ok(is.na(t4[["kurtosis"]]) && is.na(t4[["share_3med"]]) && t4[["share_neutral"]] == 1,
   "tolerance 1e-12 x max(1, mean |f|): rounding-size effects give kurtosis NA, share_3med NA")
t5 <- kn_q_tail_stats(c(rep(1e-17, 50), rep(-1e-17, 50), 3e-17), fitness_scale = 1e-30)
ok(is.na(t5[["kurtosis"]]), "tolerance floor: max(1, scale) keeps 1e-12 for tiny fitness scales")
t3 <- kn_q_tail_stats(c(1, 1, 1, 4, -4))
ok(near(t3[["share_3med"]], 0.4), "share_3med: |e| >= 3 x median |e| (2 of 5)")
ok(near(kn_q_tail_stats(c(1, 1, 1, 3, -3))[["share_3med"]], 0.4), "share_3med: |e| equal to 3 x median |e| counts (>=)")
ok(is.na(kn_q_tail_stats(rep(0.3, 10))[["kurtosis"]]), "kurtosis is NA when the effects do not vary")
sv <- c(1, 2, 3, 4, 6, 8, 12, 16)
ok(near(kn_q_patch_size(sv, c(0.9, 0.8, 0.7, 0.6, 0.55, 0.5, 0.5, 0.5), 2), 2.5), "patch size: J = 2, half 0.75, crossing between s = 2 (0.8) and 3 (0.7) at 2.5")
ok(near(kn_q_patch_size(sv, c(0.95, 0.8, 0.7, 0.66, 0.6, 0.55, 0.5, 0.5), c(2, 4)), 3 + (0.7 - 0.6875) / (0.7 - 0.66)),
   "patch size: half level from mean(1/J) (J = 2, 4 -> 0.6875)")
ok(near(kn_q_patch_size(sv, c(0.8, 0.75, 0.7, 0.6, 0.55, 0.5, 0.5, 0.5), 2), 2), "patch size: exact hit at a listed distance")
ok(is.infinite(kn_q_patch_size(sv, rep(0.9, 8), 2)), "patch size: 'above 16' (Inf) when A stays above the half level")
ok(near(kn_q_patch_size(sv, c(0.5, rep(0.5, 7)), 2), 0.5), "patch size: interpolation from A(0) = 1")
ok(is.na(kn_q_patch_size(sv, rep(0.9, 8), NA)), "patch size: J missing gives NA, not 'above 16'")
ok(inherits(tryCatch(kn_qual_landscape(function(K) rep(1, nrow(K)), "x", dom = function(K) rep(1L, nrow(K)), gate = "softmax"),
                     error = function(e) e), "error"), "a softmax gate without J >= 2 is refused")

# ---- 2. flat ---------------------------------------------------------------------------------------
flat <- kn_qual_landscape(function(K) rep(0.5, nrow(K)), "flat", "abm_karst")
rf <- kn_qualify_landscape(flat)
ok(rf$effect_sd == 0 && is.na(rf$kurtosis) && is.na(rf$share_3med) && rf$median_abs_effect == 0 && rf$share_neutral == 1,
   "flat: effect_sd 0, kurtosis NA, share_3med NA (median 0), all steps neutral")
ok(all(c(rf$vb_r2, rf$vb_r4, rf$vb_r8, rf$vw_r2, rf$vw_r4, rf$vw_r8, rf$share_r2, rf$share_r4, rf$share_r8) == 0) &&
   all(c(rf$nbhd_r2, rf$nbhd_r4, rf$nbhd_r8) == 400), "flat: V_B = V_W = S = 0 at r = 2, 4, 8 (400 neighbourhoods each)")
ok(all(c(rf$floored_r2, rf$floored_r4, rf$floored_r8) == 1600), "flat: all 1,600 members of each radius are at the floor (counted)")
ok(all(is.na(unlist(rf[paste0("cor_d", 1:8)]))) && grepl("d8: constant fitness", rf$cor_note), "flat: correlations NA, noted as constant fitness")
ok(rf$peaks_converged == 200 && rf$peak_steps_median == 0 && rf$peak_sd == 0 && rf$peak_sd_basin == 0 && rf$peak_height_median == 0.5,
   "flat: every start is a peak (no strictly fitter neighbour), 0 steps, peak_sd 0")
pf <- attr(kn_q_peaks(flat, details = TRUE), "details")
ok(rf$peaks_distinct == sum(!duplicated(apply(pf$start, 1L, paste, collapse = "."))) && identical(pf$start, pf$end), "flat: distinct peaks = distinct start points")
ok(rf$one_step_sd == 0 && rf$one_step_share_zero == 1 && !rf$founder_local_peak && rf$viable_1 == 1 && rf$f_le0_1 == 0 && rf$f_le0_2 == 0,
   "flat: existing columns (one-step sd 0, all zero steps, founder not a strict peak, all viable, none f <= 0)")
ok(is.na(rf$gate_contrast) && all(is.na(unlist(rf[paste0("agree_s", sv)]))), "flat (gate none): gate contrast and agreement NA")
ok(near(rf$viable_2, 1 - 22 / 968) && rf$n_two_step == 22 * 21 * 2 + 22 * 2, "flat: 968 two-step karyotypes; the 22 with a chromosome at 0 copies are not viable")

# ---- 3. one wavelength (GRF 0.8, style 0) --------------------------------------------------------------
grf_ls <- function(i, lam = 0.8, generator = "abm_karst") {
  cen <- rv_grf_centroids(159000L + i, lam)   # test-only seeds 159001-159008 (outside the 160xxx and 165001-170999 blocks)
  kn_qual_landscape(function(K) sines(K, cen, lam) / (pi * sqrt(nrow(cen))), sprintf("test_grf_%g_%d", lam, i), generator)
}
# Known answer (DEFINITION 2): correlation exp(-d / (44 lambda^2)). It is an ensemble correlation; a
# correlation over the points of one landscape's Omega_4 equals it only when the correlation length
# (1.8 steps at lambda = 0.2) is small against the region. At lambda = 0.8 (28 steps) the region
# sees only part of the field's variance and the in-region correlation is lower (0.79 against 0.97 at
# d = 1 on the first seeds), so the known answer is tested at lambda = 0.2.
cors <- t(vapply(1:8, function(i) kn_q_correlation(grf_ls(i, 0.2))$cor, numeric(8)))
expected <- exp(-(1:8) / (44 * 0.2^2))
ok(all(abs(colMeans(cors) - expected) < 0.07),
   sprintf("one wavelength 0.2: mean correlation by distance follows exp(-d / (44 lambda^2)) (max deviation %.3f)", max(abs(colMeans(cors) - expected))))
cors8 <- colMeans(t(vapply(1:8, function(i) kn_q_correlation(grf_ls(i))$cor, numeric(8))))
ok(all(diff(cors8) < 0) && all(cors8 > 0.2), "one wavelength 0.8: correlation positive and falling with distance")
g1 <- grf_ls(1)
e1 <- g1$fit(rv_one_step(k0)) - g1$fit(matrix(k0, 1L))
ex1 <- kn_q_existing(g1)
ok(near(ex1$one_step_sd, stats::sd(e1)) && near(ex1$founder_fitness, g1$fit(matrix(k0, 1L))), "one wavelength: one_step_sd = sd of the founder's 44 effects")
kurt <- vapply(1:8, function(i) kn_q_effects(grf_ls(i))[["kurtosis"]], numeric(1))
ok(abs(stats::median(kurt)) < 0.75, sprintf("one wavelength: median excess kurtosis near 0 (%.3f)", stats::median(kurt)))
vb4 <- vapply(1:4, function(i) kn_q_patchiness(grf_ls(i), 4L)[["v_between"]], numeric(1))
ok(all(vb4 < 0.03), sprintf("one wavelength: V_B(4) small (max %.4f)", max(vb4)))

# Same numbers as the C1 prototype on the same seeds (the prototype follows DEFINITION 9 too).
pe <- new.env()
old <- setwd(repo); sys.source(file.path(study, "landscape", "proto", "kn_proto_lib.R"), envir = pe); setwd(old)
lo8 <- rep(1L, 22L); hi8 <- rep(8L, 22L)
pe$kn_set_seed(kn_q_key(g1, "patchiness|4"))
pp <- pe$kn_patchiness(g1$fit, k0, lo8, hi8, 4L, M = 400L, m = 4L, W = 16L)
qp <- kn_q_patchiness(g1, 4L)
ok(near(pp[["v_between"]], qp[["v_between"]], 0) && near(pp[["share"]], qp[["share"]], 0), "prototype agreement: patchiness identical on the same seed")
pe$kn_set_seed(kn_q_key(g1, "effects"))
pt <- pe$kn_tails(g1$fit, k0, lo8, hi8, n = 200L, W = 16L)
qt <- kn_q_effects(g1)
ok(near(pt[["kurtosis"]], qt[["kurtosis"]], 0) && near(pt[["share_3med"]], qt[["share_3med"]], 0), "prototype agreement: kurtosis and share_3med identical")
pe$kn_set_seed(kn_q_key(g1, "peaks"))
ppk <- pe$kn_peaks(g1$fit, k0, lo8, hi8, n = 200L, W = 16L)
qpk <- kn_q_peaks(g1)
ok(ppk$converged == 200 && qpk[["peaks_distinct"]] == ppk$n_distinct && near(qpk[["peak_sd"]], ppk$peak_sd_distinct, 0) &&
   near(qpk[["peak_sd_basin"]], ppk$peak_sd_basin, 0), "prototype agreement: hill climbing gives the same peaks")

# ---- 4. two hand-made patches -------------------------------------------------------------------------
# Patch 1: chromosome 1 at <= 2 copies, scale 0.01; patch 2: >= 3 copies, scale 0.1. Inside a
# patch the fitness is f0 + scale x noise, noise a unit-variance sum of sines at wavelength 0.05
# (one-step correlation exp(-1 / (44 x 0.0025)) ~ 1e-4: nearly independent values).
set.seed(4242L)
ncen <- matrix(sample((-10):20, 10L * 22L, replace = TRUE), nrow = 10L)
noise <- function(K) sines(K, ncen, 0.05) / sqrt(5)
patch_of <- function(K) 1L + (K[, 1L] >= 3L)
two_fit <- function(K) 0.5 + c(0.01, 0.1)[patch_of(K)] * noise(K)
two <- kn_qual_landscape(two_fit, "two_patches", "abm_karst", dom = patch_of, J = 2L, gate = "softmax")
one <- kn_qual_landscape(function(K) 0.5 + 0.05 * noise(K), "one_scale", "abm_karst")
p_two <- lapply(c(2L, 4L, 8L), function(r) kn_q_patchiness(two, r))
p_one <- lapply(c(2L, 4L, 8L), function(r) kn_q_patchiness(one, r))
vb_two <- vapply(p_two, `[[`, numeric(1), "v_between"); vb_one <- vapply(p_one, `[[`, numeric(1), "v_between")
sh_two <- vapply(p_two, `[[`, numeric(1), "share"); sh_one <- vapply(p_one, `[[`, numeric(1), "share")
ok(all(vb_one < 0.005) && all(sh_one < 0.2), sprintf("one-scale noise: V_B ~ 0 (max %.4f), S small (max %.3f)", max(vb_one), max(sh_one)))
# Known answer: l = log(scale) + small noise, so V_B ~ (ln 10)^2 x Var(share of patch-2 members of a neighbourhood).
K_sample <- { kn_q_set_seed(kn_q_key(two, "patchiness|2")); cen <- kn_q_omega(400L, 16L, k0, lo8, hi8)
              kn_q_move(cen[rep(1:400, each = 4L), ], 2L, lo8, hi8) }
mshare <- colMeans(matrix(patch_of(K_sample) == 2L, nrow = 4L))
# Patch-1 karyotypes at the boundary (chromosome 1 at 2 copies) have one neighbour in patch 2,
# which raises their s; this lowers the contrast below ln 10. Measured on this sample: class means of l
# -4.63 (patch 1, inside), -4.16 (patch 1, boundary), -2.33 (patch 2), so the contrast that the
# neighbourhoods see is about 1.83 instead of 2.30, i.e. a factor (1.83 / 2.30)^2 = 0.63.
ub <- log(10)^2 * stats::var(mshare)
ok(vb_two[1] <= ub && vb_two[1] >= 0.5 * ub,
   sprintf("two patches: V_B(2) = %.3f between 0.5 and 1 times the no-boundary value (ln 10)^2 Var(patch share) = %.3f", vb_two[1], ub))
ok(abs(vb_two[1] - 0.63 * ub) < 0.1 * ub, "two patches: REGRESSION LOCK, not a known answer: V_B(2) at 0.63 of that value (factor measured on this sample)")
# Independent check of the decomposition (C6): V_B from anova(lm()) on the same l.
l_s <- log(pmax(kn_q_local_rug(two, K_sample), 1e-12)); grp <- factor(rep(1:400, each = 4L))
av <- stats::anova(stats::lm(l_s ~ grp))
ok(near(vb_two[1], max(0, (av["grp", "Mean Sq"] - av["Residuals", "Mean Sq"]) / 4), 1e-10) && near(p_two[[1]][["v_within"]], av["Residuals", "Mean Sq"], 1e-10),
   "two patches: V_B and V_W equal the random-effects estimates from anova(lm(l ~ neighbourhood))")
ok(all(vb_two > 20 * pmax(vb_one, 1e-4)) && sh_two[1] > 0.5 && sh_two[1] > sh_two[3],
   sprintf("two patches: V_B far above one-scale noise; S(2) = %.3f high and above S(8) = %.3f (members cross the patch more often at r = 8)", sh_two[1], sh_two[3]))
gc <- kn_q_gate_contrast(two)
ok(gc[["contrast"]] > 0.6, sprintf("two patches: most of the variance of l lies between the patch labels (%.3f)", gc[["contrast"]]))
ag <- kn_q_agreement(two)
ok(all(ag >= 1 - sv / 22 - 0.05) && all(diff(ag) <= 0.02) && ag[["agree_s16"]] < 1,
   "two patches: agreement >= 1 - s/22 (only chromosome 1 can change the patch), falls with s")
rt <- kn_qualify_landscape(two)
ok(identical(rt$gate, "softmax") && near(unlist(rt[paste0("agree_s", sv)]), ag, 0), "two patches: assembled row carries the agreement columns")
ok(all(vapply(p_two, `[[`, numeric(1), "n_floored") == 0) && rt$floored_contrast == 0 && rt$floored_r4 == 0,
   "two patches: no member at the floor")

# ---- 4b. measures recomputed from their written recipe (DEFINITION 9.0-9.4; kill C6's surviving mutants) ----
ok(identical(kn_q_key(two, "peaks"), "qual|two_patches|abm_karst|peaks"), "seed key holds the landscape id, the generator and the measure")
rec_agree <- { kn_q_set_seed(kn_q_key(two, "agreement")); x <- kn_q_omega(400L, 16L, k0, lo8, hi8); dx <- patch_of(x)
               vapply(sv, function(s) mean(patch_of(kn_q_move(x, s, lo8, hi8)) == dx), numeric(1)) }
ok(near(unname(ag), rec_agree, 0), "agreement: 400 points of Omega_16, each moved by s, one seed for all s")
parity <- kn_qual_landscape(function(K) rep(0.5, nrow(K)), "parity", dom = function(K) 1L + rowSums(K) %% 2L, J = 2L, gate = "softmax")
ok(near(unname(kn_q_agreement(parity)), as.numeric(sv %% 2 == 0), 0), "agreement: dominant = parity of the copy-number sum gives exactly 1 at even s and 0 at odd s")
ring <- kn_qual_landscape(function(K) rep(0.5, nrow(K)), "ring", dom = function(K) 1L + (l1(K, k0) > 8L), J = 2L, gate = "softmax")
ok(kn_q_agreement(ring)[["agree_s1"]] < 0.99, "agreement: points come from Omega_16 (from Omega_4 a move by s <= 4 could never cross distance 8)")
rec_cor <- vapply(1:8, function(d) { kn_q_set_seed(kn_q_key(two, paste0("cor|", d))); a <- kn_q_omega(400L, 4L, k0, lo8, hi8)
                                     b <- kn_q_move(a, d, lo8, hi8); stats::cor(two_fit(a), two_fit(b)) }, numeric(1))
ok(near(unname(kn_q_correlation(two)$cor), rec_cor, 0) && near(unname(unlist(rt[paste0("cor_d", 1:8)])), rec_cor, 0),
   "correlation: Pearson over 400 pairs, x from Omega_4, y = x moved by d, a seed per d")
rec_gc <- { kn_q_set_seed(kn_q_key(two, "gate_contrast")); x <- kn_q_omega(300L, 16L, k0, lo8, hi8)
            l <- log(pmax(kn_q_local_rug(two, x), 1e-12)); dm <- patch_of(x)
            sum(tapply(l, dm, function(v) length(v) * (mean(v) - mean(l))^2)) / sum((l - mean(l))^2) }
ok(near(gc[["contrast"]], rec_gc, 1e-14), "gate contrast: 300 points of Omega_16, between-label share of the variance of l")
ok(near(rt$kurtosis_near, kn_q_effects(two, 4L, measure = "effects_near")[["kurtosis"]], 0) &&
   near(rt$kurtosis, kn_q_effects(two, 16L, measure = "effects")[["kurtosis"]], 0), "assembled row: kurtosis on Omega_16, kurtosis_near on Omega_4")
# Floor 1e-12: V_B and V_W are invariant to the fitness scale as long as s stays above the floor.
nz1 <- kn_qual_landscape(function(K) noise(K), "scaled_noise"); nz9 <- kn_qual_landscape(function(K) 1e-9 * noise(K), "scaled_noise")
pz1 <- kn_q_patchiness(nz1, 4L); pz9 <- kn_q_patchiness(nz9, 4L)
ok(pz1[["v_within"]] > 0.005 && abs(pz9[["v_within"]] / pz1[["v_within"]] - 1) < 1e-6 && abs(pz9[["v_between"]] - pz1[["v_between"]]) < 1e-9,
   "patchiness: invariant to multiplying fitness by 1e-9 (local ruggedness ~1e-9 is above the 1e-12 floor)")
# Geometry, checked directly.
kn_q_set_seed("test|geometry")
G0 <- kn_q_omega(4000L, 16L, k0, lo8, hi8)
ok(all(G0 >= 1L & G0 <= 8L) && all(l1(G0, k0) <= 16L), "Omega_16: inside 1-8 and at most 16 steps from the founder")
ok(mean(same_row(G0, k0)) > 0.045 && mean(same_row(G0, k0)) < 0.08, sprintf("Omega_16: t = 0 with probability 1/17 (founder share %.3f)", mean(same_row(G0, k0))))
ok(all(same_row(kn_q_omega(50L, 0L, k0, lo8, hi8), k0)), "Omega_0 is the founder")
mv_ok <- vapply(c(1L, 4L, 8L), function(r) { Y <- kn_q_move(G0[1:500, ], r, lo8, hi8); D <- abs(Y - G0[1:500, ])
  all(rowSums(D) == r) && all(D <= 1L) && all(Y >= 1L & Y <= 8L) }, logical(1))
ok(all(mv_ok), "move by r: exactly r distinct chromosomes changed by one copy, reflected inside 1-8")
# Hill climbing: ties go to the first neighbour in the order gains 1..22, losses 1..22.
kt5 <- k0; kt5[5] <- 3L; kt9 <- k0; kt9[9] <- 3L; kt2 <- k0; kt2[2] <- 1L
tie <- kn_qual_landscape(function(K) ifelse(same_row(K, kt5) | same_row(K, kt9) | same_row(K, kt2), 1, 0.5), "tie")
dtie <- attr(kn_q_peaks(tie, details = TRUE), "details"); at0 <- same_row(dtie$start, k0)
ok(sum(at0) > 0 && all(same_row(dtie$end[at0, , drop = FALSE], kt5)), sprintf("peaks: from the founder (%d starts) the tie goes to the gain of chromosome 5", sum(at0)))
# Two equal peaks: peak_sd needs 3 distinct peaks.
kp1 <- k0; kp1[1:3] <- 3L; kp2 <- k0; kp2[1:3] <- 1L
twin <- kn_qual_landscape(function(K) pmax(1 - 0.01 * l1(K, kp1), 1 - 0.01 * l1(K, kp2)), "twin")
ptw <- kn_q_peaks(twin, details = TRUE); dtw <- attr(ptw, "details")
ok(ptw[["peaks_distinct"]] == 2 && is.na(ptw[["peak_sd"]]) && ptw[["peak_sd_basin"]] == 0 && all(same_row(dtw$end, kp1) | same_row(dtw$end, kp2)),
   "peaks: two equal cone peaks -> 2 distinct peaks, peak_sd NA (fewer than 3), basin sd 0")

# Population measures on hand-made trajectories (founder; A = chr 1 gain, patch 2; B = chr 5 loss,
# patch 1; C = chr 1 loss, patch 1; D = chr 1 at 4 copies, patch 2, only after day 15).
lab <- function(k) paste(k, collapse = ".")
kA <- k0; kA[1] <- 3L; kB <- k0; kB[5] <- 1L; kC <- k0; kC[1] <- 1L; kD <- k0; kD[1] <- 4L
traj <- data.frame(day = c(0, 10, 10, 10, 10, 20, 20),
                   karyotype = c(lab(k0), lab(k0), lab(kA), lab(kB), lab(kC), lab(k0), lab(kD)),
                   cells = c(1000, 900, 50, 40, 10, 700, 300), stringsAsFactors = FALSE)
pr <- kn_qualify_population(two, traj, last_training_day = 15, population_id = "pop1")
KR <- rbind(k0, kA, kB, kC)
rugR <- kn_q_local_rug(two, KR)
ok(pr$informative && pr$first_day_1pct == 10 && near(pr$share_on_first_day, 0.05) && pr$n_R == 4,
   "population: informative from day 10 (A at 5%); R = founder, A, B, C (C exactly at 1% counts)")
ok(pr$patches_crossed == 2 && pr$patches == "1,2", "population: R crosses the two patches")
ok(near(pr$rug_max, max(rugR)) && near(pr$rug_min, min(rugR)) && near(pr$max_div_prob, 0.1 * max(two_fit(KR))) && !pr$div_prob_above_1,
   "population: rug_f extremes and largest 0.1 f over R")
pr2 <- kn_qualify_population(two, traj, last_training_day = 5, population_id = "pop2")
ok(!pr2$informative && pr2$n_R == 1 && pr2$patches_crossed == 1 && pr2$first_day_1pct == 10, "population: last training day 5 -> not informative, R = founder only")
traj3 <- traj[traj$karyotype != lab(kA) & traj$karyotype != lab(kB) & traj$karyotype != lab(kC), ]
pr3 <- kn_qualify_population(two, traj3, last_training_day = 15, population_id = "pop3")
ok(!pr3$informative && pr3$first_day_1pct == 20, "population: a 1% non-founder only after the last training day -> not informative")
snaps <- list(`0` = c(stats::setNames(1000, lab(k0))), `10` = stats::setNames(c(900, 50, 40, 10), c(lab(k0), lab(kA), lab(kB), lab(kC))))
ok(kn_qualify_population(two, kn_q_traj_from_snapshots(snaps), 15)$patches_crossed == 2, "population: snapshot list converts to the trajectory table")
ok(is.na(kn_qualify_population(one, traj, 15)$patches_crossed), "population: patches_crossed NA without a softmax gate")
traj_e <- data.frame(day = c(0, 10, 10), karyotype = c(lab(k0), lab(k0), lab(kA)), cells = c(1000, 990, 10), stringsAsFactors = FALSE)
pe1 <- kn_qualify_population(two, traj_e, last_training_day = 15)
ok(pe1$informative && pe1$first_day_1pct == 10 && pe1$n_R == 2, "population: a non-founder at exactly 1% makes the population informative")
ok(kn_qualify_population(two, traj_e, last_training_day = 10)$informative, "population: first day equal to the last training day counts")
# A karyotype outside copy numbers 1-8 (chromosome 1 at 9, reachable in ABM-alfak only): left out of R and of the
# measures on R, counted; the part E rule (informative) still counts it, informative_1_8 does not.
kE <- k0; kE[1] <- 9L
two_a <- kn_qual_landscape(two_fit, "two_patches", "abm_alfak", dom = patch_of, J = 2L, gate = "softmax")
traj_o <- data.frame(day = c(0, 10, 10, 10), karyotype = c(lab(k0), lab(k0), lab(kE), lab(kB)), cells = c(1000, 940, 50, 10),
                     stringsAsFactors = FALSE)
po <- kn_qualify_population(two_a, traj_o, last_training_day = 15)
KRo <- rbind(k0, kB)
ok(po$n_R == 2 && po$n_R_outside == 1 && near(po$max_share_outside, 0.05) && po$patches_crossed == 1 &&
   near(po$rug_max, max(kn_q_local_rug(two_a, KRo))) && near(po$max_div_prob, 0.1 * max(two_fit(KRo))),
   "population: a karyotype at 9 copies is counted but left out of R, patches, rug_f and 0.1 f")
ok(po$informative && po$informative_1_8, "population: informative both ways when an inside karyotype reaches 1%")
po2 <- kn_qualify_population(two_a, traj_o[traj_o$karyotype != lab(kB), ], last_training_day = 15)
ok(po2$informative && !po2$informative_1_8 && po2$n_R == 1, "population: only an outside karyotype at 1% -> informative (part E rule) but not informative_1_8")
ok(pr$n_R_outside == 0 && pr$informative_1_8, "population: no outside karyotype in the first trajectory")
ok(inherits(tryCatch(kn_qualify_population(two, rbind(traj_e, traj_e[3, ]), 15), error = function(e) e), "error"),
   "population: repeated (day, karyotype) rows are refused")

# Exact agreement with the copied 10_landscape_metrics.R: its metrics() run on the same fitness
# function, through mock rv_* functions, with the same seed. The landscape has its own rule
# (chromosome 3 at >= 2 copies, chromosome 4 at <= 3) to exercise viability.
orig <- file.path(study, "R", "copied", "10_landscape_metrics.R")
ok(identical(unname(digest::digest(file = orig, algo = "sha256")), "714c588ac8a8e074350f2dc9fcfbf1fc31ed46470ca96477f4a61a29cc157c96"),
   "copied 10_landscape_metrics.R has the recorded sha256")
ex <- parse(orig)
keep <- c("N_CHR", "founder", "caps", "neighbours", "viable", "key_of", "walk", "away", "metrics")
oe <- new.env()
oe$rv_one_step <- rv_one_step
oe$rv_viable <- function(x, k) x$rule(k)
oe$rv_fitness <- function(x, k, style) x$fit(k)
oe$rv_grf_style <- function(sim) KNQ$grf_style[[sim]]
oe$rc_seed_of <- function(key) 987654L
for (e in ex) if (is.call(e) && identical(e[[1L]], as.name("<-")) && as.character(e[[2L]]) %in% keep) eval(e, oe)
mn <- rep(NA_integer_, 22L); mn[3] <- 2L; mx <- rep(NA_integer_, 22L); mx[4] <- 3L
for (g in c("abm_karst", "abm_alfak")) {
  lsr <- kn_qual_landscape(two_fit, "two_rule", g, min_cn = mn, max_cn = mx)
  xo <- list(fit = two_fit, rule = function(k) { k <- matrix(k, ncol = 22L); k[, 3] >= 2L & k[, 4] <= 3L })
  a <- oe$metrics(xo, g)
  b <- kn_q_existing(lsr, seed = 987654L, cor = TRUE)
  ok(identical(names(a), names(b)) && isTRUE(all.equal(a, b, tolerance = 0)), sprintf("kn_q_existing reproduces 10_landscape_metrics.R metrics() exactly (%s)", g))
}
ok(lsr$lo[3] == 2L && lsr$hi[4] == 3L && lsr$hi[1] == 8L, "bounds: geometry 1-8 intersected with the landscape's own rule")
ok(!lsr$viable(matrix(c(rep(2L, 21), 0L), 1L)) && lsr$viable(matrix(c(rep(2L, 21), 9L), 1L)) &&
   !kn_qual_landscape(two_fit, "x", "abm_karst")$viable(matrix(c(rep(2L, 21), 9L), 1L)),
   "viability: 0 copies lethal in both; 9 copies viable in ABM-alfak only")

# ---- 5. single isolated peak (spike at the founder on a plateau) ---------------------------------------
spike_fit <- function(K) ifelse(same_row(K, k0), 1, 0.5)
spike <- kn_qual_landscape(spike_fit, "spike", "abm_karst")
ex_s <- kn_q_existing(spike)
ok(ex_s$founder_local_peak && ex_s$one_step_sd == 0 && ex_s$one_step_q50 == -0.5 && ex_s$one_step_share_up == 0,
   "spike: founder is a strict local peak; all 44 effects -0.5")
kg <- k0; kg[1] <- 3L; kl <- k0; kl[1] <- 1L
rs <- kn_q_local_rug(spike, rbind(k0, kg, kl))
ok(near(rs, c(0, 0.5 / sqrt(44), 0.5 / sqrt(43))), "spike: local ruggedness 0 at the peak, 0.5/sqrt(n) at a neighbour (n = 44, or 43 at copy number 1)")
pk <- kn_q_peaks(spike, details = TRUE); dt <- attr(pk, "details")
d0 <- l1(dt$start, k0)
ok(all(dt$converged) && all(same_row(dt$end, k0) == (d0 <= 1)) && all(dt$steps == ifelse(d0 == 1, 1L, 0L)) &&
   all(dt$end[d0 > 1, ] == dt$start[d0 > 1, ]), "spike: starts within one step climb to the peak; all others stop where they start")
ok(pk[["peaks_distinct"]] == sum(!duplicated(apply(dt$end, 1L, paste, collapse = "."))) &&
   near(pk[["peak_sd_basin"]], stats::sd(ifelse(d0 <= 1, 1, 0.5))), "spike: distinct peaks and basin spread as expected")
# Kurtosis of the pooled one-step effects, recomputed from the same sample by a separate rule.
kn_q_set_seed(kn_q_key(spike, "effects")); pts <- kn_q_omega(200L, 16L, k0, lo8, hi8)
eff <- unlist(lapply(seq_len(nrow(pts)), function(i) {
  p <- pts[i, ]; nb <- rv_one_step(p); nb <- nb[rowSums(nb < 1L | nb > 8L) == 0L, , drop = FALSE]
  ifelse(same_row(nb, k0), 1, 0.5) - (if (all(p == 2L)) 1 else 0.5)
}))
es <- kn_q_effects(spike)
dd <- eff - mean(eff)
ok(es[["n"]] == length(eff) && near(es[["kurtosis"]], mean(dd^4) / mean(dd^2)^2 - 3, 1e-9) && es[["kurtosis"]] > 3,
   sprintf("spike: kurtosis of pooled effects matches the direct count (%.1f, heavy tails)", es[["kurtosis"]]))

# Cone with one peak at k* (L1 slope 0.01): every start climbs to k* in exactly |start - k*| steps.
ks <- k0; ks[2] <- 3L; ks[3] <- 1L
cone <- kn_qual_landscape(function(K) 1 - 0.01 * l1(K, ks), "cone", "abm_karst")
pc <- kn_q_peaks(cone, details = TRUE); dc <- attr(pc, "details")
ok(all(dc$converged) && all(same_row(dc$end, ks)) && all(dc$steps == l1(dc$start, ks)) && pc[["peaks_distinct"]] == 1 &&
   is.na(pc[["peak_sd"]]) && pc[["peak_sd_basin"]] == 0, "cone: one peak, steps = L1 distance to it, peak_sd NA (< 3 peaks), basin sd 0")

# ---- 6. adapters -------------------------------------------------------------------------------------------
parts <- function(K) list(fitness = two_fit(K), dominant = patch_of(K))
lp <- kn_qual_from_parts(parts, "two_parts", "abm_karst", gate = "softmax", J = 2L)
lq <- kn_qual_landscape(two_fit, "two_parts", "abm_karst", dom = patch_of, J = 2L, gate = "softmax")
ok(near(kn_q_agreement(lp), kn_q_agreement(lq), 0) && near(kn_q_patchiness(lp, 2L)[["v_between"]], kn_q_patchiness(lq, 2L)[["v_between"]], 0),
   "parts adapter: same values as the plain landscape object with the same id")

# ---- 7. rules of 9.8 on hand-made tables ---------------------------------------------------------------------
ctl <- c("G0.2", "G0.4", "G0.8", "G1.6")
cval <- (1:20) / 1000
thr <- stats::quantile(cval, 0.95, names = FALSE)
mk <- function(g, cd, vb2, vb4 = 0, sh = 0) data.frame(generator = g, condition_id = cd, vb_r2 = vb2, vb_r4 = vb4, vb_r8 = 0,
                                                       share_r2 = sh, share_r4 = sh, share_r8 = sh, stringsAsFactors = FALSE)
tq1 <- function(g) rbind(
  data.frame(generator = g, condition_id = rep(ctl, each = 5), vb_r2 = cval, vb_r4 = cval, vb_r8 = cval,
             share_r2 = (20:1) / 40, share_r4 = 0.5, share_r8 = 0.5, stringsAsFactors = FALSE),
  mk(g, "P2", c(rep(0.05, 7), thr, 0.001, 0.002), sh = 0.1),                  # 7 above, 1 equal to the threshold
  mk(g, "P2b", c(rep(0.05, 8), 0.001, 0.002)),                                # 8 above
  mk(g, "P4", 0, c(rep(0.05, 8), 0.001, 0.002), sh = 0.9),                   # 8 above at r = 4
  mk(g, "GLOB", rep(0.05, 10), rep(0.05, 10)))                                # shown beside
tq <- rbind(tq1("abm_karst"), tq1("abm_alfak"))
q1 <- kn_q_rule_q1(tq, ctl, c(P2 = 2L, P2b = 2L, P4 = 4L), beside = list(GLOB = c(2L, 4L, 8L)))
row1 <- function(g, cd, st = "V_B", r = NULL) { x <- q1[q1$generator == g & q1$condition_id == cd & q1$statistic == st, ]; if (!is.null(r)) x <- x[x$radius == r, ]; x }
v2 <- row1("abm_karst", "P2"); v2b <- row1("abm_karst", "P2b"); v4 <- row1("abm_karst", "P4"); s4 <- row1("abm_karst", "P4", "S")
ok(near(v2$threshold, thr) && near(thr, 0.01905) && v2b$n_above == 8 && v2b$rule_met && v4$rule_met,
   "Q1 (V_B): pooled 95th percentile of the four controls; 8 of 10 above meets the 80% rule")
ok(v2$n_above == 7 && near(v2$share_above, 0.7) && !v2$rule_met, "Q1: a value equal to the threshold is not above it (7 of 10, not met)")
ok(all(q1$deciding == (q1$statistic == "V_B")) && s4$rule_met && !s4$deciding && !s4$decides, "Q1: S reported with the same rule, not deciding")
ok(near(v2$max_control_p95, stats::quantile(cval[16:20], 0.95, names = FALSE)) &&
   grepl(sprintf("G0.2=%.4g", stats::quantile(cval[1:5], 0.95, names = FALSE)), v2$per_control_p95, fixed = TRUE) &&
   near(v2b$share_above_max_control, 0.8), "Q1: each control's own 95th percentile and the share above the largest are reported beside")
gl <- q1[q1$condition_id == "GLOB" & q1$statistic == "V_B", ]
ok(nrow(gl) == 6 && !any(gl$in_rule) && !any(gl$decides) && all(gl$rule_met == (gl$radius != 8L)),
   "Q1: rows shown beside (3 radii x 2 generators) carry in_rule = FALSE; rule outcome still reported (met at r = 2, 4)")
vd <- kn_q_rule_q1_verdict(q1)
ok(identical(vd$generator[vd$decides], "abm_karst") && vd$conditions[vd$decides] == 3 && vd$met[vd$decides] == 2 && !vd$q1_met[vd$decides],
   "Q1 verdict: decided on ABM-Karst over the rule conditions only (the beside rows, all met, do not count)")
ok(all(q1$decides == (q1$generator == "abm_karst" & q1$statistic == "V_B" & q1$in_rule)), "Q1: decides = ABM-Karst, V_B, in rule")
vd_ok <- kn_q_rule_q1_verdict(kn_q_rule_q1(tq, ctl, c(P2b = 2L, P4 = 4L), beside = list(P2 = 2L)))
ok(vd_ok$q1_met[vd_ok$decides], "Q1 verdict met when every rule condition meets it (a failing condition moved beside does not count)")
tq_miss <- tq[!(tq$generator == "abm_alfak" & tq$condition_id == "G1.6"), ]
w <- NULL
q1m <- withCallingHandlers(kn_q_rule_q1(tq_miss, ctl, c(P2b = 2L)), warning = function(m) { w <<- conditionMessage(m); invokeRestart("muffleWarning") })
mm <- q1m[q1m$generator == "abm_alfak", ]
ok(!is.null(w) && grepl("G1.6", w) && all(!mm$evaluable) && all(!mm$rule_met) && all(grepl("missing controls: G1.6", mm$note)) &&
   all(q1m$evaluable[q1m$generator == "abm_karst"]), "Q1: a control without rows makes that generator not evaluable, with a warning and a note")

tk <- data.frame(generator = "abm_karst", condition_id = c(rep(ctl, each = 3), rep("P", 4), rep("Q", 3), rep("R", 3)),
                 kurtosis = c(0, 0.1, -0.1, 0.2, 0.3, 0.1, -0.3, 0, 0.1, 0.5, 0.4, 0.6, 5, 4, 0.1, 9, 0.2, 0.3, 0.1, 0.1, 0.2, 10),
                 wavelength_span = c(rep(NA, 12), 8, 4, 2, 2, 8, 8, 8, 8, 8, 8))
q2 <- kn_q_rule_q2(tk, ctl, c("P", "Q", "R"))
ok(q2$n_subset[1] == 2 && near(q2$median_kurtosis[1], 4.5) && q2$rule_met[1] && near(q2$median_kurtosis[2], 0.2) && !q2$rule_met[2],
   "Q2: median kurtosis over landscapes with span >= 4, above every control median (G1.6 median 0.5)")
ok(near(q2$median_kurtosis[3], 0.2) && !q2$rule_met[3], "Q2: the median decides, not the mean (0.1, 0.2, 10: median 0.2 < 0.5, mean 3.4)")
q2m <- suppressWarnings(kn_q_rule_q2(tk[tk$condition_id != "G0.8", ], ctl, "P"))
ok(!q2m$evaluable && !q2m$rule_met && grepl("G0.8", q2m$note), "Q2: a missing control makes the rule not evaluable")

q3tab <- function(dh, de = c(0.1, 0.25, 0.1), seeds_e = 1:3, g = "abm_karst")
  data.frame(generator = g, condition_id = rep(c("H", "E"), each = 3), base_seed = c(1:3, seeds_e),
             peak_sd = c(de + dh, de), peaks_starts = 200L, peaks_converged = c(198L, rep(200L, 5)))
q3 <- kn_q_rule_q3(rbind(q3tab(c(0.2, -0.05, 0.3)), q3tab(c(0.2, -0.05, 0.3), g = "abm_alfak")), "H", "E")
k3 <- q3[q3$generator == "abm_karst", ]
ok(k3$rule_met && k3$decides && !q3$decides[q3$generator == "abm_alfak"] && near(k3$median_paired_diff, 0.2) && k3$paired_larger == 2 &&
   k3$paired_n == 3, "Q3: median of the paired differences (0.2, -0.05, 0.3) > 0; decided on ABM-Karst")
ok(k3$landscapes_unconverged == 1 && k3$starts_unconverged == 2, "Q3: landscapes and starts that did not reach a peak are reported")
ok(!kn_q_rule_q3(q3tab(c(-0.1, -0.1, 0.5)), "H", "E")$rule_met, "Q3: the median of the differences decides, not the mean (-0.1, -0.1, 0.5)")
ok(!kn_q_rule_q3(q3tab(c(0, 0, 0.1)), "H", "E")$rule_met, "Q3: a median difference of exactly 0 is not met (strictly > 0)")
ok(!kn_q_rule_q3(q3tab(c(0.1, 0.2, 0.3), de = c(0.1, NA, 0.1)), "H", "E")$evaluable, "Q3: a missing peak_sd makes the rule not evaluable")
ok(!kn_q_rule_q3(q3tab(c(0.1, 0.2, 0.3), seeds_e = c(1, 2, 4)), "H", "E")$evaluable, "Q3: base landscapes that do not pair make the rule not evaluable")

pop <- data.frame(condition_id = rep(c("X", "Y"), each = 4), generator = "abm_karst", landscape_id = paste0("L", 1:8),
                  informative = c(TRUE, TRUE, FALSE, FALSE, TRUE, FALSE, FALSE, FALSE), patches_crossed = c(2, 1, 1, NA, 3, 2, 1, 1))
q4 <- kn_q_rule_q4(pop)
ok(identical(q4$label, c("informative", "selection-poor")) && near(q4$share, c(0.5, 0.25)), "Q4: half of the base landscapes informative is enough; fewer is selection-poor")
q4g <- kn_q_rule_q4(rbind(pop, transform(pop, generator = "abm_alfak", informative = TRUE)))
ok(nrow(q4g) == 4 && all(q4g$label[q4g$generator == "abm_alfak"] == "informative"), "Q4: per generator")
q5 <- kn_q_rule_q5(pop)
ok(near(q5$share, c(1 / 3, 0.5)) && q5$n_evaluable[1] == 3, "Q5: share crossing >= 2 patches over evaluable populations")
ok(identical(kn_q_rule_q5(transform(pop, patches_crossed = c(1, 1, 1, 1, 1, 1, 1, 2)))$label, c("mixed between data sets", "mixed within data sets")),
   "Q5: label below 20%")
pop5 <- data.frame(condition_id = "Z", generator = "abm_karst", landscape_id = paste0("M", 1:5), informative = TRUE, patches_crossed = c(2, 1, 1, 1, 1))
ok(identical(kn_q_rule_q5(pop5)$label, "mixed within data sets"), "Q5: exactly 20% is not below 20%")

cat(sprintf("\n%d failure(s); %.0f s\n", fails, proc.time()[["elapsed"]] - started))
quit(status = if (fails) 1L else 0L)
