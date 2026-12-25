# Tests for R/kn_forecast_measures.R (step E1, part 2) on small constructed cases with values known
# by hand. No forecast, fit, population or data set of the study is used, and no design table is read.
# Files read: R/kn_guard.R, the register isolation/SEALED.tsv (by the guard), R/kn_measures.R and
# R/kn_forecast_measures.R.
#
#   Rscript R/tests/test_kn_forecast_measures.R        (from the study folder or anywhere)
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
source(file.path(study, "R", "kn_guard.R"))
kn_guard_install(file.path(study, "isolation", "SEALED.tsv"), allowed = study)

fails <- 0L
ok <- function(cond, msg) { cat(if (isTRUE(cond)) "PASS " else "FAIL ", msg, "\n", sep = ""); if (!isTRUE(cond)) fails <<- fails + 1L }
near <- function(a, b, tol = 1e-12) length(a) == length(b) && isTRUE(all(abs(a - b) <= tol))
started <- proc.time()[["elapsed"]]

# ---- 0. Loading ----------------------------------------------------------------------------------------
e0 <- new.env(parent = baseenv())
r0 <- try(sys.source(file.path(study, "R", "kn_forecast_measures.R"), envir = e0), silent = TRUE)
ok(inherits(r0, "try-error") && grepl("kn_measures.R", r0), "the file stops when R/kn_measures.R was not sourced first")
source(file.path(study, "R", "kn_measures.R"))
source(file.path(study, "R", "kn_forecast_measures.R"))
ok(fm_rules$min_base == 6L && km_rules$min_base_criterion == 10L && km_rules$version == "D1_MEASURES Ver2",
   "smallest number of base landscapes: 6 for package E (Tao 2026-12-12), D1 keeps its own 10 (note 7)")

# Karyotype labels (22 chromosomes)
kar <- function(...) { v <- rep(2, 22); d <- list(...); for (n in names(d)) v[as.integer(sub("c", "", n))] <- d[[n]]; paste(v, collapse = ".") }
A <- kar(); B <- kar(c1 = 3); C <- kar(c1 = 3, c2 = 3); D <- kar(c3 = 1)

# ---- 1. Groups -----------------------------------------------------------------------------------------
ok(identical(fm_set_of(c("M-G controls", "M-G global", "M-G patchy", "M-G variants", "M-D", "M-F", "M-X", "x")),
             c("controls", "controls", "patchy", "patchy", "driver", "other", "other", NA)), "sets of note 5")
ok(identical(fm_group_of(c("M-D", "M-F", "M-G global"), c("lit4", "r1", "lit2")), c("driver|lit34", "other|r1", "controls|lit12")),
   "group ids <set>|<class>")
ok(identical(fm_decides(c("r1", "lit1", "lit2", "lit3", "lit4")), c(TRUE, TRUE, TRUE, TRUE, FALSE)),
   "lit4 is beside, never in a verdict (V14)")

# ---- 2. Elementary measures ------------------------------------------------------------------------------
ok(identical(fm_on(c(a = 1, z = 5), c("a", "b")), c(a = 1, b = 0)), "fm_on places a vector on karyotypes")
ls_hand <- (3 * log(0.99 * 1 + 0.01 / 4) + 1 * log(0.01 / 4)) / 4
ok(near(fm_log_score(c(a = 3, b = 1), c(a = 2), S_size = 4), ls_hand), "log score by hand (q normalised, eps 0.01)")
# compact form = full form on S
full <- function(t, q, S) { q <- fm_on(q / sum(q), S); t <- fm_on(t, S); sum(t * log(0.99 * q + 0.01 / length(S))) / sum(t) }
ok(near(fm_log_score(c(a = 3, b = 1), c(a = 0.7, b = 0.3), S_size = 6, truth_out = 2),
        full(c(a = 3, b = 1, x = 1, y = 1), c(a = 0.7, b = 0.3), c("a", "b", "c", "d", "x", "y"))),
   "compact log score (truth outside U) equals the full sum over S")
ok(near(fm_angle(c(1, 0), c(0, 1)), 90) && near(fm_angle(c(1, 1), c(2, 2)), 0, 1e-5) && is.na(fm_angle(c(0, 0), c(1, 0))),
   "angle: 90, 0, missing for a zero change")
