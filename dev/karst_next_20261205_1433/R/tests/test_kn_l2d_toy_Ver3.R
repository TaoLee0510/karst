# Test for R/kn_l2d_toy_Ver3.R (L2D_TOY_v1, step 2.3, fix round L2D_2.3_fix2: the noise rule of note r3). Ver1 and Ver2 test files stay.
# Synthetic fixtures only for everything but the last block: the fixture information is a typed copy of the five class rows that note
# r3 prints in B1.5 (class-level quantiles, no data set). The last block reads the real class file once, through the split guard,
# to check that the code fits it (T14, T15, the stops). One R process, no parallel workers.
#
# Which tests of B3.4 run here and which need the real tables:
#   T1 T2 T3 T4 T5 T6 T7 T8 T10(generator) T12 T13 T14 T15   run here on the fixture AND again by `--run` on the real information
#                                                            (function l2d_prerun_checks; results in l2d_toy_checks_prerun.txt).
#   T9 T10(table) T11                                         need the replicate tables: run here on a small fixture run, and by
#                                                            `--rule` on the real tables (written into l2d_toy_checks.txt).
# Run: Rscript R/tests/test_kn_l2d_toy_Ver3.R
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
Sys.setenv(KN_STUDY = study)
source(file.path(study, "R", "kn_l2d_toy_Ver3.R"))
l2d_set_study(study)
real_sha <- L2D$info_sha256            # the sha256 of B1.5; in-process tests on fixtures replace it and put it back

fails <- 0L
ok <- function(cond, msg) { cat(if (isTRUE(cond)) "PASS " else "FAIL ", msg, "\n", sep = ""); if (!isTRUE(cond)) fails <<- fails + 1L }
stop_msg <- function(expr) tryCatch({ expr; NA_character_ }, l2d_stop = function(e) conditionMessage(e))
t_start <- proc.time()[["elapsed"]]

# ---- the fixture information: the five rows of B1.5 (r3) --------------------------------------------------------------------
fxc <- data.frame(state_class = c("major", "major", "major", "non_major", "non_major"), info_class = c("2-4", "5-19", "20+", "2-4", "5-19"),
                  share = c(0.088419159425, 0.201560716278, 0.32182037282, 0.321673032636, 0.066526718842),
                  lambda_q05 = c(54.560075, 106.78494, 547.67546, 19.436155, 67.801722), lambda_q25 = c(86.768027, 279.91916, 2986.1847, 63.350457, 158.33376),
                  lambda_q50 = c(190.26894, 765.5681, 9129.5428, 139.61727, 497.55044), lambda_q75 = c(553.98549, 2990.9678, 27179.641, 471.20516, 1231.111),
                  lambda_q95 = c(4236.6239, 12132.664, 212032.76, 3534.6513, 7589.5447), stringsAsFactors = FALSE)
ok(length(l2d_info_validate(fxc)) == 0L, "info: the fixture passes the stops of B1.5")
info <- l2d_info_from_classes(fxc[c(4, 2, 5, 1, 3), ])
ok(identical(info$tab$info_class, c("2-4", "5-19", "20+", "2-4", "5-19")) && identical(info$tab$state_class, c(rep("major", 3L), rep("non_major", 2L))), "info: rows put in the order of B1.5 whatever their order in the file")
ok(max(abs(round(info$p_non_major, 6) - c(0.828628, 0.171372))) < 5e-7 && max(abs(round(info$p_major, 6) - c(0.144523, 0.329455, 0.526022))) < 5e-7, "info: class probabilities equal the check values of B1.5 to 6 decimals")
ok(abs(sum(info$p_major) - 1) < 1e-12 && abs(sum(info$p_non_major) - 1) < 1e-12 && all(diff(info$cut_major) > 0), "info: probabilities sum to 1")
bad1 <- fxc; names(bad1)[3L] <- "weight"; ok(length(l2d_info_validate(bad1)) > 0L, "stop: a column name is not one of the eight")
ok(length(l2d_info_validate(cbind(fxc, extra = 1))) > 0L, "stop: a ninth column")
ok(length(l2d_info_validate(fxc[1:4, ])) > 0L && length(l2d_info_validate(rbind(fxc, fxc[1, ]))) > 0L, "stop: not five rows")
bad2 <- fxc; bad2$info_class[1L] <- "20+"; ok(length(l2d_info_validate(bad2)) > 0L, "stop: the (state_class, info_class) pairs are not the five of B1.5")
bad3 <- fxc; bad3$lambda_q50[2L] <- bad3$lambda_q25[2L]; ok(length(l2d_info_validate(bad3)) > 0L, "stop: quantiles not strictly increasing")
bad4 <- fxc; bad4$lambda_q05[3L] <- 0; ok(length(l2d_info_validate(bad4)) > 0L, "stop: a quantile not above 0")
bad5 <- fxc; bad5$lambda_q95[1L] <- NA; ok(length(l2d_info_validate(bad5)) > 0L, "stop: a quantile not finite")
bad6 <- fxc; bad6$share[1L] <- 0.3; ok(length(l2d_info_validate(bad6)) > 0L, "stop: shares do not sum to 1")
bad7 <- fxc; bad7$share[1L] <- 1.2; bad7$share[2L] <- -0.2; ok(length(l2d_info_validate(bad7)) > 0L, "stop: a share outside (0, 1)")
# the quantile function against an independent implementation (approx on log lambda, flat outside the knots)
set.seed(3L); uu <- runif(2000L); worst <- 0
for (i in 1:5) { q <- info$Q[i, ]; got <- l2d_lambda(matrix(q, 2000L, 5L, byrow = TRUE), uu); ex <- exp(approx(L2D$knots, log(q), xout = uu, rule = 2)$y); worst <- max(worst, max(abs(got / ex - 1))) }
ok(worst < 1e-12, sprintf("quantile function equals approx() on log lambda with flat tails (max relative deviation %.2g)", worst))
ok(identical(l2d_info_class(c(0.1, 0.9), c(FALSE, FALSE), info), c(4L, 5L)) && identical(l2d_info_class(c(0.1, 0.3, 0.9), c(TRUE, TRUE, TRUE), info), c(1L, 2L, 3L)), "class rows: non-major sides use rows 4 and 5, majors rows 1 to 3")

