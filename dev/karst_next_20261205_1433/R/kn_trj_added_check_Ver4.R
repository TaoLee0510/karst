# kn_trj_added_check.R -- step 7.2 of line TRJ (brief briefs/TRJ_7_2.md): independent computation of X3, X4, X5 of briefs/TRJ_7_DEFS.md, written from that
# text, PLAN_TRJ_AMENDMENT_2 B2/B3 and design/DT_TRJ.md only. Run through hpc/trj_added_check.sh (one job).
#   Rscript R/kn_trj_added_check.R OUT      (OUT under trj_local/step7_2/, never overwritten)
# Setup order: kn_boot_guard.R first, kn_split_guard_start() LAST; the guard is checked before every read of the two split-carrying tables.
# Writes into OUT: ac_ratio.tsv, ac_correlation.tsv, ac_same_populations.tsv, ac_published_check.tsv, ac_own_cost.tsv, ac_log.txt, ac.sha256.
# No id and no split column is written.
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages({ library(digest) })
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))     # km_seed, km_landscape_means, km_boot_median are called as the brief allows
a <- commandArgs(trailingOnly = TRUE)
if (length(a) != 1L) stop("usage: kn_trj_added_check.R OUT", call. = FALSE)
odir <- a[[1L]]
if (!grepl("^trj_local/step7_2/", odir)) stop("OUT must lie under trj_local/step7_2/", call. = FALSE)
odir <- file.path(KN_STUDY, odir)
if (dir.exists(odir)) stop("OUT exists (never overwritten): ", odir, call. = FALSE)
kn_split_guard_start()                                  # LAST setup step
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
dir.create(odir, recursive = TRUE, showWarnings = FALSE)
logl <- character(0); say <- function(...) { s <- paste0(...); logl <<- c(logl, s); cat(s, "\n", sep = "") }

MIN_BASE <- 6L
# ------------------------------------------------------------------ names (X6)
LANDSCAPES <- c("M-G controls", "M-G global", "M-G patchy", "M-G variants", "M-F", "M-D", "N-flat")
SUBTYPES <- c("M-F:A", "M-F:E", "M-F:D", "M-F:P", "M-F:K", "M-D:chr", "M-D:ctx", "M-D:iso")
ALLLAND <- c(LANDSCAPES, SUBTYPES)
PLAIN_LAND <- c("M-G controls" = "Random, one length scale", "M-G global" = "Random, mixed length scales, same mixture everywhere",
  "M-G patchy" = "Random, mixed length scales in patches", "M-G variants" = "Three variants of the patchy landscape",
  "M-F" = "Structured landscapes", "M-D" = "Landscapes with drivers", "N-flat" = "Flat landscape",
  "M-F:A" = "Structured: additive optimum", "M-F:E" = "Structured: pairwise epistasis", "M-F:D" = "Structured: dosage balance",
  "M-F:P" = "Structured: competing peaks", "M-F:K" = "Structured: multistate NK", "M-D:chr" = "Drivers: chromosome event",
  "M-D:ctx" = "Drivers: context-dependent event", "M-D:iso" = "Drivers: isolated karyotypes")
PLAIN_RATE <- c(r1 = "5e-5", lit1 = "1.1e-4", lit2 = "4.9e-4", lit3 = "2.2e-3", lit4 = "1e-2")
PLAIN_INPUT <- c(A = "time points 1 and 2", B = "time points 1 to 4", C = "time points 1 and 4")
PLAIN_ASSUMED <- c(default = "5e-5", oracle = "true rate")
PLAIN_METHOD <- c(K = "KARST", "K-pw" = "KARST pairwise", "K-ss" = "KARST state-space", "A-dev" = "alfak-dev", "A-main" = "alfak-main",
  N = "flat-landscape forecast", T = "true-landscape forecast")
