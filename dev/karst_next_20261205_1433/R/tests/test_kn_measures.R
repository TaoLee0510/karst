# Tests for R/kn_measures.R (step D1) on small synthetic cases with values known by hand, plus exact
# agreement of the whole-landscape measures with the copied benchmark scorer. No fit, no population
# and no data set of the study is read. Files read: R/kn_measures.R, R/kn_guard.R, the register
# isolation/SEALED.tsv (by the guard), the design table design/tables/conditions.tsv (condition list
# only) and the benchmark scorer's code (score.R, landscape.R of benchmark_rc).
#
#   Rscript R/tests/test_kn_measures.R        (from the study folder or anywhere)
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
repo <- normalizePath(file.path(study, "..", ".."))
code_rc <- file.path(repo, "benchmark", "benchmark_rc", "Code")
source(file.path(study, "R", "kn_guard.R"))
kn_guard_install(file.path(study, "isolation", "SEALED.tsv"), allowed = c(study, code_rc))
source(file.path(study, "R", "kn_measures.R"))

fails <- 0L
ok <- function(cond, msg) { cat(if (isTRUE(cond)) "PASS " else "FAIL ", msg, "\n", sep = ""); if (!isTRUE(cond)) fails <<- fails + 1L }
near <- function(a, b, tol = 1e-12) isTRUE(all(abs(a - b) <= tol)) && length(a) == length(b)
started <- proc.time()[["elapsed"]]

# ---- 0. The measures file reads no file and calls no guard -----------------------------------------
src <- readLines(file.path(study, "R", "kn_measures.R"))
code_lines <- sub("#.*$", "", src)
readers <- "readRDS|read\\.(delim|csv|table)|fread|readLines|scan\\(|load\\(|source\\(|file\\(|url\\(|pipe\\(|system2?\\(|kn_guard|kn_split_guard|setwd|writeLines|saveRDS|write\\."
ok(!any(grepl(readers, code_lines)), "kn_measures.R holds no file reader, writer, guard call or system call (code lines)")

# ---- 1. Seeds -------------------------------------------------------------------------------------------
ok(km_seed("ls|160001|0|J") == 575436360 && km_seed("drv|160001|iso") == 86145781,
   "km_seed reproduces kn_seed / kn_q_seed (DEFINITION.md 12, Example E)")
ok(inherits(try(km_seed("a/b"), silent = TRUE), "try-error"), "km_seed refuses a key with a path separator")

# ---- 2. Condition groups --------------------------------------------------------------------------------
cond <- utils::read.delim(file.path(study, "design", "tables", "conditions.tsv"), stringsAsFactors = FALSE)
g <- km_group_of(cond$condition_id)
dev <- !as.logical(cond$sealed_only)
counts <- table(g[dev])
ok(sum(dev) == 61L && !anyNA(g[dev]), "every one of the 61 development conditions has a group")
ok(all(is.na(g[!dev])), "the 14 sealed-only conditions (T, S, M-X) have no group")
expect <- c(chr = 4, ctrl = 4, ctx = 4, flat = 1, fmix = 10, fpure = 10, global = 3, iso = 4, patchy = 18, variants = 3)
ok(identical(as.numeric(counts[names(expect)]), as.numeric(expect)),
   "group sizes: ctrl 4, flat 1, global 3, patchy 18, variants 3, chr 4, ctx 4, iso 4, fpure 10, fmix 10")
ok(all(unlist(km_level_groups) %in% km_groups) && identical(km_level_groups$L2, "chr"),
   "level groups are known groups; L2 is judged on chr only")
ok(identical(sort(cond$condition_id[dev & g == "chr"]),
             sort(c("MD-G0p8-chr-x1p3", "MD-G0p8-chr-x2", "MD-J3P4g-chr-x1p3", "MD-J3P4g-chr-x2"))),
   "chr = the four M-D chromosome-event conditions")

# ---- 3. Threshold and recovery ----------------------------------------------------------------------
ok(near(km_theta(c(0.0078125, 0.015625, 0.015625, 0.015625, 0.125, 0.125, 0.5)), 0.046875),
   "theta = 3 x median |dr| (median 1/64 -> 3/64)")
ok(near(km_theta(c(0, 0, 0, 0.001)), 0.005), "theta has the floor 0.005 when the median is 0")
ok(is.na(km_theta(c(NA, NaN))), "theta is NA without a finite dr")
r4 <- km_recovery(c(1, 1, 1, 1), c(1, 1, 1, 1))
ok(is.na(r4[["value"]]) && r4[["n_edges"]] == 4, "recovery: 4 edges (< 5) gives missing")
r5 <- km_recovery(0.5 * (1:5), 1:5)
ok(near(r5[["value"]], 0.5) && r5[["n_edges"]] == 5, "recovery: dp = dr / 2 on 5 edges gives 0.5")
ok(is.na(km_recovery(1:5, rep(0, 5))[["value"]]), "recovery: sum dr^2 = 0 gives missing")

# ---- 4. Edge measures on a constructed edge table (dyadic numbers, exact) -----------------------------
L <- 0.25
u <- 0.015625
et <- data.frame(
  dr = c(rep(L, 10), u, -u, 2 * u, -2 * u, 0),
  large = c(rep(TRUE, 10), rep(FALSE, 5)),
  both_observed = c(rep(TRUE, 5), rep(FALSE, 5), rep(TRUE, 5)),
  n_observed = c(rep(2L, 5), rep(1L, 5), rep(2L, 5)),
  event = c(rep(TRUE, 5), rep(FALSE, 10)),
  base = TRUE,
  dom_stratum = c(rep("rugged", 5), rep("border", 5), rep("smooth", 5)),
  stringsAsFactors = FALSE)
dp <- c(rep(L, 5), rep(0, 5), c(u, -u, 2 * u, -2 * u, 0) + u)
rl <- km_r_large(et, dp)
ok(near(rl$value[rl$version == "all"], 0.5) && rl$n_edges[rl$version == "all"] == 10,
   "R-large all: 5 edges exact, 5 edges zero -> 0.5 on 10 edges")