# ---- T1 to T8, T10 (generator), T12, T13 ------------------------------------------------------------------------------------
t0 <- proc.time()[["elapsed"]]
ck <- l2d_prerun_checks(info, n_small = 200L)
for (i in seq_len(nrow(ck))) ok(ck$pass[i], paste(ck$id[i], "-", ck$detail[i]))
cat(sprintf("prerun checks: %.0f s\n", proc.time()[["elapsed"]] - t0))

# negative controls: the checks can fail
sp <- l2d_spec("U0", rep(0, 22L), rep(FALSE, 44L), c(TRUE, rep(FALSE, 43L)), c(0.03, rep(NA, 43L)), c(1e-3, rep(NA, 43L)), L = 1e-12)
p_wrong <- l2d_predict(sp, log(c(0.0144, 0.0098, 0.02)))
Vg <- 0.0144^2 + 0.0098^2; kap <- (0.0098^2 - 0.0144^2) / Vg; lam <- Vg / (Vg + 0.01^2 + 1e-3)
ok(abs(p_wrong$pred[2L] - kap * lam * 0.03) > 1e-10, "negative control of T4: with sigma_e changed the closed form no longer matches")

# ---- seeds, draws, geometry --------------------------------------------------------------------------------------------------
cells <- l2d_cells()
ok(nrow(cells) == 58L && sum(cells$n_rep) == 111000L, "cells: 58 cells, 111,000 replicates (B3.1)")
ok(all(table(cells$role) == c(primary = 20L, secondary_forced = 8L, secondary_m0 = 20L, secondary_sparse = 10L)[names(table(cells$role))]), "cells: roles 20 / 8 / 20 / 10")
ok(sum(cells$role == "primary" & cells$vset == "v1") == 10L && all(grepl("^[A-Za-z0-9_]+\\|(main|sparse)\\|m[01]\\|v[13]$", cells$cell_id)), "cells: ids of the form regime|pat|mset|vset")
ok(abs(l2d_q_mm() - 0.156927) < 1e-6, "q_mm = 10927/69631 = 0.156927")
ok(max(abs(l2d_class_probs("main") - c(0.110952, 0.086348, 0.100958, 0.701743))) < 1e-6 && max(abs(l2d_class_probs("sparse") - c(0.042949, 0.111314, 0.143994, 0.701743))) < 1e-6,
   "class probabilities as the table of B1.4")
ok(abs(L2D$sqrtV[["v1"]] - 0.017418) < 1e-6 && abs(L2D$sqrtV[["v3"]] - 0.052255) < 1e-6, "sqrt(V): v1 = 0.017418, v3 = 0.052255")
cell <- cells[cells$cell_id == "R4_R3_s20|main|m1|v1", ]
g1 <- l2d_gen(cell, 7L, info); g2 <- l2d_gen(cell, 7L, info); g3 <- l2d_gen(cell, 8L, info)
ok(identical(g1$y, g2$y) && !identical(g1$y, g3$y), "a replicate is reproducible from its key and differs from the next")
ok(g1$seed == l2d_seed("L2D_TOY_v1|R4_R3_s20|main|m1|v1|rep=7"), "the seed is the seed of the key")
# the stream is used in full: a cell that does not use a draw does not change the other draws (the same truth z in m0 and m1 cells)
cm0 <- cells[cells$cell_id == "R3|main|m0|v1", ]; cm1 <- cells[cells$cell_id == "R3|main|m1|v1", ]
a0 <- l2d_gen(cm0, 3L, info); a1 <- l2d_gen(cm1, 3L, info)
ok(all(a0$maj == FALSE) && all(a0$x == 0), "m0: no major side, every offset 0")
set.seed(5L)
# the truth of two cells with the same key part would be equal; the key contains the cell id, so truths differ between cells but
# the draw order is fixed: rebuild the first draws by hand and compare with the truth of a dosage-only cell
cr1 <- cells[cells$cell_id == "R1|main|m1|v1", ]; gg <- l2d_gen(cr1, 4L, info)
l2d_set_seed(l2d_seed("L2D_TOY_v1|R1|main|m1|v1|rep=4")); z <- rnorm(88L)
ok(max(abs(gg$t[seq(1L, 43L, 2L)] - L2D$sqrtV[["v1"]] * z[1:22])) < 1e-12 && max(abs(gg$t[seq(2L, 44L, 2L)] + L2D$sqrtV[["v1"]] * z[1:22])) < 1e-12,
   "R1 truth: gain = sigma z_a, loss = -sigma z_a with the first 22 normals (B1.3, B1.7)")