RATES_ARM <- list(default = c("r1", "lit1", "lit2", "lit3", "lit4"), oracle = c("lit1", "lit2", "lit3", "lit4"))
MEMB_ALL <- function(case) c("K", "A-dev", "A-main", "N", "T", if (case == "B") c("K-pw", "K-ss"))
MEMB_COR <- function(case) c("K", "A-dev", "A-main", if (case == "B") c("K-pw", "K-ss"))
PTS <- function(case) c("pooled", if (case == "A") paste0("tp", 3:8) else paste0("tp", 5:8))
plain_cols <- function(df) {
  df$landscape <- unname(PLAIN_LAND[df$type]); df$missegregation_rate <- unname(PLAIN_RATE[df$rate_set])
  df$input <- unname(PLAIN_INPUT[df$case]); df$assumed_rate <- unname(PLAIN_ASSUMED[df$arm]); df
}

# ------------------------------------------------------------------ formatting and small helpers
fmt <- function(x) {
  if (is.logical(x)) return(ifelse(is.na(x), "NA", ifelse(x, "TRUE", "FALSE")))
  if (is.numeric(x)) { o <- sprintf("%.12g", x); o[is.na(x)] <- "NA"; return(o) }
  o <- as.character(x); o[is.na(o)] <- "NA"; o
}
write_tab <- function(df, f) {
  m <- as.data.frame(lapply(df, fmt), stringsAsFactors = FALSE)
  utils::write.table(m, file.path(odir, f), sep = "\t", quote = FALSE, row.names = FALSE, col.names = TRUE)
}
# per-base values (already one per base landscape) -> median, interval, n_base; fewer than MIN_BASE: all NA (X2)
boot_cell <- function(base, val, key) {
  ok <- is.finite(val); nb <- sum(ok)
  if (nb < MIN_BASE) return(c(level = NA_real_, lo = NA_real_, hi = NA_real_, n_base = nb))
  b <- km_boot_median(base[ok], val[ok], key)
  c(level = b[["median"]], lo = b[["ci_low"]], hi = b[["ci_high"]], n_base = nb)
}
mean_by_base <- function(base, v) { lm <- km_landscape_means(base, v); list(base = lm$base_id, value = lm$value) }
median_by_base <- function(base, v) { ok <- is.finite(v); b <- as.character(base[ok]); ids <- sort(unique(b), method = "radix")
  list(base = ids, value = as.numeric(vapply(ids, function(i) stats::median(v[ok][b == i]), 0))) }
subtype_of <- function(type, cond) {
  s <- rep(NA_character_, length(type))
  f <- type == "M-F"; s[f] <- paste0("M-F:", sub("^MF-([A-Z]+)-.*$", "\\1", cond[f]))
  d <- type == "M-D"; s[d] <- paste0("M-D:", sub("^MD-[^-]+-([a-z]+)-.*$", "\\1", cond[d]))
  s
}
expand_land <- function(df) {        # one copy of every row under its type, one more under its sub-type where it has one
  df$landscape <- df$type
  sb <- subtype_of(df$type, df$condition_id); h <- !is.na(sb)
  if (any(h)) { d2 <- df[h, , drop = FALSE]; d2$landscape <- sb[h]; df <- rbind(df, d2) }
  if (!all(df$landscape %in% ALLLAND)) stop("unknown landscape label: ", paste(setdiff(unique(df$landscape), ALLLAND), collapse = ","), call. = FALSE)
  df
}
armc_of <- function(arm) ifelse(arm == "oracle", "oracle", "default")       # r1 is filed `both` and read in the default arm only (DT_TRJ 8.1)
reading_ratio <- function(nb, lo, hi) if (nb < MIN_BASE) "not evaluable" else if (lo > 1) "too far" else if (hi < 1) "too little" else "about right or unclear"
reading_cor <- function(nb, lo, hi) if (nb < MIN_BASE) "not evaluable" else if (lo > 0) "above 0" else if (hi < 0) "below 0" else "unclear"
grp <- function(df, cols) split(seq_len(nrow(df)), do.call(paste, c(unname(as.list(df[cols])), sep = "\r")))
gk <- function(...) paste(..., sep = "\r")

