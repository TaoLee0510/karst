# kn_trj_added_Ver2.R (Ver1 failed its own X5 check: grid of published cells too wide) -- step 7.1 of line TRJ (brief briefs/TRJ_7_1.md, definitions briefs/TRJ_7_DEFS.md "X1..X7"): the added numbers of PLAN_TRJ_AMENDMENT_2 B3.
#   Rscript R/kn_trj_added.R OUT      (OUT under trj_local/step7_1/, never overwritten)
# Reads trj_units.tsv.gz and trj_fits.tsv.gz of score/full1 ONLY through kn_dev_rows (they hold a split column) and the two published cell tables (no split column).
# Writes trj_ratio.tsv (X3), trj_correlation.tsv (X4), trj_same_populations.tsv (X5), added_checks.txt. No new fit, forecast or simulation.
# Setup order (PLAN_Ver5 section 5 rule 1): kn_boot_guard.R first, kn_split_guard_start() LAST.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages({ library(digest); library(transport) })
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))
source(file.path(KN_STUDY, "R", "kn_forecast_measures.R"))
source(file.path(KN_STUDY, "R", "kn_e2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_trj_lib.R"))
source(file.path(KN_STUDY, "R", "kn_trj_score_lib.R"))
a <- commandArgs(trailingOnly = TRUE)
if (length(a) != 1L) stop("usage: kn_trj_added.R OUT", call. = FALSE)
odir <- a[[1L]]
if (!grepl("^trj_local/step7_1/", odir)) stop("OUT must lie under trj_local/step7_1/", call. = FALSE)
odir <- file.path(KN_STUDY, odir)
if (dir.exists(odir)) stop("OUT exists (never overwritten): ", odir, call. = FALSE)
kn_split_guard_start()                                  # LAST setup step
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
dir.create(odir, recursive = TRUE, showWarnings = FALSE)
chk <- character(0); say <- function(...) { s <- paste0(...); chk <<- c(chk, s); cat(s, "\n", sep = ""); flush.console() }
fails <- character(0); fail <- function(...) { s <- paste0(...); fails <<- c(fails, s); say("FAIL: ", s) }
write_checks <- function() writeLines(chk, file.path(odir, "added_checks.txt"))
stop_now <- function(msg) { say("STOP: ", msg); write_checks(); stop(msg, call. = FALSE) }
t0 <- Sys.time()
NB <- KTRJS$default_opts$n_boot

# ---------------------------------------------------------------------------------------------------------------------------------------------
# 0. Inputs and their hashes
sdir <- file.path(KN_OUT, "run2", "trj", "trj_20261219_main", "score", "full1")
bdir <- file.path(KN_STUDY, "trj_local", "step6_1", "cells_beside3")
H_CELLS  <- "a8c7475e698a5ac566bfe13f3fe9bf208016166477181a0b720ea8623125d82f"   # results_hpc/trj/trj_20261219_main/mirror.sha256
H_BESIDE <- "8e403f9129b77542a5c20cd0d1e7089baea81295fd09842940140c586d016a25"   # results_hpc/trj/trj_20261219_main_sup2/mirror.sha256
man <- utils::read.delim(file.path(sdir, "manifest.tsv"), stringsAsFactors = FALSE, quote = "", comment.char = "")
for (f in c("trj_units.tsv.gz", "trj_fits.tsv.gz")) {
  sh <- digest::digest(file = file.path(sdir, f), algo = "sha256")
  if (length(which(apply(man, 1L, function(r) any(trimws(r) == sh)))) != 1L) stop_now(paste0("sha256 of ", f, " not found once in manifest.tsv"))
  say("input ", f, " sha256 ", sh, " matches manifest.tsv (", nrow(man), " rows)")
}
sh1 <- digest::digest(file = file.path(sdir, "trj_cells.tsv"), algo = "sha256"); sh2 <- digest::digest(file = file.path(bdir, "trj_cells_beside.tsv"), algo = "sha256")
say("input trj_cells.tsv sha256 ", sh1, " ", if (identical(sh1, H_CELLS)) "equals" else "DIFFERS FROM", " the mirror.sha256 value")
say("input trj_cells_beside.tsv sha256 ", sh2, " ", if (identical(sh2, H_BESIDE)) "equals" else "DIFFERS FROM", " the mirror.sha256 value")
if (!identical(sh1, H_CELLS) || !identical(sh2, H_BESIDE)) stop_now("a published cell table does not match its mirror.sha256")
rd <- function(p) utils::read.delim(p, stringsAsFactors = FALSE, quote = "", comment.char = "")
PC <- rd(file.path(sdir, "trj_cells.tsv")); PB <- rd(file.path(bdir, "trj_cells_beside.tsv")); PL <- rd(file.path(sdir, "trj_levels.tsv"))
if (any(grepl("split", c(names(PC), names(PB), names(PL)), ignore.case = TRUE))) stop_now("a published table has a split column")
say("published tables read: trj_cells ", nrow(PC), " rows, trj_cells_beside ", nrow(PB), " rows, trj_levels ", nrow(PL), " rows")

if (!isTRUE(kn_split_guard_active())) stop_now("guard not active")
U <- kn_dev_rows(utils::read.delim(file.path(sdir, "trj_units.tsv.gz"), stringsAsFactors = FALSE, quote = "", comment.char = ""))
Fm <- kn_dev_rows(utils::read.delim(file.path(sdir, "trj_fits.tsv.gz"), stringsAsFactors = FALSE, quote = "", comment.char = ""))
U$split <- NULL; Fm$split <- NULL
say("units read through the guard: ", nrow(U), " rows, ", ncol(U), " columns; fits read through the guard: ", nrow(Fm), " rows, ", ncol(Fm), " columns")

# ---------------------------------------------------------------------------------------------------------------------------------------------
# 1. Columns first
M2 <- c("pearson_d0", "pearson_d1", "pearson_d2", "spearman_d0", "spearman_d1", "spearman_d2")
need_u <- c("population_id", "base_id", "condition_id", "set", "type", "rate_id", "generator", "case", "arm", "tp", "member", "status", "scored", "truth_valid",
            "ratio", "pred0", "base", "change_cor", "cosine_pred", "log_score")
