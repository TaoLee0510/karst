# kn_trj_recompute_Ver6.R -- step 5.1 of line TRJ (brief briefs/TRJ_5_1.md): independent recomputation of the main reading, written from design/DT_TRJ.md
# (sections 2, 6.5, 7.3 to 7.5, 8, 11.2) and the inputs' own columns. Run through hpc/trj_recompute.sh (one job).
#   Rscript R/kn_trj_recompute_Ver6.R OUT      (OUT under trj_local/step5_1/, never overwritten)
# Setup order (PLAN_Ver5 section 5 rule 1): kn_boot_guard.R first, kn_split_guard_start() LAST; the guard is checked before every read.
# Reads (through the guard): trj_units.tsv.gz and trj_fits.tsv.gz of results/run2/trj/trj_20261219_main/score/full1/ (sha256 against manifest.tsv), and the
# two published tables trj_cells.tsv, trj_combined.tsv of the same folder (no split column). Writes four files into OUT; none holds an id or a split column.
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages({ library(digest) })
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))     # used only to cross-check my seed and my bootstrap in the self-test
a <- commandArgs(trailingOnly = TRUE)
if (length(a) != 1L) stop("usage: kn_trj_recompute_Ver6.R OUT", call. = FALSE)
odir <- a[[1L]]
if (!grepl("^trj_local/step5_1/", odir)) stop("OUT must lie under trj_local/step5_1/", call. = FALSE)
odir <- file.path(KN_STUDY, odir)
if (dir.exists(odir)) stop("OUT exists (never overwritten): ", odir, call. = FALSE)
kn_split_guard_start()                                  # LAST setup step
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
dir.create(odir, recursive = TRUE, showWarnings = FALSE)
chk <- character(0); say <- function(...) { s <- paste0(...); chk <<- c(chk, s); cat(s, "\n", sep = "") }

# ---------------------------------------------------------------------------------------------------- pure functions (self-tested below)
N_BOOT <- 10000L; MIN_BASE <- 6L
rc_seed <- function(key) {                              # DT_TRJ 10: first 8 hex digits of SHA-256 of "karst_next|<key>", modulo 2^31 - 1
  stopifnot(is.character(key), length(key) == 1L, !grepl("/", key, fixed = TRUE))
  h <- digest::digest(enc2utf8(paste0("karst_next|", key)), algo = "sha256", serialize = FALSE)
  as.integer((strtoi(substr(h, 1L, 4L), 16L) * 65536 + strtoi(substr(h, 5L, 8L), 16L)) %% 2147483647)
}
rc_means <- function(base, value) {                     # per base landscape: mean of the finite unit values; ids in radix order
  ok <- is.finite(value); if (!any(ok)) return(data.frame(base = character(0), value = numeric(0)))
  b <- as.character(base[ok]); v <- value[ok]; ids <- sort(unique(b), method = "radix")
  data.frame(base = ids, value = as.numeric(vapply(ids, function(i) mean(v[b == i]), 0)), stringsAsFactors = FALSE)
}
rc_boot <- function(v, key) {                           # median over base landscapes, 95% percentile interval, 10,000 resamples of whole base landscapes
  n <- length(v)
  had <- exists(".Random.seed", envir = globalenv(), inherits = FALSE); old <- if (had) get(".Random.seed", envir = globalenv()) else NULL
  kind <- RNGkind(); on.exit({ do.call(RNGkind, as.list(kind)); if (had) assign(".Random.seed", old, envir = globalenv()) })
  RNGkind("Mersenne-Twister", "Inversion", "Rejection"); set.seed(rc_seed(key))
  draws <- matrix(v[sample.int(n, n * N_BOOT, replace = TRUE)], nrow = N_BOOT)
  bm <- apply(draws, 1L, stats::median)
  q <- stats::quantile(bm, c(0.025, 0.975), names = FALSE)
  c(D = stats::median(v), lo = q[[1L]], hi = q[[2L]])
}
rc_label <- function(n_base, lo, hi) {                  # DT_TRJ 8.4, evaluated in this order
  if (n_base < MIN_BASE) return("not evaluable")
  if (lo > 0) return("better")
  if (hi < 0) return("worse")
  "unclear"
}
rc_cell <- function(base, unit_value, key) {
  lm <- rc_means(base, unit_value); nb <- nrow(lm)
  if (nb < MIN_BASE) return(list(n_base = nb, D = NA_real_, lo = NA_real_, hi = NA_real_, label = "not evaluable", seed = rc_seed(key)))
  b <- rc_boot(lm$value, key)
  list(n_base = nb, D = b[["D"]], lo = b[["lo"]], hi = b[["hi"]], label = rc_label(nb, b[["lo"]], b[["hi"]]), seed = rc_seed(key))
}
rc_orient <- function(a, b, flip) if (flip) b - a else a - b     # positive = the first member is better (DT_TRJ 6.5, 7.5)
rc_summary <- function(l3) {                            # DT_TRJ 8.5
  nb <- sum(l3 == "better"); nw <- sum(l3 == "worse"); nu <- sum(l3 == "unclear")
  if (nb >= 1L && nw >= 1L) "mixed" else if (nb >= 1L) "better" else if (nw >= 1L) "worse" else if (nu >= 1L) "unclear" else "not evaluable"
}
rc_agree <- function(s1, s2) {
  if (s1 == "better" && s2 == "better") "both better" else if (s1 == "worse" && s2 == "worse") "both worse" else
    if ((s1 == "better" && s2 == "worse") || (s1 == "worse" && s2 == "better")) "opposite" else "other"
}
# Analysis 1 unit value per data set (group gi): mean of d over the points evaluable for both members (complete cases) and the number of such points;
# plus whether each member has any evaluable point. oka, okb = member status ok and a finite value.
rc_agg <- function(gi, va, vb, oka, okb, flip) {
  both <- oka & okb
  d <- ifelse(both, rc_orient(va, vb, flip), 0)
  s <- rowsum(cbind(d, both, oka, okb), gi)
  data.frame(value = ifelse(s[, 2L] > 0, s[, 1L] / s[, 2L], NA_real_), n_both = s[, 2L], anyA = s[, 3L] > 0, anyB = s[, 4L] > 0)
}

