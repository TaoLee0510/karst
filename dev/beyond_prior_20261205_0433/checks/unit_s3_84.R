# Unit tests of the 8.4 analysis (brief W3.6s): O-1, O-2, O-3 and the rule on a constructed world with known
# answers; the K0c reader on C1 records (the Mac dry-run records of results/step3/dev/dry_run_84, development
# data); collect's refusals. Written by W3.6s (claude-opus-5-5). Light R, one process.
#
#   Rscript checks/unit_s3_84.R
# Output: checks/out_s3_84/unit_s3_84.txt and unit_s3_84.tsv (and the console).

file_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
if (!length(file_arg)) file_arg <- paste0("--file=", normalizePath("checks/unit_s3_84.R"))
study <- normalizePath(file.path(dirname(normalizePath(sub("^--file=", "", file_arg[1L]))), ".."))
drv <- normalizePath(file.path(study, "..", "driver_landscape_20261204_1610"))
repo <- normalizePath(file.path(study, "..", ".."))
source(file.path(study, "R", "bp_measures.R"))
source(file.path(study, "R", "bp_analyse.R"))
source(file.path(study, "R", "s3_analyse.R"))
source(file.path(study, "R", "s3_combine.R"))
bp_source_drv(drv, repo)

out_dir <- file.path(study, "checks", "out_s3_84")
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
scratch <- file.path(tempdir(), "unit_s3_84")
dir.create(scratch, showWarnings = FALSE, recursive = TRUE)
log_lines <- character()
say <- function(...) { line <- paste0(...); cat(line, "\n"); log_lines <<- c(log_lines, line) }
results <- data.frame(test = character(), pass = logical(), detail = character(), stringsAsFactors = FALSE)
check <- function(name, cond, detail = "") {
  ok <- isTRUE(cond)
  results[nrow(results) + 1L, ] <<- list(name, ok, detail)
  say(sprintf("[%s] %s%s", if (ok) "PASS" else "FAIL", name, if (nzchar(detail)) paste0("  (", detail, ")") else ""))
}
near <- function(a, b, tol = 1e-12) length(a) == length(b) && isTRUE(all(abs(a - b) < tol))
say("unit_s3_84.R run at ", format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z"))

# ==== 0. Known answer used below, independent of the code under test ==========================================
# For n = 15 landscapes the exact 2.5% point of the bootstrap median is the 4th smallest value: the median of a
# resample is <= the i-th value iff at least 8 of 15 draws fall at positions <= i, a Binomial(15, i/15) event.
p3 <- stats::pbinom(7, 15, 3 / 15, lower.tail = FALSE); p4 <- stats::pbinom(7, 15, 4 / 15, lower.tail = FALSE)
check("n = 15: P(median <= 3rd value) < 0.025 <= P(median <= 4th value), so the exact 2.5% point is the 4th value",
      p3 < 0.025 && p4 >= 0.025, sprintf("%.5f, %.5f", p3, p4))

# ==== 1. A constructed world ===================================================================================

say("\n== 1. Constructed world: A0, C1@A0, K0c@A0, K1a_wide@A0")
L <- sprintf("L%02d", 1:15)
make_info <- function() {
  rows <- list()
  for (l in L) {
    for (tm in c("a", "b")) for (ts in c("P-A", "P-B")) for (e in c(1.1, 1.3, 2))
      rows[[length(rows) + 1L]] <- data.frame(dataset_id = paste(l, tm, ts, e, sep = "_"), set = "TB-D", landscape_id = l, timing = tm,
                                              effect = e, role = "driver", test = ts, interval = 50, scenario = NA_character_,
                                              scenario_class = NA_character_, stringsAsFactors = FALSE)
    for (tm in c("a", "b")) rows[[length(rows) + 1L]] <- data.frame(dataset_id = paste(l, tm, "ctl", sep = "_"), set = "TB-D", landscape_id = l,
                                                                     timing = tm, effect = NA_real_, role = "control", test = NA_character_,
                                                                     interval = if (tm == "b") 10 else 100, scenario = NA_character_,
                                                                     scenario_class = NA_character_, stringsAsFactors = FALSE)
  }
  for (l in L[1:12]) for (sc in c("typical_500_700_360d", "sparse_200_200_180d", "short_500_700_30d", "short_500_700_60d"))
    rows[[length(rows) + 1L]] <- data.frame(dataset_id = paste(l, sc, sep = "_"), set = "TB-O", landscape_id = l, timing = NA_character_,
                                            effect = NA_real_, role = "control", test = NA_character_, interval = 30, scenario = sc,
                                            scenario_class = if (grepl("^short", sc)) "stress" else "core", stringsAsFactors = FALSE)
  out <- do.call(rbind, rows)
  out$driver_chr <- ifelse(out$role == "driver", "3", NA_character_)
  out
}
info <- make_info()
lidx <- function(ids) match(info$landscape_id[match(ids, info$dataset_id)], L)
drv_ids <- info$dataset_id[info$role == "driver"]
all_ids <- info$dataset_id
score_m <- c(paste0("rmse_d", 0:2), "spearman_d0", paste0("coverage95_d", 0:2), paste0("edge_sign_accuracy_d", 0:2), "edge_rmse_rel_zero_d1")
score_base <- c(1, 1, 1, 0.5, 0.9, 0.9, 0.9, 0.8, 0.8, 0.8, 1)
vrow <- function(ids, label, measure, value) data.frame(dataset_id = ids, label = label, measure = measure, value = value, n = NA_real_,
                                                         stringsAsFactors = FALSE)
label_values <- function(label, level) {
  out <- list()
  for (m in c("major_recovery", "driver_part_all", "m1_all")) out[[m]] <- vrow(drv_ids, label, m, level)
  for (j in seq_along(score_m)) out[[score_m[j]]] <- vrow(all_ids, label, score_m[j], score_base[j])
  do.call(rbind, out)
}
fit_rows <- function(labels, ids = all_ids, cpu = "cpu") do.call(rbind, lapply(labels, function(l)
  data.frame(dataset_id = ids, label = l, fit_label = l, kind = "plain", available = TRUE, status = "ok", failed = FALSE, fail_reason = "ok",
             b8_nan_average = FALSE, convergence = 0L, code1 = FALSE, seconds = 10, history = 100, history_key = "100 div",
             base_label = NA_character_, history_key_base = NA_character_, history_tied = FALSE, history_switch = NA,
             initial_state = "balance", cpu_model = cpu, host = "h", build_hash = "b", so_hash = "s", stringsAsFactors = FALSE)))
# Levels: A0 0.5, K0c 0.9, K1a_wide 0.8, C1 1.0 on every driver measure; equal scores everywhere.
world <- function() {
  values <- rbind(label_values("A0", 0.5), label_values("K0c@A0", 0.9), label_values("K1a_wide@A0", 0.8), label_values("C1@A0", 1.0))
  list(values = values, fits = fit_rows(c("A0", "K0c@A0", "K1a_wide@A0", "C1@A0")))
}
setv <- function(w, label, measure, ids, value) {
  i <- w$values$label == label & w$values$measure == measure & w$values$dataset_id %in% ids
  w$values$value[i] <- if (is.function(value)) value(w$values$dataset_id[i]) else value
  w
}
ids_of <- function(tm = NULL, ts = NULL, e = NULL, role = "driver") {
  x <- info[info$role %in% role & info$set == "TB-D", , drop = FALSE]
  if (!is.null(tm)) x <- x[x$timing %in% tm, ]
  if (!is.null(ts)) x <- x[x$test %in% ts, ]
  if (!is.null(e)) x <- x[x$effect %in% e, ]
  x$dataset_id
}
inputs0 <- data.frame(form = c("K0c", "K1a_wide"), place = c("P0", "P1"), label = c("K0c@A0", "K1a_wide@A0"), chosen = c(TRUE, TRUE),
                      gain = c(0.119, 0.179), N_all = c(FALSE, FALSE), Gb_a = c(0.072, -0.041), Gb_a_ci_low = NA, Gb_a_ci_high = NA,
                      Gb_b = NA, Gb_pass = c(TRUE, FALSE), mcmc = "not required", stringsAsFactors = FALSE)
crit <- function(w, inputs = inputs0, code0 = FALSE) s84_criteria(s3_context(info, w$values, w$fits, s84_rules, code0), inputs)
osum <- function(cr, k) cr$summary[cr$summary$check == k, ]
w0 <- world()
c0 <- crit(w0)
check("baseline world: C1 passes O-1, O-2 (gain 0.10 over K0c) and O-3", all(c0$summary$pass) &&
        near(c0$rows$median[c0$rows$criterion == "O-2" & c0$rows$decides], 0.1, 1e-9))
check("O-1 decides on the 12 unpooled cells x 2 measures (24 rows); pooled cells beside", osum(c0, "O-1")$n_deciding_rows == 24 &&
        sum(c0$rows$check == "O-1" & !c0$rows$decides) == 8)

# ==== 2. O-1 ===================================================================================================
say("\n== 2. O-1, no overshoot")
w <- setv(w0, "C1@A0", "major_recovery", ids_of("a", "P-A", 2), 1.16)
cr <- crit(w)
check("O-1 fails with a median major-level recovery of 1.16 in one cell (a x2 P-A); the failing cell is named",
      !osum(cr, "O-1")$pass && osum(cr, "O-1")$status == "fail" && grepl("major_recovery a 2 P-A: fail", osum(cr, "O-1")$failing))
w <- setv(w0, "C1@A0", "major_recovery", ids_of("a", "P-A", 2), 1.15)
check("O-1 passes at exactly 1.15", osum(crit(w), "O-1")$pass)
w <- setv(w0, "C1@A0", "driver_part_all", ids_of("b", "P-B", 1.1), function(ids) ifelse(lidx(ids) <= 4, 1.6, 1.0))
cr <- crit(w)
r <- cr$rows[cr$rows$criterion == "O-1" & cr$rows$timing == "b" & cr$rows$effect == "1.1" & cr$rows$cell == "P-B" & cr$rows$measure == "driver_part_all", ]
check("O-1 fails with 4 of 15 landscapes above 1.5 (share 0.267) while the median (1.0) is fine",
      !osum(cr, "O-1")$pass && near(r$share_above_1.5, 4 / 15) && near(r$median, 1))
w <- setv(w0, "C1@A0", "driver_part_all", ids_of("b", "P-B", 1.1), function(ids) ifelse(lidx(ids) <= 3, 1.6, 1.0))
check("O-1 passes with 3 of 15 above 1.5 (share 0.20)", osum(crit(w), "O-1")$pass)
w <- setv(w0, "C1@A0", "major_recovery", ids_of("b", "P-B", 1.3)[lidx(ids_of("b", "P-B", 1.3)) > 9], NA)
cr <- crit(w)
check("O-1 with a cell of 9 landscapes: not evaluable = not passed", !osum(cr, "O-1")$pass && osum(cr, "O-1")$status == "not evaluable")
w <- setv(w0, "C1@A0", "major_recovery", ids_of("a", "P-A", 2), 1.4)
check("O-1 reads C1, not its parts or A0 (K0c at 1.4 would not matter): C1 at 1.4 in a x2 P-A fails", !osum(crit(w), "O-1")$pass)
w <- setv(w0, "K0c@A0", "major_recovery", ids_of("a", "P-A", 2), 1.4)
check("... and K0c@A0 at 1.4 with C1 at 1.0 passes O-1", osum(crit(w), "O-1")$pass)

# ==== 3. O-2 ===================================================================================================
say("\n== 3. O-2, gain over the better part")
cellA <- ids_of("a", "P-A", c(1.3, 2))
gain_on <- function(w, d, part_level = 0.9) setv(w, "C1@A0", "driver_part_all", cellA, function(ids) part_level + d[lidx(ids)])
v_pass <- c(-0.05, -0.04, -0.03, -0.009, 0.01, 0.02, 0.025, 0.03, 0.04, 0.05, 0.06, 0.07, 0.08, 0.09, 0.10)
v_029 <- c(-0.05, -0.04, -0.03, 0.000, 0.01, 0.02, 0.025, 0.029, 0.04, 0.05, 0.06, 0.07, 0.08, 0.09, 0.10)
v_011 <- c(-0.05, -0.04, -0.03, -0.011, 0.01, 0.02, 0.025, 0.03, 0.04, 0.05, 0.06, 0.07, 0.08, 0.09, 0.10)
v_010 <- c(-0.05, -0.04, -0.03, -0.010, 0.01, 0.02, 0.025, 0.03, 0.04, 0.05, 0.06, 0.07, 0.08, 0.09, 0.10)
o2row <- function(cr) cr$rows[cr$rows$criterion == "O-2" & cr$rows$decides, ]
cr <- crit(gain_on(w0, v_029)); r <- o2row(cr)
check("O-2 fails at a median gain of 0.029 (interval low 0.000)", !osum(cr, "O-2")$pass && near(r$median, 0.029, 1e-9) && near(r$ci_low, 0, 1e-9),
      sprintf("%.4f [%.4f]", r$median, r$ci_low))
cr <- crit(gain_on(w0, v_pass)); r <- o2row(cr)
check("O-2 passes at a median gain of 0.03 with the exact 2.5% point -0.009 (the 4th of 15 values)",
      osum(cr, "O-2")$pass && near(r$median, 0.03, 1e-9) && near(r$ci_low, -0.009, 1e-9) && r$comparator == "K0c@A0",
      sprintf("%.4f [%.4f, %.4f]", r$median, r$ci_low, r$ci_high))
cr <- crit(gain_on(w0, v_011)); r <- o2row(cr)
check("O-2 fails at 0.03 with the interval low at -0.011", !osum(cr, "O-2")$pass && near(r$ci_low, -0.011, 1e-9))
cr <- crit(gain_on(w0, v_010)); r <- o2row(cr)
check("O-2 fails with the interval low at exactly -0.01 (strictly above, ruling of 13:2x)", !osum(cr, "O-2")$pass && near(r$ci_low, -0.01, 1e-9))
w <- gain_on(w0, v_pass)
w <- setv(w, "C1@A0", "driver_part_all", ids_of("a", "P-A", 1.1), 5)
w <- setv(w, "C1@A0", "driver_part_all", ids_of("b", "P-A", c(1.3, 2)), 5)
cr <- crit(w)
check("O-2 reads timing (a), x1.3 + x2 pooled, P-A only (other cells changed: same 0.03 [-0.009])",
      near(o2row(cr)$median, 0.03, 1e-9) && near(o2row(cr)$ci_low, -0.009, 1e-9))
w <- setv(w0, "C1@A0", "driver_part_all", ids_of("a", "P-A", 1.3), function(ids) 0.9 + 0.05)
w <- setv(w, "C1@A0", "driver_part_all", ids_of("a", "P-A", 2), function(ids) 0.9 + 0.01)
check("O-2 pools x1.3 and x2 per landscape (mean of 0.05 and 0.01 = 0.03)", near(o2row(crit(w))$median, 0.03, 1e-9))
# The better part chosen by the development G-b median.
inp_kw <- inputs0; inp_kw$Gb_a <- c(0.072, 0.10)
w <- gain_on(w0, v_029)
cr <- crit(w, inp_kw); r <- o2row(cr)
check("better part by G-b: with K1a_wide's development G-b median larger (0.10 > 0.072), O-2 pairs C1 with K1a_wide@A0 (gain 0.129) and passes",
      osum(cr, "O-2")$pass && identical(r$comparator, "K1a_wide@A0") && near(r$median, 0.129, 1e-9))
cr <- crit(w)
check("... and with the real order (K0c 0.072 > K1a_wide -0.041) it pairs with K0c@A0 and fails; K1a_wide's row is beside",
      !osum(cr, "O-2")$pass && identical(o2row(cr)$comparator, "K0c@A0") &&
        any(cr$rows$criterion == "O-2" & cr$rows$comparator == "K1a_wide@A0" & !cr$rows$decides))
check("s84_better_parts reads inputs_8_4 (not hard-coded)", identical(s84_better_parts(inputs0), "K0c") && identical(s84_better_parts(inp_kw), "K1a_wide"))
inp_tie <- inputs0; inp_tie$Gb_a <- c(0.05, 0.05)
cr <- crit(w, inp_tie)
check("tie of the parts (ruling Q1): O-2 decides against both and fails when it fails against one (K0c 0.029, K1a_wide 0.129)",
      !osum(cr, "O-2")$pass && sum(cr$rows$criterion == "O-2" & cr$rows$decides) == 2)
cr <- crit(gain_on(w0, v_pass), inp_tie)
check("tie: passes when it passes against both", osum(cr, "O-2")$pass)
w <- setv(w0, "C1@A0", "driver_part_all", cellA[lidx(cellA) > 9], NA)
cr <- crit(w)
check("O-2 with 9 landscapes: not evaluable = not passed", !osum(cr, "O-2")$pass && osum(cr, "O-2")$status == "not evaluable")
check("a part missing from inputs_8_4 stops (no silent choice)", inherits(try(s84_better_parts(inputs0[1, ]), silent = TRUE), "try-error"))

# ==== 4. O-3 ===================================================================================================
say("\n== 4. O-3, no loss (N-a to N-d against A0)")
core <- info$dataset_id[info$set == "TB-O" & info$scenario_class %in% "core"]
o3 <- function(cr) cr$o3_parts
cr <- crit(setv(w0, "C1@A0", "rmse_d1", core, 1.03))
check("N-a failing alone (RMSE ratio 1.03 at d1, TB-O core) fails O-3", !osum(cr, "O-3")$pass && identical(unname(o3(cr)), c(FALSE, TRUE, TRUE, TRUE)))
cr <- crit(setv(w0, "C1@A0", "rmse_d0", ids_of("b", role = "control"), 1.03))
check("N-b failing alone (RMSE ratio 1.03 at d0, TB-D controls with interval <= 14 d) fails O-3",
      !osum(cr, "O-3")$pass && identical(unname(o3(cr)), c(TRUE, FALSE, TRUE, TRUE)))
w <- w0; i <- which(w$fits$label == "C1@A0" & w$fits$dataset_id == ids_of("a", "P-A", 2)[1])
w$fits$failed[i] <- TRUE; w$fits$fail_reason[i] <- "error"
w$values <- w$values[!(w$values$label == "C1@A0" & w$values$dataset_id == ids_of("a", "P-A", 2)[1]), ]
cr <- crit(w)
check("N-c failing alone (one more failed fit than A0) fails O-3", !osum(cr, "O-3")$pass && identical(unname(o3(cr)), c(TRUE, TRUE, FALSE, TRUE)))
cr <- crit(setv(w0, "C1@A0", "edge_rmse_rel_zero_d1", ids_of(role = "control"), 1.03))
check("N-d failing alone (edge RMSE ratio 1.03 at d1, TB-D controls) fails O-3 (N-d applies: C1 contains a P0 form)",
      !osum(cr, "O-3")$pass && identical(unname(o3(cr)), c(TRUE, TRUE, TRUE, FALSE)))
w <- w0; k <- which(w$fits$label == "C1@A0"); w$fits$seconds[k] <- 30
cr <- crit(w); tr <- cr$rows[cr$rows$criterion == "N-c" & cr$rows$part == "median seconds", ]
check("C1 at 3x A0's median time: the time row fails, does not decide, and O-3 passes (Tao 13:03: (b) covers C1)",
      osum(cr, "O-3")$pass && nrow(tr) == 1 && !tr$pass && !tr$decides)
w$fits$failed[k[1]] <- TRUE; w$fits$fail_reason[k[1]] <- "error"
check("C1 at 3x time and one more failed fit: O-3 fails", !osum(crit(w), "O-3")$pass)
w <- w0; w$fits$convergence[k[seq_len(ceiling(0.06 * length(k)))]] <- 1L
check("C1's code-1 share 0.06 above A0's fails O-3 (the code-1 share still decides)", !osum(crit(w), "O-3")$pass)
w <- w0; w$fits$convergence[k[seq_len(floor(0.05 * length(k)))]] <- 1L
check("C1's code-1 share at most 0.05 above passes", osum(crit(w), "O-3")$pass)
cr <- crit(setv(w0, "K0c@A0", "rmse_d1", core, 1.5))
check("O-3 compares C1 with A0, not with its parts (K0c's RMSE 1.5 changes nothing)", osum(cr, "O-3")$pass)
check("beside rows (G-c, G-a, G-b of C1 against A0) never decide", all(!c0$rows$decides[c0$rows$check == "beside"]) &&
        all(c("G-a", "G-b", "G-c") %in% c0$rows$criterion[c0$rows$check == "beside"]))
cr <- crit(w0, code0 = TRUE)
check("code-0 sensitivity computes the same checks (world all code 0: same verdicts)", all(cr$summary$pass))

# ==== 5. The rule ==============================================================================================
say("\n== 5. The rule")
summ <- function(p1, p2, p3) data.frame(check = c("O-1", "O-2", "O-3"), pass = c(p1, p2, p3),
                                        status = ifelse(c(p1, p2, p3), "pass", "fail"), n_deciding_rows = 1L,
                                        failing = ifelse(c(p1, p2, p3), "", c("x1", "x2", "x3")), stringsAsFactors = FALSE)
r <- s84_rule(summ(TRUE, TRUE, TRUE), inputs0, 0.2)
check("rule: C1 passes O-1, O-2, O-3 -> C1 (one configuration)", nrow(r) == 1 && identical(r$configuration, "C1") && r$kind == "combination")
r <- s84_rule(summ(TRUE, FALSE, TRUE), inputs0, 0.2)
check("rule: C1 fails O-2 -> K0c (largest development G-b, 0.072 > -0.041), the reason names O-2",
      identical(r$configuration, "K0c") && grepl("^O-2 fail", r$why_not_C1) && !grepl("O-1|O-3", r$why_not_C1))
r <- s84_rule(summ(FALSE, TRUE, FALSE), inputs0, 0.2)
check("rule: C1 fails O-1 and O-3 -> K0c, both named", identical(r$configuration, "K0c") && grepl("O-1", r$why_not_C1) && grepl("O-3", r$why_not_C1))
r <- s84_rule(summ(TRUE, FALSE, TRUE), inp_kw, 0.2)
check("rule: the fallback reads inputs_8_4 (K1a_wide 0.10 > K0c 0.072 -> K1a_wide)", identical(r$configuration, "K1a_wide"))
inp_x <- rbind(inputs0, transform(inputs0[1, ], form = "K0a", label = "K0a@A0", chosen = FALSE, Gb_a = 0.5))
r <- s84_rule(summ(TRUE, FALSE, TRUE), inp_x, 0.2)
check("rule: a form that passed 8.3 but was not chosen in 8.2 is not named (K0a 0.5, chosen FALSE)", identical(r$configuration, "K0c"))
r <- s84_rule(summ(TRUE, FALSE, TRUE), inp_tie, 0.2)
check("rule: a tie between single candidates is not broken (configuration NA, kind 'tie')", is.na(r$configuration) && r$kind == "tie")
r <- s84_rule(crit(gain_on(w0, v_029))$summary, inputs0, 0.2)
check("rule on the world: C1 failing O-2 at 0.029 -> K0c named with the reason", identical(r$configuration, "K0c") && grepl("O-2", r$why_not_C1))

# ==== 6. The K0c reader on C1 records (Mac dry-run records, development data) ===================================
say("\n== 6. K0c reader on C1 records (results/step3/dev/dry_run_84; A0 records of s3_comp)")
dr <- file.path(study, "results", "step3", "dev", "dry_run_84", "out", "fits", "s3_C1", "C1")
a0r <- file.path(study, "results", "step3", "dev", "hpc", "fits", "s3_comp", "A0")
tdev <- utils::read.delim(file.path(study, "results", "step3", "dev", "tasks_84.tsv"), stringsAsFactors = FALSE, colClasses = "character")
ds_of <- function(id) { f <- tdev$dataset_file[tdev$dataset_id == id]; f <- if (grepl("^/", f)) f else file.path(if (tdev$source[tdev$dataset_id == id] == "drv") drv else study, f); readRDS(f) }
run_ds <- function(id, read_raw = NULL) {
  ds <- ds_of(id)
  s84_dataset_task(ds, tdev$set[tdev$dataset_id == id], file.path(a0r, paste0(id, ".rds")), file.path(dr, paste0(id, ".rds")), read_raw = read_raw)
}
gv <- function(values, lab, m) values$value[values$label == lab & values$measure == m]
id <- "drv_L14_b_A3_T50_main"
raw <- readRDS(file.path(dr, paste0(id, ".rds")))
res <- run_ds(id)
check("C1 record: labels C1@A0 and C1.S0..S3@A0 (no K0c.S label left), A0 beside", setequal(unique(res$fits$label), c("A0", "E1@A0", "C1@A0", paste0("C1.S", 0:3, "@A0"))) &&
        !any(grepl("^K0c", res$values$label)))
pt <- raw$forms$k0c_path_table
check("C1 record: stage gains recomputed from the V's = the patch's own path table (0.420, -1.885, -1.781)",
      near(res$k0c$g, pt$gain[pt$stage %in% 1:3], 1e-9) && !any(res$k0c$g_mismatch) && !any(res$k0c$chosen_mismatch) && all(res$k0c$eligible_mismatch == 0),
      paste(sprintf("%.4f", res$k0c$g), collapse = ", "))
info1 <- res$info
ap <- s84_apply_c1(res$values[grepl("^C1", res$values$label), ], res$fits[grepl("^C1", res$fits$label), ], res$k0c, info1, 0)
st <- raw$forms$k0c_stages
s_star_indep <- { g <- pt$gain[pt$stage %in% 1:3]; k <- which(!(g > 0))[1]; if (is.na(k)) 3L else k - 1L }
secs_indep <- raw$forms$k0c_path[[1]]$seconds + sum(st$seconds[st$stage <= s_star_indep + 1L])
check(sprintf("C1 at T = 0: stage %d (independent: first stage with gain <= 0, minus 1); C1@A0 takes C1.S1's M1_all and driver part", s_star_indep),
      ap$readings$stage == s_star_indep && s_star_indep == 1L &&
        near(gv(ap$values, "C1@A0", "m1_all"), gv(ap$values, "C1.S1@A0", "m1_all")) &&
        near(gv(ap$values, "C1@A0", "driver_part_all"), gv(ap$values, "C1.S1@A0", "driver_part_all")) &&
        !near(gv(ap$values, "C1@A0", "m1_all"), gv(res$values, "C1@A0", "m1_all")))
check("C1 at T = 0: convergence of the stage read (S1 code 0; the returned record had code 1), seconds = F(S0) + candidates of stages 1-2",
      ap$fits$convergence[ap$fits$label == "C1@A0"] == 0L && raw$extract$convergence == 1L &&
        near(ap$fits$seconds[ap$fits$label == "C1@A0"], secs_indep, 1e-9) && ap$readings$moved == "20" && isTRUE(ap$readings$moved_driver),
      sprintf("%.3f s", secs_indep))
mu <- s84_mu(res$pool84, ap$readings, NULL, info1)
check("mu of C1 read at the stage chosen at T (S1: -1.5198, from the stage's extract); S0's mu = the returned fit's pool level",
      near(mu$rows$mu_C1_at_T, unname(raw$forms$k0c_path[[2]]$extract$diagnostics_extra$initial_pool[["level"]])) &&
        near(mu$rows$mu_C1_S0, raw$forms$pool$level) && abs(mu$rows$mu_C1_at_T + 1.5198) < 1e-4)
ap10 <- s84_apply_c1(res$values[grepl("^C1", res$values$label), ], res$fits[grepl("^C1", res$fits$label), ], res$k0c, info1, 10)
check("C1 at T = 10: stage 0, C1@A0 = C1.S0 (= the returned fit at threshold Inf)", ap10$readings$stage == 0L &&
        near(gv(ap10$values, "C1@A0", "m1_all"), gv(res$values, "C1@A0", "m1_all")))
id2 <- "dev_L01_P01_long_500_700_1080d"
res2 <- run_ds(id2)
ap2 <- s84_apply_c1(res2$values[grepl("^C1", res2$values$label), ], res2$fits[grepl("^C1", res2$fits$label), ], res2$k0c, res2$info, 0)
check("C1 TB-O record with stage-1 gain -2.853: no move at T = 0 (stage 0), RMSE of C1@A0 = C1.S0's",
      ap2$readings$stage == 0L && near(res2$k0c$g[1], -2.853092, 1e-6) && near(gv(ap2$values, "C1@A0", "rmse_d1"), gv(ap2$values, "C1.S0@A0", "rmse_d1")))
res3 <- run_ds(id, read_raw = function(p) { x <- if (file.exists(p)) readRDS(p) else NULL; if (grepl("s3_C1", p) && !is.null(x)) x$status <- "error"; x })
check("a failed C1 record: C1@A0 failed, no path labels, no K0c rows, no pool rows", isTRUE(res3$fits$failed[res3$fits$label == "C1@A0"]) &&
        !any(grepl("^C1[.]S", res3$fits$label)) && is.null(res3$k0c) && is.null(res3$pool84))
check("a C1 task refuses without a frozen T", inherits(try(s84_dataset_task(ds_of(id), "TB-D", "x", "y", k0c_frozen = FALSE), silent = TRUE), "try-error"))

# ==== 7. Collect on the constructed world: verdicts and refusals ===============================================
say("\n== 7. s84_collect() on the constructed world (tables in a temporary folder; NOT A RESULT)")
k0c_rows <- function(ids, label) do.call(rbind, lapply(ids, function(i) data.frame(dataset_id = i, label = label, base = "A0", stage = 1:3, run = TRUE,
  n_candidates = 3L, eligible_any = TRUE, chosen = "5", g = -1, g_stored = -1, g_mismatch = FALSE, eligible_mismatch = 0L, chosen_mismatch = FALSE,
  candidate_seconds = 5, V_before = 1, V_after = 2, S_after = c("5", "5;6", "5;6;7"), seconds_S_before = 10, seconds_S0 = 10,
  stage_columns_missing = "", stringsAsFactors = FALSE)))
make_results <- function(w = w0, cpu_c1 = "cpu", drop_c1 = character()) {
  v <- w$values
  c1v <- v[v$label == "C1@A0", ]; s0 <- c1v; s0$label <- "C1.S0@A0"
  c1v$value <- 0                         # the returned fit's values differ: the reading at T must replace them
  k0v <- v[v$label == "K0c@A0", ]; ks0 <- k0v; ks0$label <- "K0c.S0@A0"
  f <- w$fits
  fc <- rbind(f[f$label == "A0", ], f[f$label == "C1@A0", ], transform(f[f$label == "C1@A0", ], label = "C1.S0@A0", fit_label = "C1.S0@A0"))
  fc$cpu_model[fc$label != "A0"] <- cpu_c1
  fc <- fc[!(fc$label == "C1@A0" & fc$dataset_id %in% drop_c1), ]
  fd <- rbind(f[f$label %in% c("A0", "K0c@A0", "K1a_wide@A0"), ], transform(f[f$label == "K0c@A0", ], label = "K0c.S0@A0", fit_label = "K0c.S0@A0"))
  c1 <- list(list(info = info, fits = fc, values = rbind(v[v$label == "A0", ], c1v, s0), k0c = k0c_rows(all_ids, "C1@A0"),
                  pool84 = data.frame(dataset_id = all_ids, label = "C1@A0", stage = "0", level = -5, level_sd = 1, n_pooled = 3)))
  dv <- list(list(info = info, fits = fd, values = rbind(v[v$label %in% c("A0", "K1a_wide@A0"), ], k0v, ks0), k0c = k0c_rows(all_ids, "K0c@A0"),
                  pool = data.frame(dataset_id = all_ids, label = "K1a_wide@A0", level = -5, level_sd = 1, n_pooled = 3)))
  list(c1 = c1, dev = dv)
}
exp_c1 <- data.frame(dataset_id = all_ids, label = "C1@A0")
exp_dev <- expand.grid(dataset_id = all_ids, label = c("A0", "K0c@A0", "K1a_wide@A0"), stringsAsFactors = FALSE)
inp_w <- inputs0; inp_w$Gb_a <- c(0.4, 0.3)   # the world's parts: K0c 0.9 - 0.5, K1a_wide 0.8 - 0.5
run_collect <- function(rs = make_results(), name, inputs = inp_w, ...) {
  od <- file.path(scratch, name); unlink(od, recursive = TRUE)
  out <- s84_collect(rs$c1, rs$dev, exp_c1, exp_dev, inputs, od, T = 0, ...)
  list(out = out, dir = od)
}
x <- run_collect(name = "ok")
rt <- utils::read.delim(file.path(x$dir, "rule_8_4.tsv"), stringsAsFactors = FALSE)
check("collect on the world: C1 read at T (stage 0: S0's values replace the returned fit's), O-1..O-3 pass, rule names C1, no banner",
      isFALSE(x$out$refused) && identical(rt$configuration, "C1") && all(x$out$summary$pass) && is.na(rt$banner) &&
        near(x$out$rows$median[x$out$rows$criterion == "O-2" & x$out$rows$decides], 0.1, 1e-9))
ck <- utils::read.delim(file.path(x$dir, "checks.tsv"), stringsAsFactors = FALSE)
check("collect checks.tsv records inputs_8_4's md5 and the recomputed part G-b medians (0.4, 0.3)",
      "inputs_8_4_md5" %in% ck$check && grepl("K0c 0.4, K1a_wide 0.3", ck$value[ck$check == "parts_Gb_a_recomputed"]))
check("collect writes the 8.4 tables (criteria, O checks, code-0 beside, rule, moves, mu, fit health, landscapes lost)",
      all(file.exists(file.path(x$dir, paste0(c("criteria_84", "o_checks", "o3_parts", "criteria_84_code0_beside", "o_checks_code0_beside", "rule_8_4",
                                                "c1_moves_by_group", "c1_mu_by_group", "fit_health", "fit_health_landscapes_lost", "platform"), ".tsv")))))
c0r <- utils::read.delim(file.path(x$dir, "criteria_84_code0_beside.tsv"), stringsAsFactors = FALSE)
check("code-0 rows never decide", nrow(c0r) > 0 && !any(c0r$decides))
x <- run_collect(make_results(drop_c1 = all_ids[1]), "missing")
check("collect refuses with a missing C1 record (INCOMPLETE.md, no rule table)", isFALSE(x$out$complete) && file.exists(file.path(x$dir, "INCOMPLETE.md")) &&
        !file.exists(file.path(x$dir, "rule_8_4.tsv")))
x <- run_collect(make_results(drop_c1 = all_ids[1]), "missing_smoke", allow_incomplete = TRUE)
rt <- utils::read.delim(file.path(x$dir, "rule_8_4.tsv"), stringsAsFactors = FALSE)
check("with the smoke switch the tables are written and marked 'SMOKE, NOT A RESULT'", identical(rt$banner, "SMOKE, NOT A RESULT") &&
        file.exists(file.path(x$dir, "LABEL.md")))
x <- run_collect(make_results(cpu_c1 = "other cpu"), "platform")
check("collect refuses with more than one CPU model (PLATFORM.md, no rule table)", isFALSE(x$out$platform_ok) && !file.exists(file.path(x$dir, "rule_8_4.tsv")))
x <- run_collect(name = "stale", stale = "L01_a_P-A_2")
check("collect refuses with a stale input (REFUSED.md)", isTRUE(x$out$refused) && grepl("Stale", x$out$why) && !file.exists(file.path(x$dir, "rule_8_4.tsv")))
inp_bad <- inp_w; inp_bad$Gb_a[1] <- 0.4 + 2e-9
x <- run_collect(name = "q3", inputs = inp_bad)
check("ruling Q3: a part's G-b median 2e-9 away from inputs_8_4 refuses (stale development table)", isTRUE(x$out$refused) && grepl("Q3", x$out$why))
rs <- make_results(); rs$c1[[1]]$k0c$chosen_mismatch[2] <- TRUE
x <- run_collect(rs, "q2")
check("ruling Q2: inconsistent C1 path records refuse (REFUSED.md, no rule table)", isTRUE(x$out$refused) && grepl("Q2", x$out$why) &&
        !file.exists(file.path(x$dir, "rule_8_4.tsv")))
rs <- make_results(); i <- which(rs$c1[[1]]$values$label == "A0")[1]; rs$c1[[1]]$values$value[i] <- rs$c1[[1]]$values$value[i] + 1e-6
x <- run_collect(rs, "a0")
check("A0 recomputed in the C1 tasks must equal the development A0 (else refused)", isTRUE(x$out$refused) && grepl("A0", x$out$why))
x <- run_collect(name = "notfrozen", k0c_state = "T not frozen")
check("collect refuses when K0c's T is not frozen", isTRUE(x$out$refused) && grepl("not frozen", x$out$why))
f1 <- file.path(scratch, "in1.txt"); writeLines("a", f1)
fake <- list(list(info = data.frame(dataset_id = "D1"), inputs = data.frame(path = f1, md5 = unname(tools::md5sum(f1)))))
ok_before <- length(s84_stale(fake)) == 0
writeLines("b", f1)
check("s84_stale: an input file changed after the task ran flags its data set", ok_before && identical(s84_stale(fake), "D1"))

# ==== Done ======================================================================================================
say(sprintf("\n%d of %d tests passed", sum(results$pass), nrow(results)))
writeLines(log_lines, file.path(out_dir, "unit_s3_84.txt"))
utils::write.table(results, file.path(out_dir, "unit_s3_84.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
if (!all(results$pass)) quit(status = 1)