ok(near(rl$value[rl$version == "obs"], 1) && near(rl$value[rl$version == "unobs"], 0),
   "R-large obs = 1 (both ends observed), unobs = 0 (one end observed)")
ok(near(rl$value[rl$version == "event"], 1) && rl$n_edges[rl$version == "event"] == 5, "R-event = 1 on the 5 event edges")
rb <- km_r_large_by(et, dp)
ok(near(rb$value[rb$stratum == "rugged"], 1) && near(rb$value[rb$stratum == "border"], 0) &&
     is.na(rb$value[rb$stratum == "smooth"]) && rb$n_edges[rb$stratum == "smooth"] == 0,
   "R-large by dominant-component stratum: rugged 1, border 0, smooth missing (no large edge)")
rs <- km_r_small(et, dp)
ok(near(rs[["value"]], 1 / sqrt(2)) && near(rs[["edge_rmse"]], u) && rs[["n_edges"]] == 5,
   "R-small: error 1/64 on every small edge, RMSE of zero sqrt(2)/64 -> 1/sqrt(2)")
de <- km_detection(et, dp)
ok(near(de[["auc"]], 0.55), "detection AUC by hand: (25 + 5 x 0.5) / 50 = 0.55")
ok(near(de[["theta_p"]], 3 * u) && de[["n_called"]] == 6, "call rule: theta_p = 3 x median |dp| (base) = 3/64; 6 edges called")
ok(near(de[["precision"]], 5 / 6) && near(de[["recall"]], 0.5) && near(de[["share_called_base"]], 0.4) &&
     near(de[["share_large_base"]], 10 / 15), "precision 5/6, recall 1/2, share called 6/15, true share 10/15")
de0 <- km_detection(et, rep(0, nrow(et)))
ok(de0[["n_called"]] == 0 && is.na(de0[["precision"]]) && near(de0[["recall"]], 0) && near(de0[["theta_p"]], 0.005),
   "a flat prediction calls nothing (floor 0.005): precision missing, recall 0")
et4 <- et[c(1:4, 11:15), ]
ok(is.na(km_detection(et4, dp[c(1:4, 11:15)])[["auc"]]) && is.na(km_r_large(et4, dp[c(1:4, 11:15)])$value[1]),
   "fewer than 5 large edges: R-large and AUC missing")

# ---- 5. Truth object, edge table from nodes ----------------------------------------------------------
# Two chromosomes. Observed: 2.2 (10, 10 cells) and 3.2 (0, 6). 4.2 is a partner node (not in the
# benchmark set). 1.1 is a two-step node with f <= 0. Driver: multiplier 2 when chromosome 1 >= 3.
# Dominant component 1 when chromosome 1 <= 2, else 2; component 1 smooth, 2 rugged.
kar <- c("2.2", "3.2", "1.2", "2.1", "2.3", "3.1", "3.3", "4.2", "1.1")
rate <- c(1, 1.5, 0.875, 0.984375, 1.015625, 1.4921875, 1.515625, 1.625, NA)
nodes <- data.frame(karyotype = kar, distance = c(0L, 0L, 1L, 1L, 1L, 1L, 1L, 1L, 2L),
                    count_t0 = c(10, 0, rep(0, 7)), count_t1 = c(10, 6, rep(0, 7)),
                    in_benchmark = c(rep(TRUE, 7), FALSE, TRUE), partner = c(rep(FALSE, 7), TRUE, FALSE),
                    fitness = c(rate[1:8], -0.1), rate = rate,
                    multiplier = ifelse(as.integer(sub("\\..*$", "", kar)) >= 3, 2, 1),
                    dominant = ifelse(as.integer(sub("\\..*$", "", kar)) >= 3, 2L, 1L), stringsAsFactors = FALSE)
truth <- list(dataset_id = "abm_karst__MD-G0p8-chr-x2__S1__lit2__T2-i1-d1", base_id = "1",
              condition_id = "MD-G0p8-chr-x2", rate_level = "lit2", generator = "abm_karst",
              design_id = "T2-i1-d1", truth_valid = TRUE, component_class = c("smooth", "rugged"),
              patches_crossed = 2L, nodes = nodes)
ok(isTRUE(km_check_truth(truth)), "the constructed truth object meets the contract")
eg <- km_edge_truth(truth)
key <- paste(eg$lo, eg$hi)
ok(nrow(eg) == 7L && setequal(key, c("1.2 2.2", "2.2 3.2", "3.2 4.2", "2.1 2.2", "2.2 2.3", "3.1 3.2", "3.2 3.3")),
   "edge table: the 7 one-copy pairs with an observed end (none from 1.1)")
ok(near(attr(eg, "theta"), 0.046875), "theta over base edges only (partner edge 3.2-4.2 left out): 3/64")
ok(setequal(key[eg$large %in% TRUE], c("1.2 2.2", "2.2 3.2", "3.2 4.2")), "large edges: 1.2-2.2, 2.2-3.2 and the partner edge")
ok(identical(key[eg$both_observed], "2.2 3.2") && sum(!eg$base) == 1L, "one edge with both ends observed; one partner edge")
ok(identical(key[eg$event], "2.2 3.2"), "the event edge is the one where the multiplier changes")
ok(eg$dom_stratum[key == "2.2 3.2"] == "border" && eg$dom_stratum[key == "3.2 4.2"] == "rugged" &&
     eg$dom_stratum[key == "1.2 2.2"] == "smooth", "dominant-component strata: border, rugged, smooth")
pred <- data.frame(karyotype = kar, fitness = rate + 7, sd = 0.01)
pred$fitness[9] <- 0
fm <- km_fit_measures(truth, pred, eg)
ok(is.na(fm$r_large_all) && fm$n_large_all == 3 && is.na(fm$r_large_obs) && fm$n_large_obs == 1,
   "fit measures: 3 large edges (< 5) -> R-large missing; 1 with both ends observed")