# ---------------------------------------------------------------------------------------------------- self-test on made-up tables
st <- function(name, ok) { say("self-test ", name, ": ", if (isTRUE(ok)) "pass" else "FAIL"); if (!isTRUE(ok)) stop("self-test failed: ", name, call. = FALSE) }
# seed and bootstrap against the audited functions
st("seed equals km_seed", rc_seed("TRJ|boot|1|M-dev|A|default|M-G controls|lit1|pooled|all|-|change_cor") == km_seed("TRJ|boot|1|M-dev|A|default|M-G controls|lit1|pooled|all|-|change_cor"))
{ set.seed(1); bb <- sprintf("%03d", 1:9); vv <- stats::rnorm(9); kk <- "TRJ|boot|selftest"
  mine <- rc_boot(vv[order(bb, method = "radix")], kk); theirs <- km_boot_median(bb, vv, kk)
  st("bootstrap equals km_boot_median", isTRUE(all.equal(unname(mine), unname(c(theirs[["median"]], theirs[["ci_low"]], theirs[["ci_high"]])), tolerance = 1e-12))) }
# labels, each rule
st("label better", rc_label(8, 0.1, 0.9) == "better"); st("label worse", rc_label(8, -0.9, -0.1) == "worse")
st("label unclear (interval covers 0)", rc_label(8, -0.1, 0.9) == "unclear")
st("label unclear (lower end exactly 0)", rc_label(8, 0, 0.9) == "unclear"); st("label unclear (upper end exactly 0)", rc_label(8, -0.9, 0) == "unclear")
st("label not evaluable below 6 base landscapes", rc_label(5, 0.1, 0.9) == "not evaluable" && rc_label(6, 0.1, 0.9) == "better")
# fewer than 6 base landscapes (5 landscapes, several data sets each)
cc <- rc_cell(rep(c("a", "b", "c", "d", "e"), each = 3), rep(1, 15), "TRJ|boot|selftest|5")
st("5 base landscapes: not evaluable, no estimate", cc$label == "not evaluable" && is.na(cc$D) && cc$n_base == 5L)
cc <- rc_cell(rep(c("a", "b", "c", "d", "e", "f"), each = 2), rep(2, 12), "TRJ|boot|selftest|6")
st("6 base landscapes, constant positive: better, D = 2", cc$label == "better" && cc$D == 2 && cc$n_base == 6L)
cc <- rc_cell(rep(letters[1:6], each = 2), rep(-3, 12), "TRJ|boot|selftest|neg"); st("constant negative: worse", cc$label == "worse")
cc <- rc_cell(letters[1:6], c(-1, 1, -1, 1, -1, 1), "TRJ|boot|selftest|mix"); st("balanced signs: unclear", cc$label == "unclear")
cc <- rc_cell(c("a", "a", "b", "b", "c", "c", "d", "d", "e", "e", "f", "f", "g"), c(1, NA, 2, NaN, 3, Inf, 1, 1, 2, 2, 3, 3, 9), "TRJ|boot|selftest|nf")
st("non-finite unit values drop their data sets; a base landscape with none is not counted", cc$n_base == 7L)
mm <- rc_means(c("b", "b", "a", "c"), c(1, 3, 5, NA)); st("landscape means (mean of finite, radix order)", identical(mm$base, c("a", "b")) && all(mm$value == c(5, 2)))
# orientation
st("orientation, higher is better: a - b", isTRUE(all.equal(rc_orient(0.8, 0.5, FALSE), 0.3)))
st("orientation, lower is better: b - a (positive = first member better)", isTRUE(all.equal(rc_orient(0.5, 0.8, TRUE), 0.3)) && rc_orient(0.8, 0.5, TRUE) < 0)
# complete cases (analysis 1): two data sets, three points each; data set 2 has no point evaluable for the first member
gi <- c(1, 1, 1, 2, 2, 2)
ag <- rc_agg(gi, va = c(1, 2, 3, 9, 9, 9), vb = c(0, 0, 0, 1, 1, 1), oka = c(TRUE, TRUE, FALSE, FALSE, FALSE, FALSE), okb = c(TRUE, FALSE, TRUE, TRUE, TRUE, TRUE), flip = FALSE)
st("complete cases: only points ok for both count; data set 1 has the points 1 only", ag$n_both[1] == 1 && ag$value[1] == 1 && ag$anyA[1] && ag$anyB[1])
st("complete cases: a data set without a common point has no value, and its members' flags are kept", is.na(ag$value[2]) && ag$n_both[2] == 0 && !ag$anyA[2] && ag$anyB[2])
ag <- rc_agg(c(1, 1, 1), va = c(1, 2, 3), vb = c(0, 0, 6), oka = rep(TRUE, 3), okb = rep(TRUE, 3), flip = TRUE)
st("pooled mean with a lower-is-better measure (flip): mean(b - a) over 3 points", isTRUE(all.equal(ag$value, mean(c(-1, -2, 3)))))
# combined summaries and agree
st("summary better", rc_summary(c("better", "unclear", "not evaluable")) == "better" && rc_summary(c("better", "better", "better")) == "better")
st("summary worse", rc_summary(c("worse", "unclear", "unclear")) == "worse")
st("summary mixed", rc_summary(c("better", "worse", "unclear")) == "mixed")
st("summary unclear", rc_summary(c("unclear", "not evaluable", "not evaluable")) == "unclear")
st("summary not evaluable", rc_summary(c("not evaluable", "not evaluable", "not evaluable")) == "not evaluable")
st("agree values", rc_agree("better", "better") == "both better" && rc_agree("worse", "worse") == "both worse" && rc_agree("better", "worse") == "opposite" &&
   rc_agree("worse", "better") == "opposite" && rc_agree("mixed", "better") == "other" && rc_agree("unclear", "better") == "other" && rc_agree("not evaluable", "not evaluable") == "other")