need_f <- c("population_id", "base_id", "condition_id", "set", "type", "rate_id", "generator", "case", "arm", "member", "pair", "support", "truth_valid", "evaluable_fit",
            M2, "rmse_d0", "rmse_d1", "rmse_rel_zero_d0", "rmse_rel_zero_d1", "sign_acc_01")
mu <- setdiff(need_u, names(U)); mf <- setdiff(need_f, names(Fm))
say("columns needed in the units table: ", length(need_u), "; missing: ", if (length(mu)) paste(mu, collapse = ", ") else "none")
say("columns needed in the fits table: ", length(need_f), "; missing: ", if (length(mf)) paste(mf, collapse = ", ") else "none")
if (length(mu) || length(mf)) stop_now("a needed column is missing; nothing is recomputed from records")
say("units: types ", paste(sort(unique(U$type)), collapse = " | "))
say("units: arm values ", paste(names(table(U$arm)), table(U$arm), sep = "=", collapse = ", "), "; case values ", paste(sort(unique(U$case)), collapse = ","), "; member values ", paste(sort(unique(U$member)), collapse = ","))
say("units: rows by arm x member (rows over all cases, points, rates):")
tt <- table(U$arm, U$member); for (i in seq_len(nrow(tt))) say("   ", rownames(tt)[i], ": ", paste(colnames(tt), tt[i, ], sep = "=", collapse = " "))
say("units: status values ", paste(names(table(U$status)), table(U$status), sep = "=", collapse = ", "))
say("fits: arm values ", paste(names(table(Fm$arm)), table(Fm$arm), sep = "=", collapse = ", "), "; member values ", paste(sort(unique(Fm$member)), collapse = ","),
    "; support values ", paste(names(table(Fm$support)), table(Fm$support), sep = "=", collapse = ", "), "; pair values ", paste(sort(unique(Fm$pair)), collapse = ","))
for (sp in c("record", "dev", "main")) for (m in c(M2, "rmse_d0", "rmse_d1")) {
  nf <- sum(is.finite(Fm[[m]][Fm$support == sp]))
  say("fits: support ", sp, ", measure ", m, ": finite values ", nf)
}
for (m in c("rmse_rel_zero_d0", "rmse_rel_zero_d1", "sign_acc_01")) say("fits: measure ", m, ": finite values ", sum(is.finite(Fm[[m]])))
if (!all(sapply(c("record", "dev", "main"), function(sp) all(sapply(M2, function(m) any(is.finite(Fm[[m]][Fm$support == sp]))))))) stop_now("a correlation measure has no finite value on a support")
for (cc in c("scored", "truth_valid")) if (!is.logical(U[[cc]])) { say("units column ", cc, " is ", class(U[[cc]]), "; converted with as.logical"); U[[cc]] <- as.logical(U[[cc]]) }
for (cc in c("truth_valid", "evaluable_fit")) if (!is.logical(Fm[[cc]])) { say("fits column ", cc, " is ", class(Fm[[cc]]), "; converted with as.logical"); Fm[[cc]] <- as.logical(Fm[[cc]]) }
# the ratio column against pred0 / base
e <- U$pred0 / U$base; both <- is.finite(U$pred0) & is.finite(U$base) & U$base > 0
okr <- both & is.finite(U$ratio) & abs(U$ratio - e) <= 1e-9 * pmax(abs(e), abs(U$ratio), 1e-300)
say("ratio = pred0 / base: rows with pred0 and base finite and base > 0: ", sum(both), "; ratio equal within 1e-9 relative: ", sum(okr), "; not equal or ratio not finite: ", sum(both & !okr),
    "; ratio finite but pred0/base not available: ", sum(is.finite(U$ratio) & !both), "; ratio not finite although pred0/base available: ", sum(both & !is.finite(U$ratio)))
dupu <- anyDuplicated(paste(U$population_id, U$case, U$arm, U$member, U$tp)); say("units: duplicated (population, case, arm, member, point) key: ", if (dupu) "YES" else "none")
if (dupu) stop_now("duplicated unit key")

# ---------------------------------------------------------------------------------------------------------------------------------------------
# 2. Grid, names
LAND <- c(KTRJ$types, "M-F:A", "M-F:E", "M-F:D", "M-F:P", "M-F:K", "M-D:chr", "M-D:ctx", "M-D:iso")
LAND_PLAIN <- c(`M-G controls` = "Random, one length scale", `M-G global` = "Random, mixed length scales, same mixture everywhere", `M-G patchy` = "Random, mixed length scales in patches",
                `M-G variants` = "Three variants of the patchy landscape", `M-F` = "Structured landscapes", `M-D` = "Landscapes with drivers", `N-flat` = "Flat landscape",
                `M-F:A` = "Structured: additive optimum", `M-F:E` = "Structured: pairwise epistasis", `M-F:D` = "Structured: dosage balance", `M-F:P` = "Structured: competing peaks",
                `M-F:K` = "Structured: multistate NK", `M-D:chr` = "Drivers: chromosome event", `M-D:ctx` = "Drivers: context-dependent event", `M-D:iso` = "Drivers: isolated karyotypes")