cr2 <- cells[cells$cell_id == "R2|main|m1|v1", ]; g2b <- l2d_gen(cr2, 4L, info); l2d_set_seed(l2d_seed("L2D_TOY_v1|R2|main|m1|v1|rep=4")); z <- rnorm(88L)
ok(max(abs(g2b$t[seq(1L, 43L, 2L)] - L2D$sqrtV[["v1"]] * z[23:44])) < 1e-12 && max(abs(g2b$t[seq(1L, 43L, 2L)] - g2b$t[seq(2L, 44L, 2L)])) < 1e-12, "R2 truth: both sides = sigma z_q (coupling +1)")
cr3 <- cells[cells$cell_id == "R3|main|m1|v1", ]; g3b <- l2d_gen(cr3, 4L, info); l2d_set_seed(l2d_seed("L2D_TOY_v1|R3|main|m1|v1|rep=4")); z <- rnorm(88L)
ok(max(abs(g3b$t[seq(1L, 43L, 2L)] - L2D$sqrtV[["v1"]] * z[45:66])) < 1e-12 && max(abs(g3b$t[seq(2L, 44L, 2L)] - L2D$sqrtV[["v1"]] * z[67:88])) < 1e-12, "R3 truth: independent sides from z_g and z_l")
cr6 <- cells[cells$cell_id == "R6_n3|main|m1|v1", ]; g6 <- l2d_gen(cr6, 4L, info); cr5 <- cells[cells$cell_id == "R5|main|m1|v1", ]
l2d_set_seed(l2d_seed("L2D_TOY_v1|R6_n3|main|m1|v1|rep=4")); z <- rnorm(88L); sd5 <- l2d_truth_sd("mixture", L2D$sqrtV[["v1"]]^2)
tg <- sd5[["a"]] * z[1:22] + sd5[["r"]] * z[45:66] + 0.015
ok(max(abs(g6$t[seq(1L, 43L, 2L)] - tg)) < 1e-12, "R6 truth: mixture plus the net shift on a gain side")
ok(abs(sd5[["a"]]^2 / L2D$sqrtV[["v1"]]^2 - 0.531) < 1e-12, "mixture: dosage share 0.531")
# R4: the event step lands on the chosen side
g4 <- l2d_gen(cells[cells$cell_id == "R4_R1_s20|main|m1|v1", ], 9L, info)
l2d_set_seed(l2d_seed("L2D_TOY_v1|R4_R1_s20|main|m1|v1|rep=9")); z <- rnorm(88L); u <- runif(22L); ev <- runif(2L)
cs <- floor(22 * ev[1L]) + 1L; es <- 2L * (cs - 1L) + (if (ev[2L] < 0.5) 1L else 2L)
base <- numeric(44L); base[seq(1L, 43L, 2L)] <- L2D$sqrtV[["v1"]] * z[1:22]; base[seq(2L, 44L, 2L)] <- -L2D$sqrtV[["v1"]] * z[1:22]
ok(abs((g4$t - base)[es] - log(2)) < 1e-12 && sum(abs(g4$t - base) > 1e-12) == 1L && g4$estar == es, "R4: the step log m is added to one side only")
# noise: class by ua, level by uq, y - t = e / sqrt(J) (B1.5 r3, B1.7 steps 6 to 8)
l2d_set_seed(l2d_seed("L2D_TOY_v1|R3|main|m1|v1|rep=4")); z <- rnorm(88L); u <- runif(22L); ev <- runif(2L); v <- runif(22L); w <- runif(22L); ua <- runif(44L); uq <- runif(44L); e <- rnorm(44L)
rowi <- ifelse(g3b$maj, ifelse(ua < info$p_major[1L], 1L, ifelse(ua < info$p_major[1L] + info$p_major[2L], 2L, 3L)), ifelse(ua < info$p_non_major[1L], 4L, 5L))
J <- vapply(seq_len(44L), function(j) exp(approx(L2D$knots, log(info$Q[rowi[j], ]), xout = uq[j], rule = 2)$y), 0)
ok(identical(g3b$ridx, rowi) && max(abs(g3b$J / J - 1)) < 1e-12 && max(abs((g3b$y - g3b$t)[g3b$inf] - (e / sqrt(J))[g3b$inf])) < 1e-12, "noise: class of each side, J = lambda and eps = e / sqrt(J) as in B1.5 and B1.7 (steps 6 to 8)")
mm <- NULL; for (r in 1:200) { gg <- l2d_gen(cr3, r, info); if (any(gg$maj)) { mm <- gg; break } }
ok(!is.null(mm) && all(mm$ridx[mm$maj] %in% 1:3) && all(mm$ridx[!mm$maj] %in% 4:5) && all(mm$inf[mm$maj]), "a major side draws from the three major rows, every other side from the two non-major rows")
ok(all(g3b$J >= min(info$Q[, 1L])) && all(g3b$J <= max(info$Q[, 5L])), "J lies between the 5% point of the lowest row and the 95% point of the highest row")
ok(!is.null(mm) && all(mm$x[unique(.CHR[mm$maj])] %in% c(-0.5, 0.5)), "the offset of a chromosome with a major side is +-1/2")