# ------------------------------------------------------------------ self-tests
st <- function(name, ok) { say("self-test ", name, ": ", if (isTRUE(ok)) "pass" else "FAIL"); if (!isTRUE(ok)) stop("self-test failed: ", name, call. = FALSE) }
st("subtype M-F", identical(subtype_of(c("M-F", "M-F", "M-D", "M-G global"), c("MF-A-c1", "MF-K-P4-g", "MD-G0p8-chr-x1p3", "x")), c("M-F:A", "M-F:K", "M-D:chr", NA)))
st("subtype M-D ctx/iso", identical(subtype_of(c("M-D", "M-D"), c("MD-J3P4g-ctx-x2", "MD-J3P4g-iso-x1p3")), c("M-D:ctx", "M-D:iso")))
st("reading ratio", reading_ratio(8, 1.1, 2) == "too far" && reading_ratio(8, 0.2, 0.9) == "too little" && reading_ratio(8, 0.9, 1.1) == "about right or unclear" && reading_ratio(5, 1.1, 2) == "not evaluable")
st("reading cor", reading_cor(8, 0.1, 0.5) == "above 0" && reading_cor(8, -0.5, -0.1) == "below 0" && reading_cor(8, -0.1, 0.1) == "unclear")
st("median_by_base", { m <- median_by_base(c(2, 2, 1, 1, 1), c(1, 5, 7, 9, 100)); identical(m$base, c("1", "2")) && all(m$value == c(9, 3)) })
st("boot_cell below 6 base landscapes", is.na(boot_cell(1:5, rep(1, 5), "TRJ|levels|selftest")[["level"]]) && boot_cell(1:5, rep(1, 5), "k")[["n_base"]] == 5)
st("boot_cell equals km_boot_median", { v <- c(.1, .5, .2, .9, .3, .7, .8); b1 <- boot_cell(1:7, v, "TRJ|levels|selftest2"); b2 <- km_boot_median(1:7, v, "TRJ|levels|selftest2")
  isTRUE(all.equal(unname(b1[1:3]), unname(c(b2[["median"]], b2[["ci_low"]], b2[["ci_high"]])), tolerance = 1e-12)) })
say("self-tests passed; real tables are read from here")

# ------------------------------------------------------------------ inputs
sdir <- file.path(KN_OUT, "run2", "trj", "trj_20261219_main", "score", "full1")
in_sha <- character(0)
for (f in c("trj_units.tsv.gz", "trj_fits.tsv.gz")) { in_sha[f] <- digest::digest(file = file.path(sdir, f), algo = "sha256"); say("input ", f, " sha256 ", in_sha[f]) }
rd <- function(f) { if (!isTRUE(kn_split_guard_active())) stop("guard not active", call. = FALSE)
  kn_dev_rows(utils::read.delim(file.path(sdir, f), stringsAsFactors = FALSE, quote = "", comment.char = "")) }
U <- rd("trj_units.tsv.gz"); say("units read: ", nrow(U), " rows")
U <- U[U$member %in% c("K", "K-pw", "K-ss", "A-dev", "A-main", "N", "T"), c("population_id", "base_id", "condition_id", "type", "rate_id", "case", "arm", "h", "tp", "member",
        "status", "scored", "truth_valid", "ratio", "change_cor", "cosine_pred", "log_score")]
U$armc <- armc_of(U$arm)
U$okrow <- U$status == "ok" & U$scored %in% TRUE & U$truth_valid %in% TRUE
Fi <- rd("trj_fits.tsv.gz"); say("fits read: ", nrow(Fi), " rows")
Fi <- Fi[, c("population_id", "base_id", "condition_id", "type", "rate_id", "case", "arm", "pair", "member", "support", "truth_valid", "evaluable_fit",
             "pearson_d0", "pearson_d1", "pearson_d2", "spearman_d0", "spearman_d1", "spearman_d2", "rmse_d0", "rmse_d1", "rmse_rel_zero_d0", "rmse_rel_zero_d1", "sign_acc_01")]
Fi$armc <- armc_of(Fi$arm)
Fi$okfit <- Fi$truth_valid %in% TRUE & Fi$evaluable_fit %in% TRUE