ok(near(fm_overlap(c(0.5, 0.5), c(0.25, 0.75)), 0.75) && near(fm_cosine(c(1, 0), c(1, 1)), 1 / sqrt(2)), "overlap and cosine by hand")
cn <- fm_cn(c(A, B, C))
ok(near(fm_w1(cn, c(1, 0, 0), c(0, 1, 0)), 1, 1e-9) && near(fm_w1(cn, c(1, 0, 0), c(0, 0, 1)), sqrt(2), 1e-9) &&
     near(fm_w1(cn, c(0.5, 0.5, 0), c(1, 0, 0)), 0.5, 1e-9) && fm_w1(cn, c(1, 2, 0), c(2, 4, 0)) == 0,
   "W1: one copy apart 1, two chromosomes sqrt(2), half the mass 0.5, equal distributions 0")
cn4 <- fm_cn(c(A, B, D, kar(c3 = 3)))
# A -> B costs 1, A -> E 1, D -> B sqrt(2), D -> E 2: the best plan is A -> E and D -> B.
ok(near(fm_w1(cn4, c(0.5, 0, 0.5, 0), c(0, 0.5, 0, 0.5)), 0.5 * 1 + 0.5 * sqrt(2), 1e-9),
   "W1 through the transport solver (2 x 2 points): the cheaper of the two plans, 0.5 + 0.5 sqrt(2)")
ok(near(fm_w1(cn, c(0, 1, 0), c(1, 0, 0)), 1, 1e-9) && near(fm_w1(cn, c(0, 0, 1), c(0.5, 0.5, 0)), 0.5 * sqrt(2) + 0.5, 1e-9),
   "W1 with one point at one end (computed directly)")
ok(near(unname(fm_replicate_mean(list(c(a = 1, b = 1), c(a = 3, b = 1), NULL))), c(0.625, 0.375)) &&
     is.null(fm_replicate_mean(list(NULL, c(a = 0)))), "replicate mean: an extinct replicate adds 0; all extinct gives NULL")
ok(near(fm_x0(c(a = 2, b = 6, z = 2), c("a", "b")), c(a = 0.25, b = 0.75)) && is.null(fm_x0(c(z = 1), c("a"))),
   "start on the map, normalised; NULL without a start cell on the map")

# ---- 3. All measures of one unit (hand values) -------------------------------------------------------------
P <- stats::setNames(c(2, 2), c(A, B))
Y <- stats::setNames(c(160, 480), c(A, B))
TU <- stats::setNames(c(1, 3), c(A, B))
m <- fm_unit_measures(P, Y, stats::setNames(1, B), TU, truth_out = 0, S_size = 10)
ok(near(m$log_score, (1 * log(0.001) + 3 * log(0.99 + 0.001)) / 4), "unit: log score against the truth")
ok(near(m$angle, 0, 1e-5), "unit: angle 0 (predicted and observed change both along chromosome 1)")
ok(near(m$euclidean_pred, 0.25) && near(m$euclidean_base, 0.25) && !m$win_euclidean, "unit: euclidean 0.25 / 0.25, a tie is no win")
ok(near(m$overlap_pred, 0.75) && near(m$overlap_base, 0.75) && !m$win_overlap, "unit: overlap 0.75 / 0.75, no win")
ok(near(m$cosine_pred, 0.75 / sqrt(0.625)) && near(m$cosine_base, 0.5 / (sqrt(0.5) * sqrt(0.625))) && m$win_cosine,
   "unit: cosine 0.9487 > 0.8944, a win")
ok(near(m$wasserstein_pred, 0.25, 1e-9) && near(m$base, 0.25, 1e-9) && near(m$pred0, 0.5, 1e-9) && near(m$ratio, 2, 1e-9),
   "unit: W1(Y,Q) 0.25, base W1(P,Y) 0.25, pred0 W1(P,Q) 0.5, ratio 2")