# ---- one fit: gradient-free fit agrees with a dense re-computation; zero-observation replicates ---------------------------------
gg <- l2d_gen(cr5, 12L, info); spx <- l2d_spec("U0", gg$x, gg$maj, gg$inf, gg$y, gg$tau2); ft <- l2d_fit(spx)
Zb <- matrix(0, 44L, 22L); Zq <- matrix(0, 44L, 22L); for (c in 1:22) { Zb[2L * c - 1L, c] <- 1; Zb[2L * c, c] <- -1; Zq[2L * c - 1L, c] <- 1 + 2 * gg$x[c]; Zq[2L * c, c] <- 1 - 2 * gg$x[c] }
h <- as.numeric(!gg$maj); I <- which(gg$inf); th <- ft$th
Cd <- L2D$L * outer(h[I], h[I]) + exp(2 * th[1L]) * Zb[I, , drop = FALSE] %*% t(Zb[I, , drop = FALSE]) + exp(2 * th[2L]) * Zq[I, , drop = FALSE] %*% t(Zq[I, , drop = FALSE]) + diag(exp(2 * th[3L]) + gg$tau2[I], length(I))
Kd <- L2D$L * outer(h, h[I]) + exp(2 * th[1L]) * Zb %*% t(Zb[I, , drop = FALSE]) + exp(2 * th[2L]) * Zq %*% t(Zq[I, , drop = FALSE]); Kd[cbind(I, seq_along(I))] <- Kd[cbind(I, seq_along(I))] + exp(2 * th[3L])
ok(max(abs(drop(Kd %*% solve(Cd, gg$y[I])) - ft$pred)) < 1e-10, "U0 prediction equals the dense covariance form (B1.6)")
vd <- L2D$L * h + rowSums(exp(2 * th[1L]) * Zb^2) + rowSums(exp(2 * th[2L]) * Zq^2) + exp(2 * th[3L]) - rowSums((Kd %*% solve(Cd)) * Kd)
ok(max(abs(vd - ft$v)) < 1e-10, "U0 variance equals the dense form")
ob <- l2d_objective(spx); ldt <- as.numeric(determinant(Cd, logarithm = TRUE)$modulus)
ok(abs(ob(th) - (0.5 * ldt + 0.5 * sum(gg$y[I] * solve(Cd, gg$y[I])) + sum((th - log(0.01))^2) / (2 * 1.5^2))) < 1e-9, "objective of B1.6 (0.5 log det C + 0.5 y'C^-1 y + prior of the log scales)")
ok(ft$convergence == 0L, "the standard start converges on this replicate")
e0 <- l2d_spec("U0", rep(0, 22L), rep(FALSE, 44L), rep(FALSE, 44L), rep(NA_real_, 44L), rep(NA_real_, 44L)); f0 <- l2d_fit(e0)
ok(all(f0$pred == 0) && all(abs(f0$th - log(0.01)) < 1e-15) && f0$convergence == 0L && f0$objective == 0, "no observation: scales stay at their prior means, prediction 0")
# U2 mean of the log scale and bounds (B1.6)
b2 <- l2d_form_bounds("U2"); ok(abs(b2$mu[1L] - log(0.01 * sqrt(2))) < 1e-15 && abs(b2$lower[1L] - log(1e-4 * sqrt(2))) < 1e-15 && abs(b2$upper[1L] - log(0.5 * sqrt(2))) < 1e-15, "U2: sigma_u prior mean and bounds scaled by sqrt 2")
# N0 net column is 0 at a major side
spn <- l2d_spec("N0", gg$x, gg$maj, gg$inf, gg$y, gg$tau2); ok(all(spn$nv[gg$maj] == 0) && all(abs(spn$nv[!gg$maj]) == 1), "N0: net column +1/-1 and 0 at a major side")
# ORC is exact for the true covariance: in a noise-free case (huge J) it returns the truth at informed sides of an R3 replicate
# a small run for the tables ---------------------------------------------------------------------------------------------------
t0 <- proc.time()[["elapsed"]]
cells_s <- cells; cells_s$n_rep <- 12L
parts <- lapply(seq_len(nrow(cells_s)), function(i) l2d_run_cell(cells_s[i, , drop = FALSE], info))
rt <- do.call(rbind, parts); cat(sprintf("small run of all 58 cells (12 replicates each): %.0f s, %d rows\n", proc.time()[["elapsed"]] - t0, nrow(rt)))
ok(nrow(rt) == 58L * 12L * 6L && all(names(rt)[-(1:4)] == L2D_COLS), "replicate table: 58 cells x 12 replicates x 6 predictors, columns as B1.9")
ok(all(rt$convergence[rt$predictor %in% L2D$forms] %in% c(0, 1, 2, 3, 4, 5, 6)), "convergence codes recorded for every fit; no replicate dropped")
ok(all(is.na(rt$objective[rt$predictor %in% c("LVL", "ORC")])) && all(is.na(rt$net_hat[rt$predictor != "N0"])) && all(is.na(rt$kappa_hat[rt$predictor != "U0"])), "NA pattern of B1.9")
ok(all(is.na(rt$alt_better[rt$predictor != "U0"])) && all(!is.na(rt$alt_better[rt$predictor == "U0"])), "alt_better: U0 only, replicates 1 to 200")
ok(all(is.na(rt$ls_2[rt$predictor %in% c("U1", "U2", "LVL", "ORC")])) && all(!is.na(rt$ls_2[rt$predictor %in% c("U0", "N0")])), "ls_2 only for U0 and N0")
ok(all(rt$n_opp_other[!grepl("^R4", rt$cell_id)] == 0) && all(rt$n_event_opp[!grepl("^R4", rt$cell_id)] == 0), "event classes empty outside R4 cells")
ok(all(rt$n_event_opp[grepl("^R4f", rt$cell_id) & rt$predictor == "U0"] == 1), "R4f: one event_opp side in every replicate")
# informed counts per replicate agree between predictors
ok(all(tapply(rt$n_inf, paste(rt$cell_id, rt$rep), function(v) length(unique(v))) == 1L), "the classes of sides are the same for the six predictors of a replicate")
# rule on the small run
t0 <- proc.time()[["elapsed"]]
rl <- l2d_rule(rt, n_boot = 100L); cat(sprintf("rule on the small run (100 bootstrap draws): %.0f s\n", proc.time()[["elapsed"]] - t0))
ok(nrow(rl$summary) == 58L * 6L * 7L, "summary: 58 cells x 6 predictors x 7 classes")
ok(identical(names(rl$summary), c("cell_id", "predictor", "class", "n_rep", "n_sides", "rmse", "mean_err", "cover95", "ratio_U0", "lo", "hi", "ratio_LVL", "ratio_ORC",
                                  "lo_ORC", "hi_ORC", "median_rep_ratio", "n_rep_ratio", "share_nonconv", "share_alt_better", "median_kappa_hat", "m2_toy")), "summary: columns as B1.9")