say("self-tests passed; real tables are read from here")

# ---------------------------------------------------------------------------------------------------- inputs
sdir <- file.path(KN_OUT, "run2", "trj", "trj_20261219_main", "score", "full1")
man <- utils::read.delim(file.path(sdir, "manifest.tsv"), stringsAsFactors = FALSE, quote = "", comment.char = "")
in_sha <- character(0)
for (f in c("trj_units.tsv.gz", "trj_fits.tsv.gz")) {
  sh <- digest::digest(file = file.path(sdir, f), algo = "sha256"); in_sha[f] <- sh
  hit <- which(apply(man, 1L, function(r) any(trimws(r) == sh)))
  if (length(hit) != 1L) stop("sha256 of ", f, " not found once in manifest.tsv", call. = FALSE)
  say("input ", f, " sha256 ", sh, " matches manifest.tsv (", nrow(man), " rows)")
}
rd <- function(f) { if (!isTRUE(kn_split_guard_active())) stop("guard not active", call. = FALSE); kn_dev_rows(utils::read.delim(file.path(sdir, f), stringsAsFactors = FALSE, quote = "", comment.char = "")) }
U <- rd("trj_units.tsv.gz")
say("units read: ", nrow(U), " rows")
U <- U[U$member %in% c("K", "A-dev", "A-main"), c("population_id", "base_id", "type", "rate_id", "case", "arm", "h", "member", "status", "scored", "truth_valid",
                                                  "change_cor", "cosine_pred", "log_score", "change_cor_onmap", "start_share")]