ok(fm$n_large_partner == 1, "F14: one of the 3 large edges is a partner edge (3.2-4.2), reported beside R-large")
ok(all(c("edge_rmse_rel_zero_d1", "edge_sign_accuracy_d1", "n_edges_d1") %in% names(fm)),
   "F6: the fit measures carry the edge scores by distance")
ok(near(fm$rmse_d1, 0) && fm$n_nodes_d1 == 5 && fm$left_out_nonpositive == 1 && fm$n_nodes_d2 == 0,
   "whole landscape: a constant shift is centred away (RMSE 0 at d1); partner left out; the f <= 0 node counted")
ok(fm$n_nodes_d0 == 2 && is.na(fm$rmse_d0) && is.na(fm$spearman_d0) && is.na(fm$coverage95_d0),
   "two observed nodes (< 5): the whole-landscape statistics at distance 0 are missing")

bad <- truth
bad$nodes$distance[2] <- 1L
ok(inherits(try(km_check_truth(bad), silent = TRUE), "try-error"), "contract: distance 0 must match the observed flags")
bad <- truth
bad$component_class <- NULL
ok(inherits(try(km_check_truth(bad), silent = TRUE), "try-error"), "contract: a missing field is refused")

# ---- 6. Strata helpers --------------------------------------------------------------------------------------
ok(identical(km_component_class(1 / c(0.2, 0.8)), c("rugged", "smooth")), "component class: wavelength 0.2 rugged, 0.8 smooth")
ok(identical(km_component_class(1 / c(0.2, 0.4, 1.6)), c("rugged", "rugged", "smooth")),
   "component class, J = 3: 0.2 and 0.4 rugged (at or above the log middle), 1.6 smooth")
ok(identical(km_component_class(1 / c(0.2, 0.4, 0.8)), c("rugged", "rugged", "smooth")) &&
     identical(km_component_class(1 / c(0.4, 0.8, 1.6)), c("rugged", "rugged", "smooth")) &&
     identical(km_component_class(1 / c(0.8, 0.4, 0.2)), c("smooth", "rugged", "rugged")),
   "F5: a component exactly on the log middle (0.4 in {0.2, 0.4, 0.8}; 0.8 in {0.4, 0.8, 1.6}) is rugged, in any order")
ok(identical(km_component_class(exp(c(0, 1 - 1e-12, 2))), c("smooth", "rugged", "rugged")) &&
     identical(km_component_class(exp(c(0, 1 - 1e-6, 2))), c("smooth", "smooth", "rugged")),
   "F5: the tolerance is 1e-9 on the log scale")
ok(identical(km_component_class(c(1, 2)), c("smooth", "rugged")), "component class, M-F: c1 smooth, c2 rugged")
ok(all(is.na(km_component_class(c(3, 3)))), "component class: equal ruggedness gives no class")
ok(identical(km_edge_dom_stratum(c(NA, 1L, 1L, 2L), c(NA, 2L, 1L, 2L), c("smooth", "rugged")),
             c("single", "border", "smooth", "rugged")), "edge stratum: single, border, smooth, rugged")
ok(identical(km_patches_stratum(c(NA, 1, 2, 5)), c("no gate", "1", "2+", "2+")), "patches stratum")

# ---- 7. Whole landscape: exact agreement with the benchmark scorer ---------------------------------------
stt <- new.env()
sys.source(file.path(code_rc, "rc", "own", "benchmark", "sparse_two_timepoint", "landscape.R"), envir = stt)
sys.source(file.path(code_rc, "rc", "own", "benchmark", "sparse_two_timepoint", "score.R"), envir = stt)
set.seed(km_seed("d1|test|scorer"))
n_obs <- 25L
labs <- character(0)
while (length(labs) < 125L) labs <- unique(c(labs, paste(sample(1:6, 4, TRUE), collapse = ".")))
labs <- labs[1:125]
sn <- data.frame(karyotype = labs, distance = rep(0:2, c(n_obs, 50, 50)),
                 count_t0 = c(rpois(n_obs, 4), rep(0, 100)), count_t1 = c(rpois(n_obs, 4) + 1, rep(0, 100)),
                 in_benchmark = TRUE, partner = FALSE, stringsAsFactors = FALSE)
sn$fitness <- c(runif(120, 0.2, 1.2), -0.05, -0.2, 0.3, 0.4, 0.5)
sn$rate <- ifelse(sn$fitness > 0, log1p(sn$fitness * 0.1) / 0.1, NA_real_)
sp <- data.frame(karyotype = labs, fitness = sn$rate + rnorm(125, 0, 0.1), sd = runif(125, 0.02, 0.2))
sp$fitness[c(40, 90)] <- NA
sp$sd[c(30, 31, 100)] <- NA
mine <- km_whole_landscape(sn, sp)
keep <- is.finite(sn$rate)
ref <- stt$stt_score_predictions(sn[keep, c("karyotype", "distance", "count_t0", "count_t1")], sn$rate[keep],
                                 data.frame(karyotype = sp$karyotype, fitness = sp$fitness, fitness_sd = sp$sd))$metrics
same <- vapply(0:2, function(d) {
  a <- mine[mine$distance == d, ]
  b <- ref[ref$stratum == paste0("d", d), ]
  near(c(a$rmse, a$rmse_zero, a$spearman, a$coverage95, a$n_nodes, a$interval_fraction, a$prediction_fraction),
       c(b$rmse, b$rmse_zero, b$spearman, b$coverage95, b$n_nodes, b$interval_fraction, b$prediction_fraction), 1e-14)
}, logical(1))
ok(all(same) && mine$left_out_nonpositive[1] == 2,
   "whole landscape equals the benchmark scorer (rmse, rmse_zero, Spearman, coverage, counts) at d0-d2; 2 f <= 0 left out")