ok(near(m$coverage, 0.75), "unit: coverage = share of true cells where q > 0")
nc <- fm_unit_measures(P, Y, NULL, TU, 0, 10)
ok(nc$pred0 == 0 && is.na(nc$angle) && near(nc$log_score, (log(0.99 * 0.5 + 0.001) * 4) / 4), "unit: no change (Q = P)")
mf <- fm_unit_measures(P, Y, stats::setNames(1, B), TU, 0, 10, w1 = function(...) stop("too large"))
ok(is.na(mf$pred0) && is.na(mf$win_wasserstein) && is.finite(mf$log_score), "unit: a failed W1 gives missing W1 values, other measures stay")

# ---- 4. References and β ---------------------------------------------------------------------------------
ref <- data.frame(karyotype = c(A, B, C), fitness = c(0.4, 0.8, -0.1), viable = c(TRUE, TRUE, FALSE))
nt <- fm_neutral(stats::setNames(c(3, 1, 5), c(A, B, C)), ref)
ok(near(nt$f0, (3 * 0.4 + 1 * 0.8) / 4) && all(nt$map$mean == nt$f0) && nrow(nt$map) == 2, "neutral f0 = start-weighted true fitness; non-viable left out")
ok(nt$outcome == "ok" && fm_neutral(stats::setNames(1, C), ref)$outcome == "start mean fitness not positive", "neutral: outcome when f0 is not positive")
bt <- 0.0022
ok(fm_beta_forecast("karst", "default", bt) == 5e-5 && fm_beta_forecast("karst", "oracle", bt) == bt &&
     fm_beta_forecast("ref_neutral", "default", bt) == 5e-5 && fm_beta_forecast("ref_neutral", "oracle", bt) == bt &&
     fm_beta_forecast("ref_true_landscape", "default", bt) == bt && is.na(fm_beta_forecast("no_change", "default", bt)) &&
     fm_beta_forecast("karst", "mixed", bt, "R_fit") == 5e-5 && fm_beta_forecast("karst", "mixed", bt, "R_forecast") == bt &&
     fm_beta_forecast("karst", "both", 5e-5) == 5e-5 && fm_beta_forecast("ref_true_landscape", "both", bt) == bt,
   "β by run and arm (V12; R-fit, R-forecast; arm both at r1 and for the true landscape)")

# ---- 5. Attribution maps ----------------------------------------------------------------------------------
map <- data.frame(k = c(A, B, C, D), mean = c(1.0, 1.5, 0.5, 2.0), in_domain = c(TRUE, TRUE, FALSE, FALSE), stringsAsFactors = FALSE)
tru <- data.frame(karyotype = c(A, B, C, D), fitness = c(0.3, 0.5, 0.2, -0.1), viable = c(TRUE, TRUE, TRUE, FALSE))
x0 <- stats::setNames(c(0.75, 0.25), c(A, B))
cT <- 0.75 * (1.0 - 0.3) + 0.25 * (1.5 - 0.5)                  # 0.775
ok(near(fm_align_constant(stats::setNames(map$mean, map$k), stats::setNames(tru$fitness, tru$karyotype), x0, c(A, B)), cT),
   "alignment constant: start-weighted mean difference on the domain")
ok(near(fm_align_constant(c(a = 1, b = 3), c(a = 0, b = 0), c(z = 1), c("a", "b")), 2), "alignment constant: unweighted mean when the start weight is 0")
li <- fm_map_replace(map, tru, x0, "inside")
ok(near(li$map$mean, c(0.3 + cT, 0.5 + cT, 0.5, 2.0)) && li$n_replaced == 2 && li$n_removed == 0, "L-in: truth + c_T on the domain, KARST elsewhere")
lo <- fm_map_replace(map, tru, x0, "outside")
ok(identical(lo$map$k, c(A, B, C)) && near(lo$map$mean, c(1.0, 1.5, 0.2 + cT)) && lo$n_removed == 1,
   "L-out: truth + c_T off the domain; the non-viable karyotype is removed")