U$armc <- ifelse(U$arm == "oracle", "oracle", "default")    # r1 data sets are filed `both` and read in arm default (DT_TRJ 8.1)
U$pk <- paste(U$population_id, U$case, U$arm, U$h, sep = "\r")
U$ok <- U$status == "ok" & U$scored %in% TRUE
Fi <- rd("trj_fits.tsv.gz")
say("fits read: ", nrow(Fi), " rows")
Fi <- Fi[Fi$pair %in% c("M-dev", "M-main"), c("population_id", "base_id", "type", "rate_id", "case", "arm", "pair", "member", "support", "fit_status", "truth_valid", "evaluable_fit",
                                              "refit_differs", "rmse_rel_zero_d0", "rmse_rel_zero_d1", "sign_acc_01", "support_share_d0", "support_share_d1")]
Fi$armc <- ifelse(Fi$arm == "oracle", "oracle", "default")
Fi$ok <- Fi$fit_status == "ok" & Fi$truth_valid %in% TRUE & !(Fi$refit_differs %in% TRUE)
Fi$uk <- paste(Fi$population_id, Fi$case, Fi$arm, sep = "\r")
types <- c("M-G controls", "N-flat", "M-G global", "M-G patchy", "M-G variants", "M-F", "M-D")
rates <- c("lit1", "lit2", "lit3", "lit4", "r1"); cases <- c("A", "B", "C")
A1 <- list(change_cor = FALSE, cosine_pred = FALSE, log_score = FALSE, change_cor_onmap = FALSE, start_share = FALSE)
A2 <- list(rmse_rel_zero_d0 = TRUE, rmse_rel_zero_d1 = TRUE, sign_acc_01 = FALSE)