# F6: edge scores on a lattice with many one-copy pairs (2 chromosomes, copies 1-8; distances assigned at random)
gk <- expand.grid(a = 1:8, b = 1:8)
gl <- paste(gk$a, gk$b, sep = ".")
gd <- c(rep(0L, 12), sample(rep(1:2, 26)))
gn <- data.frame(karyotype = gl, distance = gd, count_t0 = ifelse(gd == 0L, rpois(64, 3) + 1, 0),
                 count_t1 = ifelse(gd == 0L, rpois(64, 3), 0), in_benchmark = TRUE, partner = FALSE, stringsAsFactors = FALSE)
gn$fitness <- runif(64, 0.2, 1.2)
gn$fitness[c(20, 40)] <- c(-0.1, 0)
gn$rate <- ifelse(gn$fitness > 0, log1p(gn$fitness * 0.1) / 0.1, NA_real_)
gn$rate[gn$karyotype %in% c("1.1", "1.2", "2.1")] <- 1   # ties: edges with a true difference of 0
gp <- data.frame(karyotype = gl, fitness = gn$rate + rnorm(64, 0, 0.05), sd = 0.05)
gm <- km_whole_landscape(gn, gp)
gk2 <- is.finite(gn$rate)
gr <- stt$stt_score_predictions(gn[gk2, c("karyotype", "distance", "count_t0", "count_t1")], gn$rate[gk2],
                                data.frame(karyotype = gp$karyotype, fitness = gp$fitness, fitness_sd = gp$sd))$metrics
same_e <- vapply(0:2, function(d) {
  a <- gm[gm$distance == d, ]
  b <- gr[gr$stratum == paste0("d", d), ]
  a$n_edges == b$n_edges && a$n_edges >= 5 &&
    near(c(a$edge_rmse, a$edge_rmse_zero, a$edge_rmse / a$edge_rmse_zero, a$edge_sign_accuracy),
         c(b$edge_rmse, b$edge_rmse_zero, b$edge_rmse / b$edge_rmse_zero, b$edge_sign_accuracy), 1e-14) &&
    near(a$edge_rmse_rel_zero, a$edge_rmse / a$edge_rmse_zero)
}, logical(1))
ok(all(same_e), "F6: edge RMSE, edge RMSE of zero, their ratio (N-d) and edge sign accuracy (N-b) equal the benchmark scorer at d0-d2")
fe <- km_whole_landscape(gn[gn$distance == 0L | gn$karyotype %in% gl[gd == 1L][1:2], ], gp)
ok(all(is.na(fe$edge_rmse[fe$n_edges < 5])) && all(is.na(fe$edge_sign_accuracy[fe$n_edges < 5])),
   "F6: fewer than 5 edges at a distance give missing edge scores")
sp2 <- sp
sp2$fitness[1:n_obs] <- NA
w2 <- km_whole_landscape(sn, sp2)
ok(all(near(w2$rmse, w2$rmse_zero)) && all(w2$prediction_fraction == 0),
   "a fit without the reference karyotypes scores as zero everywhere: RMSE = RMSE of zero")
sp3 <- sp
sp3$fitness <- 1
ok(all(km_whole_landscape(sn, sp3)$spearman == 0), "a flat prediction has Spearman 0")

# ---- 8. Pairing, gain sign, evaluable -------------------------------------------------------------------------
st <- data.frame(dataset_id = c("d1", "d1", "d2", "d2", "d3", "d3", "d4", "d5"),
                 base_id = c("b1", "b1", "b1", "b1", "b2", "b2", "b2", "b3"),
                 variant = c("default", "O-L1", "default", "O-L1", "default", "O-L1", "default", "O-L1"),
                 status = c("ok", "ok", "ok", "error", "ok", "ok", "ok", "ok"),
                 truth_valid = c(TRUE, TRUE, TRUE, TRUE, FALSE, FALSE, TRUE, TRUE),
                 r_large_all = c(0.5, 0.7, 0.5, NA, 0.4, 0.9, 0.3, 0.6),
                 rmse_d1 = c(1, 0.9, 1, NA, 1, 0.5, 1, 0.8), stringsAsFactors = FALSE)
pr <- km_pair(st, "O-L1", "default", "r_large_all")
ok(near(pr$paired[pr$dataset_id == "d1"], 0.2) && pr$evaluable[pr$dataset_id == "d1"],
   "paired gain = oracle - default: +0.2 when the oracle recovers more")
ok(identical(pr$reason, c("", "error_a", "truth_invalid", "missing_a", "missing_b")),
   "not evaluable: error of either fit, invalid truth, a missing fit")
pg <- km_pair(st, "O-L1", "default", "rmse_d1", "rmse_gain")
ok(near(pg$paired[pg$dataset_id == "d1"], 0.1) && sum(pg$evaluable) == 1L,
   "RMSE gain g = 1 - RMSE(oracle) / RMSE(default) = 0.1 when the oracle's error is lower")
pn <- km_pair(transform(st, r_large_all = rev(r_large_all)), "O-L1", "default", "r_large_all")
ok(pn$paired[1] < 0 || !pn$evaluable[1], "a lower oracle value gives a negative gain")

# ---- 9. Bootstrap ---------------------------------------------------------------------------------------------
before <- .Random.seed
b1 <- km_boot_median(paste0("b", 1:11), 1:11, "d1|test|boot")
b2 <- km_boot_median(rev(paste0("b", 1:11)), rev(1:11), "d1|test|boot")
ok(identical(b1, b2), "bootstrap reproducible and independent of input order (same key)")
ok(identical(.Random.seed, before), "bootstrap leaves the caller's random-number state unchanged")
ok(near(b1[["median"]], 6) && b1[["ci_low"]] < 6 && b1[["ci_high"]] > 6 && b1[["n_base"]] == 11,
   "median of 1..11 is 6, with an interval around it")
# With 10,000 resamples the percentile interval of a median of 11 integers is the same for most
# seeds; 20 resamples show that the key sets the draws.
b3a <- km_boot_median(paste0("b", 1:11), sqrt(1:11), "d1|test|boot", n_boot = 20L)
b3b <- km_boot_median(paste0("b", 1:11), sqrt(1:11), "d1|test|boot|other", n_boot = 20L)
ok(!identical(b3a, b3b) && identical(b3a, km_boot_median(paste0("b", 1:11), sqrt(1:11), "d1|test|boot", n_boot = 20L)),
   "another key draws other resamples; the same key the same ones (20 resamples)")
