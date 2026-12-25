# L2D_4.15d: why the stage-4 re-computation (R/kn_l2d_s4_recompute.R, L2D_4.14) differs from the stored forecast tables in four side columns.
# Read-only diagnosis. Four-way comparison for D_wide, ratio_high, position and Fig. 2d:
#   inputs: FULL = the unit records of <root>/fc_units_u3 at full precision; ROUND = the same values rounded to 12 significant digits (what the stored
#           l2d_s4_fc_units.tsv.gz holds; for 4.14's functions the stored file itself is read);
#   functions: S = the scorer's own (kl2f_assemble of R/kn_l2d_fc_lib_Ver2.R, called as the scorer calls it) and K = 4.14's (sourced, not copied).
# Writes only new files under <root>/diag_415/. Usage (inside the image, from the study folder):
#   Rscript R/kn_l2d_s4_diag415.R results_hpc/l2d/l2d_s4_20261219
suppressPackageStartupMessages(library(data.table))
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
STUDY <- Sys.getenv("KN_STUDY")
source(file.path(STUDY, "R", "kn_boot_guard.R"))                                   # (1) guard first, as the scorer
suppressPackageStartupMessages(library(digest))
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_fc_lib_Ver2.R", "kn_l2d_fc_units_Ver3.R", "kn_l2d_fc_make_tasks_Ver2.R", "kn_l2d_fc_score_Ver3.R"))
  source(file.path(STUDY, "R", f))