# ---------------------------------------------------------------------------------------------------- analysis 1 cells
cells <- list(); ci <- 0L
addcell <- function(x) { ci <<- ci + 1L; cells[[ci]] <<- x }
fmt <- function(x) if (is.na(x)) NA_character_ else format(x, digits = 15)
for (bld in c("dev", "main")) {
  pair <- paste0("M-", bld)
  K <- U[U$member == "K", ]; B <- U[U$member == paste0("A-", bld), ]
  j <- match(K$pk, B$pk)
  okB <- !is.na(j) & B$ok[j]
  not_scored <- !(K$scored %in% TRUE) | (!is.na(j) & !(B$scored[j] %in% TRUE))   # the day is not scored (status "not scored" or "no target record"); reading chosen in Ver5
  g <- paste(K$population_id, K$case, K$armc, sep = "\r")
  ug <- unique(g); gi <- match(g, ug); first <- match(ug, g)
  dsid <- data.frame(base = K$base_id[first], type = K$type[first], rate = K$rate_id[first], case = K$case[first], armc = K$armc[first], stringsAsFactors = FALSE)
  npts <- as.numeric(rowsum(rep(1, length(gi)), gi)[, 1L]); tvd <- as.numeric(rowsum(1 * (K$truth_valid %in% TRUE), gi)[, 1L]) > 0
  res <- list()
  for (m in names(A1)) {
    va <- K[[m]]; vb <- ifelse(is.na(j), NA_real_, B[[m]][j])
    okA <- K$ok & is.finite(va); okBm <- okB & is.finite(vb)
    ag <- rc_agg(gi, va, vb, okA, okBm, A1[[m]])
    s <- rowsum(1 * cbind(not_scored, (!okA) & okBm & !not_scored, okA & !okBm & !not_scored, (!okA) & (!okBm) & !not_scored), gi)
    res[[m]] <- data.frame(dsid, tv = tvd, value = ag$value, n_both = ag$n_both, anyA = ag$anyA, anyB = ag$anyB, n_ns = s[, 1L], npts = npts,
                           p_lf = s[, 2L], p_ls = s[, 3L], p_lb = s[, 4L], stringsAsFactors = FALSE)
  }
  for (arm in c("default", "oracle")) for (ty in types) for (rt in rates) for (cs in cases) {
    if (arm == "oracle" && rt == "r1") next
    base_cell <- NULL
    for (m in names(A1)) {
      dd <- res[[m]]; dd <- dd[dd$armc == arm & dd$type == ty & dd$rate == rt & dd$case == cs, ]
      key <- paste("TRJ|boot|1", pair, cs, arm, ty, rt, "pooled|all|-", m, sep = "|")
      cc <- rc_cell(dd$base, dd$value, key)
      nev <- sum(is.finite(dd$value)); lost_b <- sum(!is.finite(dd$value) & !dd$anyA & !dd$anyB)
      row <- list(analysis = 1L, family = "M", pair = pair, case = cs, arm = arm, type = ty, rate_set = rt, points = "pooled", generator = "all", support = "-", measure = m,
                  key = key, seed = cc$seed, n_planned = nrow(dd), n_truth_valid = sum(dd$tv), n_eval = nev, n_units = nev,
                  n_lost_first = sum(dd$tv & !is.finite(dd$value) & !dd$anyA & dd$anyB), n_lost_second = sum(dd$tv & !is.finite(dd$value) & dd$anyA & !dd$anyB), n_lost_both = sum(dd$tv & !is.finite(dd$value) & !(!dd$anyA & dd$anyB) & !(dd$anyA & !dd$anyB)),
                  n_base = cc$n_base, D = cc$D, D_low = cc$lo, D_high = cc$hi, label = cc$label,
                  n_points_planned = sum(dd$npts), n_points_eval = sum(dd$n_both), n_points_not_scored = sum(dd$n_ns),
                  n_points_lost_first = sum(dd$p_lf), n_points_lost_second = sum(dd$p_ls), n_points_lost_both = sum(dd$p_lb))
      addcell(row)
    }
  }
}
say("analysis 1 cells: ", ci)