b4 <- km_boot_median(paste0("b", 1:12), rep(3, 12), "d1|test|boot")
ok(near(unname(b4[c("median", "ci_low", "ci_high")]), c(3, 3, 3)), "constant values give a zero-width interval")
cl <- km_cell(c("b1", "b1", "b2", "b3", "b4"), c(1, 3, 2, 2, NA), "d1|test|cell")
ok(cl$n_base == 3 && cl$n_datasets == 4 && is.na(cl$median) && cl$few, "cell: base-landscape means; fewer than 5 base landscapes -> not shown")

# ---- 10. The level rule on constructed tables -----------------------------------------------------------------
cond_of <- c(patchy = "MG-J2-P2-g", chr = "MD-G0p8-chr-x2", ctx = "MD-G0p8-ctx-x2", iso = "MD-G0p8-iso-x2",
             ctrl = "G-w0p8")
# gains: named list variant -> function(base index) giving the paired change for that variant
make_stats <- function(group, n_base, gains, rmse_g = list(), level = "lit2", arm = "oracle", n_ds = 2L, tag = "") {
  rows <- list()
  for (b in seq_len(n_base)) for (d in seq_len(n_ds)) {
    id <- sprintf("%s%s_%s_b%02d_d%d", tag, group, level, b, d)
    base <- 0.4 + 0.01 * d
    vals <- c(default = base, B7b = base + 0.05)
    rm1 <- c(default = 1, B7b = 1)
    for (lv in c("L1", "L2", "L3", "L4")) {
      o <- paste0("O-", lv)
      vals[o] <- base + (if (!is.null(gains[[o]])) gains[[o]](b) else 0)
      vals[paste0(o, "+B7b")] <- base + 0.05 + (if (!is.null(gains[[paste0(o, "+B7b")]])) gains[[paste0(o, "+B7b")]](b) else 0)
      rm1[o] <- 1 - (if (!is.null(rmse_g[[o]])) rmse_g[[o]](b) else 0)
      rm1[paste0(o, "+B7b")] <- 1 - (if (!is.null(rmse_g[[paste0(o, "+B7b")]])) rmse_g[[paste0(o, "+B7b")]](b) else 0)
    }
    rows[[length(rows) + 1L]] <- data.frame(dataset_id = id, base_id = sprintf("%s%s_b%02d", tag, group, b),
                                            condition_id = cond_of[[group]], rate_level = level, arm = arm,
                                            variant = names(vals), status = "ok", truth_valid = TRUE,
                                            r_large_all = unname(vals), rmse_d1 = unname(rm1[names(vals)]),
                                            stringsAsFactors = FALSE)
  }
  do.call(rbind, rows)
}
jit <- function(b) 0.002 * ((b %% 5) - 2)
case <- rbind(
  # patchy, 12 base landscapes: L1 passes both items; L3 passes item 1 but item 2 is 0.04 (< 0.05);
  # L4: R-large gain 0, RMSE gain 0.10 and crossed 0.03 (>= 0.025): goes on by the RMSE route
  make_stats("patchy", 12, list(`O-L1` = function(b) 0.15 + jit(b), `O-L1+B7b` = function(b) 0.06 + jit(b),
                                `O-L3` = function(b) 0.15 + jit(b), `O-L3+B7b` = function(b) 0.04 + jit(b)),
             list(`O-L4` = function(b) 0.10 + jit(b), `O-L4+B7b` = function(b) 0.03 + jit(b))),
  # chr, 9 base landscapes only (18 data sets): L2 has a large gain but is not evaluable
  make_stats("chr", 9, list(`O-L2` = function(b) 0.5, `O-L2+B7b` = function(b) 0.5)),
  # ctx, 12 base landscapes: median 0.12 but 5 landscapes at -0.5: interval not above 0 (L1 item 1 fails)
  make_stats("ctx", 12, list(`O-L1` = function(b) if (b <= 5) -0.5 else 0.12, `O-L1+B7b` = function(b) 0.2)),
  # lit4, r1 and default-arm rows with huge gains must not decide anything
  make_stats("chr", 12, list(`O-L2` = function(b) 1, `O-L2+B7b` = function(b) 1), level = "lit4"),
  make_stats("chr", 12, list(`O-L2` = function(b) 1, `O-L2+B7b` = function(b) 1), level = "r1"),
  make_stats("chr", 12, list(`O-L2` = function(b) 1, `O-L2+B7b` = function(b) 1), arm = "default", tag = "def"),
  # iso, ctrl: no gain anywhere
  make_stats("iso", 12, list()), make_stats("ctrl", 12, list(`O-L1` = function(b) 1, `O-L1+B7b` = function(b) 1)))
res <- km_level_rule(case)
v <- res$verdict
cells <- res$cells
cell <- function(level, group, route, item, set = "lit1-3") cells[cells$level == level & cells$group == group &
                                                                     cells$route == route & cells$item == item & cells$rate_set == set, ]
ok(v$goes_on[v$level == "L1"] && v$rlarge_groups_passed[v$level == "L1"] == "patchy",
   "L1 goes on: patchy item 1 (median 0.15, interval above 0) and item 2 (0.06 >= 0.05)")
ok(!v$goes_on[v$level == "L3"] && cell("L3", "patchy", "rlarge", "item1")$status == "pass" &&
     cell("L3", "patchy", "rlarge", "item2")$status == "fail", "L3 closes: item 1 passes, crossed gain 0.04 < 0.05 fails")
ok(!v$goes_on[v$level == "L2"] && cell("L2", "chr", "rlarge", "item1")$status == "not evaluable" &&
     cell("L2", "chr", "rlarge", "item1")$n_base == 9, "L2 closes: 9 base landscapes (< 10) -> not evaluable, not passed")