u0 <- rl$summary[rl$summary$predictor == "U0" & is.finite(rl$summary$ratio_U0), ]; ok(all(u0$ratio_U0 == 1) && all(u0$lo == 1) && all(u0$hi == 1), "ratio of U0 to itself is 1 with interval [1, 1]")
s1 <- rl$summary[rl$summary$cell_id == "R5|main|m1|v1" & rl$summary$predictor == "U1" & rl$summary$class == "opp", ]
# direct recomputation of one ratio from the table
x1 <- rt[rt$cell_id == "R5|main|m1|v1" & rt$predictor == "U1", ]; x0 <- rt[rt$cell_id == "R5|main|m1|v1" & rt$predictor == "U0", ]
ok(abs(s1$ratio_U0 - sqrt(sum(x1$sse_opp) / sum(x1$n_opp)) / sqrt(sum(x0$sse_opp) / sum(x0$n_opp))) < 1e-12 || s1$n_sides == 0, "ratio recomputed from the table (class opp, U1, R5 v1)")
ok(mean(is.finite(rl$summary$lo[is.finite(rl$summary$ratio_U0)])) > 0.9, "intervals present for the classes that have sides")
# the bootstrap uses the cell's own seeded stream: the same table gives the same interval
rl2 <- l2d_rule(rt[rt$cell_id %in% c("R5|main|m1|v1", "R3|main|m1|v1"), ], n_boot = 100L)
a <- rl$summary[rl$summary$cell_id == "R5|main|m1|v1", c("lo", "hi")]; b <- rl2$summary[rl2$summary$cell_id == "R5|main|m1|v1", c("lo", "hi")]
rownames(a) <- NULL; rownames(b) <- NULL
ok(isTRUE(all.equal(a, b)), "the bootstrap interval of a cell does not depend on the other cells in the table")
ok(nrow(rl$precondition) >= 4L && all(c("vset", "set", "m2_toy", "m4_toy", "p1", "p2", "representative") %in% names(rl$precondition)), "precondition table: columns of B1.9")
cl <- rl$clauses
ok(all(c("reading", "in_force", "vset", "form", "clause", "cell_id", "class", "ratio", "lo", "hi", "threshold", "pass", "attainable") %in% names(cl)), "clauses: columns of B1.9 and in_force")
ok(setequal(unique(cl$reading), L2D$readings) && all(cl$in_force[cl$reading == "opp"] == 1L) && all(cl$in_force[cl$reading != "opp"] == 0L), "clauses: four readings, in_force = 1 for opp only")
ok(all(cl$class[cl$reading == "opp" & cl$clause == "1"] == "opp") && all(cl$class[cl$reading == "plan" & cl$clause == "1"] == "uninf"), "clause 1 class: opp in the reading opp, uninf in the reading plan")
ok(all(cl$form[cl$clause == "1"] %in% c("U1", "U2")), "clause 1 does not bind N0")
ok(all(grepl("^R4f|^R3", cl$cell_id[cl$reading %in% c("forced", "forced_opp") & cl$clause %in% c("1", "1_oppother")])) && all(cl$threshold[cl$clause == "1_oppother"] == 1.02) && all(cl$reading[cl$clause == "1_oppother"] == "forced_opp"), "forced readings: R3 and R4f cells; opp_other row only in forced_opp")
ok(setequal(unique(cl$clause), c("1", "1_oppother", "2", "3", "4a", "4b", "4b_added", "verdict")), "clause ids")
n4a <- cl[cl$reading == "opp" & cl$vset == "v1" & cl$clause == "4a", ]; ok(nrow(n4a) == 8L * 3L && all(n4a$form == "N0"), "clause 4a: 8 cells x 3 classes, N0")
ok(nrow(cl[cl$reading == "opp" & cl$vset == "v1" & cl$clause == "3", ]) == 3L * 10L, "clause 3: 10 cells x 3 forms")
vw <- cl[cl$clause == "verdict", ]; ok(all(vw$verdict %in% c("passes", "fails", "fails; U0 stays", "clause 1 not attainable", "toy not representative")) && nrow(vw) == 4L * 3L * 3L, "verdict rows: reading x form x (v1, v3, all)")
ok(all(vw$verdict[vw$form == "N0"] %in% c("passes", "fails")), "N0 words: passes or fails")
# verdict logic on constructed cases (B2.5)
mk_cl <- function(c1pass, c1att, c23pass, repr) {
  prec <- data.frame(vset = c("v1", "v3"), set = "primary", m2_toy = -0.7, m4_toy = 0.97, p1 = 1L, p2 = 1L, representative = repr, stringsAsFactors = FALSE)
  summ <- rl$summary
  summ$hi[summ$class %in% c("opp", "uninf")] <- if (c1pass) 0.8 else 0.95
  summ$hi[summ$class == "inf"] <- if (c23pass) 1.0 else 1.05; summ$hi[summ$cell_id %in% c("R5|main|m1|v1", "R5|main|m1|v3") & summ$class %in% c("opp", "uninf")] <- if (c23pass) 1.0 else 1.05
  summ$hi_ORC <- if (c1att) 0.8 else 0.95
  l2d_clauses(summ, prec, cells)
}
w1 <- function(x) x$verdict[x$clause == "verdict" & x$reading == "opp" & x$form == "U1" & x$vset == "all"]
x <- mk_cl(FALSE, FALSE, TRUE, c(1L, 1L)); ok(w1(x) == "fails; U0 stays" || w1(x) == "clause 1 not attainable", "verdict: clause 1 fails, ORC reaches it or not")
x <- mk_cl(TRUE, TRUE, TRUE, c(0L, 0L)); ok(w1(x) == "toy not representative", "verdict: no representative configuration")
x <- mk_cl(TRUE, TRUE, FALSE, c(1L, 1L)); ok(w1(x) == "fails; U0 stays", "verdict: clause 2 or 3 fails in a representative configuration")
x <- mk_cl(TRUE, TRUE, TRUE, c(1L, 1L)); ok(w1(x) == "passes", "verdict: all clauses pass")
x <- mk_cl(FALSE, FALSE, TRUE, c(1L, 1L)); ok(w1(x) == "clause 1 not attainable", "verdict: clause 1 fails only where ORC itself cannot meet it")
x <- mk_cl(FALSE, TRUE, TRUE, c(1L, 1L)); ok(w1(x) == "fails; U0 stays", "verdict: clause 1 fails where it was attainable")
ck9 <- l2d_chk_T9(rl$summary); cat("T9 on the small run (value only, 12 replicates cannot bear the margin): ", ck9$detail, "\n", sep = "")
ok(is.finite(as.numeric(sub(".* = ([0-9.]+) at .*", "\\1", ck9$detail))), "T9: function runs on the table")
ck10 <- l2d_chk_T10_tab(rt); ok(ck10$pass, paste("T10 (table) -", ck10$detail))
ck11 <- l2d_chk_T11(list(rep = rt, summary = rl$summary, precondition = rl$precondition, clauses = rl$clauses, cells = cells)); ok(ck11$pass, paste("T11 -", ck11$detail))
bad <- rt; bad$split <- "development"; ok(!l2d_chk_T11(list(rep = bad))$pass, "T11 negative control: a split column is found")
bad <- rt; bad$cell_id[1L] <- "/Users/someone/x"; ok(!l2d_chk_T11(list(rep = bad))$pass, "T11 negative control: an absolute path is found")
# T9 on a larger sample of the dosage and independent cells (v1): the margin is tested with 600 replicates
t0 <- proc.time()[["elapsed"]]
big_ids <- c("R1|main|m1|v1", "R3|main|m1|v1", "R5|main|m1|v1")
bg <- do.call(rbind, lapply(big_ids, function(id) l2d_run_cell(transform(cells[cells$cell_id == id, ], n_rep = 600L), info)))
rb <- l2d_rule(bg, n_boot = 100L)
w <- 1e9; for (id in big_ids) for (k in c("uninf", "inf")) for (f in L2D$forms) { s <- rb$summary; w <- min(w, s$rmse[s$cell_id == id & s$predictor == f & s$class == k] / s$rmse[s$cell_id == id & s$predictor == "ORC" & s$class == k]) }
ok(w >= 0.985, sprintf("T9 on 600 replicates of R1, R3, R5 (v1): smallest error(form)/error(ORC) = %.4f", w)); cat(sprintf("T9 sample: %.0f s\n", proc.time()[["elapsed"]] - t0))