# ---------------------------------------------------------------------------------------------------- analysis 2 cells
for (bld in c("dev", "main")) {
  pair <- paste0("M-", bld)
  F1 <- Fi[Fi$pair == pair & Fi$support == bld & Fi$member == "K", ]; F2 <- Fi[Fi$pair == pair & Fi$support == bld & Fi$member == paste0("A-", bld), ]
  j <- match(F1$uk, F2$uk)
  for (arm in c("default", "oracle")) for (ty in types) for (rt in rates) for (cs in cases) {
    if (arm == "oracle" && rt == "r1") next
    sel <- which(F1$armc == arm & F1$type == ty & F1$rate_id == rt & F1$case == cs)
    for (m in names(A2)) {
      va <- F1[[m]][sel]; jj <- j[sel]; vb <- ifelse(is.na(jj), NA_real_, F2[[m]][jj])
      oka <- F1$ok[sel] & is.finite(va); okb <- !is.na(jj) & F2$ok[jj] & is.finite(vb)
      d <- ifelse(oka & okb, rc_orient(va, vb, A2[[m]]), NA_real_)
      key <- paste("TRJ|boot|2", pair, cs, arm, ty, rt, "-|all", bld, m, sep = "|")
      cc <- rc_cell(F1$base_id[sel], d, key)
      ev <- is.finite(d); tv <- F1$truth_valid[sel] %in% TRUE
      ssd <- function(col) { x <- ifelse(is.na(jj), NA_real_, F2[[col]][jj])[ev]; if (any(is.finite(x))) stats::median(x[is.finite(x)]) else NA_real_ }
      row <- list(analysis = 2L, family = "M", pair = pair, case = cs, arm = arm, type = ty, rate_set = rt, points = "-", generator = "all", support = bld, measure = m,
                  key = key, seed = cc$seed, n_planned = length(sel), n_eval = sum(ev), n_units = sum(ev),
                  n_truth_valid = sum(tv), n_lost_first = sum(tv & !oka & okb), n_lost_second = sum(tv & oka & !okb), n_lost_both = sum(tv & !oka & !okb),
                  n_base = cc$n_base, D = cc$D, D_low = cc$lo, D_high = cc$hi, label = cc$label,
                  support_share_d0 = ssd("support_share_d0"), support_share_d1 = ssd("support_share_d1"))
      addcell(row)
    }
  }
}
say("cells in total: ", ci)
allnames <- unique(unlist(lapply(cells, names)))
CELLS <- do.call(rbind, lapply(cells, function(r) { x <- r[allnames]; names(x) <- allnames; as.data.frame(lapply(x, function(v) if (is.null(v)) NA else v), stringsAsFactors = FALSE) }))
rm(cells)
CELLS$ckey <- paste(CELLS$analysis, CELLS$family, CELLS$pair, CELLS$case, CELLS$arm, CELLS$type, CELLS$rate_set, CELLS$points, CELLS$generator, ifelse(CELLS$analysis == 1L, "NA", CELLS$support), CELLS$measure, sep = "\t")
# change_cor extras: label_onmap, D_onmap (change_cor_onmap cell), d_start_share (start_share cell), beside the change_cor cell
mk <- function(m) paste(1L, "M", CELLS$pair, CELLS$case, CELLS$arm, CELLS$type, CELLS$rate_set, "pooled", "all", "NA", m, sep = "\t")
ix <- CELLS$analysis == 1L & CELLS$measure == "change_cor"
on <- match(mk("change_cor_onmap")[ix], CELLS$ckey); ss <- match(mk("start_share")[ix], CELLS$ckey)
CELLS$label_onmap <- NA_character_; CELLS$D_onmap <- CELLS$D_onmap_low <- CELLS$D_onmap_high <- NA_real_
CELLS$d_start_share <- CELLS$d_start_share_low <- CELLS$d_start_share_high <- NA_real_
CELLS$label_onmap[ix] <- CELLS$label[on]; CELLS$D_onmap[ix] <- CELLS$D[on]; CELLS$D_onmap_low[ix] <- CELLS$D_low[on]; CELLS$D_onmap_high[ix] <- CELLS$D_high[on]
CELLS$d_start_share[ix] <- CELLS$D[ss]; CELLS$d_start_share_low[ix] <- CELLS$D_low[ss]; CELLS$d_start_share_high[ix] <- CELLS$D_high[ss]