ok(nrow(cell("L2", "chr", "rlarge", "item1", "r1")) == 1 && !cell("L2", "chr", "rlarge", "item1", "r1")$decides &&
     near(cell("L2", "chr", "rlarge", "item1", "r1")$median, 1), "r1 is shown beside (gain 1) and decides nothing")
ok(!any(cells$rate_set == "lit4"), "lit4 rows enter no cell of the level rule")
ok(cell("L1", "ctx", "rlarge", "item1")$median >= 0.10 && cell("L1", "ctx", "rlarge", "item1")$ci_low <= 0 &&
     cell("L1", "ctx", "rlarge", "item1")$status == "fail", "median 0.12 with the interval reaching 0 fails item 1")
ok(v$goes_on[v$level == "L4"] && v$rmse_groups_passed[v$level == "L4"] == "patchy" && v$rlarge_groups_passed[v$level == "L4"] == "",
   "L4 goes on by the RMSE route alone: g = 0.10 >= 0.05 with interval above 0, crossed g = 0.03 >= 0.025")
ok(nrow(cell("L1", "ctrl", "rlarge", "item1")) == 1 && !cell("L1", "ctrl", "rlarge", "item1")$decides &&
     !cell("L1", "ctrl", "rlarge", "item1")$judged_group && cell("L1", "ctrl", "rlarge", "item1")$status == "pass" &&
     !cell("L1", "ctrl", "rlarge", "item1", "lit2")$decides,
   "F4: a group outside the level's groups (ctrl for L1) has its pooled lit1-3 cell, which decides nothing")
ok(v$beside_rlarge_would_pass[v$level == "L1"] == "ctrl" && v$rlarge_groups_passed[v$level == "L1"] == "patchy",
   "F4: the verdict names the group shown beside that would have passed (ctrl), and it does not decide")
case2 <- case
sel <- case2$condition_id == "MG-J2-P2-g" & case2$variant == "O-L4+B7b" & case2$rate_level == "lit2"
case2$rmse_d1[sel] <- 1 - 0.02
v2 <- km_level_rule(case2)$verdict
ok(!v2$goes_on[v2$level == "L4"], "L4 RMSE route: crossed g = 0.02 < 0.025 fails, so L4 closes")
case3 <- case
sel <- case3$condition_id == "MG-J2-P2-g" & case3$variant == "O-L1" & case3$rate_level == "lit2" &
  grepl("_b0[1-6]_d1$", case3$dataset_id)
case3$status[sel] <- "error"
c3 <- km_level_rule(case3)$cells
x <- c3[c3$level == "L1" & c3$group == "patchy" & c3$route == "rlarge" & c3$item == "item1" & c3$rate_set == "lit1-3", ]
ok(x$n_error == 6 && x$n_datasets == 18 && x$n_base == 12, "recorded errors leave the paired comparison and are counted (6 of 24)")
r1 <- km_level_rule(case)$cells
ok(identical(r1$median, cells$median) && identical(r1$ci_low, cells$ci_low), "the level rule is reproducible (seeded by key)")

# ---- 10b. Fix round of D3 (F4, F7, F8, F16) -------------------------------------------------------------------
# F7: a table with the alfak baseline fits; a column `group` with another meaning
cm <- case
cm$method <- "karst"
ab <- cm[cm$variant == "default", ]
ab$method <- "alfak-dev"
ab$r_large_all <- -5
cm2 <- rbind(cm, ab)
cm2$group <- "something else"
rm7 <- km_level_rule(cm2)
ok(rm7$n_rows_other_methods == nrow(ab) && identical(rm7$verdict, km_level_rule(case)$verdict) &&
     identical(rm7$cells$median, km_level_rule(case)$cells$median),
   "F7: rows of other methods are left out (counted); a `group` column of the input is ignored (derived from condition_id)")
# F8: planned data sets with no record of either variant are counted as missing
pl <- unique(case[, c("dataset_id", "base_id", "condition_id", "rate_level", "arm", "variant")])
extra <- pl[pl$condition_id == "MG-J2-P2-g" & pl$rate_level == "lit2" & pl$variant %in% c("default", "O-L1"), ][1:2, ]
extra$dataset_id <- c("ghost_patchy_d1", "ghost_patchy_d1")
extra$base_id <- "ghost_base"
pl2 <- rbind(pl, extra)
r8 <- km_level_rule(case, planned = pl2)
x8 <- r8$cells[r8$cells$level == "L1" & r8$cells$group == "patchy" & r8$cells$item == "item1" & r8$cells$rate_set == "lit1-3", ]
x0 <- cells[cells$level == "L1" & cells$group == "patchy" & cells$item == "item1" & cells$rate_set == "lit1-3", ]
ok(x8$n_pairs_planned == x0$n_pairs_planned + 1 && x8$n_missing == 1 && x8$n_datasets == x0$n_datasets &&
     identical(x8$median, x0$median), "F8: a planned data set with no fit record is counted as missing (planned 25, evaluable 24)")
pr8 <- km_pair(case[case$condition_id == "MG-J2-P2-g", ], "O-L1", "default", "r_large_all",
               planned = data.frame(dataset_id = "ghost", base_id = "gb"))
ok(pr8$reason[pr8$dataset_id == "ghost"] == "missing_both" && pr8$base_id[pr8$dataset_id == "ghost"] == "gb",
   "F8: km_pair marks a planned data set without records as missing_both")
# F16: a status of NA is an error, with no stop
st16 <- st
st16$status[1] <- NA
p16 <- km_pair(st16, "O-L1", "default", "r_large_all")
ok(p16$reason[p16$dataset_id == "d1"] == "error_b" && !p16$evaluable[p16$dataset_id == "d1"],
   "F16: status NA counts as not ok (an error), without stopping")
# arm "both" (design/RECORD_SPEC.md 1) counts for the oracle arm
cb <- case
cb$arm[cb$arm == "oracle" & cb$rate_level == "lit2"] <- "both"
ok(identical(km_level_rule(cb)$verdict$goes_on, v$goes_on), "rows filed with arm 'both' count for the oracle arm")