ok(fm_map_replace(transform(map, in_domain = FALSE), tru, x0, "inside")$outcome == "no anchor", "L-in: no domain karyotype gives 'no anchor'")
sm <- data.frame(k = c(A, B, C), mean = c(1, 2, 3), in_domain = TRUE)
st <- data.frame(karyotype = c(A, B, C), fitness = c(2, 4, 6), viable = TRUE)
sz <- fm_map_size(sm, st, stats::setNames(1, A))
ok(near(sz$b, 2) && near(sz$mu, 1) && near(sz$map$mean, c(1, 3, 5)), "S: b = 2, rescaled around the start level")
sz2 <- fm_map_size(sm, transform(st, fitness = c(6, 4, 2)), stats::setNames(c(0.5, 0.5), c(A, B)))
ok(near(sz2$b_raw, -2) && sz2$b == 0 && near(sz2$map$mean, rep(1.5, 3)), "S: a negative slope is clipped to 0 (flat at the start level)")
ma <- data.frame(k = c(A, B, C, D, kar(c4 = 3)), mean = c(0.9, 1.3, 0.1, 5.0, 0.7),
                 source = c("table", "table", "table", "kriging", "table"))
hy <- fm_map_hybrid(map, ma, x0)
cA <- 0.75 * (1.0 - 0.9) + 0.25 * (1.5 - 1.3)                  # 0.125
ok(near(hy$c_A, cA) && identical(hy$map$k, map$k) && near(hy$map$mean, c(1.0, 1.5, 0.1 + cA, 2.0)) &&
     hy$n_karst_kept_outside == 1 && hy$n_alfak_not_table == 1 && hy$n_alfak_only_not_added == 1,
   "H: KARST on its domain, alfak TABLE value + c_A outside; a kriging value is not used (KARST kept); no alfak-only karyotype added")
ok(identical(fm_map_hybrid(map, ma[-4, c("k", "mean")], x0)$map$k, map$k), "H: without a source column every alfak row is a table row; the map keeps KARST's karyotypes")
# F4: fit outcome before a forecast
ok(fm_fit_outcome(list(status = "ok", map = map)) == "ok" &&
     fm_fit_outcome(list(status = "ok", map = NULL)) == "fit has no map" &&
     fm_fit_outcome(list(status = "ok", map = data.frame(k = character(0)))) == "fit has no map" &&
     fm_fit_outcome(list(status = "ok", map = transform(map, mean = NA))) == "map empty or not finite" &&
     fm_fit_outcome(list(status = "error", message = "boom", map = NULL)) == "fit failed: boom",
   "fit outcome: ok / fit has no map (Tao 2026-12-12, E3 F4) / map empty / fit failed")

# ---- 6. Bootstrap indices = D1's draws --------------------------------------------------------------------
set.seed(7); before <- .Random.seed
vb <- c(0.3, -0.1, 0.2, 0.05, -0.4, 0.15, 0.0, 0.25, -0.05, 0.1, 0.12)
ib <- sprintf("b%02d", c(5, 3, 1, 2, 4, 11, 7, 6, 9, 8, 10))
bi <- fm_boot_indices(ib, "E1|test|boot", 2000L)
vs <- vb[order(ib)]
q <- stats::quantile(apply(bi$idx, 1L, function(ix) stats::median(vs[ix])), c(0.025, 0.975), names = FALSE)
kb <- km_boot_median(ib, vb, "E1|test|boot", 2000L)
ok(near(q, unname(kb[c("ci_low", "ci_high")])), "fm_boot_indices draws exactly what km_boot_median draws")
ok(identical(.Random.seed, before), "fm_boot_indices restores the caller's random state")

# ---- 7. Folds ------------------------------------------------------------------------------------------
f1 <- fm_folds(sprintf("s%03d", 1:9), "driver|lit12")
f2 <- fm_folds(rev(sprintf("s%03d", 1:9)), "driver|lit12")
ok(identical(f1, f2) && all(table(f1) %in% c(4L, 5L)), "folds: balanced (4 / 5) and independent of input order")