# ---------------------------------------------------------------------------------------------------- combined table (DT_TRJ 8.5)
prim1 <- c("change_cor", "cosine_pred", "log_score"); prim2 <- c("rmse_rel_zero_d0", "rmse_rel_zero_d1", "sign_acc_01")
comb <- list(); k <- 0L
for (arm in c("default", "oracle")) for (ty in types) for (rt in rates) for (cs in cases) for (bld in c("dev", "main")) {
  if (arm == "oracle" && rt == "r1") next
  pair <- paste0("M-", bld); r <- list(arm = arm, type = ty, rate_set = rt, case = cs, build = bld)
  get1 <- function(m) CELLS[match(paste(1L, "M", pair, cs, arm, ty, rt, "pooled", "all", "NA", m, sep = "\t"), CELLS$ckey), ]
  get2 <- function(m) CELLS[match(paste(2L, "M", pair, cs, arm, ty, rt, "-", "all", bld, m, sep = "\t"), CELLS$ckey), ]
  labs <- character(0)
  for (m in c(prim1, prim2)) {
    c1 <- if (m %in% prim1) get1(m) else get2(m)
    r[[paste0("label_", m)]] <- c1$label; r[[paste0("D_", m)]] <- c1$D; r[[paste0("low_", m)]] <- c1$D_low; r[[paste0("high_", m)]] <- c1$D_high
    labs <- c(labs, c1$label)
  }
  c1 <- get1("change_cor"); r$label_onmap_change_cor <- c1$label_onmap; r$d_start_share_change_cor <- c1$d_start_share
  c2 <- get2("rmse_rel_zero_d0"); r$support_share_d0 <- c2$support_share_d0; r$support_share_d1 <- c2$support_share_d1   # reading: the first analysis-2 primary's cell (open point 3 of the log)
  r$summary_1 <- rc_summary(labs[1:3]); r$summary_2 <- rc_summary(labs[4:6]); r$agree <- rc_agree(r$summary_1, r$summary_2)
  k <- k + 1L; comb[[k]] <- r
}
COMB <- do.call(rbind, lapply(comb, as.data.frame, stringsAsFactors = FALSE))
say("combined rows: ", nrow(COMB), " (default ", sum(COMB$arm == "default"), ", oracle ", sum(COMB$arm == "oracle"), ")")

# ---------------------------------------------------------------------------------------------------- compare with the published tables
tr <- function(x) if (is.character(x)) trimws(x) else x
PC <- utils::read.delim(file.path(sdir, "trj_cells.tsv"), stringsAsFactors = FALSE, quote = "", comment.char = "", strip.white = TRUE, na.strings = "NA")
PB <- utils::read.delim(file.path(sdir, "trj_combined.tsv"), stringsAsFactors = FALSE, quote = "", comment.char = "", strip.white = TRUE, na.strings = "NA")
PC$ckey <- paste(PC$analysis, PC$family, PC$pair, PC$case, PC$arm, PC$type, PC$rate_set, PC$points, PC$generator, PC$support, PC$measure, sep = "\t")
say("published cells: ", nrow(PC), " rows, role main ", sum(PC$role == "main"), "; published combined: ", nrow(PB), " rows")
mainkeys <- PC$ckey[PC$role == "main"]
mine_main <- CELLS$ckey[CELLS$arm == "default" & CELLS$measure %in% c(prim1, prim2)]
say("published keys not recomputed (all roles): ", sum(!(PC$ckey %in% CELLS$ckey)), "; my keys with no published row: ", sum(!(CELLS$ckey %in% PC$ckey)), "; published roles: ", paste(names(table(PC$role)), table(PC$role), collapse = ", "))
say("key sets, role main: published ", length(mainkeys), ", mine ", length(mine_main), ", only published ", length(setdiff(mainkeys, mine_main)), ", only mine ", length(setdiff(mine_main, mainkeys)))
diffs <- list(); nd <- 0L; ncmp <- 0L; maxd <- 0; bycol <- list(); compared_keys <- 0L
cmp <- function(tbl, mine, pub, keycol, fields, strict, label_) {
  m <- match(mine[[keycol]], pub[[keycol]]); has <- !is.na(m); compared_keys <<- compared_keys + sum(has)
  for (f in fields) {
    if (!(f %in% names(mine)) || !(f %in% names(pub))) { say("field ", f, " missing on one side in ", tbl); next }
    x <- mine[[f]][has]; y <- pub[[f]][m[has]]
    if (is.numeric(x) || is.numeric(y) || all(is.na(x) | grepl("^[-+0-9.eE]+$", x))) {
      xn <- suppressWarnings(as.numeric(x)); yn <- suppressWarnings(as.numeric(y))
      bothna <- is.na(xn) & is.na(yn)
      isint <- f %in% c("n_planned", "n_eval", "n_units", "n_base", "n_lost_first", "n_lost_second", "n_lost_both", "seed", grep("^n_points", fields, value = TRUE))
      df <- abs(xn - yn); thr <- if (isint) 0 else 1e-9 * pmax(1, abs(yn))
      bad <- !bothna & (is.na(xn) != is.na(yn) | (!is.na(df) & df > thr))
      ncmp <<- ncmp + length(xn)
      if (any(!bothna & !is.na(df))) maxd <<- max(maxd, max(df[!bothna & !is.na(df)] / (if (isint) 1 else pmax(1, abs(yn[!bothna & !is.na(df)])))))
    } else {
      xs <- as.character(x); ys <- as.character(y); bad <- !((is.na(xs) & is.na(ys)) | (!is.na(xs) & !is.na(ys) & xs == ys)); ncmp <<- ncmp + length(xs); xn <- xs; yn <- ys
    }
    if (any(bad)) {
      bycol[[paste(tbl, f)]] <<- sum(bad)
      for (i in which(bad)) { nd <<- nd + 1L; diffs[[nd]] <<- data.frame(table = tbl, key = mine[[keycol]][has][i], field = f, mine = as.character(xn[i]), published = as.character(yn[i]), stringsAsFactors = FALSE) }
    }
  }
}
cell_fields <- c("D", "D_low", "D_high", "label", "n_units", "n_base", "n_eval", "n_lost_first", "n_lost_second", "n_lost_both",
                 "n_planned", "n_truth_valid", "n_points_planned", "n_points_eval", "n_points_lost_first", "n_points_lost_second", "n_points_lost_both", "n_points_not_scored",
                 "label_onmap", "D_onmap", "D_onmap_low", "D_onmap_high", "d_start_share", "d_start_share_low", "d_start_share_high", "support_share_d0", "support_share_d1", "seed", "key")
