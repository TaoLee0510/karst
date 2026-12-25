# kn_l2d_s6r_recompute.R -- independent re-computation of step 6.0 (hinge re-reading), brief L2D_6.0c_recompute.
# Written from the rules of r3 5.1/6.4, D2d_U3U4_r2 (2, 6.2, 8.1, 19) and D2d_STAGE4_r2 (5.2, 5.3, 6.1, 7) only.
# Reads: the stage-4 units/fits/base tables, stage-3 select table, and the stored s6r tables (to compare). One R process.
suppressMessages({library(data.table); library(digest)})
STUDY <- "/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433"
Sys.setenv(KN_STUDY = STUDY)
setwd(STUDY)
source("R/kn_split_guard.R"); kn_split_guard_start()
OUT <- "results_local/l2d_s6r_recompute"; dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
S4 <- "results_hpc/l2d/l2d_s4_20261219/tables"; S3 <- "results_hpc/l2d/l2d_s3_20261218/tables"
ST <- "results_hpc/l2d/l2d_s6r_20261220/tables"
LAB <- "l2d_s6r"

# ---- header check of every input and stored table: no column named `split` -----------------------
chk_files <- c(file.path(S4, c("l2d_s4_units.tsv.gz", "l2d_s4_fits.tsv", "l2d_s4_base.tsv.gz")),
               file.path(S3, "l2d_s3_select.tsv"), list.files(ST, "\\.tsv$", full.names = TRUE))
for (f in chk_files) {
  h <- names(fread(f, nrows = 0L))
  if ("split" %in% h) stop("a table has a `split` column: ", f)
}
cat("header check: ", length(chk_files), " tables, none has a `split` column\n")

# ---- inputs ----------------------------------------------------------------------------------------
keepc <- c("dataset_id","base_id","group","rate_id","arm","form","dt","theta","major","chrom","n_major","gain_obs","loss_obs",
           "gain_is_major","loss_is_major","marked_side","class_p","form_reference","is_form_ref","in_pair","in_pilot",
           "err_gain","err_loss","err_unf")
U <- fread(file.path(S4, "l2d_s4_units.tsv.gz"), select = keepc)
FITS <- fread(file.path(S4, "l2d_s4_fits.tsv"))
B4 <- fread(file.path(S4, "l2d_s4_base.tsv.gz"))
SEL <- fread(file.path(S3, "l2d_s3_select.tsv"))
CHK <- character(0)   # my check lines
addchk <- function(s) { CHK <<- c(CHK, s); cat(s, "\n") }

# ---- C1: forms align -------------------------------------------------------------------------------
KEY <- c("dataset_id", "arm", "major", "chrom")
u0 <- U[form == "U0"]; u2 <- U[form == "U2"]
dup0 <- sum(duplicated(u0[, ..KEY])); dup2 <- sum(duplicated(u2[, ..KEY]))
setkeyv(u0, KEY); setkeyv(u2, KEY)
k0 <- paste(u0$dataset_id, u0$arm, u0$major, u0$chrom, sep = "|"); k2 <- paste(u2$dataset_id, u2$arm, u2$major, u2$chrom, sep = "|")
only0 <- sum(!(k0 %in% k2)); only2 <- sum(!(k2 %in% k0))
ip_diff <- sum(u0$in_pair != u2$in_pair[match(k0, k2)], na.rm = TRUE)
addchk(sprintf("C1 duplicate keys U0 %d, U2 %d; keys only in U0 %d, only in U2 %d; in_pair differs %d", dup0, dup2, only0, only2, ip_diff))
stopifnot(identical(k0, k2))  # same order after setkey, so the forms line up row by row

# ---- one row per unit (U0 and U2 values side by side) -------------------------------------------------
W <- u0[, .(dataset_id, arm, major, chrom, base_id, group, rate_id, in_pilot, class_p, gain_obs, loss_obs, gain_is_major, loss_is_major,
            marked_side, n_major, is_form_ref0 = is_form_ref, theta0 = theta,
            eg0 = err_gain, el0 = err_loss, eu0 = err_unf)]
W[, `:=`(eg2 = u2$err_gain, el2 = u2$err_loss, eu2 = u2$err_unf, theta2 = u2$theta, form_reference = u2$form_reference,
         is_form_ref2 = u2$is_form_ref)]
rm(U, u0, u2, k0, k2); gc(FALSE)
# form_reference per data set (the U2 rows carry it)
refs <- unique(W[!is.na(form_reference), .(dataset_id, form_reference)])
nref <- refs[, .N, by = dataset_id]
W[, ref := refs$form_reference[match(dataset_id, refs$dataset_id)]]
# copy number of chrom in major and in the reference
um <- unique(c(W$major, W$ref[!is.na(W$ref)]))
mm <- do.call(rbind, strsplit(um, ".", fixed = TRUE)); stopifnot(length(unique(nchar(um) * 0 + ncol(mm))) == 1L)
W[, Kc := as.integer(mm[cbind(match(major, um), chrom)])]
W[, rc := as.integer(mm[cbind(match(ref, um), chrom)])]
W[, hinge := fifelse(Kc == rc, "at", "off")]
W[, one := class_p %in% c("gain_only", "loss_only")]
W[, nside := fifelse(class_p == "both", 2L, fifelse(one, 1L, 0L))]
W[, inf_major := fifelse(class_p == "gain_only", gain_is_major, fifelse(class_p == "loss_only", loss_is_major, NA))]
W[, dsarm := paste(dataset_id, arm, sep = "||")]
W[, dsarm_i := as.integer(factor(dsarm))]