# ---- 8. Spearman per horizon ---------------------------------------------------------------------------
mk_u <- function(n, h, base_ids) data.frame(base_id = base_ids, horizon = h, base = seq_len(n), pred0_a = seq_len(n), pred0_b = rev(seq_len(n)))
u <- rbind(mk_u(20, 11, rep(sprintf("b%02d", 1:10), 2)), mk_u(19, 26, rep(sprintf("b%02d", 1:10), length.out = 19)))
r <- fm_rho_diff(u)
ok(identical(r$horizons, 11) && near(r$estimate, 2), "Fig. 2d: rho 1 - (-1) = 2 at the horizon with 20 units; 19 units left out")
ok(fm_spearman(1:5, rep(1, 5)) == 0 && is.na(fm_spearman(rep(1, 5), 1:5)),
   "Spearman: rho = 0 when pred0 is constant (as D1's km_rank_correlation); missing when base is constant (E3 F11)")
u0 <- transform(mk_u(20, 11, rep(sprintf("b%02d", 1:10), 2)), pred0_a = 1)
ok(near(fm_rho_diff(u0)$estimate, 0 - (-1)), "Fig. 2d: a constant predicted distance enters with rho 0, not missing")

# ---- 9. Synthetic score table, deficit and cause ----------------------------------------------------------
# 12 base landscapes x 2 data sets x 3 horizons. alfak-dev beats alfak-main by 0.02; KARST trails dev by 0.1.
mk_scores <- function(seed = 1) {
  set.seed(seed)
  bases <- sprintf("B%02d", 1:12)
  units <- expand.grid(b = bases, d = 1:2, h = c(11, 26, 70), stringsAsFactors = FALSE)
  units$unit_id <- paste(units$b, units$d, units$h, sep = "_")
  units$obs <- stats::runif(nrow(units), 0.1, 2)          # observed distance moved
  rows <- list()
  add <- function(method, ls, pred0) data.frame(unit_id = units$unit_id, base_id = units$b, horizon = units$h,
                                                rate_level = "lit1", method = method, status = "ok", truth_valid = TRUE,
                                                log_score = ls, pred0 = pred0, base = units$obs, stringsAsFactors = FALSE)
  noise <- stats::rnorm(nrow(units), 0, 0.5)
  rbind(add("alfak-dev", -1.00, units$obs),
        add("alfak-main", -1.02, units$obs + noise),
        add("karst", -1.10, units$obs + 2 * noise),
        add("item60", -1.04, units$obs),
        add("item40", -1.06, units$obs + 2 * noise))
}
S <- mk_scores()
PB <- sprintf("B%02d", 1:12)          # the group's planned base landscapes
ch <- fm_choose_comparator(S, "patchy|lit12", PB, "log_score")
ok(all(ch == "alfak-dev") && all(attr(ch, "detail")$value > 0), "comparator: alfak-dev chosen in both folds (better by 0.02 on the other fold)")
S2 <- S; S2$log_score[S2$method == "alfak-main"] <- -0.9
ok(all(fm_choose_comparator(S2, "patchy|lit12", PB, "log_score") == "alfak-main"), "comparator: alfak-main when it is better")
S3 <- S; S3$log_score[S3$method == "alfak-main"] <- -1.00
ok(all(fm_choose_comparator(S3, "patchy|lit12", PB, "log_score") == "alfak-dev"), "comparator: a tie gives alfak-dev")
few <- S[S$base_id %in% c("B01", "B02", "B03", "B04"), , drop = FALSE]
chf <- fm_choose_comparator(few, "patchy|lit12", unique(few$base_id), "log_score")
ok(all(attr(chf, "detail")$build == "alfak-dev") && all(attr(chf, "detail")$n_used < 3), "comparator: fewer than 3 base landscapes in the other fold gives alfak-dev")
d_ls <- fm_deficit(S, "patchy|lit12", "default", PB, "log_score")
ok(d_ls$status == "ok" && near(d_ls$estimate, -0.10, 1e-9) && near(d_ls$ci_high, -0.10, 1e-9) && isTRUE(d_ls$deficit),
   "deficit (log score): KARST - alfak-dev = -0.10 everywhere, interval below 0")
rules_fast <- fm_rules; rules_fast$n_boot <- 400L
d_2d <- fm_deficit(S, "patchy|lit12", "default", PB, "fig2d", rules_fast)
ok(d_2d$status == "ok" && d_2d$estimate < 0 && isTRUE(d_2d$deficit) && d_2d$comparator_fold1 == "alfak-dev",
   "deficit (Fig. 2d): the comparator follows the truth exactly (rho 1), KARST is noisier")