# ================================================================== X3: ratio
say("== X3")
C3 <- U[U$okrow & is.finite(U$ratio), c("population_id", "base_id", "condition_id", "type", "rate_id", "case", "armc", "tp", "member", "ratio")]
C3 <- expand_land(C3)
C3a <- C3; C3a$points <- "pooled"; C3b <- C3; C3b$points <- paste0("tp", C3b$tp)
C3 <- rbind(C3a, C3b); rm(C3a, C3b)
G3 <- grp(C3, c("member", "case", "armc", "landscape", "rate_id", "points"))
rows3 <- list(); i3 <- 0L
for (cs in c("A", "B", "C")) for (mb in MEMB_ALL(cs)) for (ar in c("default", "oracle")) for (ls in ALLLAND) for (rt in RATES_ARM[[ar]]) for (pt in PTS(cs)) {
  idx <- G3[[gk(mb, cs, ar, ls, rt, pt)]]
  key <- paste("TRJ", "levels", mb, cs, ar, ls, rt, pt, "ratio", sep = "|")
  if (is.null(idx)) { n_pop <- 0L; npts <- 0L; sh <- NA_real_; b <- c(level = NA_real_, lo = NA_real_, hi = NA_real_, n_base = 0)
  } else { d <- C3[idx, ]; n_pop <- length(unique(d$population_id)); npts <- nrow(d); sh <- mean(d$ratio > 1)
    m <- median_by_base(d$base_id, d$ratio); b <- boot_cell(m$base, m$value, key) }
  i3 <- i3 + 1L
  rows3[[i3]] <- data.frame(key = key, member = mb, case = cs, arm = ar, type = ls, rate_set = rt, points = pt, n_pop = n_pop, n_base = b[["n_base"]], n_points = npts,
    level = b[["level"]], level_low = b[["lo"]], level_high = b[["hi"]], share_above_1 = sh, reading = reading_ratio(b[["n_base"]], b[["lo"]], b[["hi"]]), stringsAsFactors = FALSE)
}
X3 <- plain_cols(do.call(rbind, rows3)); X3$method <- unname(PLAIN_METHOD[X3$member]); X3$reading <- as.character(X3$reading)
say("X3 rows: ", nrow(X3), "; not evaluable: ", sum(X3$reading == "not evaluable"), "; duplicated keys: ", sum(duplicated(X3$key)))
write_tab(X3, "ac_ratio.tsv"); rm(C3, G3, rows3)