# ---- checks on class, arms -------------------------------------------------------------------------------
cls <- fifelse(W$gain_obs & W$loss_obs, "both", fifelse(W$gain_obs, "gain_only", fifelse(W$loss_obs, "loss_only", "none")))
addchk(sprintf("C7 class_p vs flags: rows read %d, mismatches %d", nrow(W), sum(cls != W$class_p)))
# C8: same class for the same unit in every arm of its data set
cc <- W[, .(nc = uniqueN(class_p), na = .N), by = .(dataset_id, major, chrom)]
addchk(sprintf("C8 units appearing in 2+ arms: %d; with differing class: %d", sum(cc$na > 1), sum(cc$nc > 1)))
# C10 references per data set
dsall <- unique(W$dataset_id)
nrefs <- nref$N[match(dsall, nref$dataset_id)]
addchk(sprintf("C10 data sets %d; with 2+ different references %d; with none %d", length(dsall), sum(nrefs > 1, na.rm = TRUE), sum(is.na(nrefs))))
# C3: is_form_ref vs major == reference
isfr <- W$is_form_ref2
addchk(sprintf("C3 U2 rows with is_form_ref TRUE: %d; U0 rows with TRUE: %d; is_form_ref differs from (major==ref): %d ; units with is_form_ref not at_hinge: %d",
               sum(isfr, na.rm = TRUE), sum(W$is_form_ref0, na.rm = TRUE),
               sum(isfr != (W$major == W$ref), na.rm = TRUE), sum(isfr %in% TRUE & W$hinge != "at")))

# ---- readings -----------------------------------------------------------------------------------------
P3 <- c("iso", "chr", "ctx"); LIT <- c("lit1", "lit2", "lit3")
READ <- list(main = W[group %in% P3 & arm == "oracle" & rate_id %in% LIT],
             default_arm = W[group %in% P3 & arm == "default" & rate_id %in% LIT],
             r1 = W[group %in% P3 & arm == "both" & rate_id == "r1"])
READ$pilot_in <- READ$main[in_pilot == TRUE]
LEVELS <- c("all", "at_hinge", "off_hinge", "off_hinge_inf_major", "off_hinge_inf_nonmajor")
addchk(sprintf("C2 units without a hinge (no reference or no copy number), by reading: %s",
               paste(sprintf("%s %d", names(READ), sapply(READ, function(d) sum(is.na(d$hinge)))), collapse = "; ")))