RATE_PLAIN <- c(r1 = "5e-5", lit1 = "1.1e-4", lit2 = "4.9e-4", lit3 = "2.2e-3", lit4 = "1e-2")
INPUT_PLAIN <- c(A = "time points 1 and 2", B = "time points 1 to 4", C = "time points 1 and 4")
ASSUMED_PLAIN <- c(default = "5e-5", oracle = "true rate")
METHOD_PLAIN <- c(K = "KARST", `K-pw` = "KARST pairwise", `K-ss` = "KARST state-space", `A-dev` = "alfak-dev", `A-main` = "alfak-main", N = "flat-landscape forecast", T = "true-landscape forecast")
stopifnot(setequal(names(LAND_PLAIN), LAND))
rates_of <- function(arm) if (identical(arm, "oracle")) c("lit1", "lit2", "lit3", "lit4") else c("r1", "lit1", "lit2", "lit3", "lit4")
ARMS <- c("default", "oracle"); CASES <- c("A", "B", "C")
MEM3 <- list(A = c("K", "A-dev", "A-main", "N", "T"), B = c("K", "K-pw", "K-ss", "A-dev", "A-main", "N", "T"), C = c("K", "A-dev", "A-main", "N", "T"))
MEM4 <- list(A = c("K", "A-dev", "A-main"), B = c("K", "K-pw", "K-ss", "A-dev", "A-main"), C = c("K", "A-dev", "A-main"))
TP_OF <- list(A = 3:8, B = 5:8, C = 5:8)                                   # KTRJ$cases: A parent tp2, horizons 26*(1:6); B and C parent tp4, horizons 26*(1:4)
for (cc in CASES) { tpu <- sort(unique(U$tp[U$case == cc & !is.na(U$tp)])); say("case ", cc, ": trajectory points in the units ", paste0("tp", tpu, collapse = ","), "; grid uses ", paste0("tp", TP_OF[[cc]], collapse = ","),
                                                                                  if (!identical(as.integer(tpu), as.integer(TP_OF[[cc]]))) "  <- DIFFERENT" else "") }
lmask <- function(meta) { m <- matrix(FALSE, nrow = nrow(meta), ncol = length(LAND), dimnames = list(NULL, LAND)); for (l in LAND) m[, l] <- ktrj_type_mask(meta, l) %in% TRUE; m }
fmt <- function(x) if (is.numeric(x) && !is.integer(x)) ifelse(is.na(x), NA_character_, formatC(x, digits = 12, format = "g")) else x
tol_ok <- function(x, y, tol = 1e-9) { both_na <- is.na(x) & is.na(y); both_na | (!is.na(x) & !is.na(y) & abs(x - y) <= tol * pmax(1, abs(y))) }
plain_cols <- function(df, member_col = "member") {
  df$method <- unname(METHOD_PLAIN[df[[member_col]]]); df$input <- unname(INPUT_PLAIN[df$case]); df$assumed_rate <- unname(ASSUMED_PLAIN[df$arm])
  df$landscape <- unname(LAND_PLAIN[df$landscape_key]); df$missegregation_rate <- unname(RATE_PLAIN[df$rate_key]); df
}
# statistic from per-base values: median over base landscapes, interval from NB resamples of whole base landscapes (X2); fewer than 6 base landscapes: not evaluable
base_stat <- function(bid, bval, key) {
  ok <- is.finite(bval); n <- sum(ok)
  out <- c(median = NA_real_, low = NA_real_, high = NA_real_)
  if (n < KTRJ$min_base) return(out)
  b <- km_boot_median(bid[ok], bval[ok], key, NB, KTRJ$conf); c(median = b[["median"]], low = b[["ci_low"]], high = b[["ci_high"]])
}
per_base <- function(base, x, f) { s <- split(x, as.character(base)); list(id = names(s), v = vapply(s, f, 0)) }