# ---- the guard and the static check -------------------------------------------------------------------------------------------
source(file.path(study, "R", "kn_split_guard_check.R"))
r <- kn_split_guard_static_check(file.path(study, "R", "kn_l2d_toy_Ver3.R"))
ok(r$scanned == 1L && length(r$unguarded) == 0L, sprintf("static split-guard check: script scanned, reads populations or data sets: %s, calls the guard: %s", r$readers == 1L, r$guarded == 1L))
ok(grepl("kn_split_guard_start\\(", paste(readLines(file.path(study, "R", "kn_l2d_toy_Ver3.R")), collapse = "\n")), "the script calls kn_split_guard_start(")
invisible(l2d_guard_start())
ok(kn_split_guard_active(), "the guard is active after the start")
# information read through the guard: a table with a split column keeps development rows only
tmpd <- file.path(study, "results_local", "l2d_toy", "dev_scratch"); dir.create(tmpd, recursive = TRUE, showWarnings = FALSE)
ft <- cbind(fxc, split = c("development", "sealed", "development", "sealed", "development"), stringsAsFactors = FALSE)
f1 <- file.path(tmpd, "fixture_info_split.tsv"); utils::write.table(ft, f1, sep = "\t", quote = FALSE, row.names = FALSE)
rd <- l2d_read_info_table(file.path("results_local", "l2d_toy", "dev_scratch", "fixture_info_split.tsv"))
ok(nrow(rd) == 3L && isTRUE(attr(rd, "split_used")) && all(rd$split == "development"), "information read: with a split column only development rows (kn_dev_rows)")
f2 <- file.path(tmpd, "fixture_info_nosplit.tsv"); utils::write.table(fxc, f2, sep = "\t", quote = FALSE, row.names = FALSE)
rd2 <- l2d_read_info_table(file.path("results_local", "l2d_toy", "dev_scratch", "fixture_info_nosplit.tsv"))
ok(nrow(rd2) == 5L && !isTRUE(attr(rd2, "split_used")) && length(l2d_info_validate(rd2)) == 0L, "information read: without a split column all rows; the read table passes the stops")
unlink(c(f1, f2))
# protocol constants round trip
js <- file.path(tmpd, "fixture_constants.json"); writeLines(as.character(.json(list(constants = l2d_constants()))), js)
pj <- jsonlite::fromJSON(js, simplifyVector = FALSE); ok(identical(.canon(pj$constants), .canon(l2d_constants())), "protocol: constants written to json and read back are equal")
txt <- readLines(js, warn = FALSE); ok(!any(grepl("/Users/|/home/|/share/", txt)), "protocol json holds no absolute path")
ok(isTRUE(pj$constants$ruling_20261218$reading_in_force == "opp") && grepl("reading opp", pj$constants$ruling_20261218$text), "protocol json carries Tao's ruling")
ok(pj$constants$note_sha256 == "e7c8b10487d699cbdcbce93adb921751a44ca821b2cc8d1124c1812769076d80" && grepl("D2d_FORM_r3", pj$constants$note), "protocol json records r3 and its sha256")
ok(identical(unlist(pj$constants$seeds$draw_order), c("rnorm(88)", "runif(22)", "runif(2)", "runif(22)", "runif(22)", "runif(44)", "runif(44)", "rnorm(44)")), "protocol json: draw order of B1.7 (r3)")
unlink(js)
src <- readLines(file.path(study, "R", "kn_l2d_toy_Ver3.R")); src <- src[!grepl("^\\s*#", src)]
ok(sum(grepl("l2d_info_sha256\\(", src)) >= 2L && !any(grepl("l2d_sha256_file\\(file.path\\(L2D_STUDY", src)), "information file: every hash goes through l2d_info_sha256 (kn_assert_dev_path first)")
pdc <- l2d_package_default_control(); ok(!pdc$read_at_runtime && identical(pdc$value$iter.max, 100) && grepl("line 1009", pdc$source), "package default control hard-coded with its source (line 1009)")
ok(!any(grepl("sparse-joint\\.R", src[!grepl("source = |^# ", src)])) && !any(grepl("\"\\.\\.\", \"\\.\\.\"", src)), "the script builds no path into the package")

# ---- the modes on a throw-away study folder with the FIXTURE class table (never the study's own folder) -------------------------------
# A temporary tree: its own results_local, a copy of the guard, a link to the design tables. The expected sha256 of B1.5 is replaced
# by the fixture's during these tests (in-process) and put back. The cells are shortened to 6 replicates for the in-process run.
mk_tree <- function(name) {
  tr <- file.path(tempdir(), name); dir.create(file.path(tr, "R"), recursive = TRUE); dir.create(file.path(tr, "design"), recursive = TRUE)
  dir.create(file.path(tr, "results_local", "l1e_toy", "input"), recursive = TRUE)
  file.copy(file.path(study, "R", "kn_split_guard.R"), file.path(tr, "R", "kn_split_guard.R"))
  file.symlink(file.path(study, "design", "tables"), file.path(tr, "design", "tables"))
  tr
}
wr_info <- function(tr, d) { f <- file.path(tr, "results_local", "l1e_toy", "input", "information_classes.tsv"); utils::write.table(d, f, sep = "\t", quote = FALSE, row.names = FALSE); invisible(f) }
use_tree <- function(tr, d, trust = TRUE) { f <- wr_info(tr, d)
   l2d_set_study(tr); L2D$info_sha256 <<- if (trust) l2d_sha256_file(f) else real_sha; invisible(f) }