# ---- bootstrap (own code from the rule) ------------------------------------------------------------------
seed_of <- function(key) {
  h <- digest(paste0("karst_next|", key), algo = "sha256", serialize = FALSE)
  as.integer((strtoi(substr(h, 1, 4), 16L) * 65536 + strtoi(substr(h, 5, 8), 16L)) %% (2^31 - 1))
}
boot_ci <- function(vals, ids, key, B = 10000L) {
  o <- order(ids, method = "radix"); v <- vals[o]; v <- v[is.finite(v)]; n <- length(v)
  if (n < 5L) return(list(n = n, median = NA_real_, lo = NA_real_, hi = NA_real_, seed = seed_of(key)))
  med <- median(v)
  if (n == 5L) return(list(n = n, median = med, lo = min(v), hi = max(v), seed = seed_of(key)))
  had <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  if (had) old <- get(".Random.seed", envir = globalenv())
  sd <- seed_of(key)
  set.seed(sd, kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
  idx <- sample.int(n, n * B, replace = TRUE)
  m <- apply(matrix(v[idx], nrow = B), 1L, median)
  q <- stats::quantile(m, c(0.025, 0.975), type = 7, names = FALSE)
  if (had) assign(".Random.seed", old, envir = globalenv()) else rm(".Random.seed", envir = globalenv())
  list(n = n, median = med, lo = q[1], hi = q[2], seed = sd)
}
word_of <- function(m, lo, hi, n, t) {
  if (n < 5 || !is.finite(m) || !is.finite(lo) || !is.finite(hi)) return("open")
  if (m > 1 + t && lo > 1) return("cost")
  if (m < 1 - t && hi < 1) return("help")
  if (lo >= 1 - t && hi <= 1 + t) return("none")
  "open"
}
sign_of <- function(lo, hi, n) {
  if (n < 5 || !is.finite(lo) || !is.finite(hi)) return("too little to tell")
  if (lo > 1) "higher" else if (hi < 1) "lower" else "no difference shown"
}
near_bound <- function(lo, hi, t) {
  if (!is.finite(lo) || !is.finite(hi)) return(FALSE)
  b <- c(1 - t, 1, 1 + t)
  any(abs(lo - b) <= 0.005) || any(abs(hi - b) <= 0.005)
}

# ---- observation tables per reading, level, measure ----------------------------------------------------------
lev_mask <- function(d, level, kind) {   # kind "unit" (one-sided units) or "side" (informed sides; has col side_major)
  switch(level, all = rep(TRUE, nrow(d)), at_hinge = d$hinge == "at", off_hinge = d$hinge == "off",
         off_hinge_inf_major = d$hinge == "off" & (if (kind == "unit") d$inf_major else d$side_major),
         off_hinge_inf_nonmajor = d$hinge == "off" & !(if (kind == "unit") d$inf_major else d$side_major))
}
make_obs <- function(d) {
  cu <- d[one == TRUE, .(base_id, dataset_id, hinge, inf_major, eF = eu2, e0 = eu0)]
  g <- d[gain_obs == TRUE, .(base_id, dataset_id, hinge, side_major = gain_is_major, eF = eg2, e0 = eg0)]
  l <- d[loss_obs == TRUE, .(base_id, dataset_id, hinge, side_major = loss_is_major, eF = el2, e0 = el0)]
  list(Cu = cu, Ci = rbind(g, l))
}
base_values <- function(o) {   # per-base values with the base rule
  if (!nrow(o)) return(data.table(base_id = integer(), value = numeric(), n_sides = integer(), n_datasets = integer(), E_F = numeric(), E_0 = numeric()))
  b <- o[, .(n_sides = .N, n_datasets = uniqueN(dataset_id), E_F = sqrt(mean(eF^2)), E_0 = sqrt(mean(e0^2))), by = base_id]
  b <- b[n_sides >= 20 & n_datasets >= 3 & E_0 > 0]
  b[, value := E_F / E_0]
  setorder(b, base_id); b[]
}
TOL <- c(Cu = 0.05, Ci = 0.02)
cellL <- list(); baseL <- list(); cntL <- list()
for (rd in names(READ)) {
  d <- READ[[rd]]; ob <- make_obs(d)
  for (lv in LEVELS) {
    # counts (units of the level)
    if (lv %in% c("all", "at_hinge", "off_hinge")) {
      m <- lev_mask(d, lv, "unit"); dd <- d[m]
      inf_sides <- sum(dd$nside)
      cnt <- data.table(reading = rd, level = lv, n_units = nrow(dd), n_one_sided = sum(dd$one), n_both_sided = sum(dd$class_p == "both"),
                        n_neither_side = sum(dd$class_p == "none"), n_informed_sides = inf_sides,
                        n_bases_with_units = uniqueN(dd$base_id), n_datasets = uniqueN(dd$dataset_id))
    } else {
      m <- lev_mask(d[one == TRUE], lv, "unit"); dd <- d[one == TRUE][m]
      sm <- ob$Ci[hinge == "off" & (if (lv == "off_hinge_inf_major") side_major else !side_major)]
      cnt <- data.table(reading = rd, level = lv, n_units = nrow(dd), n_one_sided = nrow(dd), n_both_sided = NA_integer_,
                        n_neither_side = NA_integer_, n_informed_sides = nrow(sm),
                        n_bases_with_units = uniqueN(dd$base_id), n_datasets = uniqueN(dd$dataset_id))
    }
    cntL[[length(cntL) + 1L]] <- cnt
    for (ms in c("Cu", "Ci")) {
      o <- ob[[ms]]; o <- o[lev_mask(o, lv, if (ms == "Cu") "unit" else "side")]
      bv <- base_values(o)
      if (nrow(bv)) baseL[[length(baseL) + 1L]] <- cbind(data.table(reading = rd, level = lv, measure = ms), bv[, .(base_id, value, n_sides, n_datasets, E_F, E_0)])
      key <- sprintf("d1|table|%s|cell|%s|%s|%s|U2", LAB, rd, lv, ms)
      bs <- boot_ci(bv$value, bv$base_id, key)
      ov <- o[base_id %in% bv$base_id]
      t <- TOL[[ms]]
      w <- word_of(bs$median, bs$lo, bs$hi, bs$n, t)
      nb <- near_bound(bs$lo, bs$hi, t)
      r <- data.table(reading = rd, level = lv, measure = ms, n_base = bs$n, n_units = nrow(ov), n_datasets = uniqueN(ov$dataset_id),
                      median = bs$median, lo = bs$lo, hi = bs$hi,
                      pooled = if (nrow(o)) sqrt(mean(o$eF^2)) / sqrt(mean(o$e0^2)) else NA_real_,
                      status = if (bs$n >= 5L) "ok" else "too_few_bases", t = t, word = w, sign_word = sign_of(bs$lo, bs$hi, bs$n), end_near_bound = nb,
                      lo_200k = NA_real_, hi_200k = NA_real_, word_200k = NA_character_, word_differs = NA, key_ = key, seed = bs$seed)
      if (nb) {
        b2 <- boot_ci(bv$value, bv$base_id, key, B = 200000L)
        r[, `:=`(lo_200k = b2$lo, hi_200k = b2$hi, word_200k = word_of(bs$median, b2$lo, b2$hi, bs$n, t))]
        r[, word_differs := word_200k != word]
      }
      cellL[[length(cellL) + 1L]] <- r
    }
  }
  cat("reading", rd, "done\n")
}
CNT <- rbindlist(cntL); BASE <- rbindlist(baseL); CELL <- rbindlist(cellL); setnames(CELL, "key_", "key")
saveRDS(list(CNT = CNT, BASE = BASE, CELL = CELL), file.path(OUT, "stage_a.rds"))
fwrite(CNT, file.path(OUT, "mine_counts.tsv"), sep = "\t"); fwrite(BASE, file.path(OUT, "mine_base.tsv"), sep = "\t")
fwrite(CELL, file.path(OUT, "mine_cell.tsv"), sep = "\t")
cat("stage A written\n")

# =============================== stage B ===============================================================
# ---- shares of wrongly low / high at the side without data -------------------------------------------------
shL <- list(); taoL <- list(); d1L <- list()
# D1 class and crossed, over all rows of W (evidence inside one data set and arm)
kk <- function(ds, ch, n) (as.numeric(ds) * 100 + ch) * 1000 + n
Wg <- W[gain_obs == TRUE]; Wl <- W[loss_obs == TRUE]
Sg <- unique(kk(Wg$dsarm_i, Wg$chrom, Wg$Kc)); Sl <- unique(kk(Wl$dsarm_i, Wl$chrom, Wl$Kc))
# M(c): copy numbers of c over the distinct major labels of the data set's units (a label counts at every chromosome, with or without a unit there)
dm_u <- unique(W[, .(dsarm_i, major)])
dm_u[, mi := match(major, um)]
mxl <- dm_u[, {k <- mm[mi, , drop = FALSE]; storage.mode(k) <- "integer"; list(chrom = seq_len(ncol(k)), maxM = apply(k, 2L, max), minM = apply(k, 2L, min))}, by = dsarm_i]
mx <- mxl
W[mx, `:=`(maxM = i.maxM, minM = i.minM), on = .(dsarm_i, chrom)]
W[, d1_class := NA_character_]
W[class_p == "loss_only", `:=`(fwd = kk(dsarm_i, chrom, Kc) %in% Sg, back = kk(dsarm_i, chrom, Kc + 1L) %in% Sl, crossed = maxM >= Kc + 1L)]
W[class_p == "gain_only", `:=`(fwd = kk(dsarm_i, chrom, Kc) %in% Sl, back = kk(dsarm_i, chrom, Kc - 1L) %in% Sg, crossed = minM <= Kc - 1L)]
W[one == TRUE, d1_class := fifelse(fwd & back, "both", fifelse(fwd, "fwd", fifelse(back, "back", "none")))]
# re-bind readings with the new columns
P3 <- c("iso", "chr", "ctx")
READ <- list(main = W[group %in% P3 & arm == "oracle" & rate_id %in% LIT],
             default_arm = W[group %in% P3 & arm == "default" & rate_id %in% LIT],
             r1 = W[group %in% P3 & arm == "both" & rate_id == "r1"])
READ$pilot_in <- READ$main[in_pilot == TRUE]

for (rd in names(READ)) {
  d <- READ[[rd]]
  for (lv in LEVELS) {
    du <- d[one == TRUE]; du <- du[lev_mask(du, lv, "unit")]
    n <- nrow(du)
    shL[[length(shL) + 1L]] <- data.table(reading = rd, level = lv, n_units = n,
      n_low_U0 = sum(du$eu0 < -du$theta0), n_low_U2 = sum(du$eu2 < -du$theta2),
      n_high_U0 = sum(du$eu0 > du$theta0), n_high_U2 = sum(du$eu2 > du$theta2))
    # Tao's point
    tu <- du[marked_side %in% c("informed", "both")]
    tu[, `:=`(l0 = eu0 < -theta0, l2 = eu2 < -theta2)]
    b <- tu[, .(n = .N, nds = uniqueN(dataset_id), s0 = mean(l0), s2 = mean(l2)), by = base_id][n >= 20 & nds >= 3]
    b[, diff := s2 - s0]
    key <- sprintf("d1|table|%s|evt|%s|%s|low_evt_diff|U2", LAB, rd, lv)
    bs <- boot_ci(b$diff, b$base_id, key)
    wd <- if (nrow(tu) < 100 || bs$n < 5) "too little to tell" else if (bs$hi < 0) "lower" else if (bs$lo > 0) "higher" else "no difference shown"
    taoL[[length(taoL) + 1L]] <- data.table(reading = rd, level = lv, n_units = nrow(tu), n_units_in_bases = sum(b$n), n_base = bs$n,
      share_U0 = if (nrow(tu)) mean(tu$l0) else NA_real_, share_U2 = if (nrow(tu)) mean(tu$l2) else NA_real_,
      median_diff = bs$median, lo = bs$lo, hi = bs$hi, word = wd,
      low_U0_only = sum(tu$l0 & !tu$l2), low_U2_only = sum(!tu$l0 & tu$l2), low_both = sum(tu$l0 & tu$l2), low_neither = sum(!tu$l0 & !tu$l2), key_ = key)
    # D1
    for (cl in c("fwd", "back", "both", "none")) for (cr in c("any", "TRUE", "FALSE")) {
      x <- du[d1_class == cl]
      if (cr == "TRUE") x <- x[crossed == TRUE] else if (cr == "FALSE") x <- x[crossed == FALSE]
      d1L[[length(d1L) + 1L]] <- data.table(reading = rd, level = lv, d1_class = cl, crossed = cr, n_units = nrow(x),
        n_datasets = uniqueN(x$dataset_id), n_bases = uniqueN(x$base_id),
        bound = if (cl == "none" && cr == "FALSE") "upper_bound" else "exact", share_of_level = nrow(x) / n)
    }
  }
}
SH <- rbindlist(shL); SH[, `:=`(share_low_U0 = n_low_U0 / n_units, share_low_U2 = n_low_U2 / n_units, share_high_U0 = n_high_U0 / n_units, share_high_U2 = n_high_U2 / n_units)]
TAO <- rbindlist(taoL); setnames(TAO, "key_", "key"); D1 <- rbindlist(d1L)
# C6: the four classes add up; crossed TRUE + FALSE is the whole
c6a <- D1[crossed == "any", .(s = sum(n_units)), by = .(reading, level)]
c6b <- merge(c6a, CNT[, .(reading, level, n_one_sided)], by = c("reading", "level"))
c6c <- dcast(D1[crossed != "any"], reading + level + d1_class ~ crossed, value.var = "n_units")
c6d <- merge(c6c, D1[crossed == "any", .(reading, level, d1_class, a = n_units)], by = c("reading", "level", "d1_class"))
addchk(sprintf("C6 D1 classes add up to the one-sided units: %d (reading,level) pairs, %d where not; (reading,level,class) cells where TRUE+FALSE is not the whole: %d",
               nrow(c6b), sum(c6b$s != c6b$n_one_sided), sum(c6d$`TRUE` + c6d$`FALSE` != c6d$a)))

# ---- C4 / reported sums ---------------------------------------------------------------------------------------
dm <- READ$main
addchk(sprintf("C4 main cell: one-sided units %d (at %d + off %d); informed sides %d (at %d + off %d)",
               sum(dm$one), sum(dm$one & dm$hinge == "at"), sum(dm$one & dm$hinge == "off"), sum(dm$nside),
               sum(dm$nside[dm$hinge == "at"]), sum(dm$nside[dm$hinge == "off"])))
addchk(sprintf("reported: main cell, one-sided units at the reference karyotype: %d", sum(dm$one & dm$major == dm$ref)))
addchk(sprintf("C3b units at the reference in the readings (U2 is_form_ref TRUE): main %d, default %d, r1 %d, all rows of table %d; not at_hinge among reading units: %d",
               sum(READ$main$is_form_ref2, na.rm = TRUE), sum(READ$default_arm$is_form_ref2, na.rm = TRUE), sum(READ$r1$is_form_ref2, na.rm = TRUE),
               sum(W$is_form_ref2, na.rm = TRUE), sum(unlist(lapply(READ, function(d) d$is_form_ref2 %in% TRUE & d$hinge != "at")))))

# ---- sums after the rule, by base (main) ----------------------------------------------------------------------
bm <- CELL[reading == "main"]
BS <- BASE[reading == "main"]
sar <- dm[, .(n_one_sided_before = sum(one), n_informed_sides_before = sum(nside)), by = base_id]
getn <- function(ms, lv) { x <- BS[measure == ms & level == lv, .(base_id, n = n_sides)]; x }
for (ms in c("Cu", "Ci")) for (lv in c("all", "at_hinge", "off_hinge")) {
  x <- getn(ms, lv); nm <- paste0("n_", ms, "_", c(all = "all", at_hinge = "at", off_hinge = "off")[[lv]])
  sar[x, (nm) := i.n, on = "base_id"]; sar[is.na(get(nm)), (nm) := 0L]
}
sar[, `:=`(diff_Cu_levels = n_Cu_all - (n_Cu_at + n_Cu_off), diff_Ci_levels = n_Ci_all - (n_Ci_at + n_Ci_off))]
setcolorder(sar, c("base_id", "n_one_sided_before", "n_Cu_all", "n_Cu_at", "n_Cu_off", "n_informed_sides_before", "n_Ci_all", "n_Ci_at", "n_Ci_off", "diff_Cu_levels", "diff_Ci_levels"))
setorder(sar, base_id)
addchk(sprintf("reported: main cell after the rule: units counted at the two hinge levels of Cu: %d of %d one-sided (difference %d; bases with a difference: %d); Ci: %d of %d (difference %d; bases with a difference %d)",
               sum(sar$n_Cu_at + sar$n_Cu_off), sum(sar$n_one_sided_before), sum(sar$n_one_sided_before) - sum(sar$n_Cu_at + sar$n_Cu_off), sum(sar$n_one_sided_before != sar$n_Cu_at + sar$n_Cu_off),
               sum(sar$n_Ci_at + sar$n_Ci_off), sum(sar$n_informed_sides_before), sum(sar$n_informed_sides_before) - sum(sar$n_Ci_at + sar$n_Ci_off), sum(sar$n_informed_sides_before != sar$n_Ci_at + sar$n_Ci_off)))

# ---- hng -------------------------------------------------------------------------------------------------------
avg_ids <- SEL[stratum %in% c("avg_core", "avg_ext"), dataset_id]
da <- dm[dataset_id %in% avg_ids]
dau <- da[one == TRUE]
cuoff <- base_values(make_obs(da)$Cu[hinge == "off"])
HNG <- data.table(n_avg_in_select = length(avg_ids), n_avg_expected = 368L, n_avg_with_pair_units = uniqueN(da$dataset_id),
  n_bases_with_units = uniqueN(da$base_id), n_one_sided_at_hinge = sum(dau$hinge == "at"), n_one_sided_off_hinge = sum(dau$hinge == "off"),
  n_one_sided_off_hinge_inf_major = sum(dau$hinge == "off" & dau$inf_major), n_one_sided_off_hinge_inf_nonmajor = sum(dau$hinge == "off" & !dau$inf_major),
  n_base_Cu_off_hinge = nrow(cuoff))
HNG[, `:=`(rule_units = n_one_sided_off_hinge < 200L, rule_bases = n_base_Cu_off_hinge < 10L)]
HNG[, `:=`(draw_hng = rule_units | rule_bases, threshold_units = 200L, threshold_bases = 10L)]
addchk(sprintf("reported: stage 3 avg: %d data sets in the select table (expected 368)", length(avg_ids)))

# ---- chk_base: against stage 4's base table -------------------------------------------------------------------
cb <- list()
B4s <- B4[group_set == "pool3" & unit_set == "pair" & form == "U2" & measure %in% c("Cu", "Ci")]
spec <- list(main = B4s[arm == "oracle" & rate_set == "lit1-3" & split_by == "none" & level == "all"],
             default_arm = B4s[arm == "default" & rate_set == "lit1-3" & split_by == "none" & level == "all"],
             r1 = B4s[arm == "both" & rate_set == "r1" & split_by == "none" & level == "all"],
             pilot_in = B4s[arm == "oracle" & rate_set == "lit1-3" & split_by == "pilot" & level == "in"])
for (rd in names(spec)) for (ms in c("Cu", "Ci")) {
  s <- spec[[rd]][measure == ms]; m <- BASE[reading == rd & level == "all" & measure == ms]
  mg <- merge(m, s, by = "base_id", all = TRUE, suffixes = c(".m", ".s"))
  cb[[length(cb) + 1L]] <- data.table(reading = rd, measure = ms, n_stage4_bases = nrow(s), n_here_bases = nrow(m),
    same_bases = nrow(mg[!is.na(value.m) & !is.na(value.s)]) == nrow(s) && nrow(s) == nrow(m),
    max_abs_diff_value = max(abs(mg$value.m - mg$value.s), na.rm = TRUE),
    max_abs_diff_counts = max(abs(mg$n_sides.m - mg$n_sides.s), abs(mg$n_datasets.m - mg$n_datasets.s), na.rm = TRUE), pass = NA)
}
CB <- rbindlist(cb); CB[, pass := same_bases & max_abs_diff_value <= 1e-10 & max_abs_diff_counts == 0]
addchk(sprintf("C5 per-base Cu and Ci equal stage 4's base table: %d of %d pairs pass; largest value difference %.3g", sum(CB$pass), nrow(CB), max(CB$max_abs_diff_value)))

# ---- split counts (8.1) --------------------------------------------------------------------------------------------
Wa <- W   # all arms
stepsI <- rbind(unique(Wa[gain_obs == TRUE, .(dsarm_i, chrom, step = Kc)]), unique(Wa[loss_obs == TRUE, .(dsarm_i, chrom, step = Kc - 1L)]))
stepsI <- unique(stepsI)
cr <- mxl[maxM > minM]
stepsX <- cr[, .(step = seq.int(minM, maxM - 1L)), by = .(dsarm_i, chrom, minM, maxM)][, .(dsarm_i, chrom, step)]
stepsA <- unique(rbind(stepsI, stepsX))
nI <- stepsI[, .(nI = .N), by = .(dsarm_i, chrom)]; nA <- stepsA[, .(nA = .N), by = .(dsarm_i, chrom)]
chromT <- copy(mxl)
chromT[nI, nI := i.nI, on = .(dsarm_i, chrom)]; chromT[nA, nA := i.nA, on = .(dsarm_i, chrom)]
chromT[is.na(nI), nI := 0L]; chromT[is.na(nA), nA := 0L]
bt <- Wa[, .(between = any((gain_obs & gain_is_major) | (loss_obs & loss_is_major)), unitc = any(class_p == "both")), by = .(dsarm_i, chrom)]
chromT[bt, `:=`(between = i.between, unitc = i.unitc), on = .(dsarm_i, chrom)]
chromT[, case := fifelse(nA < 2L, NA_character_, fifelse(maxM - minM >= 2L, "span", fifelse(between, "between", fifelse(unitc, "unit", "apart"))))]
ds_sp <- chromT[, .(n_split_chrom_units = sum(nI >= 2L), n_split_chrom = sum(nA >= 2L), n_split_pairs = sum(choose(nA, 2L)),
                    n_case_span = sum(case %in% "span"), n_case_between = sum(case %in% "between"), n_case_unit = sum(case %in% "unit"), n_case_apart = sum(case %in% "apart")), by = dsarm_i]
dsinfo <- unique(Wa[, .(dsarm_i, dataset_id, arm, base_id, group, rate_id, in_pilot)])
SPD <- merge(dsinfo, ds_sp, by = "dsarm_i", all.x = TRUE)
SPD[, silent := n_split_chrom == 0L]; SPD[, `:=`(bound_counts = "lower_bound", bound_silent = "upper_bound")]
rd_sets <- list(main = SPD[group %in% P3 & arm == "oracle" & rate_id %in% LIT], default_arm = SPD[group %in% P3 & arm == "default" & rate_id %in% LIT],
                r1 = SPD[group %in% P3 & arm == "both" & rate_id == "r1"])
rd_sets$pilot_in <- rd_sets$main[in_pilot == TRUE]
SPD_out <- rbind(rd_sets$main, rd_sets$default_arm, rd_sets$r1)[, .(dataset_id, arm, base_id, group, rate_id, in_pilot, n_split_chrom_units, n_split_chrom, n_split_pairs,
                n_case_span, n_case_between, n_case_unit, n_case_apart, silent, bound_counts, bound_silent)]
msr <- c("n_split_chrom_units", "n_split_chrom", "n_split_pairs", "n_case_span", "n_case_between", "n_case_unit", "n_case_apart")
sumL <- list(); distL <- list()
for (rd in names(rd_sets)) {
  s <- rd_sets[[rd]]
  for (m in msr) {
    v <- s[[m]]; q <- quantile(v, c(0, .25, .5, .75, 1), type = 7, names = FALSE)
    sumL[[length(sumL) + 1L]] <- data.table(reading = rd, measure = m, n_datasets = length(v), min = q[1], q25 = q[2], median = q[3], q75 = q[4], max = q[5], mean = mean(v), sum = sum(v), bound = "lower_bound")
    if (m %in% c("n_split_chrom_units", "n_split_chrom", "n_split_pairs")) {
      tb <- as.data.table(table(v)); distL[[length(distL) + 1L]] <- data.table(reading = rd, measure = m, value = as.numeric(tb$v), n_datasets = tb$N, bound = "lower_bound")
    }
  }
  sumL[[length(sumL) + 1L]] <- data.table(reading = rd, measure = "silent_share", n_datasets = nrow(s), min = NA_real_, q25 = NA_real_, median = NA_real_, q75 = NA_real_, max = NA_real_, mean = mean(s$silent), sum = sum(s$silent), bound = "upper_bound")
}
SPS <- rbindlist(sumL); SPDist <- rbindlist(distL)
addchk(sprintf("reported: main cell data sets silent on the split (n_split_chrom = 0): %d of %d (share %.4f)", sum(rd_sets$main$silent), nrow(rd_sets$main), mean(rd_sets$main$silent)))
dd1 <- D1[reading == "main" & level == "all" & crossed == "any"]
addchk(sprintf("reported D1 main all: fwd %d, back %d, both %d, none %d; none with crossed FALSE %d", dd1[d1_class == "fwd", n_units], dd1[d1_class == "back", n_units], dd1[d1_class == "both", n_units], dd1[d1_class == "none", n_units],
               D1[reading == "main" & level == "all" & d1_class == "none" & crossed == "FALSE", n_units]))

# ---- reference counts ----------------------------------------------------------------------------------------------
dsx <- W[, .(group = group[1], in_pilot = any(in_pilot), nref = uniqueN(form_reference[!is.na(form_reference)]),
             nmaj_vals = uniqueN(n_major[!is.na(n_major)]), nmaj = if (any(!is.na(n_major))) n_major[!is.na(n_major)][1] else NA_integer_,
             ref = ref[1], n_umajor = uniqueN(major), ref_is_a_major = any(major == ref[1], na.rm = TRUE),
             only_major_is_ref = uniqueN(major) == 1L && all(major == ref[1])), by = dataset_id]
fd <- unique(FITS[, .(dataset_id, group, in_pilot = in_pilot)])
fd <- fd[, .(group = group[1], in_pilot = any(in_pilot)), by = dataset_id]
rcL <- list()
for (sc in c("all", "pilot")) for (gr in c("all", "bg-G", "bg-MG", "chr", "ctx", "iso")) {
  s <- dsx[(sc == "all" | in_pilot) & (gr == "all" | group == gr)]
  f <- fd[(sc == "all" | in_pilot) & (gr == "all" | group == gr)]
  rcL[[length(rcL) + 1L]] <- data.table(scope = sc, group = gr, n_datasets = nrow(s), n_without_reference = sum(s$nref == 0L), n_multiple_references = sum(s$nref > 1L),
    n_n_major_known = sum(!is.na(s$nmaj)), n_n_major_na = sum(is.na(s$nmaj)), n_n_major_conflict = sum(s$nmaj_vals > 1L),
    n_one_major_is_r = sum(s$nmaj %in% 1L & s$nmaj_vals == 1L & s$only_major_is_ref), kind_one_major_is_r = "exact",
    n_one_major_is_r_table_bound = sum(s$only_major_is_ref), n_ref_not_a_unit_major = sum(!s$ref_is_a_major), kind_ref_not_a_major = "upper_bound",
    n_no_units = sum(!(f$dataset_id %in% s$dataset_id)))
}
RC <- rbindlist(rcL)
# ---- fits context ----------------------------------------------------------------------------------------------------
f2 <- FITS[form == "U2"]
fcx <- function(rd, d) data.table(reading = rd, n_U2_fits = nrow(d), n_status_ok = sum(d$status == "ok"), n_file_state_ok = sum(d$file_state == "ok"), n_datasets = uniqueN(d$dataset_id))
FC <- rbind(fcx("main", f2[arm == "oracle" & rate_id %in% LIT & group %in% P3]), fcx("default_arm", f2[arm == "default" & rate_id %in% LIT & group %in% P3]),
            fcx("r1", f2[arm == "both" & rate_id == "r1" & group %in% P3]), fcx("pilot_in", f2[arm == "oracle" & rate_id %in% LIT & group %in% P3 & in_pilot == TRUE]))

# ---- write mine, then compare to the stored tables ---------------------------------------------------------------------
mine <- list(counts = CNT, base = BASE, cell = CELL, shares = SH, tao = TAO, d1 = D1, hng = HNG, sums_after_rule = sar, chk_base = CB,
             split_dataset = SPD_out, split_summary = SPS, split_dist = SPDist, ref_counts = RC, fits_context = FC)
CELLW <- CELL[, .(reading, level, measure, n_base, median, lo, hi, t, word, sign_word, end_near_bound, lo_200k, hi_200k, word_200k, word_differs)]
setnames(CELLW, "n_base", "n_base"); mine$words <- CELLW
keysOf <- list(counts = c("reading", "level"), base = c("reading", "level", "measure", "base_id"), cell = c("reading", "level", "measure"),
               shares = c("reading", "level"), tao = c("reading", "level"), d1 = c("reading", "level", "d1_class", "crossed"), hng = character(0),
               sums_after_rule = "base_id", chk_base = c("reading", "measure"), split_dataset = c("dataset_id", "arm"),
               split_summary = c("reading", "measure"), split_dist = c("reading", "measure", "value"), ref_counts = c("scope", "group"),
               fits_context = "reading", words = c("reading", "level", "measure"))
for (nm in names(mine)) fwrite(mine[[nm]], file.path(OUT, sprintf("mine_%s.tsv", nm)), sep = "\t")
cmpL <- list(); disL <- list()
for (nm in names(mine)) {
  st <- fread(file.path(ST, sprintf("l2d_s6r_%s.tsv", nm))); mi <- copy(mine[[nm]])
  ky <- keysOf[[nm]]
  if (!length(ky)) { st[, .row := 1L]; mi[, .row := 1L]; ky <- ".row" }
  # compare as keys of equal type
  for (k in ky) { st[[k]] <- as.character(st[[k]]); mi[[k]] <- as.character(mi[[k]]) }
  mg <- merge(mi, st, by = ky, suffixes = c(".m", ".s"), all = TRUE)
  cols <- setdiff(intersect(sub("\\.m$", "", grep("\\.m$", names(mg), value = TRUE)), sub("\\.s$", "", grep("\\.s$", names(mg), value = TRUE))), ky)
  onlym <- setdiff(names(mi), c(ky, names(st))); onlys <- setdiff(names(st), c(ky, names(mi)))
  nrow_m <- nrow(mi); nrow_s <- nrow(st)
  keysm <- do.call(paste, c(mi[, ..ky], sep = "|")); keyss <- do.call(paste, c(st[, ..ky], sep = "|"))
  nk_only_m <- sum(!(keysm %in% keyss)); nk_only_s <- sum(!(keyss %in% keysm))
  ncomp <- 0L; nbad <- 0L
  for (cn in cols) {
    x <- mg[[paste0(cn, ".m")]]; y <- mg[[paste0(cn, ".s")]]
    if (is.numeric(x) && is.numeric(y)) { bad <- !((is.na(x) & is.na(y)) | (!is.na(x) & !is.na(y) & abs(x - y) <= 1e-10)); mx <- suppressWarnings(max(abs(x - y), na.rm = TRUE)) }
    else { bad <- !((is.na(x) & is.na(y)) | (!is.na(x) & !is.na(y) & as.character(x) == as.character(y))); mx <- NA_real_ }
    ncomp <- ncomp + length(x); nbad <- nbad + sum(bad)
    cmpL[[length(cmpL) + 1L]] <- data.table(table = nm, column = cn, n_compared = length(x), n_disagree = sum(bad), max_abs_diff = mx)
    if (any(bad)) disL[[length(disL) + 1L]] <- cbind(data.table(table = nm, column = cn), mg[bad, ..ky], mine = as.character(x[bad]), stored = as.character(y[bad]))
  }
  cmpL[[length(cmpL) + 1L]] <- data.table(table = nm, column = "<rows/keys: mine, stored, keys only mine, keys only stored>", n_compared = nrow_m, n_disagree = nk_only_m + nk_only_s, max_abs_diff = nrow_s)
  if (length(onlym) || length(onlys)) cat(nm, "columns only mine:", onlym, "| only stored:", onlys, "\n")
}
CMP <- rbindlist(cmpL); DIS <- rbindlist(disL, fill = TRUE)
fwrite(CMP, file.path(OUT, "comparison.tsv"), sep = "\t"); fwrite(DIS, file.path(OUT, "disagreements.tsv"), sep = "\t")
print(CMP[, .(n_compared = sum(n_compared[!grepl("^<", column)]), n_disagree = sum(n_disagree)), by = table])
cat("total disagreements:", sum(CMP$n_disagree), "\n")
writeLines(CHK, file.path(OUT, "my_check_lines.txt"))
# near-bound list
nbl <- CELL[end_near_bound == TRUE, .(reading, level, measure, word, lo, hi, word_200k, lo_200k, hi_200k)]
fwrite(nbl, file.path(OUT, "near_bound.tsv"), sep = "\t")
cat("near-bound words:", nrow(nbl), "; differ:", sum(nbl$word != nbl$word_200k), "\n")