S5 <- S[S$base_id %in% sprintf("B%02d", 1:5), , drop = FALSE]
S6 <- S[S$base_id %in% sprintf("B%02d", 1:6), , drop = FALSE]
d6 <- fm_deficit(S6, "driver|lit34", "default", unique(S6$base_id), "log_score")
ok(fm_deficit(S5, "driver|lit34", "default", unique(S5$base_id), "log_score")$status == "not evaluable" && d6$status == "ok" &&
     d6$n_base == 6 && isTRUE(d6$deficit), "deficit: 5 base landscapes not evaluable, 6 evaluable (package E's minimum)")
SA <- S; SA$arm <- ifelse(SA$method == "karst", "default", "both")
ok(fm_deficit(SA, "patchy|lit12", "default", PB, "log_score")$status == "ok", "arm: rows of arm 'both' serve the default arm")
SA$arm[1] <- "oracle"
ok(inherits(try(fm_deficit(SA, "patchy|lit12", "default", PB, "log_score"), silent = TRUE), "try-error"),
   "arm: a row of the oracle arm in a default-arm statistic stops")
S_err <- S; S_err$status[S_err$method == "karst" & S_err$base_id == "B01"] <- "no start cell on the map"
S_err$truth_valid[S_err$base_id == "B02" & S_err$horizon == 70] <- FALSE
pe <- fm_pair(rbind(S_err[S_err$method == "karst", ], fm_comparator_rows(S_err, ch)), "karst", "comparator", "log_score")
ok(sum(!pe$evaluable) == 6 + 2 && all(pe$reason[!pe$evaluable] %in% c("error_a", "truth_invalid")),
   "evaluable (V13): a recorded forecast outcome and an invalid truth leave the pair")
ch_ls <- fm_choose_comparator(S, "patchy|lit12", PB, "log_score")
c60 <- fm_cause(S, "item60", ch_ls, "patchy|lit12", "default", "log_score")
c40 <- fm_cause(S, "item40", ch_ls, "patchy|lit12", "default", "log_score")
ok(near(c60$D, -0.10, 1e-9) && near(c60$D_i, -0.04, 1e-9) && near(c60$psi, 0.6, 1e-9) && near(c60$G_ci_low, 0.06, 1e-9) && c60$goes_on,
   "cause (log score): removes 60% with gain 0.06 > 0: goes on")
ok(near(c40$psi, 0.4, 1e-9) && !c40$goes_on, "cause (log score): removes 40%: does not go on")
ch_2d <- fm_choose_comparator(S, "patchy|lit12", PB, "fig2d", rules_fast)
c2d <- fm_cause(S, "item60", ch_2d, "patchy|lit12", "default", "fig2d", rules_fast)
ok(c2d$status == "ok" && near(c2d$psi, 1, 1e-9) && near(c2d$G, -c2d$D, 1e-9) && c2d$goes_on,
   "cause (Fig. 2d): an item that follows the truth removes the whole deficit; psi = G / |D|")
c_eq <- fm_cause(S, "karst", ch_ls, "patchy|lit12", "default", "log_score")
ok(c_eq$status != "ok" || !c_eq$goes_on, "cause: KARST against itself never goes on")
S_pos <- S; S_pos$log_score[S_pos$method == "karst"] <- -0.9
ok(grepl("no deficit", fm_cause(S_pos, "item60", ch_ls, "patchy|lit12", "default", "log_score")$status),
   "cause: no deficit on the common units gives 'not evaluable (no deficit ...)'")

# F10: folds from the planned base landscapes
f_all <- attr(fm_choose_comparator(S, "patchy|lit12", PB, "log_score"), "folds")
f_less <- attr(fm_choose_comparator(S[S$base_id != "B07", ], "patchy|lit12", PB, "log_score"), "folds")
ok(identical(f_all, f_less) && length(f_all) == 12, "folds: a base landscape without score rows changes no fold (E3 F10)")
ok(inherits(try(fm_choose_comparator(S, "patchy|lit12", PB[-1], "log_score"), silent = TRUE), "try-error"),
   "folds: score rows of a base landscape that is not planned stop")