K <- new.env()                                                                      # 4.14's functions, in their own environment (its paths are only constants there)
sys.source(file.path(STUDY, "R", "kn_l2d_s4_recompute.R"), envir = K, toplevel.env = K)
kn_guard_install(sealed = file.path(STUDY, "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
kn_split_guard_start()                                                              # (3) the guard last
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)

argv <- commandArgs(trailingOnly = TRUE); stopifnot(length(argv) == 1L)
root <- kl2f_abs(argv[1L], STUDY); odir <- file.path(root, "diag_415"); dir.create(odir, showWarnings = FALSE)
sdir <- file.path(root, "fc_score", "s413c")
say <- function(...) cat(format(Sys.time(), "%H:%M:%S"), sprintf(...), "\n", sep = " ")
tol <- function(b) 1e-9 * pmax(1, abs(b))
wtab <- function(x, f) fwrite(x, file.path(odir, f), sep = "\t", na = "NA", quote = FALSE)

# ---- the unit records, read as kl2f_sc_tables reads them (units table, u2 table, truth cells) ----------------------------------
tab <- function(f) kl2f_abs(file.path("results_hpc/l2d/l2d_s4_20261219/tables", f), STUDY)
units <- kl2f_read_task_table(tab("tasks_l2d_s4_fc_units.tsv"))
u2 <- kl2f_read_task_table(tab("tasks_l2d_s4_fc_u2.tsv"))
recs <- list()
for (i in seq_len(nrow(units))) {
  f <- kl2f_units_file_tag(root, units$rate_id[i], units$dataset_id[i], "u3"); kn_run2_assert_guard()
  recs <- c(recs, readRDS(f)$records)
}
planned <- u2[, c("dataset_id", "group", "rate_id", "arm", "generator")]
planned$in_pilot <- units$in_pilot[match(planned$dataset_id, units$dataset_id)]
cells <- kl2f_read_cells(kl2f_abs("results/qualification/truth_invalid_cells.tsv", STUDY))
say("records %d", length(recs))

rnd12 <- function(v) { o <- v; k <- is.finite(v); o[k] <- as.numeric(formatC(v[k], digits = 12, format = "g")); o }     # kl1f_fmt's rule (numeric_digits = 12), read back
recs_r <- lapply(recs, function(r) { m <- r$members; for (cn in names(m)) if (is.double(m[[cn]])) m[[cn]] <- rnd12(m[[cn]]); r$members <- m; r })
ready <- list(class_table = TRUE, s4d_open = FALSE, pending = NULL)
S_full <- kl2f_assemble(recs, planned, cells, NULL, ready, require_repro = FALSE); say("scorer on full precision done")
S_round <- kl2f_assemble(recs_r, planned, cells, NULL, ready, require_repro = FALSE); say("scorer on rounded records done")

# ---- 4.14's inputs: FULL from the scorer's unit table (unrounded), ROUND = the stored tsv.gz as 4.14 read it ------------------------
mk <- function(u, p) list(u = as.data.table(u), p = as.data.table(p))
rd_gz <- function(f) fread(cmd = paste0("gzip -dc ", file.path(sdir, f)), strip.white = TRUE)
F_full <- mk(S_full$units, S_full$pairs)
Ur <- rd_gz("l2d_s4_fc_units.tsv.gz"); Ur[, horizon := as.integer(horizon)]
F_round <- list(u = Ur, p = rd_gz("l2d_s4_fc_pairs.tsv.gz"))
F_full$u[, horizon := as.integer(horizon)]
# how far the rounded records are from the stored file (a check that ROUND is the stored input)
vc <- intersect(names(Ur), names(S_round$units)); vc <- vc[vapply(vc, function(cn) is.numeric(Ur[[cn]]) && is.numeric(S_round$units[[cn]]), NA)]
gap <- vapply(vc, function(cn) { a <- as.numeric(Ur[[cn]]); b <- as.numeric(S_round$units[[cn]]); if (length(a) != length(b)) NA_real_ else suppressWarnings(max(abs(a - b) / pmax(1, abs(b)), na.rm = TRUE)) }, 0)
wtab(data.table(column = vc, max_rel_gap_stored_units_vs_rounded_records = gap), "check_round_input.tsv")
say("rounded records vs stored units file: largest gap %g (units rows %d vs %d)", suppressWarnings(max(gap, na.rm = TRUE)), nrow(Ur), nrow(S_round$units))

# ---- stored tables ---------------------------------------------------------------------------------------------------------------
rt <- function(f) fread(file.path(sdir, f), strip.white = TRUE)
st_cells <- rt("l2d_s4_fc_cells.tsv"); st_pos <- rt("l2d_s4_fc_position.tsv"); st_fig <- rt("l2d_s4_fc_fig2d.tsv")

# long-form comparison of one table: keys, columns; versions = named list of tables (stored first)
cmp_long <- function(name, keys, cols, ver) {
  base <- as.data.table(ver$stored); base[, kk := do.call(paste, c(.SD, sep = " | ")), .SDcols = keys]
  out <- list(); summ <- list()
  for (cn in cols) {
    vals <- lapply(ver, function(t) { t <- as.data.table(t); kk <- do.call(paste, c(t[, ..keys], sep = " | ")); setNames(if (is.null(t[[cn]])) rep(NA_real_, length(kk)) else suppressWarnings(as.numeric(t[[cn]])), kk) })
    kk <- base$kk; M <- sapply(vals, function(v) v[kk]); if (is.null(dim(M))) M <- matrix(M, ncol = length(vals), dimnames = list(NULL, names(vals)))
    st <- M[, "stored"]
    dif <- function(j) { a <- M[, j]; (is.na(a) != is.na(st)) | (!is.na(a) & !is.na(st) & abs(a - st) > tol(st)) }
    D <- sapply(setdiff(colnames(M), "stored"), dif)
    s <- data.table(table = name, column = cn, version = colnames(D), n_rows = length(kk), n_differs_from_stored = colSums(D, na.rm = TRUE),
                    max_abs_gap = vapply(colnames(D), function(j) suppressWarnings(max(abs(M[, j] - st), na.rm = TRUE)), 0))
    summ[[cn]] <- s
    any_d <- rowSums(D, na.rm = TRUE) > 0
    if (any(any_d)) out[[cn]] <- data.table(table = name, row = kk[any_d], column = cn, as.data.table(M[any_d, , drop = FALSE]))
  }
  list(rows = rbindlist(out, fill = TRUE), summary = rbindlist(summ, fill = TRUE))
}

# ---- 4.14's functions on both inputs ------------------------------------------------------------------------------------------
pos_keys <- c("group_set", "arm", "rate_set", "stratum", "level", "member", "measure"); pos_cols <- c("n_units", "n_base", "mean_level", "G", "G_low", "G_high", "pos", "pos_low", "pos_high", "ratio_median", "ratio_low", "ratio_high")
fig_keys <- c("group_set", "arm", "rate_set", "member", "horizon"); fig_cols <- c("n_units", "rho_U2", "rho_default", "rho", "diff", "ci_low", "ci_high")
K_pos_full <- K$compute_position(F_full); say("4.14 position, full done")
K_pos_round <- K$compute_position(F_round); say("4.14 position, rounded done")
K_fig_full <- K$compute_fig2d(F_full); say("4.14 fig2d, full done")
K_fig_round <- K$compute_fig2d(F_round); say("4.14 fig2d, rounded done")
r_pos <- cmp_long("fc_position", pos_keys, pos_cols, list(stored = st_pos, S_full = S_full$position, S_round = S_round$position, K_full = K_pos_full, K_round = K_pos_round))
r_fig <- cmp_long("fc_fig2d", fig_keys, fig_cols, list(stored = st_fig, S_full = S_full$fig2d, S_round = S_round$fig2d, K_full = K_fig_full, K_round = K_fig_round))

# ---- cells: ratio_high and D_wide -------------------------------------------------------------------------------------------------
cell_keys <- c("group_set", "arm", "rate_set", "stratum", "level", "measure")
# 4.14's cell function on one cell of an input F, with D's key and, in addition, with the key of the stored definition (stratum + "_wide")
k_cell <- function(F, p, WM) {
  wm <- WM[[p$measure]]; x <- K$fc_cell_filter(wm, F$p, p$group_set, p$arm, p$rate_set, p$stratum, p$level)
  bad <- F$p[id_b %in% FALSE | id_c %in% FALSE, .(dataset_id, arm)]; if (nrow(bad)) x <- x[!bad, on = c("dataset_id", "arm")]
  key <- paste0("L2F|boot|U2-U0|", p$group_set, "|", p$arm, "|", p$rate_set, "|", p$stratum, "|", p$level, "|", p$measure)
  r <- K$fc_cell(x, p$measure, key, nrow(x), uniqueN(x$dataset_id))
  v <- function(mb) x[[paste0(p$measure, ".", mb)]]; okf <- function(mb) x[[paste0("status.", mb)]] %in% "ok" & is.finite(v(mb))
  AB <- (x$truth_valid.default %in% TRUE) & okf("F-L2d-U2") & okf("default")
  out <- list(D_wide_keyD_low = r$D_wide_low, D_wide_keyD_high = r$D_wide_high, ratio_high = r$ratio_high, ratio_low = r$ratio_low, ratio = r$ratio, gamma_low = r$gamma_low, D_low = r$D_low, D_high = r$D_high)
  if (identical(r$status, "ok")) {
    bw <- K$fc_base_means(x$base_id[AB], (v("F-L2d-U2") - v("default"))[AB])
    keyW <- sub(paste0("\\|", p$stratum, "\\|", p$level, "\\|"), paste0("|", p$stratum, "_wide|", p$level, "|"), key)
    iw <- K$boot_idx(length(bw$ids), keyW); ci <- K$interval_fin(matrixStats::rowMedians(matrix(bw$m[iw], nrow = K$NB)))
    out$D_wide_keyW_low <- ci[1]; out$D_wide_keyW_high <- ci[2]
  }
  out
}
sc_row <- function(res, p) { x <- as.data.table(res$cells); x[group_set == p$group_set & arm == p$arm & rate_set == p$rate_set & stratum == p$stratum & level == p$level & measure == p$measure] }
# which cells: every cell whose D_wide or ratio_high differs between the stored table and 4.14's stored-input result is found by recomputing all cells
# with the scorer's two versions (cheap: they are in the tables already) and by 4.14's function on the cells listed here: all cells where S_round or S_full
# differs from stored in any of the three columns, plus every cell whose D_wide interval is not the interval of D (the cells 4.14 disagreed on are among them)
chk <- c("D_wide_low", "D_wide_high", "ratio_high")
sf <- as.data.table(S_full$cells); sr <- as.data.table(S_round$cells)
setkeyv(st_cells, cell_keys); setkeyv(sf, cell_keys); setkeyv(sr, cell_keys)
flag <- st_cells[, ..cell_keys]
for (cn in chk) {
  a <- as.numeric(st_cells[[cn]]); b <- as.numeric(sf[st_cells[, ..cell_keys]][[cn]]); c2 <- as.numeric(sr[st_cells[, ..cell_keys]][[cn]])
  flag[[paste0("S_full_", cn)]] <- !(is.na(a) & is.na(b)) & (is.na(a) != is.na(b) | abs(a - b) > tol(a))
  flag[[paste0("S_round_", cn)]] <- !(is.na(a) & is.na(c2)) & (is.na(a) != is.na(c2) | abs(a - c2) > tol(a))
}
say("scorer vs stored: cells where S_full differs %d, S_round differs %d (D_wide_low, D_wide_high, ratio_high)", sum(rowSums(flag[, grep("S_full_", names(flag)), with = FALSE]) > 0), sum(rowSums(flag[, grep("S_round_", names(flag)), with = FALSE]) > 0))
ok_cell <- st_cells$status == "ok"
dw_diff <- ok_cell & (abs(as.numeric(st_cells$D_wide_low) - as.numeric(st_cells$D_low)) > 0 | abs(as.numeric(st_cells$D_wide_high) - as.numeric(st_cells$D_high)) > 0)
rh_cell <- ok_cell & is.finite(as.numeric(st_cells$ratio_high))
sel <- st_cells[dw_diff | (rh_cell & st_cells$measure == "log_score" & st_cells$group_set == "ctx" & st_cells$arm == "default" & st_cells$rate_set == "lit3" & st_cells$stratum == "horizon" & st_cells$level == "70")]
say("cells to run through 4.14's function: %d", nrow(sel))
rows <- list()
ms <- unique(sel$measure); WM_full <- setNames(lapply(ms, function(m) K$fc_wide(F_full$u, m)), ms); WM_round <- setNames(lapply(ms, function(m) K$fc_wide(F_round$u, m)), ms)
for (i in seq_len(nrow(sel))) {
  p <- as.list(sel[i, ..cell_keys]); kf <- k_cell(F_full, p, WM_full); kr <- k_cell(F_round, p, WM_round)
  g <- function(res, cn) as.numeric(sc_row(res, p)[[cn]])
  st <- as.list(sel[i])
  for (cn in c("D_wide_low", "D_wide_high")) rows[[length(rows) + 1L]] <- data.table(as.data.table(p), column = cn, stored = as.numeric(st[[cn]]), S_full = g(S_full, cn), S_round = g(S_round, cn),
      K_keyD_full = kf[[paste0("D_wide_keyD_", sub("D_wide_", "", cn))]], K_keyD_round = kr[[paste0("D_wide_keyD_", sub("D_wide_", "", cn))]],
      K_keyW_full = kf[[paste0("D_wide_keyW_", sub("D_wide_", "", cn))]], K_keyW_round = kr[[paste0("D_wide_keyW_", sub("D_wide_", "", cn))]])
  rows[[length(rows) + 1L]] <- data.table(as.data.table(p), column = "ratio_high", stored = as.numeric(st$ratio_high), S_full = g(S_full, "ratio_high"), S_round = g(S_round, "ratio_high"),
      K_keyD_full = kf$ratio_high, K_keyD_round = kr$ratio_high, K_keyW_full = NA_real_, K_keyW_round = NA_real_)
  rows[[length(rows) + 1L]] <- data.table(as.data.table(p), column = "gamma_low", stored = as.numeric(st$gamma_low), S_full = g(S_full, "gamma_low"), S_round = g(S_round, "gamma_low"),
      K_keyD_full = kf$gamma_low, K_keyD_round = kr$gamma_low, K_keyW_full = NA_real_, K_keyW_round = NA_real_)
  if (i %% 20 == 0) say("cell %d of %d", i, nrow(sel))
}
CL <- rbindlist(rows, fill = TRUE)
CL[, hit_keyD_round := abs(K_keyD_round - stored) <= tol(stored)][, hit_keyW_round := abs(K_keyW_round - stored) <= tol(stored)][, hit_keyW_full := abs(K_keyW_full - stored) <= tol(stored)]
wtab(CL, "cells_wide_ratio_fourway.tsv")
wtab(flag[rowSums(flag[, -(1:6), with = FALSE]) > 0], "cells_scorer_flags.tsv")
wtab(r_pos$rows, "position_fourway.tsv"); wtab(r_pos$summary, "position_summary.tsv")
wtab(r_fig$rows, "fig2d_fourway.tsv"); wtab(r_fig$summary, "fig2d_summary.tsv")
# the same comparison for the cells table, scorer versions only (all columns), to show the scorer reproduces its stored table
cc <- cmp_long("fc_cells", cell_keys, c("D", "D_low", "D_high", "D_wide", "D_wide_low", "D_wide_high", "gamma", "gamma_low", "gamma_high", "ratio", "ratio_low", "ratio_high"), list(stored = st_cells, S_full = S_full$cells, S_round = S_round$cells))
wtab(cc$summary, "cells_scorer_summary.tsv")
say("summary position:"); print(r_pos$summary[n_differs_from_stored > 0]); say("summary fig2d:"); print(r_fig$summary[n_differs_from_stored > 0]); say("cells scorer:"); print(cc$summary[n_differs_from_stored > 0])
say("D_wide rows: keyD hits %d of %d, keyW hits %d of %d (rounded input)", sum(CL[column %in% c("D_wide_low", "D_wide_high")]$hit_keyD_round, na.rm = TRUE), nrow(CL[column %in% c("D_wide_low", "D_wide_high")]),
    sum(CL[column %in% c("D_wide_low", "D_wide_high")]$hit_keyW_round, na.rm = TRUE), nrow(CL[column %in% c("D_wide_low", "D_wide_high")]))
say("done")