# ================================================================== X4: correlation with the true fitness
say("== X4")
MEAS4 <- c("pearson_d0", "pearson_d1", "pearson_d2", "spearman_d0", "spearman_d1", "spearman_d2")
whole <- Fi[Fi$support == "record" & Fi$pair == "-" & Fi$member %in% c("K", "A-dev", "A-main", "K-pw", "K-ss"), ]; whole$nodes <- "whole table"
own <- Fi[(Fi$member == "A-dev" & Fi$pair == "M-dev" & Fi$support == "dev") | (Fi$member == "A-main" & Fi$pair == "M-main" & Fi$support == "main"), ]; own$nodes <- "own values"
say("X4 rows whole: ", nrow(whole), "; own: ", nrow(own))
D4 <- expand_land(rbind(whole, own))
G4 <- grp(D4, c("nodes", "member", "case", "armc", "landscape", "rate_id"))
rows4 <- list(); i4 <- 0L
for (nd in c("whole table", "own values")) for (cs in c("A", "B", "C")) for (mb in MEMB_COR(cs)) {
  if (nd == "own values" && !(mb %in% c("A-dev", "A-main"))) next
  for (ar in c("default", "oracle")) for (ls in ALLLAND) for (rt in RATES_ARM[[ar]]) for (me in MEAS4) {
    key <- paste("TRJ", "levels", mb, cs, ar, ls, rt, "-", me, sep = "|"); if (nd == "own values") key <- paste0(key, "|own")
    idx <- G4[[gk(nd, mb, cs, ar, ls, rt)]]
    n_pop <- 0L; b <- c(level = NA_real_, lo = NA_real_, hi = NA_real_, n_base = 0)
    if (!is.null(idx)) { d <- D4[idx, ]; v <- d[[me]]; k <- d$okfit & is.finite(v)
      if (ls == "N-flat") k[] <- FALSE                       # no correlation exists on the flat landscape (X4)
      n_pop <- sum(k)
      if (n_pop > 0L) { m <- mean_by_base(d$base_id[k], v[k]); b <- boot_cell(m$base, m$value, key) } }
    i4 <- i4 + 1L
    rows4[[i4]] <- data.frame(key = key, member = mb, case = cs, arm = ar, type = ls, rate_set = rt, measure = me, nodes = nd, n_pop = n_pop, n_base = b[["n_base"]],
      level = b[["level"]], level_low = b[["lo"]], level_high = b[["hi"]], reading = reading_cor(b[["n_base"]], b[["lo"]], b[["hi"]]), stringsAsFactors = FALSE)
  }
}
X4 <- plain_cols(do.call(rbind, rows4)); X4$method <- unname(PLAIN_METHOD[X4$member])
say("X4 rows: ", nrow(X4), "; not evaluable: ", sum(X4$reading == "not evaluable"), "; duplicated keys: ", sum(duplicated(X4$key)))
write_tab(X4, "ac_correlation.tsv")
# cost of the own-values reading, per member, case, arm and measure over the populations of the 7 types (flat excluded)
oc <- list()
for (mb in c("A-dev", "A-main")) for (cs in c("A", "B", "C")) for (ar in c("default", "oracle")) for (me in c("pearson_d0", "pearson_d1", "spearman_d0", "spearman_d1")) {
  w <- whole[whole$member == mb & whole$case == cs & whole$armc == ar & whole$type != "N-flat", ]; o <- own[own$member == mb & own$case == cs & own$armc == ar & own$type != "N-flat", ]
  nw <- sum(w$okfit & is.finite(w[[me]])); no <- sum(o$okfit & is.finite(o[[me]]))
  oc[[length(oc) + 1L]] <- data.frame(member = mb, case = cs, arm = ar, measure = me, n_whole = nw, n_own = no, n_lost = nw - no)
}
OC <- do.call(rbind, oc); write_tab(OC, "ac_own_cost.tsv"); say("own-values reading: populations lost in total over the listed rows: ", sum(OC$n_lost), " of ", sum(OC$n_whole))
rm(D4, G4, rows4, whole, own)

# ================================================================== X5: both methods on the same populations
say("== X5")
PUB_MAIN <- utils::read.delim(file.path(sdir, "trj_cells.tsv"), stringsAsFactors = FALSE, quote = "", comment.char = "", strip.white = TRUE, na.strings = "NA")
PUB_BESIDE <- NULL
bp <- file.path(KN_STUDY, "trj_local", "step6_1", "cells_beside3", "trj_cells_beside.tsv")
if (!file.exists(bp)) stop("trj_cells_beside.tsv not found", call. = FALSE)
say("published beside table sha256 ", digest::digest(file = bp, algo = "sha256"), "; trj_cells.tsv sha256 ", digest::digest(file = file.path(sdir, "trj_cells.tsv"), algo = "sha256"))
PUB_BESIDE <- utils::read.delim(bp, stringsAsFactors = FALSE, quote = "", comment.char = "", strip.white = TRUE, na.strings = "NA")
pub_cols <- c("key", "n_eval", "n_base", "D", "D_low", "D_high", "label", "direction")
PUB <- rbind(PUB_MAIN[, pub_cols], PUB_BESIDE[, pub_cols])
say("published cells: main ", nrow(PUB_MAIN), ", beside ", nrow(PUB_BESIDE), "; duplicated keys across both: ", sum(duplicated(PUB$key)))
PUB <- PUB[!duplicated(PUB$key), ]; PUBI <- stats::setNames(seq_len(nrow(PUB)), PUB$key)
PAIRS <- list("M-dev" = c(karst = "K", alfak = "A-dev"), "M-main" = c(karst = "K", alfak = "A-main"))
SUPP <- c("M-dev" = "dev", "M-main" = "main")
M1 <- c("change_cor", "cosine_pred", "log_score", "ratio")                       # analysis 1, pooled
M2 <- c("rmse_rel_zero_d0", "rmse_rel_zero_d1", "sign_acc_01", "pearson_d0", "pearson_d1", "spearman_d0", "spearman_d1")
M2F <- c("rmse_d0", "rmse_d1")                                                    # flat landscape only
LOWER <- c("rmse_rel_zero_d0", "rmse_rel_zero_d1", "rmse_d0", "rmse_d1")
BETTER_IS <- function(me) if (me == "ratio") "nearer 1" else if (me %in% LOWER) "lower" else "higher"