# ---------------------------------------------------------------------------------------------------------------------------------------------
# 3. X5: both methods on the same populations (first, because its check comes before any table is written)
pairs_all <- ktrj_pairs(); PR <- pairs_all[pairs_all$pair %in% c("M-dev", "M-main"), , drop = FALSE]
A1 <- c("change_cor", "cosine_pred", "log_score", "ratio")
A2 <- c("rmse_rel_zero_d0", "rmse_rel_zero_d1", "sign_acc_01", "pearson_d0", "pearson_d1", "spearman_d0", "spearman_d1")
FLAT2 <- c("rmse_d0", "rmse_d1")
better_is <- function(m) switch(ktrj_direction(m)$rule, higher = , none = "higher", lower = "lower", near1 = , near1log = "nearer 1")
# published cells: one lookup by boot key; trj_cells.tsv first, the beside table adds the keys that are only there
pub_cols <- c("key", "analysis", "pair", "case", "arm", "type", "rate_set", "points", "generator", "support", "measure", "n_eval", "n_base", "D", "D_low", "D_high", "label")
PUB <- rbind(cbind(src = "cells", PC[, pub_cols]), cbind(src = "beside", PB[, pub_cols]))
say("published keys: trj_cells ", nrow(PC), ", beside ", nrow(PB), "; keys present in both files: ", sum(PB$key %in% PC$key), "; duplicated keys inside one file: ", sum(duplicated(PC$key)), " + ", sum(duplicated(PB$key)))
PUB <- PUB[!duplicated(PUB$key), , drop = FALSE]
mkfield <- function(p, case, arm, land, rate, ms, analysis) {
  ktrj_boot_key(analysis, p$pair, case, arm, land, rate, if (analysis == 1L) "pooled" else "-", "all", if (analysis == 1L) NULL else p$support, ms)
}
x5 <- list(); x5chk <- list(); lost_note <- list()
cplx <- 0L
for (i in seq_len(nrow(PR))) {
  p <- PR[i, ]
  for (case in CASES) for (arm in ARMS) {
    say("X5 ", p$pair, " case ", case, " arm ", arm, "  (", format(round(as.numeric(difftime(Sys.time(), t0, units = "mins")), 1)), " min)")
    # ---- analysis 1, pooled
    pt <- ktrj_pair1(U, p$first, p$second, case, case, arm)
    if (!is.null(pt)) {
      Lm <- lmask(pt$meta); rid <- pt$meta$rate_id
      for (m in A1) {
        va <- as.numeric(pt$A[[m]]); vb <- as.numeric(pt$B[[m]]); d <- ktrj_paired_d(m, va, vb)
        comp <- is.finite(d) & pt$scored %in% TRUE & pt$truth_valid %in% TRUE
        for (l in LAND) for (r in rates_of(arm)) {
          sel <- Lm[, l] & rid == r & comp
          un <- pt$meta$population_id[sel]; bs <- pt$meta$base_id[sel]
          uvd <- ktrj_pooled_unit_values(un, d[sel]); uvd$base_id <- bs[match(uvd$unit, un)]
          n_pop <- nrow(uvd); n_base <- length(unique(uvd$base_id))
          key_pub <- mkfield(p, case, arm, l, r, m, 1L)
          kk <- paste("TRJ|levels", "K", case, arm, l, r, "pooled", m, p$pair, sep = "|"); ka <- paste("TRJ|levels", p$second, case, arm, l, r, "pooled", m, p$pair, sep = "|")
          if (identical(m, "ratio")) {
            pk <- per_base(bs, va[sel], median); lk <- base_stat(pk$id, pk$v, kk)
            pa <- per_base(bs, vb[sel], median); la <- base_stat(pa$id, pa$v, ka)
          } else {
            uvk <- ktrj_pooled_unit_values(un, va[sel]); uvk$base_id <- bs[match(uvk$unit, un)]; sk <- ktrj_cell_stat(uvk$base_id, uvk$value, kk)
            uva <- ktrj_pooled_unit_values(un, vb[sel]); uva$base_id <- bs[match(uva$unit, un)]; sa <- ktrj_cell_stat(uva$base_id, uva$value, ka)
            lk <- c(median = sk$D, low = sk$D_low, high = sk$D_high); la <- c(median = sa$D, low = sa$D_low, high = sa$D_high)
          }
          dv <- uvd$value
          x5[[length(x5) + 1L]] <- data.frame(pair = p$pair, case = case, arm = arm, landscape_key = l, rate_key = r, measure = m, points = "pooled", analysis = 1L, better_is = better_is(m),
            n_pop = n_pop, n_base = n_base, level_karst = lk[["median"]], level_karst_low = lk[["low"]], level_karst_high = lk[["high"]], level_alfak = la[["median"]], level_alfak_low = la[["low"]], level_alfak_high = la[["high"]],
            n_better = sum(dv > 1e-12), n_equal = sum(abs(dv) <= 1e-12), n_worse = sum(dv < -1e-12), published_key = key_pub, key_karst = kk, key_alfak = ka, stringsAsFactors = FALSE)
          # the check statistic of the unit differences (same key as the published cell)
          if (key_pub %in% PUB$key) { st <- ktrj_cell_stat(uvd$base_id, uvd$value, key_pub); x5chk[[length(x5chk) + 1L]] <- data.frame(key = key_pub, n_eval = n_pop, n_base = n_base, D = st$D, D_low = st$D_low, D_high = st$D_high, stringsAsFactors = FALSE) }
        }
      }
    }
    # ---- analysis 2, the pair's own support
    pt2 <- ktrj_pair2(Fm, p, case, case, arm, p$support)
    if (!is.null(pt2)) {
      Lm <- lmask(pt2$meta); rid <- pt2$meta$rate_id; bs <- pt2$meta$base_id; un <- pt2$meta$population_id
      for (m in c(A2, FLAT2)) {
        va <- as.numeric(pt2$A[[m]]); vb <- as.numeric(pt2$B[[m]]); d <- ktrj_paired_d(m, va, vb)
        ev <- pt2$ev_fit_first & pt2$ev_fit_second & is.finite(va) & is.finite(vb)
        cplx <- cplx + sum(ev & !(pt2$truth_valid %in% TRUE))
        comp <- ev & pt2$truth_valid %in% TRUE
        for (l in LAND) {
          if (m %in% FLAT2 && l != "N-flat") next
          for (r in rates_of(arm)) {
            sel <- Lm[, l] & rid == r & comp
            key_pub <- mkfield(p, case, arm, l, r, m, 2L)
            kk <- paste("TRJ|levels", "K", case, arm, l, r, "-", m, p$pair, sep = "|"); ka <- paste("TRJ|levels", p$second, case, arm, l, r, "-", m, p$pair, sep = "|")
            sk <- ktrj_cell_stat(bs[sel], va[sel], kk); sa <- ktrj_cell_stat(bs[sel], vb[sel], ka)
            dv <- d[sel]; n_pop <- sum(sel); n_base <- length(unique(bs[sel]))
            x5[[length(x5) + 1L]] <- data.frame(pair = p$pair, case = case, arm = arm, landscape_key = l, rate_key = r, measure = m, points = "-", analysis = 2L, better_is = better_is(m),
              n_pop = n_pop, n_base = n_base, level_karst = sk$D, level_karst_low = sk$D_low, level_karst_high = sk$D_high, level_alfak = sa$D, level_alfak_low = sa$D_low, level_alfak_high = sa$D_high,
              n_better = sum(dv > 1e-12), n_equal = sum(abs(dv) <= 1e-12), n_worse = sum(dv < -1e-12), published_key = key_pub, key_karst = kk, key_alfak = ka, stringsAsFactors = FALSE)
            if (key_pub %in% PUB$key) { st <- ktrj_cell_stat(bs[sel], dv, key_pub); x5chk[[length(x5chk) + 1L]] <- data.frame(key = key_pub, n_eval = n_pop, n_base = n_base, D = st$D, D_low = st$D_low, D_high = st$D_high, stringsAsFactors = FALSE) }
          }
        }
      }
    }
  }
}
T5 <- ktrj_rbind_fill(x5); rownames(T5) <- NULL
say("X5 fields computed: ", nrow(T5), "  (", format(round(as.numeric(difftime(Sys.time(), t0, units = "mins")), 1)), " min)")
say("X5 analysis 2: rows with both fits evaluable and values finite but the truth not valid (they would be in the published D but not in n_eval): ", cplx)

# ---- the check of X5: every published cell in the grid of (c)
in_grid <- PUB$pair %in% c("M-dev", "M-main") & PUB$arm %in% ARMS & PUB$type %in% LAND & PUB$rate_set %in% c("r1", "lit1", "lit2", "lit3", "lit4") &
  ((PUB$analysis == 1L & PUB$points == "pooled" & PUB$measure %in% A1) | (PUB$analysis == 2L & PUB$measure %in% c(A2, FLAT2) & PUB$support == ifelse(PUB$pair == "M-dev", "dev", "main"))) &
  PUB$case %in% CASES & !(PUB$arm == "oracle" & PUB$rate_set == "r1") & PUB$generator == "all" & !(PUB$measure %in% FLAT2 & PUB$type != "N-flat")