cmp("cells", CELLS, PC, "ckey", cell_fields, strict = character(0), "cells")
PB$bkey <- paste(PB$arm, PB$type, PB$rate_set, PB$case, PB$build, sep = "\t"); COMB$bkey <- paste(COMB$arm, COMB$type, COMB$rate_set, COMB$case, COMB$build, sep = "\t")
say("combined key sets: only published ", length(setdiff(PB$bkey, COMB$bkey)), ", only mine ", length(setdiff(COMB$bkey, PB$bkey)))
cmp("combined", COMB, PB, "bkey", setdiff(names(PB), c("arm", "type", "rate_set", "case", "build", "bkey")), strict = character(0), "combined")
DIFF <- if (nd) do.call(rbind, diffs) else data.frame(table = character(0), key = character(0), field = character(0), mine = character(0), published = character(0))
say("keys compared (cells + combined, by key): ", compared_keys, "; field values compared: ", ncmp, "; unequal field values: ", nrow(DIFF))
if (length(bycol)) for (n in names(bycol)) say("  unequal by column ", n, ": ", bycol[[n]])
say("largest difference of a numeric field (relative to max(1,|value|), counts absolute): ", format(maxd, digits = 6))
say("input sha256: units ", in_sha[["trj_units.tsv.gz"]], "; fits ", in_sha[["trj_fits.tsv.gz"]])
# informational diagnostics on readings (no id printed)
say("info: fit rows with evaluable_fit FALSE but fit_status ok and a finite sign_acc_01 (support dev/main, pair M): ", sum(Fi$evaluable_fit %in% FALSE & Fi$ok & is.finite(Fi$sign_acc_01)))
say("info: unit rows (K) with status ok and truth_valid FALSE: ", sum(U$member == "K" & U$ok & U$truth_valid %in% FALSE))
say("info: A-build rows whose support_share_d0 differs from the K row's in the same unit (dev): ", { f1 <- Fi[Fi$pair == "M-dev" & Fi$member == "K", ]; f2 <- Fi[Fi$pair == "M-dev" & Fi$member == "A-dev", ]; jj <- match(f1$uk, f2$uk); sum(is.finite(f1$support_share_d0) & is.finite(f2$support_share_d0[jj]) & abs(f1$support_share_d0 - f2$support_share_d0[jj]) > 1e-12, na.rm = TRUE) })
wt <- function(x, f) utils::write.table(x, file.path(odir, f), sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
outc <- CELLS[, setdiff(names(CELLS), "ckey")]; wt(outc, "trj_recompute_cells.tsv")
wt(COMB[, setdiff(names(COMB), "bkey")], "trj_recompute_combined.tsv"); wt(DIFF, "trj_recompute_diff.tsv")
writeLines(chk, file.path(odir, "trj_recompute_checks.txt"))
cat("done\n")