# --- analysis 1: join K and the alfak build on (population, case, h, arm)
UA <- U[U$member %in% c("K", "A-dev", "A-main"), ]
unit1 <- list(); pt1 <- list()
for (pr in names(PAIRS)) {
  k <- UA[UA$member == "K", c("population_id", "base_id", "condition_id", "type", "rate_id", "case", "arm", "armc", "h", "okrow", M1)]
  b <- UA[UA$member == PAIRS[[pr]][["alfak"]], c("population_id", "case", "arm", "h", "okrow", M1)]
  mg <- merge(k, b, by = c("population_id", "case", "arm", "h"), suffixes = c("_k", "_a"))
  say(pr, ": joined analysis-1 points ", nrow(mg), " of K ", nrow(k), " and alfak ", nrow(b))
  for (me in M1) {
    vk <- mg[[paste0(me, "_k")]]; va <- mg[[paste0(me, "_a")]]
    ok <- mg$okrow_k & mg$okrow_a & is.finite(vk) & is.finite(va); if (me == "ratio") ok <- ok & vk > 0 & va > 0
    if (me == "ratio") d <- abs(log(va)) - abs(log(vk)) else d <- vk - va          # positive = KARST better (DT_TRJ 6.5)
    p <- data.frame(population_id = mg$population_id, base_id = mg$base_id, condition_id = mg$condition_id, type = mg$type, rate_id = mg$rate_id, case = mg$case, armc = mg$armc,
                    d = d, vk = vk, va = va, stringsAsFactors = FALSE)[ok, ]
    u <- aggregate(cbind(d, vk, va) ~ population_id + case + armc, data = p, FUN = mean)
    n <- as.data.frame(table(population_id = p$population_id, case = p$case, armc = p$armc), stringsAsFactors = FALSE); n <- n[n$Freq > 0, ]
    u <- merge(u, n, by = c("population_id", "case", "armc")); names(u)[names(u) == "Freq"] <- "npts"
    u <- merge(u, unique(p[, c("population_id", "base_id", "condition_id", "type", "rate_id")]), by = "population_id")
    unit1[[paste(pr, me)]] <- u; pt1[[paste(pr, me)]] <- p
  }
}
# --- analysis 2: join the two fits on (population, case, arm) on the pair's own support
unit2 <- list()
for (pr in names(PAIRS)) {
  fk <- Fi[Fi$member == "K" & Fi$pair == pr & Fi$support == SUPP[[pr]], ]; fa <- Fi[Fi$member == PAIRS[[pr]][["alfak"]] & Fi$pair == pr & Fi$support == SUPP[[pr]], ]
  mg <- merge(fk, fa, by = c("population_id", "case", "arm"), suffixes = c("_k", "_a")); say(pr, ": joined analysis-2 fits ", nrow(mg), " of K ", nrow(fk), " and alfak ", nrow(fa))
  for (me in c(M2, M2F)) {
    vk <- mg[[paste0(me, "_k")]]; va <- mg[[paste0(me, "_a")]]
    ok <- mg$okfit_k & mg$okfit_a & is.finite(vk) & is.finite(va)
    d <- if (me %in% LOWER) va - vk else vk - va
    u <- data.frame(population_id = mg$population_id, base_id = mg$base_id_k, condition_id = mg$condition_id_k, type = mg$type_k, rate_id = mg$rate_id_k, case = mg$case, armc = armc_of(mg$arm),
                    d = d, vk = vk, va = va, npts = NA_integer_, stringsAsFactors = FALSE)[ok, ]
    unit2[[paste(pr, me)]] <- u
  }
}
EXP1 <- lapply(unit1, expand_land); EXP2 <- lapply(unit2, expand_land)
EXPPT <- lapply(pt1, expand_land)
GRP1 <- lapply(EXP1, grp, c("case", "armc", "landscape", "rate_id")); GRP2 <- lapply(EXP2, grp, c("case", "armc", "landscape", "rate_id")); GRPPT <- lapply(EXPPT, grp, c("case", "armc", "landscape", "rate_id"))
rows5 <- list(); i5 <- 0L; chk <- list()
field5 <- function(analysis, pr, me, cs, ar, ls, rt) {
  nm <- paste(pr, me); pts <- if (analysis == 1L) "pooled" else "-"
  ex <- if (analysis == 1L) EXP1[[nm]] else EXP2[[nm]]; idx <- (if (analysis == 1L) GRP1[[nm]] else GRP2[[nm]])[[gk(cs, ar, ls, rt)]]
  flat_mask <- FALSE          # the relative measures, correlations and sign accuracy do not exist on the flat landscape (DT_TRJ 7.4)
  if (is.null(idx) || flat_mask) { n_pop <- 0L; nbet <- nequ <- nwor <- 0L; npts <- if (analysis == 1L) 0L else NA_integer_
    bd <- bk <- ba <- c(level = NA_real_, lo = NA_real_, hi = NA_real_, n_base = 0); nbase <- 0
  } else { d <- ex[idx, ]; n_pop <- nrow(d); nbet <- sum(d$d > 1e-12); nwor <- sum(d$d < -1e-12); nequ <- n_pop - nbet - nwor
    npts <- if (analysis == 1L) sum(d$npts) else NA_integer_
    pubkey <- paste("TRJ", "boot", analysis, pr, cs, ar, ls, rt, pts, "all", if (analysis == 1L) "-" else SUPP[[pr]], me, sep = "|")
    md <- mean_by_base(d$base_id, d$d); bd <- boot_cell(md$base, md$value, pubkey)               # own recomputation of D, for the check only
    lk <- paste("TRJ", "levels", PAIRS[[pr]][["karst"]], cs, ar, ls, rt, pts, me, pr, sep = "|"); la <- paste("TRJ", "levels", PAIRS[[pr]][["alfak"]], cs, ar, ls, rt, pts, me, pr, sep = "|")
    if (me == "ratio") { pp <- EXPPT[[nm]][GRPPT[[nm]][[gk(cs, ar, ls, rt)]], ]
      mk <- median_by_base(pp$base_id, pp$vk); ma <- median_by_base(pp$base_id, pp$va); bk <- boot_cell(mk$base, mk$value, lk); ba <- boot_cell(ma$base, ma$value, la)
    } else { mk <- mean_by_base(d$base_id, d$vk); ma <- mean_by_base(d$base_id, d$va); bk <- boot_cell(mk$base, mk$value, lk); ba <- boot_cell(ma$base, ma$value, la) }
    nbase <- bd[["n_base"]] }
  pubkey <- paste("TRJ", "boot", analysis, pr, cs, ar, ls, rt, pts, "all", if (analysis == 1L) "-" else SUPP[[pr]], me, sep = "|")
  j <- unname(PUBI[pubkey]); published <- !is.na(j)
  if (published) { pc <- PUB[j, ]; chk[[length(chk) + 1L]] <<- data.frame(key = pubkey, my_n_eval = n_pop, pub_n_eval = pc$n_eval, my_n_base = bd[["n_base"]], pub_n_base = pc$n_base,
      my_D = bd[["level"]], pub_D = pc$D, my_lo = bd[["lo"]], pub_lo = pc$D_low, my_hi = bd[["hi"]], pub_hi = pc$D_high, stringsAsFactors = FALSE) }
  i5 <<- i5 + 1L
  rows5[[i5]] <<- data.frame(key = paste("TRJ", "levels", "K", cs, ar, ls, rt, pts, me, pr, sep = "|"), pair = pr, case = cs, arm = ar, type = ls, rate_set = rt, points = pts, measure = me,
    n_pop = n_pop, n_base = nbase, n_points = npts, n_better = nbet, n_equal = nequ, n_worse = nwor,
    level_karst = bk[["level"]], level_karst_low = bk[["lo"]], level_karst_high = bk[["hi"]], level_alfak = ba[["level"]], level_alfak_low = ba[["lo"]], level_alfak_high = ba[["hi"]],
    reading = if (nbase < MIN_BASE) "not evaluable" else "evaluable",
    D = if (published) pc$D else NA_real_, D_low = if (published) pc$D_low else NA_real_, D_high = if (published) pc$D_high else NA_real_, label = if (published) pc$label else NA_character_,
    published = published, better_is = BETTER_IS(me), stringsAsFactors = FALSE)
  invisible(NULL)
}
for (pr in names(PAIRS)) for (cs in c("A", "B", "C")) for (ar in c("default", "oracle")) for (ls in ALLLAND) for (rt in RATES_ARM[[ar]]) {
  for (me in M1) field5(1L, pr, me, cs, ar, ls, rt)
  for (me in M2) field5(2L, pr, me, cs, ar, ls, rt)
  if (ls == "N-flat") for (me in M2F) field5(2L, pr, me, cs, ar, ls, rt)
}
X5 <- plain_cols(do.call(rbind, rows5)); X5$compared_with <- unname(PLAIN_METHOD[unname(sapply(X5$pair, function(p) PAIRS[[p]][["alfak"]]))]); X5$method <- unname(PLAIN_METHOD["K"])   # the key names KARST (member K); the alfak build is in compared_with
say("X5 rows: ", nrow(X5), "; published TRUE: ", sum(X5$published), "; duplicated keys (key + pair is unique): ", sum(duplicated(paste(X5$key))))
# published-cell check (X5 "The check"): D, n_eval, n_base, missing in the same places; interval ends beside
CK <- do.call(rbind, chk)
tolv <- function(x, y) abs(x - y) <= 1e-9 * pmax(1, abs(y))
nad <- function(x, y) (is.na(x) != is.na(y))
dD <- ifelse(is.na(CK$my_D) | is.na(CK$pub_D), NA, abs(CK$my_D - CK$pub_D))
say("published-cell check: ", nrow(CK), " cells; n_eval differs ", sum(CK$my_n_eval != CK$pub_n_eval), "; n_base differs ", sum(CK$my_n_base != CK$pub_n_base),
    "; D missing differently ", sum(nad(CK$my_D, CK$pub_D)), "; D differs beyond 1e-9 ", sum(!is.na(dD) & !tolv(CK$my_D, CK$pub_D)), "; largest |D diff| ", if (all(is.na(dD))) NA else max(dD, na.rm = TRUE))