PG <- PUB[in_grid %in% TRUE, , drop = FALSE]
CK <- ktrj_rbind_fill(x5chk)
say("X5 check: published cells in the grid of (c): ", nrow(PG), " (trj_cells ", sum(PG$src == "cells"), ", beside ", sum(PG$src == "beside"), "); recomputed from the unit differences: ", nrow(CK))
mi <- match(PG$key, CK$key)
say("X5 check: published cells with no recomputed field: ", sum(is.na(mi)))
mj <- match(PG$key, T5$published_key); say("X5 check: published cells with no row in the table: ", sum(is.na(mj)))
PGm <- PG[!is.na(mi), , drop = FALSE]; CKm <- CK[mi[!is.na(mi)], , drop = FALSE]
dD <- !tol_ok(CKm$D, PGm$D); dn <- !(CKm$n_eval == PGm$n_eval); db <- !(CKm$n_base == PGm$n_base); dna <- is.na(CKm$D) != is.na(PGm$D)
dl <- !tol_ok(CKm$D_low, PGm$D_low); dh <- !tol_ok(CKm$D_high, PGm$D_high)
say("X5 check: D outside 1e-9 x max(1, |value|): ", sum(dD), "; n_eval differs: ", sum(dn), "; n_base differs: ", sum(db), "; D missing in different places: ", sum(dna),
    "; (information) D_low differs ", sum(dl), ", D_high differs ", sum(dh))
mxD <- suppressWarnings(max(abs(CKm$D - PGm$D), na.rm = TRUE)); say("X5 check: largest absolute difference in D ", format(mxD, digits = 3))
if (any(dD) || any(dn) || any(db) || any(dna) || length(which(is.na(mi))) || length(which(is.na(mj)))) {
  bad <- which(dD | dn | db | dna); if (length(bad)) for (j in head(bad, 10)) say("  differs: ", PGm$key[j], " D ", PGm$D[j], " vs ", CKm$D[j], "; n_eval ", PGm$n_eval[j], " vs ", CKm$n_eval[j], "; n_base ", PGm$n_base[j], " vs ", CKm$n_base[j])
  stop_now("the check of X5 failed; no table written")
}
say("X5 check: PASS (", nrow(PGm), " published cells reproduced)")

# published columns copied into the table (D, D_low, D_high, label come from the published cell, never from the recomputation)
pm <- match(T5$published_key, PUB$key)
T5$published <- !is.na(pm)
T5$D <- PUB$D[pm]; T5$D_low <- PUB$D_low[pm]; T5$D_high <- PUB$D_high[pm]; T5$label <- PUB$label[pm]
T5$published_key[is.na(pm)] <- NA_character_
T5$compared_with <- unname(METHOD_PLAIN[ifelse(T5$pair == "M-dev", "A-dev", "A-main")]); T5$method <- "KARST"
T5$input <- unname(INPUT_PLAIN[T5$case]); T5$assumed_rate <- unname(ASSUMED_PLAIN[T5$arm]); T5$landscape <- unname(LAND_PLAIN[T5$landscape_key]); T5$missegregation_rate <- unname(RATE_PLAIN[T5$rate_key])
T5 <- T5[order(match(T5$pair, c("M-dev", "M-main")), T5$case, T5$arm, match(T5$measure, c(A1, A2, FLAT2)), match(T5$landscape_key, LAND), match(T5$rate_key, c("r1", "lit1", "lit2", "lit3", "lit4"))), , drop = FALSE]
T5 <- T5[, c("pair", "case", "arm", "landscape_key", "rate_key", "points", "measure", "method", "compared_with", "input", "assumed_rate", "landscape", "missegregation_rate", "better_is", "n_pop", "n_base",
             "level_karst", "level_karst_low", "level_karst_high", "level_alfak", "level_alfak_low", "level_alfak_high", "n_better", "n_equal", "n_worse", "D", "D_low", "D_high", "label", "published", "published_key",
             "key_karst", "key_alfak")]
rownames(T5) <- NULL

# ---------------------------------------------------------------------------------------------------------------------------------------------
# 4. X3: forecast too far or too little
Uok <- U[U$status == "ok" & U$scored %in% TRUE & U$truth_valid %in% TRUE & is.finite(U$ratio), , drop = FALSE]
say("X3: unit rows that count (status ok, scored, truth valid, ratio finite): ", nrow(Uok), " of ", nrow(U), "; of these ratio = 0: ", sum(Uok$ratio == 0), "; ratio < 0: ", sum(Uok$ratio < 0))
x3 <- list()
for (case in CASES) for (arm in ARMS) {
  ua <- Uok[ktrj_arm_rows(Uok, arm) & Uok$case == case, , drop = FALSE]
  for (m in MEM3[[case]]) {
    um <- ua[ua$member == m, , drop = FALSE]; Lm <- if (nrow(um)) lmask(um) else matrix(FALSE, 0, length(LAND), dimnames = list(NULL, LAND))
    for (l in LAND) for (r in rates_of(arm)) {
      sel0 <- if (nrow(um)) Lm[, l] & um$rate_id == r else logical(0)
      for (pn in c("pooled", paste0("tp", TP_OF[[case]]))) {
        sel <- if (pn == "pooled") sel0 else sel0 & um$tp == as.integer(sub("^tp", "", pn))
        x <- um$ratio[sel]; bs <- um$base_id[sel]; n_pts <- length(x)
        key <- paste("TRJ|levels", m, case, arm, l, r, pn, "ratio", sep = "|")
        st <- c(median = NA_real_, low = NA_real_, high = NA_real_)
        if (n_pts) { pb <- per_base(bs, x, median); st <- base_stat(pb$id, pb$v, key) }
        ok <- is.finite(st[["median"]])
        x3[[length(x3) + 1L]] <- data.frame(member = m, case = case, arm = arm, landscape_key = l, rate_key = r, points = pn, n_pop = length(unique(um$population_id[sel])), n_base = length(unique(bs)),
          n_points = n_pts, median = st[["median"]], low = st[["low"]], high = st[["high"]], share_above_1 = if (n_pts) mean(x > 1) else NA_real_,
          reading = if (!ok) "not evaluable" else if (st[["low"]] > 1) "too far" else if (st[["high"]] < 1) "too little" else "about right or unclear", key = key, stringsAsFactors = FALSE)
      }
    }
  }
  say("X3 case ", case, " arm ", arm, " done (", format(round(as.numeric(difftime(Sys.time(), t0, units = "mins")), 1)), " min)")
}
T3 <- do.call(rbind, x3); rownames(T3) <- NULL
T3 <- plain_cols(T3)
T3 <- T3[, c("member", "case", "arm", "landscape_key", "rate_key", "points", "method", "input", "assumed_rate", "landscape", "missegregation_rate", "n_pop", "n_base", "n_points", "median", "low", "high", "share_above_1", "reading", "key")]