cli <- function(tr, flags) {
  out <- suppressWarnings(system2("Rscript", c(shQuote(file.path(study, "R", "kn_l2d_toy_Ver3.R")), flags), stdout = TRUE, stderr = TRUE, env = paste0("KN_STUDY=", tr)))
  list(status = attr(out, "status") %||% 0L, out = out)
}
`%||%` <- function(a, b) if (is.null(a)) b else a
# the command line with a file whose sha256 is not B1.5's: stop, exit 2, no protocol
tr0 <- mk_tree("l2d_cli0"); wr_info(tr0, fxc); r <- cli(tr0, "--protocol")
ok(r$status == 2L && any(grepl("not the one of B1.5", r$out)) && !file.exists(file.path(tr0, "results_local", "l2d_toy", "L2D_TOY_v1", "l2d_toy_protocol.json")), "CLI --protocol: a file whose sha256 is not B1.5's stops (exit 2), no protocol written")
ok(cli(tr0, "--bogus")$status == 2L, "CLI: usage error exits 2")
tr1 <- mk_tree("l2d_pro"); use_tree(tr1, fxc); od1 <- l2d_outdir()
l2d_mode_protocol(list(kv = list(), flags = "--protocol"))
ok(setequal(list.files(od1), c("l2d_toy_protocol.json", "l2d_toy_protocol.sha256")), "--protocol on the fixture: json and sha256 written, nothing else")
pj <- jsonlite::fromJSON(file.path(od1, "l2d_toy_protocol.json"), simplifyVector = FALSE); inf <- pj$information
ok(identical(inf$sha256, L2D$info_sha256) && length(inf$rows_as_read) == 5L && identical(unlist(inf$knots), L2D$knots) && grepl("linear in log lambda", inf$interpolation) && identical(inf$conversion, "J = lambda, none"), "protocol json: file sha256, five rows as read, knots, interpolation, conversion")
ok(abs(inf$class_probabilities$major$c20p - info$p_major[3L]) < 1e-12 && abs(inf$class_probabilities$non_major$c24 - info$p_non_major[1L]) < 1e-12 && abs(inf$rows_as_read[[3L]]$lambda_q95 - 212032.76) < 1e-9, "protocol json: class probabilities and the rows as read")
ok(identical(strsplit(readLines(file.path(od1, "l2d_toy_protocol.sha256"))[1L], " ")[[1L]][1L], l2d_sha256_file(file.path(od1, "l2d_toy_protocol.json"))), "protocol sha256 file matches the json")
ok(!any(grepl("/Users/|/var/|/private/|/tmp/", readLines(file.path(od1, "l2d_toy_protocol.json")))), "protocol json holds no absolute path (temporary tree)")
ok(identical(pj$package_default_control$value$iter.max, 100L) || identical(pj$package_default_control$value$iter.max, 100), "protocol json: package default control recorded")
l2d_mode_time(); ok(file.exists(file.path(od1, "l2d_toy_time.txt")) && any(grepl("projected total CPU-h", readLines(file.path(od1, "l2d_toy_time.txt")))), "--time on the fixture: time file written")
cat(paste(readLines(file.path(od1, "l2d_toy_time.txt")), collapse = "\n"), "\n")
pf <- file.path(od1, "l2d_toy_protocol.json"); keep <- readLines(pf); writeLines(c(keep, " "), pf)
ok(grepl("sha256 changed", stop_msg(l2d_mode_time())), "a changed protocol json is refused")
writeLines(keep, pf); ok(is.na(stop_msg(l2d_mode_time())), "the restored protocol json is accepted")
wr_info(tr1, fxc[c(2, 1, 3, 4, 5), ])
ok(grepl("not the one of B1.5", stop_msg(l2d_mode_time())), "a changed information file is refused (its sha256 is checked against B1.5's value)")
wr_info(tr1, fxc); ok(is.na(stop_msg(l2d_mode_time())), "the restored information file is accepted")
# the stops of B1.5 through the mode, one by one
stops <- list(`column names` = {d <- fxc; names(d)[3L] <- "weight"; d}, `extra row` = rbind(fxc, fxc[1L, ]), `not increasing` = {d <- fxc; d$lambda_q75[1L] <- d$lambda_q25[1L]; d},
              `shares` = {d <- fxc; d$share[5L] <- 0.2; d}, `non-finite` = {d <- fxc; d$lambda_q05[2L] <- Inf; d}, `pairs` = {d <- fxc; d$state_class[4L] <- "major"; d})
for (nm in names(stops)) { tr <- mk_tree(paste0("l2d_stop_", gsub(" ", "", nm))); use_tree(tr, stops[[nm]]); ok(grepl("information file", stop_msg(l2d_mode_protocol(list()))) && !file.exists(file.path(l2d_outdir(), "l2d_toy_protocol.json")), paste("--protocol stops on", nm, "and writes no protocol")) }
# a table with a split column: development rows only are used (3 rows: the stops then fire, as B1.5 has exactly five rows)
tr <- mk_tree("l2d_stop_split"); use_tree(tr, cbind(fxc, split = c("development", "sealed", "development", "sealed", "development"), stringsAsFactors = FALSE))
ok(grepl("column names", stop_msg(l2d_mode_protocol(list()))), "a split column in the class file: development rows are read through kn_dev_rows; the file then is not the eight columns of B1.5, so the stop fires")
# the output folder: --protocol takes nothing from it except what it writes
tr <- mk_tree("l2d_pre"); use_tree(tr, fxc); dir.create(l2d_outdir(), recursive = TRUE); writeLines("junk", file.path(l2d_outdir(), "l2d_toy_time.txt")); writeLines("junk", file.path(l2d_outdir(), "somefile.txt"))
l2d_mode_protocol(list()); ok(file.exists(file.path(l2d_outdir(), "l2d_toy_protocol.json")) && file.exists(file.path(l2d_outdir(), "somefile.txt")), "--protocol with other files in the folder: written, nothing deleted")
# --run needs the time file with a projection under the limit (the junk time file above has none)
ok(grepl("does not show a projection under", stop_msg(l2d_mode_run())) && !dir.exists(file.path(l2d_outdir(), "parts")), "--run with a time file without a projection is refused before any work")
od6 <- l2d_outdir(); writeLines(c("replicates timed: 200", "projected total CPU-h (B3.3, without the bootstrap of --rule): 4.5", "limit: 4 CPU-h"), file.path(od6, "l2d_toy_time.txt"))
ok(grepl("does not show a projection under", stop_msg(l2d_mode_run())) && !dir.exists(file.path(od6, "parts")), "--run with a projection of 4 CPU-h or more is refused")
invisible(file.remove(file.path(od6, "l2d_toy_time.txt"))); ok(grepl("no l2d_toy_time.txt", stop_msg(l2d_mode_run())) && !dir.exists(file.path(od6, "parts")), "--run without l2d_toy_time.txt is refused before any work")