dlo <- ifelse(is.na(CK$my_lo) | is.na(CK$pub_lo), NA, abs(CK$my_lo - CK$pub_lo)); dhi <- ifelse(is.na(CK$my_hi) | is.na(CK$pub_hi), NA, abs(CK$my_hi - CK$pub_hi))
say("published-cell check, interval ends (same seed key): lower differs beyond 1e-9 ", sum(!is.na(dlo) & !tolv(CK$my_lo, CK$pub_lo)), ", upper ", sum(!is.na(dhi) & !tolv(CK$my_hi, CK$pub_hi)),
    "; largest ", if (all(is.na(c(dlo, dhi)))) NA else max(c(dlo, dhi), na.rm = TRUE))
write_tab(CK, "ac_published_check.tsv")
write_tab(X5, "ac_same_populations.tsv")

# ------------------------------------------------------------------ hashes and log
writeLines(logl, file.path(odir, "ac_log.txt"))
fl <- c("ac_ratio.tsv", "ac_correlation.tsv", "ac_same_populations.tsv", "ac_published_check.tsv", "ac_own_cost.tsv")
sh <- vapply(fl, function(f) digest::digest(file = file.path(odir, f), algo = "sha256"), "")
writeLines(paste(sh, fl), file.path(odir, "ac.sha256")); for (i in seq_along(fl)) cat("sha256 ", sh[[i]], " ", fl[[i]], "\n", sep = "")
say("done")