# ---------------------------------------------------------------------------------------------------------------------------------------------
# 5. X4: correlation with the true fitness
FR <- Fm[Fm$support == "record", , drop = FALSE]
dupf <- anyDuplicated(paste(FR$population_id, FR$case, FR$arm, FR$member))
if (dupf) { say("X4: support record has duplicated (population, case, arm, member); restricting to pair '-': rows ", nrow(FR), " -> ", sum(FR$pair == "-")); FR <- FR[FR$pair == "-", , drop = FALSE]
  if (anyDuplicated(paste(FR$population_id, FR$case, FR$arm, FR$member))) stop_now("support record rows still duplicated after pair '-'") }
say("X4: whole-table rows (support record): ", nrow(FR))
OWN <- list(`A-dev` = list(sup = "dev", pair = "M-dev"), `A-main` = list(sup = "main", pair = "M-main"))
x4 <- list(); own_cost <- list()
for (case in CASES) for (arm in ARMS) {
  fa <- FR[ktrj_arm_rows(FR, arm) & FR$case == case, , drop = FALSE]
  for (m in MEM4[[case]]) for (nodes in c("whole table", if (m %in% names(OWN)) "own values")) {
    fm <- if (nodes == "whole table") fa[fa$member == m, , drop = FALSE] else { o <- OWN[[m]]; Fm[ktrj_arm_rows(Fm, arm) & Fm$case == case & Fm$member == m & Fm$support == o$sup & Fm$pair == o$pair, , drop = FALSE] }
    if (nodes == "own values") { if (anyDuplicated(paste(fm$population_id, fm$member))) stop_now("own-values rows duplicated")
      whole <- fa[fa$member == m & fa$truth_valid %in% TRUE & fa$evaluable_fit %in% TRUE, , drop = FALSE]; ownok <- fm[fm$truth_valid %in% TRUE & fm$evaluable_fit %in% TRUE, , drop = FALSE]
      own_cost[[length(own_cost) + 1L]] <- data.frame(member = m, case = case, arm = arm, whole_table_populations = length(unique(whole$population_id)), own_values_populations = length(unique(ownok$population_id)),
                                                      lost = length(setdiff(whole$population_id, ownok$population_id)), only_own = length(setdiff(ownok$population_id, whole$population_id)), stringsAsFactors = FALSE) }
    Lm <- if (nrow(fm)) lmask(fm) else matrix(FALSE, 0, length(LAND), dimnames = list(NULL, LAND))
    for (ms in M2) {
      v <- fm[[ms]]; cnt <- fm$truth_valid %in% TRUE & fm$evaluable_fit %in% TRUE & is.finite(v)
      for (l in LAND) for (r in rates_of(arm)) {
        sel <- if (nrow(fm)) cnt & Lm[, l] & fm$rate_id == r else logical(0)
        key <- paste("TRJ|levels", m, case, arm, l, r, "-", ms, sep = "|"); if (nodes == "own values") key <- paste0(key, "|own")
        bs <- fm$base_id[sel]; st <- ktrj_cell_stat(bs, v[sel], key); ok <- identical(st$status, "ok")
        x4[[length(x4) + 1L]] <- data.frame(member = m, case = case, arm = arm, landscape_key = l, rate_key = r, nodes = nodes, measure = ms, n_pop = sum(sel), n_base = length(unique(bs)),
          median = st$D, low = st$D_low, high = st$D_high, reading = if (!ok) "not evaluable" else if (st$D_low > 0) "above 0" else if (st$D_high < 0) "below 0" else "unclear", key = key, stringsAsFactors = FALSE)
      }
    }
  }
  say("X4 case ", case, " arm ", arm, " done (", format(round(as.numeric(difftime(Sys.time(), t0, units = "mins")), 1)), " min)")
}
T4 <- do.call(rbind, x4); rownames(T4) <- NULL; T4 <- plain_cols(T4)
T4 <- T4[, c("member", "case", "arm", "landscape_key", "rate_key", "nodes", "measure", "method", "input", "assumed_rate", "landscape", "missegregation_rate", "n_pop", "n_base", "median", "low", "high", "reading", "key")]
OC <- do.call(rbind, own_cost)
say("X4: the cost of 'own values' in populations (truth valid, fit evaluable), by member, case, arm: whole table / own values / lost from the whole table / only in own values:")
for (j in seq_len(nrow(OC))) say("   ", OC$member[j], " case ", OC$case[j], " ", OC$arm[j], ": ", OC$whole_table_populations[j], " / ", OC$own_values_populations[j], " / ", OC$lost[j], " / ", OC$only_own[j])
fl <- T4[T4$landscape_key == "N-flat", ]
say("X4: flat landscape: rows ", nrow(fl), ", with n_pop > 0: ", sum(fl$n_pop > 0), ", with a finite median: ", sum(is.finite(fl$median)), ", readings: ", paste(names(table(fl$reading)), table(fl$reading), sep = "=", collapse = ", "))