# ---- 10c. Edge cases of the rule (D3 F11) -----------------------------------------------------------------------
# Copied from log/D3_D1_work/03_rule.R section 5 (sha256 37cb7112bc455a8dabbe6a05a964175fd622beac0914b6e4aebd71c594e69e91),
# with the two FINDING checks turned into checks of the fixes (F4, F7).
cond_of <- c(cond_of, fmix = "MF-K-P4-s")
tab <- function(group, n_base, n_ds, vals = list(), rm = list(), level = "lit2", arm = "oracle", tag = "") {
  do.call(rbind, lapply(seq_len(n_base), function(b) do.call(rbind, lapply(seq_len(n_ds[(b - 1L) %% length(n_ds) + 1L]), function(d) {
    v <- setNames(rep(0, 12), km_variants); r <- setNames(rep(1, 12), km_variants)
    for (nm in names(vals)) v[nm] <- vals[[nm]][(b - 1L) %% length(vals[[nm]]) + 1L]
    for (nm in names(rm)) r[nm] <- rm[[nm]][(b - 1L) %% length(rm[[nm]]) + 1L]
    data.frame(dataset_id = sprintf("%s%s_%s_b%02d_d%d", tag, group, level, b, d), base_id = sprintf("%s%s_b%02d", tag, group, b),
               condition_id = cond_of[[group]], rate_level = level, arm = arm, variant = km_variants, status = "ok", truth_valid = TRUE,
               r_large_all = unname(v), rmse_d1 = unname(r), stringsAsFactors = FALSE)
  }))))
}
cellof <- function(res, level, group, item, set = "lit1-3") res$cells[res$cells$level == level & res$cells$group == group & res$cells$item == item & res$cells$rate_set == set, ]
goes <- function(res, level) res$verdict$goes_on[res$verdict$level == level]
# 5a. exactly at the smallest numbers
r <- km_level_rule(tab("chr", 10, 2, list(`O-L2` = 0.5, `O-L2+B7b` = 0.5)))
ok(cellof(r, "L2", "chr", "item1")$status == "pass" && goes(r, "L2"), "5a: exactly 10 base landscapes and 20 data sets: evaluable (L2 goes on)")
r <- km_level_rule(tab("chr", 10, c(2, 2, 2, 2, 2, 2, 2, 2, 2, 1), list(`O-L2` = 0.5, `O-L2+B7b` = 0.5)))
ok(cellof(r, "L2", "chr", "item1")$status == "not evaluable" && cellof(r, "L2", "chr", "item1")$n_datasets == 19 && !goes(r, "L2"), "5a: 10 base landscapes, 19 data sets: not evaluable, L2 closes")
r <- km_level_rule(tab("chr", 9, 5, list(`O-L2` = 0.5, `O-L2+B7b` = 0.5)))
ok(cellof(r, "L2", "chr", "item1")$status == "not evaluable" && cellof(r, "L2", "chr", "item1")$n_base == 9 && is.finite(cellof(r, "L2", "chr", "item1")$median), "5a: 9 base landscapes, 45 data sets: not evaluable (the median is still shown)")
r <- km_level_rule(tab("chr", 4, 6, list(`O-L2` = 0.5, `O-L2+B7b` = 0.5)))
ok(is.na(cellof(r, "L2", "chr", "item1")$median) && cellof(r, "L2", "chr", "item1")$status == "not evaluable", "5a: 4 base landscapes: no statistic shown, not evaluable")
# 5b. the median exactly at the threshold
r <- km_level_rule(tab("chr", 12, 2, list(`O-L2` = 0.1, `O-L2+B7b` = 0.05)))
ok(cellof(r, "L2", "chr", "item1")$status == "pass" && cellof(r, "L2", "chr", "item2")$status == "pass", "5b: median exactly 0.10 (item 1) and exactly 0.05 (item 2) pass (>=)")
t2 <- tab("chr", 12, 2, list(`O-L2` = 0.5, `O-L2+B7b` = 0.05)); t2$r_large_all[t2$variant == "default"] <- 0.4
ok(cellof(km_level_rule(t2), "L2", "chr", "item1")$status == "fail", "5b: a gain of 0.5 - 0.4 (0.09999999999999998) fails >= 0.10 (no tolerance; D3 F13)")
# 5c. interval touching 0
r <- km_level_rule(tab("chr", 12, 2, list(`O-L2` = c(rep(0, 5), rep(0.2, 7)), `O-L2+B7b` = 0.5)))
x <- cellof(r, "L2", "chr", "item1")
ok(x$median >= 0.10 && x$ci_low == 0 && x$status == "fail", "5c: the interval's lower end exactly 0 fails item 1 (needs > 0)")
# 5d. item 2 needs no interval
r <- km_level_rule(tab("chr", 12, 2, list(`O-L2` = 0.5, `O-L2+B7b` = c(rep(-1, 5), rep(0.05, 7)))))
x <- cellof(r, "L2", "chr", "item2")
ok(x$status == "pass" && x$ci_low < 0 && goes(r, "L2"), "5d: item 2 passes on the median alone (0.05) although its interval reaches below 0")
# 5e. the two items must pass in the same group
r <- km_level_rule(rbind(tab("patchy", 12, 2, list(`O-L1` = 0.5, `O-L1+B7b` = 0)), tab("chr", 12, 2, list(`O-L1` = 0, `O-L1+B7b` = 0.5))))
ok(!goes(r, "L1") && cellof(r, "L1", "patchy", "item1")$status == "pass" && cellof(r, "L1", "chr", "item2")$status == "pass", "5e: item 1 in patchy and item 2 in chr only: L1 does not go on")
# 5f. L4 routes
r <- km_level_rule(tab("ctx", 12, 2, list(`O-L4` = 0.2, `O-L4+B7b` = 0.1)))
ok(goes(r, "L4") && r$verdict$rlarge_groups_passed[4] == "ctx" && r$verdict$rmse_groups_passed[4] == "", "5f: L4 goes on by the R-large route alone")
r <- km_level_rule(tab("iso", 12, 2, rm = list(`O-L4` = 0.95, `O-L4+B7b` = 0.975)))
ok(goes(r, "L4") && r$verdict$rmse_groups_passed[4] == "iso", "5f: L4 RMSE route at the thresholds: g = 1 - 0.95 and 1 - 0.975 pass")
r <- km_level_rule(tab("iso", 12, 2, list(`O-L4` = 0.5), rm = list(`O-L4+B7b` = 0.5)))
ok(!goes(r, "L4"), "5f: item 1 of the R-large route and the crossing item of the RMSE route do not combine")
r <- km_level_rule(tab("iso", 12, 2, rm = list(`O-L1` = 0.5, `O-L1+B7b` = 0.5, `O-L3` = 0.5, `O-L3+B7b` = 0.5)))
ok(!any(r$verdict$goes_on) && !any(r$cells$route == "rmse" & r$cells$level != "L4"), "5f: the RMSE route exists for L4 only")
# 5g. RMSE of the reference 0; all oracle fits in error
t3 <- tab("patchy", 12, 2, rm = list(`O-L4` = 0.5, `O-L4+B7b` = 0.5)); t3$rmse_d1[t3$variant == "default"] <- 0
x <- cellof(km_level_rule(t3), "L4", "patchy", "rmse1")
ok(x$status == "not evaluable" && x$n_datasets == 0 && x$n_not_evaluable == 24, "5g: RMSE of the default exactly 0: g is missing, the data set leaves")
t4 <- tab("patchy", 12, 2, list(`O-L3` = 0.5, `O-L3+B7b` = 0.5)); t4$status[t4$variant == "O-L3"] <- "error"
x <- cellof(km_level_rule(t4), "L3", "patchy", "item1")
ok(x$status == "not evaluable" && x$n_error == 24 && !goes(km_level_rule(t4), "L3"), "5g: every oracle fit in error: not evaluable, the level closes; 24 errors counted")
# 5h. lit4, r1, default-arm rows and groups that are not judged decide nothing
r <- km_level_rule(rbind(tab("chr", 12, 2, list(`O-L2` = 1, `O-L2+B7b` = 1), level = "lit4"), tab("chr", 12, 2, list(`O-L2` = 1, `O-L2+B7b` = 1), level = "r1", tag = "r"),
                         tab("chr", 12, 2, list(`O-L2` = 1, `O-L2+B7b` = 1), arm = "default", tag = "d"), tab("fmix", 12, 2, list(`O-L1` = 1, `O-L1+B7b` = 1))))