# in-process --protocol, --run (shortened cells), --rule
orig_cells <- l2d_cells; l2d_cells <- function() { x <- orig_cells(); x$n_rep <- 6L; x }
tr8 <- mk_tree("l2d_run"); use_tree(tr8, fxc); od8 <- l2d_outdir()
l2d_mode_protocol(list()); ok(file.exists(file.path(od8, "l2d_toy_protocol.json")), "in-process --protocol")
l2d_mode_time(); ok(file.exists(file.path(od8, "l2d_toy_time.txt")), "in-process --time before --run")
t0 <- proc.time()[["elapsed"]]; l2d_mode_run(); cat(sprintf("in-process --run (58 cells x 6 replicates): %.0f s\n", proc.time()[["elapsed"]] - t0))
ok(file.exists(file.path(od8, "l2d_toy_rep.tsv.gz")) && file.exists(file.path(od8, "l2d_toy_cells.tsv")) && length(list.files(file.path(od8, "parts"))) == 58L, "--run: 58 part files, cells table and the replicate table")
pre <- readLines(file.path(od8, "l2d_toy_checks_prerun.txt")); ok(any(grepl("information file sha256 at the end.*unchanged", pre)) && any(grepl("protocol sha256 at the end.*unchanged", pre)) && all(!grepl("\tFAIL\t", pre)), "--run: checks written, hashes unchanged at the end")
ok(all(paste0("T", c(1:8, 12, 13, 14, 15)) %in% sub("\t.*", "", pre)) && any(grepl("^T10_gen", pre)), "--run: T1 to T8, T10 (generator), T12 to T15 in the checks file")
tb <- .read_gz(file.path(od8, "l2d_toy_rep.tsv.gz")); ok(nrow(tb) == 58L * 6L * 6L, "--run: replicate table has 58 x 6 x 6 rows")
m1 <- file.mtime(.part_file(od8, "R1|main|m1|v1")); Sys.sleep(1.1); l2d_mode_run(); ok(identical(m1, file.mtime(.part_file(od8, "R1|main|m1|v1"))), "--run again: a cell whose output exists is skipped")
l2d_mode_rule()
ok(all(file.exists(file.path(od8, c("l2d_toy_summary.tsv", "l2d_toy_precondition.tsv", "l2d_toy_clauses.tsv", "l2d_toy_checks.txt")))), "--rule: summary, precondition, clauses and checks files")
chk <- readLines(file.path(od8, "l2d_toy_checks.txt")); ok(any(grepl("^T9\t", chk)) && any(grepl("^T11\tPASS", chk)) && any(grepl("^T10_tab\tPASS", chk)) && any(grepl("^protocol_hash\tPASS", chk)), "--rule: T9, T10 (table), T11 and the protocol hash in l2d_toy_checks.txt")
sm <- utils::read.delim(file.path(od8, "l2d_toy_summary.tsv"), stringsAsFactors = FALSE); ok(nrow(sm) == 2436L && !("split" %in% names(sm)), "--rule: summary has 2,436 rows")
cm <- utils::read.delim(file.path(od8, "l2d_toy_clauses.tsv"), stringsAsFactors = FALSE); ok("in_force" %in% names(cm) && all(cm$in_force == as.integer(cm$reading == "opp")), "--rule: in_force column in the clauses file")
unlink(file.path(od8, "parts"), recursive = TRUE); l2d_mode_rule(); ok(TRUE, "--rule runs from the replicate table only")
l2d_cells <- orig_cells; L2D$info_sha256 <- real_sha; l2d_set_study(study)

# ---- the real class file fits the code (read once through the split guard; class-level quantiles, no data set) ----------------------
ri <- tryCatch(l2d_info_read(), l2d_stop = function(e) { cat("real file stop: ", conditionMessage(e), "\n"); NULL })
ok(!is.null(ri), "the real class file passes the sha256 and every stop of B1.5")
if (!is.null(ri)) {
  ok(identical(ri$file_sha256, real_sha) && !ri$split_used && nrow(ri$tab) == 5L, "real file: sha256 of B1.5, no split column, five rows")
  ok(max(abs(round(ri$p_non_major, 6) - L2D$info_check_probs$non_major), abs(round(ri$p_major, 6) - L2D$info_check_probs$major)) < 5e-7, "real file: class probabilities equal the check values of B1.5")
  ok(identical(ri$rows_sha256, info$rows_sha256) || max(abs(as.matrix(ri$tab[, -(1:2)]) - as.matrix(info$tab[, -(1:2)]))) < 1e-6, "real file: the five rows equal the rows printed in note r3 (the fixture)")
  ck14 <- l2d_chk_T14(ri); ck15 <- l2d_chk_T15(ri); ok(ck14$pass, paste("real file T14 -", ck14$detail)); ok(ck15$pass, paste("real file T15 -", ck15$detail))
  gr <- l2d_gen(l2d_cells()[l2d_cells()$cell_id == "R5|main|m1|v1", ], 1L, ri); ok(all(is.finite(gr$y[gr$inf])), "real file: a replicate can be generated")
}

cat(sprintf("total test time %.0f s\n", proc.time()[["elapsed"]] - t_start))
cat(if (fails == 0L) "ALL TESTS PASSED\n" else sprintf("%d TEST(S) FAILED\n", fails))
quit(status = if (fails == 0L) 0L else 1L)