# ---------------------------------------------------------------------------------------------------------------------------------------------
# 6. More checks
say("---- more checks")
nl <- length(LAND); nrA <- length(rates_of("default")) + length(rates_of("oracle"))
e3 <- sum(sapply(CASES, function(cc) length(MEM3[[cc]]) * (1 + length(TP_OF[[cc]])))) * nl * nrA
say("rows trj_ratio.tsv: ", nrow(T3), "; grid: sum over cases of members x (pooled + single points) = ", paste(sapply(CASES, function(cc) paste0(cc, ": ", length(MEM3[[cc]]), " x ", 1 + length(TP_OF[[cc]]))), collapse = ", "),
    " = ", sum(sapply(CASES, function(cc) length(MEM3[[cc]]) * (1 + length(TP_OF[[cc]])))), " member-point combinations; x ", nl, " landscapes x (", length(rates_of("default")), " + ", length(rates_of("oracle")), " rates over the two arms) = ", e3)
if (nrow(T3) != e3) fail("trj_ratio.tsv row count differs from the grid")
e4 <- (sum(sapply(CASES, function(cc) length(MEM4[[cc]]) + sum(MEM4[[cc]] %in% names(OWN))))) * length(M2) * nl * nrA
say("rows trj_correlation.tsv: ", nrow(T4), "; grid: sum over cases of (members + members with own values) = ", paste(sapply(CASES, function(cc) paste0(cc, ": ", length(MEM4[[cc]]), " + ", sum(MEM4[[cc]] %in% names(OWN)))), collapse = ", "),
    " = ", sum(sapply(CASES, function(cc) length(MEM4[[cc]]) + sum(MEM4[[cc]] %in% names(OWN)))), "; x ", length(M2), " measures x ", nl, " landscapes x ", nrA, " rate-arm combinations = ", e4)
if (nrow(T4) != e4) fail("trj_correlation.tsv row count differs from the grid")
e5 <- 2 * length(CASES) * nrA * ((nl * (length(A1) + length(A2))) + 1L * length(FLAT2))
say("rows trj_same_populations.tsv: ", nrow(T5), "; grid: 2 pairs x ", length(CASES), " cases x ", nrA, " rate-arm combinations x (", nl, " landscapes x (", length(A1), " + ", length(A2), " measures) + ", length(FLAT2), " flat-only measures) = ", e5)
if (nrow(T5) != e5) fail("trj_same_populations.tsv row count differs from the grid")
for (nm in c("T3", "T4", "T5")) { tb <- get(nm); kc <- if (nm == "T5") paste(tb$pair, tb$case, tb$arm, tb$landscape_key, tb$rate_key, tb$measure) else if (nm == "T3") tb$key else paste(tb$key); d <- anyDuplicated(kc)
  say(nm, ": duplicated key: ", if (d) "YES" else "none"); if (d) fail(paste(nm, "has a duplicated key")) }
say("X5: n_better + n_equal + n_worse = n_pop in all rows: ", all(T5$n_better + T5$n_equal + T5$n_worse == T5$n_pop), " (rows violating: ", sum(T5$n_better + T5$n_equal + T5$n_worse != T5$n_pop), ")")
if (any(T5$n_better + T5$n_equal + T5$n_worse != T5$n_pop)) fail("n_better + n_equal + n_worse differs from n_pop")
# sum of n_points over the single points = pooled
tsum <- T3[T3$points != "pooled", ]; tsum <- aggregate(n_points ~ member + case + arm + landscape_key + rate_key, data = tsum, FUN = sum)
tpool <- T3[T3$points == "pooled", c("member", "case", "arm", "landscape_key", "rate_key", "n_points")]
mm <- merge(tsum, tpool, by = c("member", "case", "arm", "landscape_key", "rate_key"), suffixes = c("_single", "_pooled"))
say("X3: sum of n_points over the single points equals the pooled n_points in ", sum(mm$n_points_single == mm$n_points_pooled), " of ", nrow(mm), " fields")
if (any(mm$n_points_single != mm$n_points_pooled) || nrow(mm) != nrow(tpool)) fail("sum of n_points over single points differs from pooled")
# K in X5 against K in X4 (whole table), the measures the two tables share
sh <- T5[T5$measure %in% c("pearson_d0", "pearson_d1", "spearman_d0", "spearman_d1"), ]
k4 <- T4[T4$member == "K" & T4$nodes == "whole table", ]
j <- match(paste(sh$case, sh$arm, sh$landscape_key, sh$rate_key, sh$measure), paste(k4$case, k4$arm, k4$landscape_key, k4$rate_key, k4$measure))
same_n <- sh$n_pop == k4$n_pop[j]; same_lv <- same_n & tol_ok(sh$level_karst, k4$median[j])
both_na <- is.na(sh$level_karst) & is.na(k4$median[j])
say("K level and n_pop, X5 against X4 (whole table), ", nrow(sh), " fields of the four correlations (M-dev and M-main together): n_pop equal in ", sum(same_n), "; n_pop and level equal in ", sum(same_lv), " (of these level missing in both: ", sum(same_lv & both_na),
    "); n_pop differs in ", sum(!same_n), ". X5 uses the nodes of the pair's support (dev or main) and only populations where both builds are evaluable; X4 uses the whole table, so they are the same only where the populations and nodes coincide.")
# members alone reproduce the published trj_levels.tsv rows
lv_a1 <- function() {
  rows <- list(); ms_all <- c("change_cor", "cosine_pred", "log_score")
  for (case in CASES) for (arm in ARMS) {
    ua <- U[ktrj_arm_rows(U, arm) & U$case == case & U$status == "ok", , drop = FALSE]
    for (m in unique(ua$member)) { um <- ua[ua$member == m, , drop = FALSE]
      for (ty in KTRJ$types) for (rs in c("lit1", "lit2", "lit3", "lit4", "r1")) { if (identical(arm, "oracle") && rs == "r1") next
        sel <- um$type == ty & um$rate_id == rs; if (!any(sel)) next; x <- um[sel, , drop = FALSE]
        for (ms in ms_all) { uv <- ktrj_pooled_unit_values(x$population_id, x[[ms]]); uv$base_id <- x$base_id[match(uv$unit, x$population_id)]
          key <- paste("TRJ|levels", m, case, arm, ty, rs, "pooled", ms, sep = "|"); st <- ktrj_cell_stat(uv$base_id, uv$value, key, n_boot = NB)
          rows[[length(rows) + 1L]] <- data.frame(analysis = 1L, member = m, case = case, arm = arm, type = ty, rate_set = rs, points = "pooled", measure = ms, n_units = st$n_units, n_base = st$n_base, median = st$D, low = st$D_low, high = st$D_high, stringsAsFactors = FALSE) } } } }
  do.call(rbind, rows) }