# F11: a group in which KARST's predicted distance is constant can be a Fig. 2d deficit group
SK <- S; SK$pred0[SK$method == "karst"] <- 1
dk <- fm_deficit(SK, "patchy|lit12", "default", PB, "fig2d", rules_fast)
ok(dk$status == "ok" && near(dk$estimate, -1) && isTRUE(dk$deficit), "Fig. 2d: KARST with constant pred0 (rho 0) against a comparator with rho 1: deficit -1")
# F4: "fit has no map" is a recorded forecast outcome; the pair leaves the comparison and is counted
SN <- S; SN$status[SN$method == "karst" & SN$base_id == "B03"] <- fm_fit_outcome(list(status = "ok", map = NULL))
pn <- fm_pair(rbind(SN[SN$method == "karst", ], fm_comparator_rows(SN, ch)), "karst", "comparator", "log_score")
ok(sum(pn$reason == "error_a") == 6 && all(pn$evaluable[pn$reason == ""]) &&
     fm_deficit(SN, "patchy|lit12", "default", PB, "log_score")$n_base == 11,
   "evaluable: a forecast with outcome 'fit has no map' leaves its pairs (6 units of B03); 11 base landscapes remain")

# ---- 10. Input contract checks --------------------------------------------------------------------------
tg <- list(dataset_id = "x", parent = P, U = c(A, B, C), ref_set = ref, f0 = 0.5,
           horizons = list("11" = list(target_day = 41, scored_forecast = TRUE, draw = Y, truth_on_U = TU,
                                       truth_out_cells = 2, truth_out_karyotypes = 2, S_size = 5, truth_cells = 6)))
ok(isTRUE(fm_check_target(tg)), "target record: a complete record passes")
tg_bad <- tg; tg_bad$horizons[["11"]]$truth_cells <- 7
ok(inherits(try(fm_check_target(tg_bad), silent = TRUE), "try-error"), "target record: inconsistent cell totals stop")
tg_bad2 <- tg; tg_bad2$horizons[["11"]]$draw <- stats::setNames(c(10, 20), c(A, B))
ok(inherits(try(fm_check_target(tg_bad2), silent = TRUE), "try-error"), "target record: a draw that is not 640 cells stops")
run <- list(dataset_id = "x", method = "karst", arm = "default", variant = "none", beta_fit = 5e-5, beta_forecast = 5e-5,
            fit_ids = data.frame(fit_id = "x__fit__karst__default__default", sha256 = "0"), map = map, x0 = x0, start_share = 1, engine = list(), replicates = list(),
            q = list("11" = stats::setNames(1, B)), status = c("11" = "ok"))
ok(isTRUE(fm_check_run(run, tg$U)), "run record: a complete record passes")
run_bad <- run; run_bad$q[["11"]] <- stats::setNames(1, D)
ok(inherits(try(fm_check_run(run_bad, tg$U), silent = TRUE), "try-error"), "run record: mass outside U stops (note 1.1)")
ra <- run; ra$method <- "alfak-dev"; ra$map <- data.frame(k = c(A, B), mean = c(1, 2), source = c("table", "table"))
ok(isTRUE(fm_check_run(ra, tg$U)), "run record: an alfak map of table rows passes")
ra$map$source[2] <- "kriging"
ok(inherits(try(fm_check_run(ra, tg$U), silent = TRUE), "try-error"), "run record: an alfak forecast map with a kriging row stops (Q3)")
for (bad in list(list(arm = "default_arm"), list(variant = "I_B7b"), list(method = "alfak_dev"), list(fit_ids = "f"),
                 list(status = c(h11 = "ok")))) {
  rb <- run; rb[names(bad)] <- bad
  ok(inherits(try(fm_check_run(rb, tg$U), silent = TRUE), "try-error"),
     paste("run record: RECORD_SPEC names enforced, bad", names(bad)))
}

cat(sprintf("\n%d failed; %.1f s\n", fails, proc.time()[["elapsed"]] - started))
if (fails > 0L) quit(status = 1L)