ok(!any(r$verdict$goes_on) && cellof(r, "L2", "chr", "item1")$status == "not evaluable", "5h: lit4, r1, default-arm rows and a group that is not judged (fmix for L1) decide nothing")
ok(nrow(cellof(r, "L1", "fmix", "item1", "lit1-3")) == 1 && !cellof(r, "L1", "fmix", "item1", "lit1-3")$decides &&
     r$verdict$beside_rlarge_would_pass[1] == "fmix", "5h (F4): fmix for L1 has its pooled lit1-3 cell shown beside; it would pass and decides nothing")
# 5i. inputs the contract does not allow
t5 <- tab("chr", 12, 2, list(`O-L2` = 1, `O-L2+B7b` = 1)); t5$method <- "karst"
t5b <- t5[t5$variant == "default", ]; t5b$method <- "alfak-dev"
e <- try(km_level_rule(rbind(t5, t5b)), silent = TRUE)
ok(!inherits(e, "try-error") && goes(e, "L2") && e$n_rows_other_methods == 24, "5i (F7): the alfak baseline rows are left out; no stop")
t7 <- tab("chr", 12, 2, list(`O-L2` = 1, `O-L2+B7b` = 1)); t7$status[t7$variant == "O-L2"][1:3] <- "OK"
x <- cellof(km_level_rule(t7), "L2", "chr", "item1")
ok(x$n_error == 3 && x$n_datasets == 21, "5i: a status other than 'ok' (here 'OK') is treated as an error")
# 5j. r1 beside: one record per data set and variant when both arms hold it
tr <- rbind(tab("chr", 12, 2, list(`O-L2` = 0.3, `O-L2+B7b` = 0.3), level = "r1"), tab("chr", 12, 2, list(`O-L2` = 0.9, `O-L2+B7b` = 0.9), level = "r1", arm = "default"))
x <- cellof(km_level_rule(tr), "L2", "chr", "item1", "r1")
ok(nrow(x) == 1 && near(x$median, 0.3) && !x$decides, "5j: r1 rows in both arms: the oracle arm's record is kept, shown beside, decides nothing")

# ---- 11. Fit health ---------------------------------------------------------------------------------------------
recs <- data.frame(rate_level = c("lit1", "lit1", "lit1", "lit4", "lit4"), arm = "oracle", method = "karst",
                   variant = "default", status = c("ok", "ok", "error", "error", "error"),
                   convergence = c(0, 1, NA, NA, NA), seconds = c(10, 30, 5, 2, 4), stringsAsFactors = FALSE)
plan <- data.frame(rate_level = c(rep("lit1", 4), rep("lit4", 2)), arm = "oracle", method = "karst", variant = "default")
fh <- km_fit_health(recs, plan)
ok(fh$n_records[fh$rate_level == "lit1"] == 3 && fh$n_missing[fh$rate_level == "lit1"] == 1 &&
     fh$n_error[fh$rate_level == "lit1"] == 1 && near(fh$share_code1[fh$rate_level == "lit1"], 0.5) &&
     near(fh$median_seconds[fh$rate_level == "lit1"], 10), "fit health lit1: 3 records, 1 missing, 1 error, code 1 in 1 of 2 ok fits")
ok(fh$n_error[fh$rate_level == "lit4"] == 2 && near(fh$share_error[fh$rate_level == "lit4"], 1), "fit health lit4: errors counted by level")

cat(sprintf("\n%d failed; %.1f s\n", fails, proc.time()[["elapsed"]] - started))
if (fails) quit(status = 1L)
