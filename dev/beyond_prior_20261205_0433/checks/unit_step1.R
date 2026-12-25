# Unit tests of the step-1 measures, tables and step-3 rule (brief W1.3), on
# toy data with known answers, plus three checks on driver-study data sets.
# Written by W1.3 (claude-opus-5-5). Light R, one process.
#
#   Rscript checks/unit_step1.R            all tests except the E1 refit
#   BP_UNIT_E1=1 Rscript checks/unit_step1.R   also the E1 check (one local
#                                              fit with DRV/lib_base, ~1-2 min)
# Output: checks/out/unit_step1.txt (and the console).

file_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
if (!length(file_arg)) file_arg <- paste0("--file=", normalizePath("checks/unit_step1.R"))
study <- normalizePath(file.path(dirname(normalizePath(sub("^--file=", "", file_arg[1L]))), ".."))
drv <- normalizePath(file.path(study, "..", "driver_landscape_20261204_1610"))
repo <- normalizePath(file.path(study, "..", ".."))
source(file.path(study, "R", "bp_measures.R"))
source(file.path(study, "R", "bp_analyse.R"))
bp_source_drv(drv, repo)
source(file.path(drv, "R", "dl_analyse.R"))   # dl_bootstrap(), the driver study's bootstrap, for comparison

out_dir <- file.path(study, "checks", "out")
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
log_lines <- character()
say <- function(...) { line <- paste0(...); cat(line, "\n"); log_lines <<- c(log_lines, line) }
results <- data.frame(test = character(), pass = logical(), detail = character(), stringsAsFactors = FALSE)
check <- function(name, cond, detail = "") {
  ok <- isTRUE(cond)
  results[nrow(results) + 1L, ] <<- list(name, ok, detail)
  say(sprintf("[%s] %s%s", if (ok) "PASS" else "FAIL", name, if (nzchar(detail)) paste0("  (", detail, ")") else ""))
}
near <- function(a, b, tol = 1e-12) isTRUE(all(abs(a - b) < tol)) && length(a) == length(b)
say("unit_step1.R run at ", format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z"))

# ---- 1. Major-level recovery: 1 for the truth, 0.5 for halved predictions -----------------
drv1 <- list(chr = 1L, dir = 1L, ref = 2L)
kar <- c("3.2.2", "3.3.2", "4.2.2", "2.2.2", "2.1.2", "1.2.2")       # u = 1, 1, 2, 0, 0, -1
st <- data.frame(karyotype = kar, major = c(TRUE, TRUE, TRUE, TRUE, TRUE, TRUE),
                 count_t0 = c(1, 0, 4, 10, 5, 3), count_t1 = c(3, 6, 2, 10, 5, 3),
                 expected_t0 = c(1, 0, 4, 10, 5, 3), expected_t1 = c(3, 6, 2, 10, 5, 3), stringsAsFactors = FALSE)
truth <- stats::setNames(c(1.4, 1.6, 1.5, 1.0, 1.1, 0.7), kar)
pred <- function(f) data.frame(karyotype = kar, fitness = f, stringsAsFactors = FALSE)
r_truth <- bp_major_recovery(st, pred(truth), truth, drv1)
r_half <- bp_major_recovery(st, pred(truth / 2), truth, drv1)
r_shift <- bp_major_recovery(st, pred(truth + 7), truth, drv1)
check("recovery = 1 for predictions equal to the truth", near(r_truth$major_recovery, 1))
check("recovery = 0.5 for halved predictions", near(r_half$major_recovery, 0.5))
check("recovery unchanged by a constant shift (relative fitness)", near(r_shift$major_recovery, 1))
check("u = -1 major is neither favoured nor reference", r_truth$n_fav_major == 3 && r_truth$n_ref_major == 2)

# ---- 2. The weights: count_t0 + count_t1 -----------------------------------------------------
# Favoured A (w = 1 + 3 = 4, truth 2, pred 2), B (w = 0 + 6 = 6, truth 3, pred 1); reference C
# (w = 20, truth 1, pred 1). True diff = (4*2 + 6*3)/10 - 1 = 1.6; fitted = (4*2 + 6*1)/10 - 1 = 0.4;
# recovery = 0.25. Unweighted would give 0.5/1.5 = 0.333; t0-only weights 1/1 = 1; t1-only 0.0625/1.25... .
kw <- c("3.2.2", "3.3.2", "2.2.2")
stw <- data.frame(karyotype = kw, major = TRUE, count_t0 = c(1, 0, 10), count_t1 = c(3, 6, 10),
                  expected_t0 = 0, expected_t1 = 0, stringsAsFactors = FALSE)
rw <- bp_major_recovery(stw, data.frame(karyotype = kw, fitness = c(2, 1, 1)), stats::setNames(c(2, 3, 1), kw), drv1)
check("weights count_t0 + count_t1: recovery 0.25, true diff 1.6, fitted diff 0.4",
      near(rw$major_recovery, 0.25) && near(rw$true_diff, 1.6) && near(rw$fit_diff, 0.4),
      sprintf("recovery %.6f", rw$major_recovery))
stw0 <- stw
stw0$count_t0[1] <- 0
stw0$count_t1[1] <- 0
rw0 <- bp_major_recovery(stw0, data.frame(karyotype = kw, fitness = c(2, 1, 1)), stats::setNames(c(2, 3, 1), kw), drv1)
check("a favoured major with zero weight does not count (recovery = (1-1)/(3-1) = 0)", near(rw0$major_recovery, 0))
check("no reference major: NA with a reason",
      is.na(bp_major_recovery(stw[1:2, ], data.frame(karyotype = kw, fitness = 1:3), stats::setNames(c(2, 3, 1), kw), drv1)$major_recovery))

# ---- 3. Inflation: 0 for expected = counted (names after ruling 12:19 item 1, AU-2) -------------
inf0 <- bp_inflation(st, drv1)
check("inflation_primary (domain class u >= 1) = 0 for expected = counted", near(inf0$inflation_primary, 0))
check("inflation_fav_majors = 0 and inflation_risers = 0 for expected = counted",
      near(inf0$inflation_fav_majors, 0) && near(inf0$inflation_risers, 0))
st2 <- st
st2$expected_t0 <- st2$count_t0
st2$expected_t0[st2$karyotype == "3.3.2"] <- 9.5   # counted 0
inf1 <- bp_inflation(st2, drv1)
# states with u >= 1 (all majors here): 3.2.2 (exp 1, cnt 1), 3.3.2 (9.5, 0), 4.2.2 (4, 4): log(15/5.5)
check("inflation = log((sum expected + 0.5)/(sum counted + 0.5)) over the favoured class",
      near(inf1$inflation_primary, log(15 / 5.5)) && near(inf1$inflation_fav_majors, log(15 / 5.5)), sprintf("%.6f", inf1$inflation_primary))
st3 <- st2
st3$major[st3$karyotype == "4.2.2"] <- FALSE        # not a major: stays in the primary (domain) set, leaves the majors' set
inf3 <- bp_inflation(st3, drv1)
check("PRIMARY = every domain state with u >= 1; SECONDARY inflation_fav_majors = favoured majors only",
      near(inf3$inflation_primary, log(15 / 5.5)) && near(inf3$inflation_fav_majors, log((1 + 9.5 + 0.5) / (1 + 0 + 0.5))))
check("no column named inflation_domain any more (AU-2)", !"inflation_domain" %in% names(inf3))

# ---- 4. The riser filter ------------------------------------------------------------------------
kr <- c("3.2.2", "3.3.2", "2.2.2", "2.3.2", "2.2.3", "3.2.3")
sr <- data.frame(karyotype = kr, major = c(TRUE, TRUE, TRUE, TRUE, FALSE, TRUE),
                 count_t0 = c(2, 3, 0, 0, 0, 1), count_t1 = c(5, 10, 4, 5, 9, 8),
                 expected_t0 = c(5.5, 3, 7, 1.5, 9, 0.5), expected_t1 = 0, stringsAsFactors = FALSE)
# risers: 3.2.2 (2 -> 5), 2.3.2 (0 -> 5), 3.2.3 (1 -> 8). Not: 3.3.2 (3 cells at t0), 2.2.2 (4 at t1),
# 2.2.3 (not a major). Values: log(6/2.5), log(2/0.5), log(1/1.5); favoured (u >= 1): 3.2.2, 3.2.3.
ir <- bp_inflation(sr, drv1)
check("riser filter: majors with count_t0 <= 2 and count_t1 >= 5 (3 of 6)", ir$n_risers == 3 && ir$n_risers_favoured == 2)
check("inflation_risers = mean of per-riser log((exp+.5)/(cnt+.5))",
      near(ir$inflation_risers, mean(c(log(6 / 2.5), log(2 / 0.5), log(1 / 1.5)))) &&
        near(ir$inflation_risers_favoured, mean(c(log(6 / 2.5), log(1 / 1.5)))))
check("boundaries: count_t0 = 2 and count_t1 = 5 are risers; count_t0 = 3 or count_t1 = 4 are not",
      ir$n_risers == 3)

# ---- 5. Edge measures and kinds of pair -------------------------------------------------------
ed <- data.frame(lo = paste0("k", 1:6), hi = paste0("h", 1:6), favoured = TRUE,
                 lo_observed = c(TRUE, TRUE, FALSE, TRUE, FALSE, TRUE), hi_observed = c(TRUE, FALSE, FALSE, TRUE, TRUE, TRUE),
                 dr = c(0.5, 0.4, 0.3, 0.6, 0.2, 0.1), dr_driver = c(0.4, 0.4, 0.2, 0.5, 0.25, 0.05), stringsAsFactors = FALSE)
pr <- function(dp) data.frame(karyotype = c(ed$lo, ed$hi), fitness = c(rep(0, 6), dp), stringsAsFactors = FALSE)
em1 <- bp_edge_measures(ed, pr(ed$dr_driver), rep("domain_nonmajor", 6))
em2 <- bp_edge_measures(ed, pr(ed$dr), rep("domain_nonmajor", 6))
em3 <- bp_edge_measures(ed, pr(0.5 * ed$dr_driver), rep("domain_nonmajor", 6))
check("driver_part_all = 1 when dp = dr_driver", near(em1$value[em1$measure == "driver_part_all"], 1))
check("m1_all = 1 when dp = dr (the driver study's M1_all)", near(em2$value[em2$measure == "m1_all"], 1))
check("driver_part_all = 0.5 when dp = dr_driver / 2", near(em3$value[em3$measure == "driver_part_all"], 0.5))
check("a kind with fewer than 5 edges is NA (major_major: 0 edges)", is.na(em1$value[em1$measure == "driver_part_major_major"]))
check("m1_all agrees with the driver study's dl_m1() version all",
      near(em2$value[em2$measure == "m1_all"], dl_m1(cbind(ed, both_observed = ed$lo_observed & ed$hi_observed,
                                                          n_observed = ed$lo_observed + ed$hi_observed, dp_x = ed$dr), "x")$value[1]))
dom <- data.frame(karyotype = c("k1", "h1", "k2", "k4", "h4", "h6"), major = c(TRUE, TRUE, TRUE, TRUE, FALSE, FALSE))
# edge 1: both in domain, both majors; 2: hi unobserved and outside -> unseen; 3: both unobserved outside ->
# unseen; 4: in domain, h4 not major; 5: hi observed outside -> observed_outside (precedence over unseen);
# 6: lo observed outside (k6 not in domain) -> observed_outside.
kd <- bp_pair_kind(ed, dom)
check("kinds of pair with precedence observed_outside > unseen_outside > major_major > domain_nonmajor",
      identical(kd, c("major_major", "unseen_outside", "unseen_outside", "domain_nonmajor", "observed_outside", "observed_outside")),
      paste(kd, collapse = ","))

# ---- 6. Pairing, the bootstrap's resampled set, "not enough data" ----------------------------
mk_info <- function(n_land, timings = "a", effects = c(1.3, 2), test = "P-A", per = 1L) {
  g <- expand.grid(k = seq_len(n_land), timing = timings, effect = effects, rep = seq_len(per), stringsAsFactors = FALSE)
  data.frame(dataset_id = sprintf("L%02d_%s_%s_%d", g$k, g$timing, g$effect, g$rep), set = "TB-D",
             landscape_id = sprintf("L%02d", g$k), timing = g$timing, effect = g$effect, role = "driver", test = test,
             stringsAsFactors = FALSE)
}
info12 <- mk_info(12, per = 2L)
# A0 value 0.5; V = A0 + 0.2 + noise per data set; one V fit failed (no value) on L01's first data set.
noise <- function(id) (as.integer(factor(id, levels = sort(unique(info12$dataset_id)))) %% 5 - 2) * 0.01
vals <- rbind(data.frame(dataset_id = info12$dataset_id, label = "A0", measure = "m", value = 0.5, n = NA),
              data.frame(dataset_id = info12$dataset_id, label = "B3@A0", measure = "m", value = 0.7 + noise(info12$dataset_id), n = NA))
failed_id <- info12$dataset_id[1]
vals <- vals[!(vals$dataset_id == failed_id & vals$label == "B3@A0"), ]
fits12 <- data.frame(dataset_id = rep(info12$dataset_id, 2), label = rep(c("A0", "B3@A0"), each = nrow(info12)),
                     available = TRUE, failed = FALSE, convergence = 0L, stringsAsFactors = FALSE)
fits12$failed[fits12$dataset_id == failed_id & fits12$label == "B3@A0"] <- TRUE
idx <- bp_value_index(vals)
cidx <- bp_conv_index(fits12)
x <- bp_paired(idx, cidx, info12$dataset_id, "B3@A0", "A0", "m")
check("pairing: a failed fit's data set has no paired value", is.na(x[[failed_id]]) && sum(is.finite(x)) == nrow(info12) - 1L)
check("pairing: paired value = variant - baseline in the same data set", near(x[[info12$dataset_id[2]]], 0.2 + noise(info12$dataset_id[2])))
cell_ns <- list(rows = info12[info12$effect == 2, ], pooled = FALSE)
lv <- bp_landscape_values(cell_ns$rows, x, FALSE)
man <- vapply(sort(unique(cell_ns$rows$landscape_id)), function(l) mean(x[cell_ns$rows$dataset_id[cell_ns$rows$landscape_id == l]], na.rm = TRUE), 1)
check("per landscape first: the mean over the landscape's data sets of the cell", near(unname(lv), unname(man)))
cell_p <- list(rows = info12, pooled = TRUE)
lp <- bp_landscape_values(info12, x, TRUE)
man_p <- vapply(sort(unique(info12$landscape_id)), function(l) {
  e <- vapply(c(1.3, 2), function(e) mean(x[info12$dataset_id[info12$landscape_id == l & info12$effect == e]], na.rm = TRUE), 1)
  mean(e)
}, 1)
check("pooled x1.3 + x2: each landscape's mean of its two effect means (not of all data sets)", near(unname(lp), unname(man_p)))
# Resampled set: a landscape with data sets in the cell but no value stays in the draws.
x_na <- x
x_na[info12$dataset_id[info12$landscape_id == "L03"]] <- NA
lvn <- bp_landscape_values(info12[info12$effect == 2, ], x_na, FALSE)
b <- bp_boot_median(lvn)
check("resampled set = every landscape with a data set in the cell (12), n with a value = 11",
      b$n_resampled == 12L && b$n_landscapes == 11L)
d <- {
  RNGkind("Mersenne-Twister", "Inversion", "Rejection"); set.seed(bp_rules$boot_seed)
  matrix(sample.int(12L, 12L * bp_rules$n_boot, replace = TRUE), nrow = bp_rules$n_boot)
}
manual <- stats::quantile(apply(matrix(unname(lvn)[d], nrow = nrow(d)), 1L, stats::median, na.rm = TRUE), c(0.025, 0.975), names = FALSE)
check("bootstrap interval = manual percentile interval over draws of all 12 landscapes", near(c(b$ci_low, b$ci_high), manual))
manual11 <- {
  v11 <- unname(lvn)[!is.na(lvn)]
  RNGkind("Mersenne-Twister", "Inversion", "Rejection"); set.seed(bp_rules$boot_seed)
  dd <- matrix(sample.int(11L, 11L * bp_rules$n_boot, replace = TRUE), nrow = bp_rules$n_boot)
  stats::quantile(apply(matrix(v11[dd], nrow = nrow(dd)), 1L, stats::median), c(0.025, 0.975), names = FALSE)
}
say(sprintf("    (resampling only the 11 with a value would give [%.4f, %.4f]; stored [%.4f, %.4f])", manual11[1], manual11[2], b$ci_low, b$ci_high))
r_dl <- dl_bootstrap(data.frame(landscape_id = names(lvn), v = unname(lvn)), "v", n_boot = 10000L, seed = 20261204L)
r_bp <- bp_boot_median(lvn, modifyList(bp_rules, list(boot_seed = 20261204L)))
check("same seed: bp_boot_median() equals the driver study's dl_bootstrap() (median, interval, n)",
      near(c(r_bp$median, r_bp$ci_low, r_bp$ci_high), c(r_dl$median, r_dl$ci_low, r_dl$ci_high)) && r_bp$n_landscapes == r_dl$n_landscapes)
info9 <- mk_info(9)
check("not enough data below 10 landscapes (9)", !bp_boot_median(stats::setNames(seq(0.1, 0.9, by = 0.1), info9$landscape_id[1:9]))$enough)
check("10 landscapes are enough", bp_boot_median(stats::setNames(seq(0.1, 1, by = 0.1), sprintf("L%02d", 1:10)))$enough)
check("10 landscapes resampled but only 9 with a value: not enough data",
      !bp_boot_median(c(stats::setNames(seq(0.1, 0.9, by = 0.1), sprintf("L%02d", 1:9)), L10 = NA))$enough)

# ---- 7. Crossed gain and interaction signs, and the code-0 filter ----------------------------
infoX <- mk_info(12)
ids <- infoX$dataset_id
vX <- rbind(data.frame(dataset_id = ids, label = "A0", measure = "m", value = 0.50),
            data.frame(dataset_id = ids, label = "A1", measure = "m", value = 0.60),
            data.frame(dataset_id = ids, label = "B1@A0", measure = "m", value = 0.80),   # gain on A0 +0.30
            data.frame(dataset_id = ids, label = "B1@A1", measure = "m", value = 0.70),   # gain on A1 +0.10
            data.frame(dataset_id = ids, label = "B6@A0", measure = "m", value = 0.45),   # gain on A0 -0.05
            data.frame(dataset_id = ids, label = "B6@A1", measure = "m", value = 0.75))   # gain on A1 +0.15
vX$n <- NA
fX <- data.frame(dataset_id = rep(ids, 6), label = rep(c("A0", "A1", "B1@A0", "B1@A1", "B6@A0", "B6@A1"), each = length(ids)),
                 available = TRUE, failed = FALSE, convergence = 0L, stringsAsFactors = FALSE)
# code 1 on B1@A1 in the first 4 landscapes (both effects)
c1ids <- ids[infoX$landscape_id %in% sprintf("L%02d", 1:4)]
fX$convergence[fX$label == "B1@A1" & fX$dataset_id %in% c1ids] <- 1L
idxX <- bp_value_index(vX)
cidxX <- bp_conv_index(fX)
cellX <- list(rows = infoX, pooled = TRUE)
gA0 <- bp_cell_stat(cellX, bp_paired(idxX, cidxX, ids, "B1@A0", "A0", "m"))
gA1 <- bp_cell_stat(cellX, bp_paired(idxX, cidxX, ids, "B1@A1", "A1", "m"))
gXA <- bp_cell_stat(cellX, bp_paired(idxX, cidxX, ids, "B1@A1", "A0", "m"))
it <- bp_cell_stat(cellX, bp_interaction_values(idxX, cidxX, ids, "B1", "m"))
it6 <- bp_cell_stat(cellX, bp_interaction_values(idxX, cidxX, ids, "B6", "m"))
check("crossed gains: B1 on A0 vs A0 = +0.30, on A1 vs A1 = +0.10, on A1 vs A0 = +0.20",
      near(gA0$median, 0.30, 1e-12) && near(gA1$median, 0.10, 1e-12) && near(gXA$median, 0.20, 1e-12))
check("interaction = gain on A0 - gain on A1: +0.20 for B1 (P0 oracle replaces part of it)", near(it$median, 0.20, 1e-12))
check("interaction sign negative for B6 (-0.05 - 0.15 = -0.20)", near(it6$median, -0.20, 1e-12))
g0c <- bp_cell_stat(cellX, bp_paired(idxX, cidxX, ids, "B1@A1", "A1", "m", code0 = TRUE))
check("code-0 filter: pairs with code 1 on either side are dropped (8 of 12 landscapes left)",
      g0c$n_landscapes == 8L && g0c$n_pairs == 16L && !g0c$enough)
it0 <- bp_cell_stat(cellX, bp_interaction_values(idxX, cidxX, ids, "B1", "m", code0 = TRUE))
check("code-0 interaction needs all four fits code 0", it0$n_landscapes == 8L)
check("code-0 filter on a single fit's level", sum(is.finite(bp_paired(idxX, cidxX, ids, "B1@A1", NULL, "m", code0 = TRUE))) == 16L)

# ---- 8. The step-3 rule on a constructed table ---------------------------------------------------
# Two timings, P-A, x1.3 and x2, 12 landscapes, one data set per landscape x effect x timing.
info3 <- mk_info(12, timings = c("a", "b"))
ids3 <- info3$dataset_id
nz <- (as.integer(factor(info3$landscape_id)) %% 3 - 1) * 0.01        # -0.01, 0, +0.01 by landscape
base <- 0.5 + nz
lab_val <- list(
  "A0" = base, "A1" = base + 0.20,
  "B7b@A0" = base + 0.30, "B7b@A1" = base + 0.20 + 0.25 + nz,      # P1 oracle (B7b since 15:04): holds under A1 (+0.25)
  "C1@A0" = base + 0.30 + nz, "C1@A1" = base + 0.20 + 0.01,        # P4 oracle: explained away by A1 (+0.01)
  "F1@A0" = base + 0.05, "F1@A1" = base + 0.20 + 0.05)             # P2: criterion 1 fails (+0.05)
v3 <- do.call(rbind, lapply(names(lab_val), function(l) do.call(rbind, lapply(c("major_recovery", "driver_part_all", "m1_all"), function(m)
  data.frame(dataset_id = ids3, label = l, measure = m, value = lab_val[[l]], n = NA, stringsAsFactors = FALSE)))))
# Timing b: B7b@A1 has values in only 9 landscapes -> its A1 context is "not enough data" there.
drop_b <- ids3[info3$timing == "b" & info3$landscape_id %in% c("L10", "L11", "L12")]
v3 <- v3[!(v3$label == "B7b@A1" & v3$dataset_id %in% drop_b), ]
f3 <- data.frame(dataset_id = rep(ids3, length(lab_val)), label = rep(names(lab_val), each = length(ids3)),
                 available = TRUE, failed = FALSE, convergence = 0L, stringsAsFactors = FALSE)
f3$failed[f3$label == "B7b@A1" & f3$dataset_id %in% drop_b] <- TRUE
rule <- bp_step3(info3, bp_value_index(v3), bp_conv_index(f3), names(lab_val), f3)
pl <- rule$places
get_pass <- function(p, t) pl$pass[pl$place == p & pl$timing == t]
say("    step-3 places:")
for (i in seq_len(nrow(pl))) say(sprintf("      %s %s pass=%s n_c1=%d best=%s %s gain=%.3f [%.3f, %.3f] | %s", pl$place[i], pl$timing[i], pl$pass[i],
                                         pl$n_c1[i], pl$best_label[i], pl$best_measure[i], pl$best_gain[i], pl$best_ci_low[i],
                                         pl$best_ci_high[i], pl$note[i]))
check("step-3: P1 (B7b, gain +0.30, +0.25 with A1 on) passes in timing a", isTRUE(get_pass("P1", "a")))
check("step-3: P1 fails in timing b (its A1 context has 9 landscapes: not evaluable = not passed)", identical(get_pass("P1", "b"), FALSE))
check("step-3: P1 passes overall, timings 'a'", isTRUE(rule$verdict$pass[rule$verdict$place == "P1"]) &&
        rule$verdict$timings[rule$verdict$place == "P1"] == "a")
check("AU-10: P4's C1 is judged on C1@A1 against A1 (+0.01): criterion 1 fails; C1@A0 vs A0 (+0.30) is not a candidate",
      identical(get_pass("P4", "a"), FALSE) && pl$n_c1[pl$place == "P4" & pl$timing == "a"] == 0 &&
        all(rule$candidates$label[rule$candidates$place == "P4"] == "C1@A1") &&
        all(rule$candidates$comparator[rule$candidates$place == "P4"] == "A1"))
check("AU-10: C1 is not a context of P0 (no 'C1 on' row)", !any(rule$contexts$place == "P0" & grepl("^C1 on", rule$contexts$context)))
check("step-3: P0 (A1, +0.20) passes in timing a: B7b on holds (+0.15), B2 and D1 'not run'",
      isTRUE(get_pass("P0", "a")) &&
        all(rule$contexts$status[rule$contexts$place == "P0" & grepl("^B7b on", rule$contexts$context) & rule$contexts$timing == "a"] == "holds") &&
        all(rule$contexts$status[rule$contexts$place == "P0" & grepl("^(B2|D1) on", rule$contexts$context)] == "not run"))
check("step-3: P2 (F1, +0.05) fails criterion 1", identical(get_pass("P2", "a"), FALSE) && pl$n_c1[pl$place == "P2" & pl$timing == "a"] == 0)
check("step-3: P3 and P5 have no candidate fits and fail", !any(rule$verdict$pass[rule$verdict$place %in% c("P3", "P5")]))
check("step-3 verdict: P0 and P1 go to step 3", identical(rule$verdict$place[rule$verdict$pass], c("P0", "P1")))
lab_d1 <- c(lab_val, list("D1@A0" = base + 0.02, "D1@A1" = base + 0.02 + 0.01))   # D1 on: A1 gains only +0.01 -> P0 explained away
v3d <- rbind(v3, do.call(rbind, lapply(c("D1@A0", "D1@A1"), function(l) data.frame(dataset_id = ids3, label = l, measure = c("major_recovery"),
                                                                                    value = lab_d1[[l]], n = NA))))
v3d <- rbind(v3d, do.call(rbind, lapply(c("D1@A0", "D1@A1"), function(l) do.call(rbind, lapply(c("driver_part_all", "m1_all"), function(m)
  data.frame(dataset_id = ids3, label = l, measure = m, value = lab_d1[[l]], n = NA))))))
f3d <- rbind(f3, data.frame(dataset_id = rep(ids3, 2), label = rep(c("D1@A0", "D1@A1"), each = length(ids3)), available = TRUE,
                            failed = FALSE, convergence = 0L))
rd <- bp_step3(info3, bp_value_index(v3d), bp_conv_index(f3d), names(lab_d1), f3d)
check("step-3: P0 explained away when another oracle (D1) on leaves A1 +0.01; P5 (D1 +0.02) fails criterion 1",
      identical(rd$places$pass[rd$places$place == "P0" & rd$places$timing == "a"], FALSE) &&
        any(rd$contexts$place == "P0" & grepl("^D1 on", rd$contexts$context) & rd$contexts$status == "explained away") &&
        identical(rd$places$pass[rd$places$place == "P5" & rd$places$timing == "a"], FALSE))
# Boundary: a gain of exactly 0.10 with interval above 0 passes criterion 1; 0.0999 does not;
# a context gain of exactly 0.05 holds, 0.0499 is explained away.
bd <- function(g1, g2) {
  lv <- list("A0" = base, "B1@A0" = base + g1 + nz * 0.1, "B1@A1" = base + 0.2 + g2 + nz * 0.1, "A1" = base + 0.2)
  vv <- do.call(rbind, lapply(names(lv), function(l) data.frame(dataset_id = ids3, label = l, measure = "major_recovery", value = lv[[l]], n = NA)))
  ff <- data.frame(dataset_id = rep(ids3, 4), label = rep(names(lv), each = length(ids3)), available = TRUE, failed = FALSE, convergence = 0L)
  r <- bp_step3(info3, bp_value_index(vv), bp_conv_index(ff), names(lv), ff)
  r$places$pass[r$places$place == "P1" & r$places$timing == "a"]
}
check("criterion 1 boundary: gain 0.10 passes, 0.0999 fails (context +0.20)", isTRUE(bd(0.10, 0.20)) && identical(bd(0.0999, 0.20), FALSE))
check("criterion 2 boundary: context gain 0.05 holds, 0.0499 is explained away", isTRUE(bd(0.30, 0.05)) && identical(bd(0.30, 0.0499), FALSE))
check("criterion 2: a context interval reaching 0 explains away (gain +0.30 vs ~0 with spread)", {
  lv <- list("A0" = base, "B1@A0" = base + 0.3, "A1" = base + 0.2,
             "B1@A1" = base + 0.2 + ifelse(as.integer(factor(info3$landscape_id)) <= 6, 0.40, -0.30))
  vv <- do.call(rbind, lapply(names(lv), function(l) data.frame(dataset_id = ids3, label = l, measure = "major_recovery", value = lv[[l]], n = NA)))
  ff <- data.frame(dataset_id = rep(ids3, 4), label = rep(names(lv), each = length(ids3)), available = TRUE, failed = FALSE, convergence = 0L)
  r <- bp_step3(info3, bp_value_index(vv), bp_conv_index(ff), names(lv), ff)
  cx <- r$contexts[r$contexts$timing == "a" & r$contexts$label == "B1@A0" & r$contexts$measure == "major_recovery", ]
  identical(r$places$pass[r$places$place == "P1" & r$places$timing == "a"], FALSE) && all(cx$status == "explained away") && all(cx$ci_low <= 0)
})

# ---- 9. A failed fit, end to end on a driver-study data set ---------------------------------------
dsid <- "drv_L01_a_A3_T50_main"
ds <- readRDS(file.path(drv, "results", "step1", "datasets", paste0(dsid, ".rds")))
stored <- readRDS(file.path(drv, "results", "step1", "fits", "karst_default", paste0(dsid, ".rds")))
known <- readRDS(file.path(drv, "results", "step1", "fits", "karst_known", paste0(dsid, ".rds")))
tmp <- file.path(tempdir(), "bp_unit")
dir.create(tmp, showWarnings = FALSE)
failed_rec <- list(status = "failed", detail = "error: test", prediction = NULL, seconds = 1)
c99 <- stored
c99$extract$convergence <- 99L
nonfin <- known
nonfin$prediction$fitness[which(ds$nodes$benchmark_set)[5]] <- NaN
saveRDS(stored, file.path(tmp, "A0.rds")); saveRDS(known, file.path(tmp, "A1.rds"))
saveRDS(failed_rec, file.path(tmp, "B3.rds")); saveRDS(c99, file.path(tmp, "B6.rds")); saveRDS(nonfin, file.path(tmp, "B1.rds"))
fr <- data.frame(label = c("A0", "A1", "B3@A0", "B6@A0", "B1@A0", "B4_free@A0"),
                 path = file.path(tmp, c("A0.rds", "A1.rds", "B3.rds", "B6.rds", "B1.rds", "missing.rds")), stringsAsFactors = FALSE)
res <- bp_dataset_task(ds, "TB-D", fr)
ft <- res$fits
check("failed fit: status not ok -> failed 'error'", ft$failed[ft$label == "B3@A0"] && ft$fail_reason[ft$label == "B3@A0"] == "error")
check("failed fit: convergence 99 -> failed", ft$failed[ft$label == "B6@A0"] && ft$fail_reason[ft$label == "B6@A0"] == "convergence 99")
check("failed fit: a non-finite prediction on a scored karyotype -> failed", isTRUE(ft$failed[ft$label == "B1@A0"]))
check("missing fit file: not available, not failed", !ft$available[ft$label == "B4_free@A0"] && !ft$failed[ft$label == "B4_free@A0"])
check("failed and missing fits give no measure values", !any(res$values$label %in% c("B3@A0", "B6@A0", "B1@A0", "B4_free@A0")))
check("scored fits give the measures (A0: major_recovery, m1_all, driver parts, scores)",
      all(c("major_recovery", "m1_all", "driver_part_all", "inflation_primary", "rmse_rel_zero_d0") %in% res$values$measure[res$values$label == "A0"]))
# E1 and X3 labels: an A0 record with prediction_e1 gives E1@A0; an X3 record gives X3_noE1 (plain) and
# X3 (with E1); a record whose prediction_e1 field is NULL gives a failed E1 label.
a0e <- stored
a0e$prediction_e1 <- stored$prediction
a0e$prediction_e1$fitness <- a0e$prediction_e1$fitness + 0.1 * (seq_len(nrow(a0e$prediction_e1)) %% 3)
x3 <- known
x3$prediction_e1 <- known$prediction
a1e <- known
a1e["prediction_e1"] <- list(NULL)
saveRDS(a0e, file.path(tmp, "A0e.rds")); saveRDS(x3, file.path(tmp, "X3.rds")); saveRDS(a1e, file.path(tmp, "A1e.rds"))
res_e <- bp_dataset_task(ds, "TB-D", data.frame(label = c("A0", "A1", "X3"), path = file.path(tmp, c("A0e.rds", "A1e.rds", "X3.rds"))))
fe <- res_e$fits
check("E1/X3 labels: A0 -> A0 + E1@A0; X3 -> X3_noE1 (plain) + X3 (e1); kinds and fit labels right",
      setequal(fe$label, c("A0", "E1@A0", "A1", "E1@A1", "X3_noE1", "X3")) &&
        identical(fe$kind[match(c("X3_noE1", "X3", "E1@A0"), fe$label)], c("plain", "e1", "e1")) &&
        all(fe$fit_label[match(c("X3_noE1", "X3"), fe$label)] == "X3"))
check("E1@A1 with a NULL prediction_e1 field is failed; E1@A0 is scored with its own predictions",
      isTRUE(fe$failed[fe$label == "E1@A1"]) &&
        !near(res_e$values$value[res_e$values$label == "E1@A0" & res_e$values$measure == "m1_all"],
              res_e$values$value[res_e$values$label == "A0" & res_e$values$measure == "m1_all"], 1e-9))
check("a record without a prediction_e1 field gives no E1 label (res: no E1@A0 row)", !any(ft$label == "E1@A0"))
# Cross-check against the driver study's formal M1_all of the same stored fits.
m1f <- utils::read.delim(file.path(drv, "results", "step1", "analysis", "main", "m1.tsv"), stringsAsFactors = FALSE)
ref_def <- m1f$value[m1f$dataset_id == dsid & m1f$method == "karst_default" & m1f$version == "all"]
ref_kn <- m1f$value[m1f$dataset_id == dsid & m1f$method == "karst_known" & m1f$version == "all"]
mine <- function(l) res$values$value[res$values$label == l & res$values$measure == "m1_all"]
check("m1_all of the stored fits equals the driver study's formal M1_all (default and known)",
      near(mine("A0"), ref_def, 1e-10) && near(mine("A1"), ref_kn, 1e-10), sprintf("%.6f / %.6f", mine("A0"), mine("A1")))
# Scorer: predictions equal to the truth score perfectly.
sn <- bp_scored_nodes(ds)
sc <- bp_benchmark_scores(sn, data.frame(karyotype = sn$karyotype, fitness = sn$truth_rate, fitness_sd = 0.01))
check("benchmark scorer: truth as prediction -> rmse_rel_zero 0, Spearman 1, sign accuracy 1 at d0-d2",
      near(sc$value[sc$measure %in% paste0("rmse_rel_zero_d", 0:2)], c(0, 0, 0), 1e-12) &&
        near(sc$value[sc$measure %in% paste0("spearman_d", 0:2)], c(1, 1, 1), 1e-12) &&
        near(sc$value[sc$measure %in% paste0("edge_sign_accuracy_d", 0:2)], c(1, 1, 1), 1e-12))
# Completeness: a missing expected fit stops the tables.
out_inc <- file.path(tmp, "collect")
unlink(out_inc, recursive = TRUE)
an <- bp_analyse(list(res), data.frame(dataset_id = dsid, label = fr$label), out_inc)
check("collect refuses the tables while an expected fit is missing (INCOMPLETE.md, no attribution.tsv)",
      !an$complete && file.exists(file.path(out_inc, "INCOMPLETE.md")) && !file.exists(file.path(out_inc, "attribution.tsv")))

# ---- 10. Scales at a bound (H4) -------------------------------------------------------------------
sb <- bp_scales_at_bound(c(dosage = 1e-4, curvature = 0.01, interaction = 0.01, residual = 0.5))
check("H4: scales at 1e-4 and 0.5 are at a bound; the fixed interaction scale is not counted",
      identical(sb$scale, c("dosage", "curvature", "residual")) && identical(sb$at_lower, c(TRUE, FALSE, FALSE)) &&
        identical(sb$at_upper, c(FALSE, FALSE, TRUE)))

# ---- 11. Labels -----------------------------------------------------------------------------------
check("labels: crossed variants, levels, baselines and X runs",
      identical(bp_label(c("A0", "A1", "B5", "B3", "X2", "H1"), c("A0", "A0", "A1", "A0", "", "A0"), c("", "", "1e-5", "", "", "0.5")),
                c("A0", "A1", "B5_1e-5@A1", "B3@A0", "X2", "H1_0.5@A0")) &&
        identical(bp_place(c("A1", "B5_1e-5@A1", "C2@A0", "D1@A0", "E1@A0", "F1@A1", "X3")), c("P0", "P1", "P4", "P5", "P3", "P2", "X")))

# ---- 13. Fix round after W1.4b (AU-1 ... AU-19) and W1.4a's rulings (A2-A6) --------------------
mk2 <- function(n_land, timing = "a", test = "P-A", effects = c(1.3, 2)) {
  g <- expand.grid(k = seq_len(n_land), effect = effects, stringsAsFactors = FALSE)
  data.frame(dataset_id = sprintf("L%02d_%s_%s_%s", g$k, timing, g$effect, test), set = "TB-D", landscape_id = sprintf("L%02d", g$k),
             timing = timing, effect = g$effect, role = "driver", test = test, stringsAsFactors = FALSE)
}
vals_of <- function(info, lv, measures = c("major_recovery", "driver_part_all", "m1_all")) {
  do.call(rbind, lapply(names(lv), function(l) do.call(rbind, lapply(measures, function(m) {
    v <- lv[[l]]
    if (is.list(v)) v <- v[[m]]
    if (is.null(v)) return(NULL)
    data.frame(dataset_id = info$dataset_id, label = l, measure = m, value = v, n = NA, stringsAsFactors = FALSE)
  }))))
}
fits_of <- function(info, labs) data.frame(dataset_id = rep(info$dataset_id, length(labs)), label = rep(labs, each = nrow(info)),
                                           available = TRUE, failed = FALSE, convergence = 0L, stringsAsFactors = FALSE)
run_rule <- function(info, lv, tests = "P-A", measures = c("major_recovery", "driver_part_all", "m1_all")) {
  v <- vals_of(info, lv, measures)
  f <- fits_of(info, names(lv))
  bp_step3(info, bp_value_index(v), bp_conv_index(f), names(lv), f, tests = tests)
}
lnz <- function(info) (as.integer(factor(info$landscape_id)) %% 3 - 1) * 0.01
# AU-1: a gain in P-B only must not pass; it shows in the P-B table beside the rule.
iab <- rbind(mk2(12, test = "P-A"), mk2(12, test = "P-B"))
pb <- iab$test == "P-B"
lab_ab <- list("A0" = 0.5 + lnz(iab), "A1" = 0.5 + lnz(iab), "B3@A0" = 0.5 + lnz(iab) + ifelse(pb, 0.30, 0) + lnz(iab),
               "B3@A1" = 0.5 + lnz(iab) + 0.30 + lnz(iab))
r_pa <- run_rule(iab, lab_ab)
r_pb <- run_rule(iab, lab_ab, tests = "P-B")
check("AU-1: a P-B-only gain (+0.30, P-A 0) fails the rule (P-A only); the default of bp_step3() is P-A",
      identical(r_pa$verdict$pass[r_pa$verdict$place == "P1"], FALSE) && all(r_pa$candidates$test == "P-A") &&
        identical(formals(bp_step3)$tests, "P-A"))
check("AU-1: the same input passes in the P-B table (reported beside, does not decide)",
      isTRUE(r_pb$verdict$pass[r_pb$verdict$place == "P1"]))
# Interval condition of criterion 1: median +0.12 but five of twelve landscapes at -0.30.
i12 <- mk2(12)
k <- as.integer(factor(i12$landscape_id))
r_int <- run_rule(i12, list("A0" = rep(0.5, nrow(i12)), "A1" = rep(0.5, nrow(i12)),
                            "B3@A0" = 0.5 + ifelse(k <= 5, -0.30, 0.12 + (k - 6) * 0.001), "B3@A1" = rep(0.8, nrow(i12))))
cc <- r_int$candidates[r_int$candidates$label == "B3@A0" & r_int$candidates$measure == "major_recovery", ]
check("criterion 1 needs the interval above 0: median >= 0.10 with ci_low < 0 fails", cc$gain >= 0.10 && cc$ci_low < 0 && cc$c1_status == "fail",
      sprintf("gain %.3f [%.3f, %.3f]", cc$gain, cc$ci_low, cc$ci_high))
# Not enough data in criterion 1.
i9 <- mk2(9)
r9 <- run_rule(i9, list("A0" = rep(0.5, nrow(i9)), "B3@A0" = 0.8 + lnz(i9), "A1" = rep(0.5, nrow(i9)), "B3@A1" = 0.8 + lnz(i9)))
check("criterion 1 with 9 landscapes: 'not enough data', no pass", all(r9$candidates$c1_status == "not enough data") && !any(r9$verdict$pass))
# Contexts from X1-X3 (listing) and one decision through X2.
labsX <- c("A0", "A1", "B7@A0", "B7@A1", "B7b@A0", "B7b@A1", "C1@A0", "C1@A1", "D1@A0", "D1@A1", "E1@A0", "E1@A1", "X1", "X2", "X3_noE1", "X3")
cx_of <- function(l) paste(bp_contexts(l, labsX)$with, bp_contexts(l, labsX)$without, sep = " vs ", collapse = "; ")
check("contexts (15:04): B7b (A1; X2 vs C1@A1), B7 (A1 only), C1@A1 (X2 vs X1), D1 (A1; X3_noE1 vs X2), E1 (A1; X3 vs X3_noE1), A1 (B7b, B2, D1, X1 vs B7b@A0; no C1, no B7)",
      cx_of("B7b@A0") == "B7b@A1 vs A1; X2 vs C1@A1" && cx_of("B7@A0") == "B7@A1 vs A1" && cx_of("C1@A1") == "X2 vs X1" &&
        cx_of("D1@A0") == "D1@A1 vs A1; X3_noE1 vs X2" && cx_of("E1@A0") == "E1@A1 vs A1; X3 vs X3_noE1" &&
        cx_of("A1") == "B7b@A1 vs B7b@A0; B2@A1 vs B2@A0; D1@A1 vs D1@A0; X1 vs B7b@A0")
check("X labels say they contain B7b (label_meaning); B7 is the oracle for present states only",
      identical(bp_label_meaning(c("X1", "X2", "X3_noE1", "X3")), c("A1 + B7b", "A1 + B7b + C1", "A1 + B7b + C1 + D1", "A1 + B7b + C1 + D1 + E1")) &&
        grepl("present states only", bp_label_meaning("B7@A0")) && grepl("P1 oracle", bp_label_meaning("B7b@A1")) &&
        any(grepl("A1 \\+ B7b on", bp_contexts("C1@A1", labsX)$context)))
base12 <- 0.5 + lnz(i12)
r_x2 <- run_rule(i12, list("A0" = base12, "A1" = base12 + 0.2, "B7b@A0" = base12 + 0.3, "B7b@A1" = base12 + 0.5 + lnz(i12),
                           "C1@A1" = base12 + 0.3, "X2" = base12 + 0.31))
check("criterion 2 through X2 (= A1 + B7b + C1): B7b holds with A1 on (+0.30) but X2 - C1@A1 = +0.01 explains P1 away",
      identical(r_x2$places$pass[r_x2$places$place == "P1"], FALSE) &&
        any(r_x2$contexts$context == "A1 + C1 on (P0, P4 oracles)" & r_x2$contexts$status == "explained away") &&
        any(r_x2$contexts$context == "A1 on (P0 oracle)" & r_x2$contexts$label == "B7b@A0" & r_x2$contexts$status == "holds"))
# B7b in criterion 2 (15:04): P0 judged with B7b on, not with B7 on.
r_b7b <- run_rule(i12, list("A0" = base12, "A1" = base12 + 0.2,
                            "B7@A0" = base12 + 0.05, "B7@A1" = base12 + 0.05 + 0.2 + lnz(i12),      # A1 gain with B7 on: +0.20
                            "B7b@A0" = base12 + 0.30, "B7b@A1" = base12 + 0.30 + 0.01))             # A1 gain with B7b on: +0.01
check("B7b is P1's oracle in criterion 2: P0 explained away by B7b on (+0.01), whatever A1 gains with B7 on (+0.20, not a context)",
      identical(r_b7b$places$pass[r_b7b$places$place == "P0"], FALSE) &&
        any(r_b7b$contexts$place == "P0" & grepl("^B7b on", r_b7b$contexts$context) & r_b7b$contexts$status == "explained away") &&
        !any(r_b7b$contexts$place == "P0" & grepl("^B7 on", r_b7b$contexts$context)))
check("criterion 1 for P1 may pass on B7b or on B7 (here B7b +0.30 passes criterion 1, B7 +0.05 does not)",
      any(r_b7b$candidates$label == "B7b@A0" & r_b7b$candidates$c1_status == "pass") &&
        all(r_b7b$candidates$c1_status[r_b7b$candidates$label == "B7@A0"] == "fail"))
r_b7 <- run_rule(i12, list("A0" = base12, "A1" = base12 + 0.2, "B7@A0" = base12 + 0.30, "B7@A1" = base12 + 0.2 + 0.25 + lnz(i12),
                           "B7b@A0" = base12 + 0.30, "B7b@A1" = base12 + 0.2 + 0.25 + lnz(i12), "C1@A1" = base12 + 0.3,
                           "X2" = base12 + 0.31))
check("X contexts use B7b only: X2 - C1@A1 = +0.01 explains B7b away but not B7 (no X context), so P1 still passes on B7",
      any(r_b7$contexts$label == "B7b@A0" & r_b7$contexts$with == "X2" & r_b7$contexts$status == "explained away") &&
        !any(r_b7$contexts$label == "B7@A0" & r_b7$contexts$with == "X2") &&
        isTRUE(r_b7$places$pass[r_b7$places$place == "P1"]) && r_b7$places$best_label[r_b7$places$place == "P1"] == "B7@A0")
# M1_all decides for P0 only.
zero <- rep(0.5, nrow(i12))
r_m1 <- run_rule(i12, list("A0" = list(major_recovery = zero, driver_part_all = zero, m1_all = zero),
                           "A1" = list(major_recovery = zero, driver_part_all = zero, m1_all = 0.7 + lnz(i12)),
                           "B3@A0" = list(major_recovery = zero, driver_part_all = zero, m1_all = 0.7 + lnz(i12)),
                           "B3@A1" = list(major_recovery = zero, driver_part_all = zero, m1_all = 0.7 + lnz(i12)),
                           "B7@A0" = list(major_recovery = zero, driver_part_all = zero, m1_all = zero),
                           "B7@A1" = list(major_recovery = zero, driver_part_all = zero, m1_all = 0.7 + lnz(i12))))
check("M1_all counts for P0 only: P0 meets criterion 1 on m1_all; P1 (B3, gain only on m1_all) has no m1_all candidate",
      any(r_m1$candidates$place == "P0" & r_m1$candidates$measure == "m1_all" & r_m1$candidates$c1_status == "pass") &&
        !any(r_m1$candidates$place == "P1" & r_m1$candidates$measure == "m1_all") &&
        r_m1$places$n_c1[r_m1$places$place == "P1"] == 0)
# Pooled cell with one effect (ruling 2 of 14:32): the landscape's mean over the effects it has; n_both reported.
i1e <- mk2(12)
i1e <- i1e[!(i1e$landscape_id == "L01" & i1e$effect == 1.3), ]
x1e <- stats::setNames(ifelse(i1e$effect == 2, 0.30, 0.02), i1e$dataset_id)
lv1e <- bp_landscape_values(i1e, x1e, TRUE)
st1e <- bp_cell_stat(list(rows = i1e, pooled = TRUE), x1e)
check("pooled cell: a landscape with x2 only takes its x2 mean (0.30); the others (0.30 + 0.02)/2; n_both = 11",
      near(lv1e[["L01"]], 0.30) && near(lv1e[["L02"]], 0.16) && attr(lv1e, "n_both") == 11L && st1e$n_both == 11L)
# TB-O cells from scenario_role (AU-4), on a real frame file and on constructed rows.
tbo_file <- list.files(file.path(study, "results", "step1", "frame", "tbo"), full.names = TRUE)[1]
tinfo <- bp_dataset_info(readRDS(tbo_file), "TB-O")
check("AU-4: TB-O scenario_class is read from W1.2's scenario_role", tinfo$scenario_class %in% c("core", "stress"),
      paste(basename(tbo_file), tinfo$scenario_class))
it <- data.frame(dataset_id = sprintf("T%02d_%s", rep(1:12, 3), rep(c("s1", "s2", "s3"), each = 12)), set = "TB-O",
                 landscape_id = sprintf("L%02d", rep(1:12, 3)), scenario = rep(c("s1", "s2", "s3"), each = 12),
                 scenario_class = rep(c("core", "core", "stress"), each = 12), stringsAsFactors = FALSE)
tc <- bp_cells(it, "tbo")
check("TB-O cells: one per scenario, pooled_core (2 scenarios pooled per landscape) and pooled_stress",
      identical(vapply(tc, `[[`, "", "test"), c("s1", "s2", "s3", "pooled_core", "pooled_stress")) &&
        near(bp_landscape_values(tc[[4]]$rows, stats::setNames(ifelse(it$scenario == "s1", 1, 3), it$dataset_id), TRUE)[[1]], 2))
# G1 on a real frame file (AU-3): test from depth_label without _x100, source_id from base_dataset_id.
g1info <- bp_dataset_info(readRDS(file.path(study, "results", "step1", "frame", "g1", "drv_L10_a_A3_T50_main_depth100.rds")), "G1")
check("AU-3: G1 drv_L10_a_A3_T50_main_depth100 -> depth_base main, test P-A, source drv_L10_a_A3_T50_main",
      g1info$depth_base == "main" && identical(g1info$test, "P-A") && g1info$source_id == "drv_L10_a_A3_T50_main")
# G1 paired with its source: G1:A0 - A0 per source data set.
ig <- rbind(transform(mk2(12), set = "TB-D", source_id = mk2(12)$dataset_id),
            transform(mk2(12), dataset_id = paste0(mk2(12)$dataset_id, "_depth100"), set = "G1", source_id = mk2(12)$dataset_id))
vg <- rbind(data.frame(dataset_id = ig$dataset_id[ig$set == "TB-D"], label = "A0", measure = "major_recovery", value = 0.6, n = NA),
            data.frame(dataset_id = ig$dataset_id[ig$set == "G1"], label = "A0", measure = "major_recovery", value = 0.9, n = NA))
fg <- data.frame(dataset_id = ig$dataset_id, label = "A0", available = TRUE, failed = FALSE, convergence = 0L, kind = "plain")
og <- bp_g1_onto_source(vg, fg, ig)
tg <- bp_table_rows(ig[ig$set == "TB-D", ], "driver", data.frame(with = "G1:A0", without = "A0"), "major_recovery",
                    bp_value_index(rbind(vg, og$values)), bp_conv_index(rbind(fg, og$fits)), "main", "G1 - TB-D source")
check("AU-3: G1 against its TB-D source: G1:A0 - A0 = +0.30 in every cell, paired on the source data sets",
      nrow(tg) > 0 && all(abs(tg$median - 0.30) < 1e-12) && all(tg$n_landscapes == 12L))
# H1-H3 table as a whole.
ih <- data.frame(dataset_id = c(it$dataset_id, mk2(12)$dataset_id), set = c(rep("TB-O", 36), rep("TB-D", 24)),
                 landscape_id = c(it$landscape_id, mk2(12)$landscape_id), scenario = c(it$scenario, rep(NA, 24)),
                 scenario_class = c(it$scenario_class, rep(NA, 24)), test = c(rep(NA, 36), rep("P-A", 24)),
                 role = c(rep("control", 36), rep("driver", 24)), stringsAsFactors = FALSE)
vh <- do.call(rbind, lapply(0:2, function(d) rbind(
  data.frame(dataset_id = ih$dataset_id, label = "A0", measure = paste0("rmse_d", d), value = 1.0, n = NA),
  data.frame(dataset_id = ih$dataset_id, label = "H1_0.5@A0", measure = paste0("rmse_d", d), value = 1.0, n = NA),
  data.frame(dataset_id = ih$dataset_id, label = "H1_1.2@A0", measure = paste0("rmse_d", d), value = ifelse(ih$set == "TB-O", 0.9, 0.995), n = NA))))
ht <- bp_h_table(ih, bp_value_index(vh), c("A0", "H1_0.5@A0", "H1_1.2@A0"))
check("H1-H3 table: TB-O core scenarios s1, s2 and TB-D groups; default not within 0.02 where a value is 10% better (1/0.9), within at 0.5%",
      setequal(unique(ht$group), c("TB-O s1", "TB-O s2", "TB-D driver (P-A, P-B cells)")) &&
        all(!ht$default_within_0.02[grepl("^TB-O", ht$group)]) && all(ht$max_ratio_value[grepl("^TB-O", ht$group)] == "H1_1.2@A0") &&
        all(ht$default_within_0.02[grepl("^TB-D", ht$group)]))
h4 <- bp_h4_table(data.frame(dataset_id = rep(ih$dataset_id[1:4], each = 2), label = "A0", scale = rep(c("dosage", "residual"), 4),
                             value = 0.1, at_lower = c(TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE),
                             at_upper = c(FALSE, FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, FALSE)), ih)
check("H4 table: share of fits with any scale at a bound (2 of 4) and per scale (dosage lower 1/4, residual upper 1/4)",
      near(h4$share_at_bound[h4$scale == "any"], 0.5) && near(h4$share_at_lower[h4$scale == "dosage"], 0.25) &&
        near(h4$share_at_upper[h4$scale == "residual"], 0.25))
# bp_table_rows and bp_interaction_rows as a whole, with the subsets of rulings A2 (B4b) and A4 (F1).
isub <- mk2(12)
isub$major_unseen_t0 <- as.integer(factor(isub$landscape_id)) <= 6
isub$n_major <- ifelse(as.integer(factor(isub$landscape_id)) %% 2 == 0, 1L, 3L)
bsub <- 0.5 + lnz(isub)
vsub <- vals_of(isub, list("A0" = bsub, "A1" = bsub + 0.1, "B4_balance@A0" = bsub + ifelse(isub$major_unseen_t0, 0.3, 0),
                           "B4_balance@A1" = bsub + 0.1 + ifelse(isub$major_unseen_t0, 0.1, 0), "F1@A0" = bsub + ifelse(isub$n_major == 1L, 0, 0.2)),
                "major_recovery")
fsub <- fits_of(isub, c("A0", "A1", "B4_balance@A0", "B4_balance@A1", "F1@A0"))
idxs <- bp_value_index(vsub)
cidxs <- bp_conv_index(fsub)
tr <- bp_table_rows(isub, "driver", bp_comparisons(c("A0", "A1", "B4_balance@A0", "B4_balance@A1", "F1@A0")), "major_recovery", idxs, cidxs,
                    "main", "TB-D")
g <- function(lab, cmp, sub, eff = "pooled_1.3_2") tr[tr$label == lab & tr$comparator %in% cmp & tr$subset == sub & tr$effect == eff, ]
check("table rows: B4b split by a major unseen at t0 (+0.30 with, 0 without; all: median of the mix); F1 by number of majors (0 / +0.20)",
      near(g("B4_balance@A0", "A0", "major_unseen_t0")$median, 0.30) && near(g("B4_balance@A0", "A0", "no_major_unseen_t0")$median, 0) &&
        near(g("F1@A0", "A0", "n_major_1")$median, 0) && near(g("F1@A0", "A0", "n_major_ge2")$median, 0.2) &&
        nrow(g("A1", "A0", "major_unseen_t0")) == 0 && g("B4_balance@A0", "A0", "major_unseen_t0")$n_landscapes == 6L)
cellp <- bp_cells(isub, "driver")[[3]]
check("table rows equal bp_cell_stat() of the paired values (median, interval, n, n_both)", {
  s <- bp_cell_stat(cellp, bp_paired(idxs, cidxs, cellp$rows$dataset_id, "F1@A0", "A0", "major_recovery"))
  r <- g("F1@A0", "A0", "all")
  near(c(r$median, r$ci_low, r$ci_high), c(s$median, s$ci_low, s$ci_high)) && r$n_landscapes == s$n_landscapes && r$n_both_effects == 12L
})
irs <- bp_interaction_rows(isub, c("A0", "A1", "B4_balance@A0", "B4_balance@A1"), "major_recovery", idxs, cidxs, "main", "TB-D")
check("interaction rows: (B4b@A0 - A0) - (B4b@A1 - A1) = +0.20 on landscapes with an unseen major, 0 on the others (median 0.1)",
      near(irs$median[irs$effect == "pooled_1.3_2"], 0.1) && isTRUE(irs$in_plan_table[1]))
# A5: history in candidate identity (divisions); A3: ties are not counted.
check("A5: D1's history in divisions: 111.0176 d at birth rate 0.9007577 = 100 divisions = A0's 100 d; interval = interval",
      bp_history_key(111.0176, 39, 0.9007577) == bp_history_key(100, 39, 1) && bp_history_key(39, 39, 0.9) == "interval" &&
        bp_history_key(300, 39, 1) != bp_history_key(100, 39, 1))
# Records: extract failure (AU-16), B8 NaN average (A6), tied profile (A3), platform from the sidecar (AU-5).
noext <- stored
noext["extract"] <- list(NULL)
noext$extract_error <- "test: extract failed"
b8 <- nonfin
b8$prediction_choose <- stored$prediction
b8bad <- nonfin
b8bad$prediction_choose <- nonfin$prediction
tie <- known
tie$extract$history <- 1000
tie$extract$history_profile$objective <- rep(5, nrow(tie$extract$history_profile))
sw <- known
sw$extract$history <- 1000
saveRDS(noext, file.path(tmp, "noext.rds")); saveRDS(b8, file.path(tmp, "b8.rds")); saveRDS(b8bad, file.path(tmp, "b8bad.rds"))
saveRDS(tie, file.path(tmp, "tie.rds")); saveRDS(sw, file.path(tmp, "sw.rds"))
saveRDS(list(cpu_model = "CPU X", host = "h1", build = list(source_commit = "abc", so_sha256 = "so1")), file.path(tmp, "A0.prov.rds"))
rr <- bp_dataset_task(ds, "TB-D", data.frame(label = c("A0", "B3@A0", "B8@A0", "B8@A1", "B7@A0", "B6@A0"),
                                             path = file.path(tmp, c("A0.rds", "noext.rds", "b8.rds", "b8bad.rds", "tie.rds", "sw.rds"))))
fr2 <- rr$fits
check("AU-16: status ok with a failed extract -> failed 'no extract'", isTRUE(fr2$failed[fr2$label == "B3@A0"]) &&
        fr2$fail_reason[fr2$label == "B3@A0"] == "no extract")
check("A6: B8 with a non-finite average and a finite prediction_choose -> not failed, flagged, no measure values",
      identical(fr2$failed[fr2$label == "B8@A0"], FALSE) && isTRUE(fr2$b8_nan_average[fr2$label == "B8@A0"]) &&
        !any(rr$values$label == "B8@A0"))
check("A6: B8 whose prediction_choose is also non-finite -> failed", isTRUE(fr2$failed[fr2$label == "B8@A1"]))
check("A3: a fit whose candidate histories tie (all objectives equal) -> history switch not counted (NA), flagged",
      is.na(fr2$history_switch[fr2$label == "B7@A0"]) && isTRUE(fr2$history_tied[fr2$label == "B7@A0"]) &&
        identical(fr2$history_switch[fr2$label == "B6@A0"], TRUE))
check("AU-5: platform fields from the sidecar file (cpu_model, host, build_hash, so_hash)",
      identical(unlist(fr2[fr2$label == "A0", c("cpu_model", "host", "build_hash", "so_hash")], use.names = FALSE), c("CPU X", "h1", "abc", "so1")))
check("AU-5: raw$sidecar takes precedence over the sidecar file", {
  pl <- bp_platform(list(sidecar = list(cpu_model = "CPU Y", host = "h2", build_hash = "b2", so_hash = "s2")),
                    list(cpu_model = "CPU X", build = list(so_sha256 = "so1")))
  identical(unlist(pl, use.names = FALSE), c("CPU Y", "h2", "b2", "s2"))
})
# Identity pairs (AN-1, ruling 15:1x): X1 = B7b@A1 and B5_1e-5 = B3, reported in fit health.
saveRDS(known, file.path(tmp, "X1.rds")); saveRDS(sw, file.path(tmp, "B5.rds"))
rid <- bp_dataset_task(ds, "TB-D", data.frame(label = c("A0", "A1", "X1", "B7b@A1", "B3@A0", "B5_1e-5@A0"),
                                              path = file.path(tmp, c("A0.rds", "A1.rds", "X1.rds", "A1.rds", "A0.rds", "B5.rds"))))
idp <- rid$identity
check("identity pairs: X1 vs B7b@A1 identical (same record); B5_1e-5@A0 vs B3@A0 not identical (another fit), with its largest difference",
      isTRUE(idp$identical_prediction[idp$label_a == "X1"]) && isTRUE(idp$identical_states[idp$label_a == "X1"]) &&
        identical(idp$identical_prediction[idp$label_a == "B5_1e-5@A0"], FALSE) && idp$max_abs_prediction_diff[idp$label_a == "B5_1e-5@A0"] > 0)
# Platform check in collect: refuses without one CPU model / build / .so; writes with one.
pf <- data.frame(dataset_id = "d", label = c("A0", "A1"), available = TRUE, failed = FALSE, kind = "plain",
                 cpu_model = c("CPU X", "CPU X"), so_hash = "s", build_hash = "b", stringsAsFactors = FALSE)
pf2 <- pf
pf2$cpu_model[2] <- "CPU Z"
pf3 <- pf
pf3$so_hash[1] <- NA
check("platform check: one value each passes; two CPU models fail; a missing .so hash fails",
      bp_platform_check(pf)$ok && !bp_platform_check(pf2)$ok && identical(bp_platform_check(pf2)$problems, "cpu_model") &&
        !bp_platform_check(pf3)$ok)
out_pl <- file.path(tmp, "collect_platform")
unlink(out_pl, recursive = TRUE)
an_pl <- bp_analyse(list(res_e), data.frame(dataset_id = dsid, label = c("A0", "A1", "X3")), out_pl)
check("collect refuses the tables when the platform check fails (PLATFORM.md, platform.tsv, no attribution.tsv)",
      isFALSE(an_pl$platform_ok) && file.exists(file.path(out_pl, "PLATFORM.md")) && !file.exists(file.path(out_pl, "attribution.tsv")))
res_ok <- res_e
res_ok$fits$cpu_model <- "CPU X"; res_ok$fits$so_hash <- "s"; res_ok$fits$build_hash <- "b"
an_ok <- bp_analyse(list(res_ok), data.frame(dataset_id = dsid, label = c("A0", "A1", "X3")), out_pl)
check("collect writes the tables with one platform (attribution, step3 P-A and P-B-beside tables)",
      isTRUE(an_ok$platform_ok) && file.exists(file.path(out_pl, "attribution.tsv")) && !file.exists(file.path(out_pl, "PLATFORM.md")) &&
        file.exists(file.path(out_pl, "step3_places_PB_does_not_decide.tsv")))
# W1.2's real record format: a dry-run TB-O record and a dry-run G1 record through bp_dataset_task()
# (skipped when the dry-run folder holds none; W1.2 may be regenerating it).
dry <- file.path(study, "results", "step1", "dryrun", "out", "results", "step1", "fits")
dry_old <- file.path(study, "results", "step1", "dryrun", "out_before_au15", "results", "step1", "fits")   # W1.2's earlier dry run
pick <- function(sub) {
  for (root in c(dry, dry_old, sub("out_before_au15", "out_before_au_fixes", dry_old))) {
    f <- list.files(file.path(root, sub), pattern = "[.]rds$", full.names = TRUE, recursive = TRUE)
    f <- f[!grepl("[.]prov[.]rds$", f) & basename(dirname(f)) == "A0"]
    if (length(f)) return(f[[1L]])
  }
  NA_character_
}
tb_rec <- pick("tbo")
if (!is.na(tb_rec)) {
  tbo_ds <- readRDS(file.path(study, "results", "step1", "frame", "tbo", basename(tb_rec)))
  rt <- bp_dataset_task(tbo_ds, "TB-O", data.frame(label = "A0", path = tb_rec))
  check("dry-run TB-O record: scored, scenario_class set, E1@A0 present, platform from the sidecar (CPU and .so hash)",
        !rt$fits$failed[rt$fits$label == "A0"] && "E1@A0" %in% rt$fits$label && !is.na(rt$info$scenario_class) &&
          !is.na(rt$fits$cpu_model[1]) && !is.na(rt$fits$so_hash[1]) && any(rt$values$measure == "rmse_rel_zero_d0"),
        paste(rt$info$scenario_class, rt$fits$cpu_model[1], sub("^.*dryrun/", "", tb_rec)))
} else say("    dry-run TB-O record test skipped: no TB-O A0 record in the dry-run folder")
g1_rec <- pick("g1")
if (!is.na(g1_rec)) {
  g1_ds <- readRDS(file.path(study, "results", "step1", "frame", "g1", basename(g1_rec)))
  rg <- bp_dataset_task(g1_ds, "G1", data.frame(label = "A0", path = g1_rec))
  check("dry-run G1 record: scored on the source's nodes with prediction_base (kind base), no E1 label, source_id set",
        identical(rg$fits$kind, "base") && !rg$fits$failed && !"E1@A0" %in% rg$fits$label && rg$info$source_id == g1_ds$base_dataset_id,
        paste(basename(g1_rec), rg$info$source_id))
} else say("    dry-run G1 record test skipped: no G1 A0 record in the dry-run folder")

# ---- 14. B7b reporting rules of 15:44: class of t1 cells on states absent at t0 ------------------------
dsa <- list(counts = matrix(c(10, 5, 5, 0, 0, 40, 20, 20, 15, 5), ncol = 2, dimnames = list(c("a", "b", "c", "d", "e"), NULL)),
            truth = list(frequency_t0 = c(a = 0.5, b = 0.3, c = 0.2, d = 0)))
sta <- data.frame(karyotype = c("a", "b", "c", "d", "e", "f"), count_t1 = c(40, 20, 20, 15, 5, 0))
# absent from the true t0 population: d (frequency 0), e, f (not listed); t1 cells on them 15 + 5 + 0 of 100
check("absent_t1_share = t1 cells on domain states absent at t0 / all t1 cells (20/100)", near(bp_absent_t1_share(sta, dsa), 0.20))
check("absent_t1_share: NA without a true t0 population (TB-O)", is.na(bp_absent_t1_share(sta, list(counts = dsa$counts, truth = list()))))
check("classes: 0 -> 0%, 0.005 and 0.0999 -> 1-9%, 0.10 and 0.399 -> 10-39%, 0.40 -> >=40%",
      identical(bp_absent_t1_class(c(0, 0.005, 0.0999, 0.10, 0.399, 0.40, NA)),
                c("0%", "1-9%", "1-9%", "10-39%", "10-39%", ">=40%", NA)))
icl <- mk2(12)
icl$absent_t1_class <- rep(bp_absent_classes, length.out = nrow(icl))[as.integer(factor(icl$landscape_id))]
icl$absent_t1_class <- ifelse(as.integer(factor(icl$landscape_id)) <= 6, "0%", ">=40%")
bcl <- 0.5 + lnz(icl)
vcl <- vals_of(icl, list("A0" = bcl, "A1" = bcl, "B7b@A0" = bcl + ifelse(icl$absent_t1_class == ">=40%", 0.4, 0.02),
                         "B7@A0" = bcl + 0.02, "X1" = bcl + 0.1), "major_recovery")
fcl <- fits_of(icl, c("A0", "A1", "B7b@A0", "B7@A0", "X1"))
fcl$convergence[fcl$label == "B7b@A0" & fcl$dataset_id %in% icl$dataset_id[icl$absent_t1_class == ">=40%"]] <- 1L
tcl <- bp_table_rows(icl, "driver", bp_comparisons(c("A0", "A1", "B7b@A0", "B7@A0", "X1")), "major_recovery",
                     bp_value_index(vcl), bp_conv_index(fcl), "main", "TB-D")
gcl <- function(lab, sub) tcl$median[tcl$label == lab & tcl$comparator %in% "A0" & tcl$subset == sub & tcl$effect == "pooled_1.3_2"]
check("B7b gains split by the absent-t1 class (+0.02 at 0%, +0.40 at >=40%); X1 split too; B7 not split",
      near(gcl("B7b@A0", "absent_t1_0%"), 0.02) && near(gcl("B7b@A0", "absent_t1_>=40%"), 0.40) &&
        length(gcl("X1", "absent_t1_0%")) == 1L && !any(tcl$label == "B7@A0" & grepl("^absent_t1_", tcl$subset)))
tcl0 <- bp_table_rows(icl, "driver", bp_comparisons(c("A0", "A1", "B7b@A0", "B7@A0", "X1")), "major_recovery",
                      bp_value_index(vcl), bp_conv_index(fcl), "code0", "TB-D")
check("code-0 rows of B7b and X1 (as label or comparator) are labelled 'selected subset (drops absent-riser data sets)'; others not",
      all(tcl0$note[tcl0$label %in% c("B7b@A0", "X1") | tcl0$comparator %in% c("B7b@A0", "X1")] == bp_selected_note) &&
        all(tcl0$note[!(tcl0$label %in% c("B7b@A0", "X1") | tcl0$comparator %in% c("B7b@A0", "X1"))] == "") &&
        all(tcl$note == "") && near(gcl("B7b@A0", "all"), median(c(rep(0.02, 6), rep(0.40, 6)))))
hcl <- bp_health_by_absent_class(transform(fcl, kind = "plain", code1 = convergence == 1L, seconds = 1, history_tied = FALSE,
                                           b8_nan_average = FALSE), transform(icl, role = "driver"))
check("fit health of B7b by class: code-1 share 0 at 0%, 1 at >=40%; A0 and X1 beside it",
      near(hcl$code1_share[hcl$label == "B7b@A0" & hcl$timing == "all" & hcl$absent_t1_class == "0%"], 0) &&
        near(hcl$code1_share[hcl$label == "B7b@A0" & hcl$timing == "all" & hcl$absent_t1_class == ">=40%"], 1) &&
        all(c("A0", "X1") %in% hcl$label))
# On a real driver-study data set with its stored A0 fit (the share from the A0 domain).
rdom <- bp_dataset_task(ds, "TB-D", data.frame(label = "A0", path = file.path(tmp, "A0.rds")))
check("a real data set gets absent_t1_share and its class from the A0 fit's domain",
      is.finite(rdom$info$absent_t1_share) && rdom$info$absent_t1_class %in% bp_absent_classes,
      sprintf("%s: %.3f, %s", dsid, rdom$info$absent_t1_share, rdom$info$absent_t1_class))

# ---- 12. E1 (rule R1) against patch/outside_rank's own code, one local fit -----------------------
if (Sys.getenv("BP_UNIT_E1") == "1") {
  .libPaths(c(file.path(drv, "lib_base"), .libPaths()))
  suppressPackageStartupMessages(library(karst))
  source(file.path(repo, "patch", "outside_domain", "R", "common.R"))
  source(file.path(repo, "patch", "outside_rank", "R", "rank.R"))
  e1id <- "drv_L05_a_A3_T50_main"
  dse <- readRDS(file.path(drv, "results", "step1", "datasets", paste0(e1id, ".rds")))
  cnt <- dse$counts
  storage.mode(cnt) <- "integer"
  cache <- file.path(Sys.getenv("TMPDIR", tempdir()), "bp_unit_e1_fit.rds")   # reused within a session
  t0 <- proc.time()[["elapsed"]]
  fit <- if (file.exists(cache)) readRDS(cache) else {
    set.seed(1)
    f <- karst::fit_sparse_joint(cnt, dt = dse$interval, beta = dse$beta, birth_rate = 1, min_cn = 1L, max_cn = 8L)
    saveRDS(f, cache)
    f
  }
  say(sprintf("    E1 check: local fit of %s with DRV/lib_base (or its cache) in %.1f s, %d dropped", e1id, proc.time()[["elapsed"]] - t0, length(fit$dropped)))
  labels <- dse$nodes$karyotype
  mine_e1 <- bp_e1_r1(fit, labels)
  k <- asNamespace("karst")
  feat <- or_features(k, fit)
  theirs <- or_apply(stats::predict(fit, labels), feat, "R1")
  base_pred <- stats::predict(fit, labels)
  inO <- labels %in% fit$dropped
  check("E1: bp_e1_r1() equals patch/outside_rank's or_apply(R1) on every row (relative fitness)",
        near(mine_e1$fitness, theirs$relative_fitness, 1e-10), sprintf("max abs diff %.2e over %d rows, %d in O",
                                                                       max(abs(mine_e1$fitness - theirs$relative_fitness)), length(labels), sum(inO)))
  check("E1: rows outside O are unchanged; rows in O change", identical(mine_e1$fitness[!inO], base_pred$relative_fitness[!inO]) &&
          any(abs(mine_e1$fitness[inO] - base_pred$relative_fitness[inO]) > 1e-8))
  check("E1: mean log division rate over O stays at L", {
    st <- k$sparse_joint_self_probability(bp_parse(fit$dropped), fit$data$beta)
    pO <- predict(fit, fit$dropped)
    e1O <- mine_e1[match(fit$dropped, mine_e1$karyotype), ]
    lb <- log((e1O$fitness + fit$trend$reference$fitness) / (2 * st - 1))
    abs(mean(lb) - fit$trend$observed_level[["log_birth"]]) < 1e-10
  })
} else say("    E1 check skipped (set BP_UNIT_E1=1)")

say(sprintf("SUMMARY: %d of %d tests passed", sum(results$pass), nrow(results)))
writeLines(log_lines, file.path(out_dir, "unit_step1.txt"))
utils::write.table(results, file.path(out_dir, "unit_step1.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
if (!all(results$pass)) quit(status = 1)