lv_a2 <- function() {
  rows <- list()
  for (case in CASES) for (arm in ARMS) {
    fa <- Fm[ktrj_arm_rows(Fm, arm) & Fm$case == case & Fm$support == "record" & Fm$evaluable_fit %in% TRUE, , drop = FALSE]
    for (m in unique(fa$member)) { fm_ <- fa[fa$member == m, , drop = FALSE]
      for (ty in KTRJ$types) for (rs in c("lit1", "lit2", "lit3", "lit4", "r1")) { if (identical(arm, "oracle") && rs == "r1") next
        x <- fm_[fm_$type == ty & fm_$rate_id == rs, , drop = FALSE]; if (!nrow(x)) next
        for (ms in c("rmse_rel_zero_d0", "rmse_rel_zero_d1", "sign_acc_01")) { key <- paste("TRJ|levels", m, case, arm, ty, rs, "-", ms, sep = "|"); st <- ktrj_cell_stat(x$base_id, x[[ms]], key, n_boot = NB)
          rows[[length(rows) + 1L]] <- data.frame(analysis = 2L, member = m, case = case, arm = arm, type = ty, rate_set = rs, points = NA_character_, measure = ms, n_units = st$n_units, n_base = st$n_base, median = st$D, low = st$D_low, high = st$D_high, stringsAsFactors = FALSE) } } } }
  do.call(rbind, rows) }
LV <- rbind(lv_a1(), lv_a2())
PLs <- PL[((PL$analysis == 1L & PL$points %in% "pooled" & PL$measure %in% c("change_cor", "cosine_pred", "log_score")) | (PL$analysis == 2L & PL$support %in% "record" & PL$measure %in% c("rmse_rel_zero_d0", "rmse_rel_zero_d1", "sign_acc_01"))) %in% TRUE, , drop = FALSE]
kf <- function(x) paste(x$analysis, x$member, x$case, x$arm, x$type, x$rate_set, x$measure, sep = "|")
mi <- match(kf(PLs), kf(LV))
say("levels reproduction: published rows of the six measures (pooled / record) ", nrow(PLs), "; recomputed ", nrow(LV), "; published rows found ", sum(!is.na(mi)), "; recomputed rows not published ", sum(!(kf(LV) %in% kf(PLs))))
q <- LV[mi[!is.na(mi)], , drop = FALSE]; pp <- PLs[!is.na(mi), , drop = FALSE]
dl <- sapply(c("median", "low", "high"), function(cn) sum(!tol_ok(q[[cn]], pp[[cn]])))
say("levels reproduction: n_units differs ", sum(q$n_units != pp$n_units), ", n_base differs ", sum(q$n_base != pp$n_base), "; median / low / high outside 1e-9 x max(1, |value|): ", paste(dl, collapse = " / "),
    "; largest absolute difference ", format(suppressWarnings(max(abs(c(q$median - pp$median, q$low - pp$low, q$high - pp$high)), na.rm = TRUE)), digits = 3))
if (any(is.na(mi)) || nrow(LV) != nrow(PLs) || any(dl > 0) || any(q$n_units != pp$n_units) || any(q$n_base != pp$n_base)) fail("levels reproduction failed")
for (ms in c("rmse_rel_zero_d0", "rmse_rel_zero_d1", "sign_acc_01", "change_cor", "cosine_pred", "log_score")) say("levels reproduction: ", ms, ": ", sum(pp$measure == ms), " published rows reproduced")
# fields not evaluable per table
ne <- function(tb, col) sum(tb[[col]] == "not evaluable")
say("fields not evaluable: trj_ratio ", ne(T3, "reading"), " of ", nrow(T3), "; trj_correlation ", ne(T4, "reading"), " of ", nrow(T4), "; trj_same_populations: n_base < 6 in ", sum(T5$n_base < KTRJ$min_base), " of ", nrow(T5),
    " (published label 'not evaluable' in ", sum(T5$label == "not evaluable", na.rm = TRUE), "; no published cell in ", sum(!T5$published), ")")
say("published = TRUE rows in trj_same_populations: ", sum(T5$published), "; by analysis: ", paste(names(table(T5$published, ifelse(T5$points == "pooled", "analysis 1", "analysis 2"))[2, ]), table(T5$published, ifelse(T5$points == "pooled", "analysis 1", "analysis 2"))[2, ], sep = "=", collapse = ", "))

# ---------------------------------------------------------------------------------------------------------------------------------------------
# 7. Output
for (nm in c("T3", "T4", "T5")) { hd <- names(get(nm)); if (any(grepl("split|population_id|dataset|base_id|unit", hd))) fail(paste("header of", nm, "holds a forbidden name")) }
if (length(fails)) { say("FAILED checks: ", length(fails), "; no table written"); write_checks(); stop("checks failed: ", paste(fails, collapse = "; "), call. = FALSE) }
wt <- function(tb, f) { o <- tb; for (cn in names(o)) if (is.numeric(o[[cn]]) && !is.integer(o[[cn]])) o[[cn]] <- fmt(o[[cn]]); utils::write.table(o, file.path(odir, f), sep = "\t", quote = FALSE, row.names = FALSE, na = "NA") }
wt(T3, "trj_ratio.tsv"); wt(T4, "trj_correlation.tsv"); wt(T5, "trj_same_populations.tsv")
say("tables written: trj_ratio.tsv ", nrow(T3), " rows, trj_correlation.tsv ", nrow(T4), " rows, trj_same_populations.tsv ", nrow(T5), " rows")
say("all checks passed; elapsed minutes ", round(as.numeric(difftime(Sys.time(), t0, units = "mins")), 1))
write_checks(); cat("done\n")
