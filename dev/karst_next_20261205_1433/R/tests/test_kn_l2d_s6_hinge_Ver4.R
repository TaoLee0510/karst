# Ver4 (briefs/L2D_6.0a_v4.md): the tests of test_kn_l2d_s6_hinge_Ver3.R run on the Ver4 files, plus section 4d: the changes after audit 6.0b (C9 and the `avg` split off the hinge, C2 on all readings, C10, bound labels, n_no_units for scope all, the 200,000-resample reference). The Ver1 to Ver3 tests are unchanged.
# Ver3 (briefs/L2D_6.0a_v3.md): the tests of test_kn_l2d_s6_hinge_Ver2.R run on the Ver3 files (adapted where the d1 table now carries `crossed`), plus section 4c: the six differences of design/D2d_U3U4_r2.md section 20 (assertions C7 and C8, `crossed`, the split counts, [6.0-2] and [6.0-5]). The Ver1 and Ver2 tests are unchanged.
# Ver2 (briefs/L2D_6.0a_d1.md): the tests of test_kn_l2d_s6_hinge.R run on the Ver2 files, plus the D1 counts (section 4b) and check C6. test_kn_l2d_s6_hinge.R is unchanged.
# Tests of step 6.0a: R/kn_l2d_s6_hinge_Ver4.R and hpc/l2d_s6_hinge_job_Ver4.sh (line L2d, stage 6, PLAN_L2d_AMENDMENT_3_r3.md 5.1).
#   Rscript R/tests/test_kn_l2d_s6_hinge_Ver4.R
# SYNTHETIC only: a unit table built here from a seeded generator. No stored stage-4 table is read, no population, data set, fit or forecast. The split guard is started (it reads the study's design tables, as every
# script does) and the script is exercised in this process; two runs of the command line (a subprocess each) check the setup order and the refusals. Scratch: a temporary folder outside the study.
# One R process at a time on the Mac (the subprocesses run one after the other); the test stops when less than 300 MiB are free.
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
Sys.setenv(KN_STUDY = study)
fails <- 0L; n_ok <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
free_mib <- function() { v <- tryCatch(system2("vm_stat", stdout = TRUE), error = function(e) character(0)); if (!length(v)) return(Inf)
  pg <- as.numeric(sub(".*page size of ([0-9]+) bytes.*", "\\1", v[1L]))
  g <- function(p) { x <- grep(p, v, value = TRUE); if (length(x)) as.numeric(gsub("[^0-9]", "", x[1L])) else 0 }
  (g("^Pages free") + g("^Pages inactive") + g("^Pages speculative")) * pg / 2^20 }
if (free_mib() < 300) stop("less than 300 MiB free: the test does not run", call. = FALSE)
suppressPackageStartupMessages(library(digest))
for (f in c("kn_split_guard.R", "kn_measures.R", "kn_split_guard_check.R")) source(file.path(study, "R", f))
kn_split_guard_start()
ok(isTRUE(kn_split_guard_active()), "the split guard is active before the script is sourced")
source(file.path(study, "R", "kn_l2d_s6_hinge_Ver4.R"))
tmp <- file.path(tempdir(), "s6r"); dir.create(tmp)
cls <- function(expr) { e <- tryCatch({ expr; NULL }, error = function(e) e); if (is.null(e)) "none" else conditionMessage(e) }

# ---- the synthetic stage-4 unit table ---------------------------------------------------------------------------------------------------------------------
# 3 chromosomes, copy numbers 1 to 3. Per base: iso, chr, ctx at lit1 and lit2 (oracle and default arms), one r1 data set (arm `both`), one data set of a group that is not pooled (bg-G).
make_units <- function(n_base = 8L, seed = 11L) {
  set.seed(seed)
  allk <- as.matrix(expand.grid(1:3, 1:3, 1:3)); lab <- function(m) paste(m[1], m[2], m[3], sep = ".")
  rows <- list(); ds_i <- 0L
  for (b in seq_len(n_base)) {
    specs <- rbind(expand.grid(group = c("iso", "chr", "ctx"), rate = c("lit1", "lit2"), stringsAsFactors = FALSE), data.frame(group = c("chr", "bg-G"), rate = c("r1", "lit1"), stringsAsFactors = FALSE))
    for (k in seq_len(nrow(specs))) {
      ds_i <- ds_i + 1L; id <- sprintf("synds%03d", ds_i)
      pick <- allk[sample(nrow(allk), 5L), , drop = FALSE]; ref <- lab(pick[1L, ]); majors <- apply(pick, 1L, lab)
      arms <- if (specs$rate[k] == "r1") "both" else c("oracle", "default")
      pilot <- ds_i %% 3L == 0L
      base_units <- do.call(rbind, lapply(majors, function(m) data.frame(major = m, chrom = 1:3, stringsAsFactors = FALSE)))
      n <- nrow(base_units)
      go <- runif(n) < 0.6; lo <- runif(n) < 0.6; go[1:3] <- c(TRUE, FALSE, TRUE); lo[1:3] <- c(FALSE, TRUE, TRUE)
      cls_p <- ifelse(go & lo, "both", ifelse(go, "gain_only", ifelse(lo, "loss_only", "none")))
      keep <- cls_p != "none"
      bu <- cbind(base_units, gain_obs = go, loss_obs = lo, class_p = cls_p, gain_is_major = runif(n) < 0.4, loss_is_major = runif(n) < 0.4,
                  marked_side = sample(c("none", "informed", "both", "uninformed"), n, TRUE, prob = c(.5, .2, .2, .1)))[keep, ]
      bu$evt_unit <- bu$class_p %in% c("gain_only", "loss_only") & bu$marked_side %in% c("informed", "both")
      for (arm in arms) {
        nn <- nrow(bu); inpair <- runif(nn) < 0.95
        eg <- rnorm(nn, 0, 0.1); el <- rnorm(nn, 0, 0.1)
        for (fm in c("U0", "U2")) {
          g <- if (fm == "U0") eg else 0.9 * eg + rnorm(nn, 0, 0.03); l <- if (fm == "U0") el else 0.9 * el + rnorm(nn, 0, 0.03)
          if (fm == "U2") g[runif(nn) < 0.02] <- NA_real_
          unf <- ifelse(bu$class_p == "gain_only", l, ifelse(bu$class_p == "loss_only", g, NA_real_))
          rows[[length(rows) + 1L]] <- data.frame(dataset_id = id, base_id = b, group = specs$group[k], rate_id = specs$rate[k], arm = arm, form = fm, major = bu$major, chrom = bu$chrom, theta = 0.08,
                                                  marked_side = bu$marked_side, class_p = bu$class_p, form_reference = if (fm == "U2") ref else NA_character_, gain_obs = bu$gain_obs, loss_obs = bu$loss_obs,
                                                  gain_is_major = bu$gain_is_major, loss_is_major = bu$loss_is_major, evt_unit = bu$evt_unit,
                                                  is_form_ref = if (fm == "U2") bu$major == ref else NA, in_pair = inpair, in_pilot = pilot, n_major = 5L, err_gain = g, err_loss = l, err_unf = unf, stringsAsFactors = FALSE)
        }
      }
    }
  }
  do.call(rbind, rows)
}
U <- make_units(10L)
ok(nrow(U) > 3000L && all(c("U0", "U2") %in% U$form), sprintf("synthetic unit table: %d rows, %d data sets, %d bases", nrow(U), length(unique(U$dataset_id)), length(unique(U$base_id))))

# ---- an independent computation (row by row, no use of the script's functions) -----------------------------------------------------------------------------
oracle <- function(U, rd, lv, me) {
  u0 <- U[U$form == "U0", ]; u2 <- U[U$form == "U2", ]
  k0 <- paste(u0$dataset_id, u0$arm, u0$major, u0$chrom); k2 <- paste(u2$dataset_id, u2$arm, u2$major, u2$chrom); u2 <- u2[match(k0, k2), ]
  rates <- if (rd$rate_set == "r1") "r1" else c("lit1", "lit2", "lit3")
  keep <- u0$arm == rd$arm & u0$rate_id %in% rates & u0$group %in% c("iso", "chr", "ctx") & u2$in_pair & (!rd$pilot_only | u0$in_pilot)
  hinge <- vapply(seq_len(nrow(u0)), function(i) { a <- strsplit(u0$major[i], ".", fixed = TRUE)[[1L]][u0$chrom[i]]; r <- strsplit(u2$form_reference[i], ".", fixed = TRUE)[[1L]][u0$chrom[i]]; if (a == r) "at" else "off" }, "")
  one <- u0$class_p %in% c("gain_only", "loss_only")
  infmaj <- ifelse(u0$class_p == "gain_only", u0$gain_is_major, ifelse(u0$class_p == "loss_only", u0$loss_is_major, NA))
  recs <- list()
  if (me == "Cu") {
    sel <- keep & one
    lvm <- switch(lv, all = TRUE, at_hinge = hinge == "at", off_hinge = hinge == "off", off_hinge_inf_major = hinge == "off" & infmaj %in% TRUE, off_hinge_inf_nonmajor = hinge == "off" & infmaj %in% FALSE)
    sel <- sel & lvm
    for (i in which(sel)) recs[[length(recs) + 1L]] <- c(base = u0$base_id[i], ds = u0$dataset_id[i], e0 = u0$err_unf[i], e2 = u2$err_unf[i])
  } else {
    for (i in which(keep)) for (side in c("gain", "loss")) {
      obs <- if (side == "gain") u0$gain_obs[i] else u0$loss_obs[i]; if (!obs) next
      maj <- if (side == "gain") u0$gain_is_major[i] else u0$loss_is_major[i]
      lvm <- switch(lv, all = TRUE, at_hinge = hinge[i] == "at", off_hinge = hinge[i] == "off", off_hinge_inf_major = hinge[i] == "off" && maj, off_hinge_inf_nonmajor = hinge[i] == "off" && !maj)
      if (!lvm) next
      recs[[length(recs) + 1L]] <- c(base = u0$base_id[i], ds = u0$dataset_id[i], e0 = if (side == "gain") u0$err_gain[i] else u0$err_loss[i], e2 = if (side == "gain") u2$err_gain[i] else u2$err_loss[i])
    }
  }
  if (!length(recs)) return(data.frame(base_id = character(0), value = numeric(0), n_sides = integer(0), n_datasets = integer(0)))
  d <- as.data.frame(do.call(rbind, recs), stringsAsFactors = FALSE); d$e0 <- as.numeric(d$e0); d$e2 <- as.numeric(d$e2)
  d <- d[is.finite(d$e0) & is.finite(d$e2), ]
  out <- lapply(split(d, d$base), function(x) data.frame(base_id = x$base[1L], n_sides = nrow(x), n_datasets = length(unique(x$ds)), den = sum(x$e0^2), num = sum(x$e2^2), stringsAsFactors = FALSE))
  o <- do.call(rbind, out); o <- o[o$n_sides >= 20 & o$n_datasets >= 3 & o$den > 0, ]
  if (!nrow(o)) return(data.frame(base_id = character(0), value = numeric(0), n_sides = integer(0), n_datasets = integer(0)))
  data.frame(base_id = o$base_id, value = sqrt(o$num / o$den), n_sides = o$n_sides, n_datasets = o$n_datasets, stringsAsFactors = FALSE)
}

# ---- 1. the hinge ---------------------------------------------------------------------------------------------------------------------------------------------
cat("== 1. the hinge ==\n")
ok(identical(kn_s6r_copy_at(c("1.2.3", "3.3.1", NA, "2.2.2"), c(1L, 3L, 2L, 4L)), c(1L, 1L, NA, NA)), "copy number of a chromosome from a label; NA for a missing label or a chromosome beyond the label")
W <- kn_s6r_wide(U[U$group %in% c("iso", "chr", "ctx"), ])
ok(all(W$hinge %in% c("at_hinge", "off_hinge")) && sum(W$hinge == "at_hinge") > 0L && sum(W$hinge == "off_hinge") > 0L, "every unit is at_hinge or off_hinge; both occur")
hand <- vapply(seq_len(nrow(W)), function(i) { a <- strsplit(W$major[i], ".", fixed = TRUE)[[1L]][W$chrom[i]]; r <- strsplit(W$form_reference[i], ".", fixed = TRUE)[[1L]][W$chrom[i]]; if (a == r) "at_hinge" else "off_hinge" }, "")
ok(identical(W$hinge, hand), "the split equals a row-by-row hand split of major against form_reference")
ok(all(W$hinge[W$is_form_ref %in% TRUE] == "at_hinge") && sum(W$is_form_ref %in% TRUE) > 0L, "every unit at the reference karyotype is at_hinge")
ok(sum(W$hinge == "at_hinge" & !(W$is_form_ref %in% TRUE)) > 0L, "other majors are at_hinge too at chromosomes where they share the reference's copy number (the point of step 6.0)")
m <- kn_s6r_level_masks(c("at_hinge", "off_hinge", "off_hinge", "off_hinge", NA), c(NA, TRUE, FALSE, TRUE, TRUE), c(TRUE, TRUE, TRUE, FALSE, TRUE))
ok(identical(m$off_hinge_inf_major, c(FALSE, TRUE, FALSE, FALSE, FALSE)) && identical(m$off_hinge_inf_nonmajor, c(FALSE, FALSE, TRUE, FALSE, FALSE)) && identical(m$at_hinge, c(TRUE, FALSE, FALSE, FALSE, FALSE)) &&
     identical(m$off_hinge, c(FALSE, TRUE, TRUE, TRUE, FALSE)), "level masks: sub-levels need off_hinge and a one-sided unit; a missing hinge is in no level but `all`")

# ---- 2. the base rule, the cell rule, the words ---------------------------------------------------------------------------------------------------------
cat("== 2. base rule, cell rule, words ==\n")
b <- c(rep("A", 19), rep("B", 20), rep("C", 20), rep("D", 20), rep("E", 25)); ds <- c(rep(1:3, length.out = 19), rep(1:2, length.out = 20), rep(1:3, length.out = 20), rep(1:4, length.out = 20), rep(1:5, length.out = 25))
e0 <- c(rep(1, 60), rep(0, 20), rep(1, 24)); e0 <- c(rep(1, 19 + 20 + 20), rep(0, 20), rep(1, 25)); ef <- rep(2, length(b))
r <- kn_s6r_ratio_bases(b, ds, ef, e0)
ok(identical(r$base_id, c("C", "E")) && all(abs(r$value - 2) < 1e-12), "base rule: 19 sides (A), 2 data sets (B) and a zero denominator (D) give no value; 20 sides from 3 data sets (C) and 25 from 5 (E) do")
r2 <- kn_s6r_ratio_bases(b, ds, replace(ef, 1:3, NA), e0)
ok(identical(r2$n_sides[r2$base_id == "C"], 20L) && is.null(kn_s6r_ratio_bases(b, ds, rep(NA_real_, length(b)), e0)), "sides with a missing error are left out; no finite side gives NULL")
cs4 <- kn_s6r_cell_stat(letters[1:4], c(1.1, 1.2, 0.9, 1), "d1|table|l2d_s6r|t4"); cs5 <- kn_s6r_cell_stat(letters[1:5], c(1.1, 1.2, 0.9, 1, 1.3), "d1|table|l2d_s6r|t5")
cs8 <- kn_s6r_cell_stat(letters[1:8], c(1.1, 1.2, 0.9, 1, 1.3, 1.05, .95, 1.02), "d1|table|l2d_s6r|t8"); ref8 <- km_boot_median(letters[1:8], c(1.1, 1.2, 0.9, 1, 1.3, 1.05, .95, 1.02), "d1|table|l2d_s6r|t8", n_boot = 10000L)
ok(is.na(cs4$median) && cs4$status == "insufficient", "fewer than 5 bases: no median")
ok(cs5$lo == 0.9 && cs5$hi == 1.3 && cs5$median == 1.1, "exactly 5 bases: the smallest and the largest value are the interval")
ok(cs8$lo == ref8[["ci_low"]] && cs8$hi == ref8[["ci_high"]] && cs8$seed == km_seed("d1|table|l2d_s6r|t8"), "6 or more bases: 10,000 resamples of whole bases with the seed of the key")
ok(identical(kn_s6r_word(1.06, 1.01, 1.12, 10, .05), "cost") && identical(kn_s6r_word(.9, .8, .94, 10, .05), "help") && identical(kn_s6r_word(1.01, .99, 1.03, 10, .05), "none") &&
     identical(kn_s6r_word(1.06, .99, 1.12, 10, .05), "open") && identical(kn_s6r_word(1.2, 1.1, 1.3, 4, .05), "open") && identical(kn_s6r_word(1.03, 1.011, 1.04, 10, .02), "cost"), "words of 6.4: cost, help, none, open; fewer than 5 bases open; tolerance 0.02 for Ci")
ok(identical(kn_s6r_sign_word(1.01, 1.001, 1.02, 10), "higher") && identical(kn_s6r_sign_word(.98, .95, .999, 10), "lower") && identical(kn_s6r_sign_word(1, .9, 1.1, 10), "no difference shown") &&
     identical(kn_s6r_sign_word(1.5, 1.4, 1.6, 4), "too little to tell"), "sign words: higher, lower, no difference shown, too little to tell below 5 bases")
ok(kn_s6r_near_bound(1.0474, 1.0274, .02) == FALSE && kn_s6r_near_bound(.99, 1.0474, .05) == TRUE && kn_s6r_near_bound(.99, 1.02, .02) == TRUE, "end_near_bound: an end within 0.005 of 1 - t, 1 or 1 + t")
ok(identical(kn_s6r_key("cell", "main", "all", "Cu", "U2"), "d1|table|l2d_s6r|cell|main|all|Cu|U2"), "seed keys begin d1|table|l2d_s6r|")

# ---- 3. the whole computation against the independent one ------------------------------------------------------------------------------------------------
cat("== 3. computation ==\n")
rd_all <- KS6$readings
# stage 4's base table, made here from the independent computation (the `all` level, per reading and measure)
mk_s4 <- function(U) {
  rows <- list()
  for (r in seq_len(nrow(rd_all))) for (me in c("Cu", "Ci")) { o <- oracle(U, rd_all[r, ], "all", me)
    if (nrow(o)) rows[[length(rows) + 1L]] <- data.frame(group_set = "pool3", arm = rd_all$arm[r], rate_set = rd_all$rate_set[r], unit_set = "pair", split_by = rd_all$s4_split_by[r], level = rd_all$s4_level[r], form = "U2", measure = me,
                                                         base_id = o$base_id, value = o$value, n_sides = o$n_sides, n_units = o$n_sides, n_datasets = o$n_datasets, stringsAsFactors = FALSE) }
  do.call(rbind, rows)
}
s4base <- mk_s4(U)
fits <- unique(U[U$form == "U2", c("dataset_id", "group", "rate_id", "arm", "form", "in_pilot")]); fits$status <- "ok"; fits$file_state <- "ok"
oracle_counts <- function(U) { main <- rd_all[1L, ]; u0 <- U[U$form == "U0", ]; u2 <- U[U$form == "U2", ]; u2 <- u2[match(paste(u0$dataset_id, u0$arm, u0$major, u0$chrom), paste(u2$dataset_id, u2$arm, u2$major, u2$chrom)), ]
  k <- u0$arm == "oracle" & u0$rate_id %in% c("lit1", "lit2", "lit3") & u0$group %in% c("iso", "chr", "ctx") & u2$in_pair
  c(one_sided = sum(k & u0$class_p %in% c("gain_only", "loss_only")), sides = sum(k & u0$gain_obs) + sum(k & u0$loss_obs)) }
ex <- oracle_counts(U)
avg_ids <- unique(U$dataset_id[U$base_id %in% 1:6 & U$group %in% c("iso", "chr", "ctx") & U$rate_id %in% c("lit1", "lit2")])
res <- kn_s6r_compute(U, fits, s4base, avg_ids, length(avg_ids), expect = c(one_sided = ex[["one_sided"]], sides = ex[["sides"]]))
ok(res$ok, sprintf("all ten checks pass on the synthetic table (%s)", paste(res$checks$pass, collapse = " ")))
T <- res$tables
bb <- T$base; same <- TRUE; nval <- 0L; missing_cells <- 0L
for (r in seq_len(nrow(rd_all))) for (lv in KS6$levels) for (me in c("Cu", "Ci")) {
  o <- oracle(U, rd_all[r, ], lv, me); s <- bb[bb$reading == rd_all$reading[r] & bb$level == lv & bb$measure == me, ]
  o <- o[order(o$base_id), ]; s <- s[order(s$base_id), ]
  if (!identical(o$base_id, s$base_id) || max(abs(c(o$value - s$value, o$n_sides - s$n_sides, o$n_datasets - s$n_datasets)), 0) > 1e-12) { same <- FALSE; cat("  differs:", rd_all$reading[r], lv, me, "\n") }
  nval <- nval + nrow(o); if (!nrow(o)) missing_cells <- missing_cells + 1L
}
ok(same && nval > 100L, sprintf("per-base Cu and Ci of every reading and level (4 x 5 x 2 cells, %d base values) equal the independent row-by-row computation to 1e-12 (the bases with a value are the same)", nval))
ok(missing_cells > 0L && missing_cells < 40L, sprintf("the base rule bites on the synthetic table: %d of 40 cells have no base with a value, the others do", missing_cells))
ce <- T$cell; i <- which(ce$reading == "main" & ce$level == "at_hinge" & ce$measure == "Cu")
o <- oracle(U, rd_all[1L, ], "at_hinge", "Cu")
ok(length(i) == 1L && ce$n_base[i] == nrow(o) && (nrow(o) < 5L || abs(ce$median[i] - median(o$value)) < 1e-12), "a cell: n_base and median equal the independent ones")
ok(all(ce$word[ce$n_base < 5L] == "open") && all(ce$sign_word[ce$n_base < 5L] == "too little to tell") && all(is.na(ce$median[ce$n_base < 5L])), "cells with fewer than 5 bases: word open, sign word too little to tell, no median")
j <- which(ce$n_base >= 6L)[1L]
if (is.finite(j) && !is.na(j)) {
  o <- oracle(U, rd_all[match(ce$reading[j], rd_all$reading), ], ce$level[j], ce$measure[j]); rb <- km_boot_median(o$base_id, o$value, sprintf("d1|table|l2d_s6r|cell|%s|%s|%s|U2", ce$reading[j], ce$level[j], ce$measure[j]), n_boot = 10000L)
  ok(abs(ce$lo[j] - rb[["ci_low"]]) < 1e-12 && abs(ce$hi[j] - rb[["ci_high"]]) < 1e-12, "the interval of a cell with 6 or more bases is km_boot_median of the base values under the key d1|table|l2d_s6r|cell|<reading>|<level>|<measure>|U2")
} else ok(FALSE, "a cell with 6 or more bases exists")
# counts
ct <- T$counts; mc <- ct[ct$reading == "main", ]
ok(mc$n_one_sided[mc$level == "all"] == ex[["one_sided"]] && mc$n_informed_sides[mc$level == "all"] == ex[["sides"]], "main cell counts: one-sided units and informed sides before the base rule equal the independent counts")
ok(mc$n_one_sided[mc$level == "at_hinge"] + mc$n_one_sided[mc$level == "off_hinge"] == mc$n_one_sided[mc$level == "all"] && mc$n_informed_sides[mc$level == "at_hinge"] + mc$n_informed_sides[mc$level == "off_hinge"] == mc$n_informed_sides[mc$level == "all"], "the two hinge levels add up to the whole")
ok(mc$n_one_sided[mc$level == "off_hinge_inf_major"] + mc$n_one_sided[mc$level == "off_hinge_inf_nonmajor"] == mc$n_one_sided[mc$level == "off_hinge"], "within off_hinge the informed side is a major or not: the two add up")
ok(mc$n_units[mc$level == "at_hinge"] + mc$n_units[mc$level == "off_hinge"] == mc$n_units[mc$level == "all"] && mc$n_both_sided[mc$level == "all"] + mc$n_one_sided[mc$level == "all"] + mc$n_neither_side[mc$level == "all"] == mc$n_units[mc$level == "all"], "units: at + off = all; one-sided + both-sided + no-side = all")
sa <- T$sums_after_rule
ok(nrow(sa) == length(unique(U$base_id)) && all(sa$diff_Cu_levels >= 0L) && sum(sa$n_one_sided_before) == ex[["one_sided"]], "sums after the base rule are reported by base (before the rule they add to the count; the differences are non-negative)")
# Tao's point and shares
tao <- T$tao[T$tao$reading == "main" & T$tao$level == "all", ]
u0 <- U[U$form == "U0", ]; u2 <- U[U$form == "U2", ]; u2 <- u2[match(paste(u0$dataset_id, u0$arm, u0$major, u0$chrom), paste(u2$dataset_id, u2$arm, u2$major, u2$chrom)), ]
k <- which(u0$arm == "oracle" & u0$rate_id %in% c("lit1", "lit2", "lit3") & u0$group %in% c("iso", "chr", "ctx") & u2$in_pair & u0$evt_unit & is.finite(u0$err_unf) & is.finite(u2$err_unf))
l0 <- u0$err_unf[k] <= -u0$theta[k]; l2 <- u2$err_unf[k] <= -u2$theta[k]
ok(tao$n_units == length(k) && tao$low_U0_only == sum(l0 & !l2) && tao$low_U2_only == sum(l2 & !l0) && tao$low_both == sum(l0 & l2) && tao$low_neither == sum(!l0 & !l2) && abs(tao$share_U2 - mean(l2)) < 1e-12, "Tao's point: the four pooled counts and the shares equal the independent ones")
sh <- T$shares[T$shares$reading == "main" & T$shares$level == "all", ]; k <- which(u0$arm == "oracle" & u0$rate_id %in% c("lit1", "lit2", "lit3") & u0$group %in% c("iso", "chr", "ctx") & u2$in_pair & u0$class_p %in% c("gain_only", "loss_only") & is.finite(u0$err_unf) & is.finite(u2$err_unf))
ok(sh$n_units == length(k) && sh$n_low_U0 == sum(u0$err_unf[k] <= -0.08) && sh$n_high_U2 == sum(u2$err_unf[k] >= 0.08), "shares wrongly low and wrongly high at the side without data: counts equal the independent ones")
# hng
h <- T$hng
ok(h$n_avg_in_select == length(avg_ids) && h$n_one_sided_off_hinge > 0L && h$draw_hng == (h$rule_units || h$rule_bases) && h$rule_units && h$draw_hng, sprintf("hng rule: %d off-hinge one-sided units in avg (below 200): the stratum is drawn", h$n_one_sided_off_hinge))
KS6_keep <- KS6; KS6$hng_min_units <- 1L; KS6$hng_min_bases <- 1L
h2 <- kn_s6r_hng(W, NULL, avg_ids, length(avg_ids)); KS6 <- KS6_keep
ok(!h2$draw_hng && h2$n_one_sided_off_hinge == h$n_one_sided_off_hinge && h2$n_base_Cu_off_hinge == h$n_base_Cu_off_hinge, "hng rule with low thresholds: not drawn; the counts do not depend on the thresholds")
ok(!any(c("fit_error", "rmse", "err") %in% names(T$hng)), "the hng table holds counts only (no fit error)")
# the main-cell definition
ok(all(T$cell$reading %in% rd_all$reading) && all(c("main", "default_arm", "r1", "pilot_in") %in% T$cell$reading), "readings: main, default_arm, r1, pilot_in")
ok(!any(grepl("bg-G", T$counts$reading)) && all(T$fits$n_U2_fits > 0L), "the group bg-G is not pooled; the fits context counts the planned U2 fits of each reading")

# ---- 4. each check made to fail once ------------------------------------------------------------------------------------------------------------------------
cat("== 4. the checks fail when they should ==\n")
fail_of <- function(res) paste(res$checks$check[!res$checks$pass], collapse = " | ")
r4 <- kn_s6r_compute(U, fits, s4base, avg_ids, expect = c(one_sided = ex[["one_sided"]] + 1L, sides = ex[["sides"]]))
ok(!r4$ok && grepl("C4", fail_of(r4)) && !grepl("C5", fail_of(r4)), "C4: a one-sided count that is not the expected sum fails C4 only")
r4b <- kn_s6r_compute(U, fits, s4base, avg_ids, expect = c(one_sided = ex[["one_sided"]], sides = ex[["sides"]] - 1L))
ok(!r4b$ok && grepl("C4", fail_of(r4b)), "C4: an informed-side count that is not the expected sum fails C4")
s4bad <- s4base; ii <- which(s4bad$split_by == "none" & s4bad$arm == "oracle" & s4bad$measure == "Cu")[1L]; s4bad$value[ii] <- s4bad$value[ii] + 1e-6
r5 <- kn_s6r_compute(U, fits, s4bad, avg_ids, expect = c(one_sided = ex[["one_sided"]], sides = ex[["sides"]]))
ok(!r5$ok && grepl("C5", fail_of(r5)) && !any(r5$checks$pass[1:4] == FALSE), "C5: a stored per-base value that differs by 1e-6 fails C5 only")
s4ok <- s4base; ii <- which(s4ok$split_by == "none" & s4ok$arm == "oracle" & s4ok$measure == "Cu")[1L]; s4ok$value[ii] <- s4ok$value[ii] + 5e-12
r5b <- kn_s6r_compute(U, fits, s4ok, avg_ids, expect = c(one_sided = ex[["one_sided"]], sides = ex[["sides"]]))
ok(r5b$ok, "C5: a difference of 5e-12 is within 1e-10 and passes")
s4miss <- s4base[-which(s4base$split_by == "none" & s4base$arm == "oracle" & s4base$measure == "Ci")[1L], ]
r5c <- kn_s6r_compute(U, fits, s4miss, avg_ids, expect = c(one_sided = ex[["one_sided"]], sides = ex[["sides"]]))
ok(!r5c$ok && grepl("C5", fail_of(r5c)), "C5: a base that stage 4 has and this script lacks (or the reverse) fails C5")
U3 <- U; U3$is_form_ref[which(U3$form == "U2" & U3$is_form_ref %in% FALSE & U3$group == "iso")[1L]] <- TRUE
r3 <- kn_s6r_compute(U3, fits, s4base, avg_ids, expect = c(one_sided = ex[["one_sided"]], sides = ex[["sides"]]))
ok(!r3$ok && grepl("C3", fail_of(r3)), "C3: a unit marked as the reference that is not the reference fails C3")
U3b <- U; ii <- which(U3b$form == "U2" & U3b$is_form_ref %in% FALSE & U3b$group == "iso"); jj <- ii[kn_s6r_copy_at(U3b$major[ii], U3b$chrom[ii]) != kn_s6r_copy_at(U3b$form_reference[ii], U3b$chrom[ii])][1L]
U3b$is_form_ref[jj] <- TRUE
r3b <- kn_s6r_compute(U3b, fits, s4base, avg_ids, expect = c(one_sided = ex[["one_sided"]], sides = ex[["sides"]]))
ok(!r3b$ok && grepl("C3", fail_of(r3b)) && grepl("not at_hinge", r3b$checks$detail[3L]) && !grepl(" 0 of them not at_hinge", r3b$checks$detail[3L]), "C3: a unit marked as the reference that sits off the hinge is reported as not at_hinge")
U2m <- U; ii <- which(U2m$form == "U2" & U2m$dataset_id == U2m$dataset_id[U2m$group == "iso" & U2m$arm == "oracle"][1L] & U2m$arm == "oracle"); U2m$form_reference[ii] <- NA; U2m$is_form_ref[ii] <- NA
r2c <- kn_s6r_compute(U2m, fits, s4base, avg_ids, expect = c(one_sided = ex[["one_sided"]], sides = ex[["sides"]]))
ok(!r2c$ok && grepl("C2", fail_of(r2c)), "C2: a pair-set unit without a form reference has no hinge and fails C2")
U1 <- U; ii <- which(U1$form == "U2" & U1$arm == "oracle" & U1$group == "iso")[1L]; U1$in_pair[ii] <- !U1$in_pair[ii]
r1 <- kn_s6r_compute(U1, fits, s4base, avg_ids, expect = c(one_sided = ex[["one_sided"]], sides = ex[["sides"]]))
ok(!r1$ok && grepl("C1", fail_of(r1)), "C1: a unit whose in_pair differs between U0 and U2 fails C1")
U1b <- U[-which(U$form == "U2" & U$arm == "oracle" & U$group == "iso")[1L], ]
r1b <- kn_s6r_compute(U1b, fits, s4base, avg_ids, expect = c(one_sided = ex[["one_sided"]], sides = ex[["sides"]]))
ok(!r1b$ok && grepl("C1", fail_of(r1b)), "C1: a unit that has a U0 row and no U2 row fails C1")
ok(grepl("missing", cls(kn_s6r_read(file.path(tmp, "nothing.tsv"), c(a = "character")))) || grepl("not found", cls(kn_s6r_read(file.path(tmp, "nothing.tsv"), c(a = "character")))), "an input table that is not there stops with a clear message")


# ---- 4b. the D1 counts (Ver2) ---------------------------------------------------------------------------------------------------------------------------------
cat("== 4b. D1 classes ==\n")
mkw <- function(ds, arm, chrom, n, g, l) data.frame(dataset_id = ds, arm = arm, chrom = chrom, k_c = n, gain_obs = g, loss_obs = l,
                                                    class_p = ifelse(g & l, "both", ifelse(g, "gain_only", ifelse(l, "loss_only", "none"))), stringsAsFactors = FALSE)
# target units: gain_only at n = 2 (the loss side, step 1-2 read backwards, has no data); loss_only at n = 2 (the gain side, step 2-3, has no data)
t1 <- rbind(mkw("d1", "oracle", 1L, 2L, TRUE, FALSE), mkw("d1", "oracle", 1L, 2L, FALSE, TRUE), mkw("d1", "oracle", 1L, 1L, TRUE, FALSE))     # loss side: fwd (n = 2 with loss data) and back (n = 1 with gain data)
ok(identical(kn_s6r_d1_class(t1), c("both", "fwd", "none")), "a unit in two classes (loss side: another major at n with loss data, and another at n - 1 with gain data) is `both`")
t2 <- rbind(mkw("d2", "oracle", 1L, 2L, TRUE, FALSE), mkw("d2", "oracle", 1L, 2L, FALSE, TRUE))
ok(identical(kn_s6r_d1_class(t2), c("fwd", "fwd")), "fwd: a gain_only unit (loss side without data) and a loss_only unit (gain side without data) at the same copy number each find the other's informed side of the same step")
t3 <- rbind(mkw("d3", "oracle", 1L, 2L, TRUE, FALSE), mkw("d3", "oracle", 1L, 1L, TRUE, FALSE))
ok(identical(kn_s6r_d1_class(t3), c("back", "none")), "back for the loss side: another major one copy lower has the gain side (the same step read forwards) informed")
t4 <- rbind(mkw("d4", "oracle", 1L, 2L, TRUE, FALSE), mkw("d4", "oracle", 1L, 2L, TRUE, FALSE), mkw("d4", "oracle", 1L, 1L, FALSE, TRUE), mkw("d4", "oracle", 1L, 3L, FALSE, TRUE), mkw("d4", "oracle", 2L, 2L, FALSE, TRUE),
            mkw("d4x", "oracle", 1L, 2L, FALSE, TRUE), mkw("d4", "default", 1L, 2L, FALSE, TRUE))
cl4 <- kn_s6r_d1_class(t4)
ok(identical(cl4[1:2], c("none", "none")), "a step informed nowhere is `none`: the loss data at n - 1 (the wrong direction), at n + 1, on another chromosome, in another data set or in another arm do not count")
# gain side without data (loss_only unit at n = 2): step 2-3
t5 <- rbind(mkw("e1", "oracle", 1L, 2L, FALSE, TRUE), mkw("e1", "oracle", 1L, 2L, TRUE, FALSE), mkw("e1", "oracle", 1L, 3L, FALSE, TRUE))
ok(identical(kn_s6r_d1_class(t5), c("both", "fwd", "none")), "gain side: another major at n with gain data (fwd) and another at n + 1 with loss data (back) give `both`")
t5 <- t5[-3, ]; ok(identical(kn_s6r_d1_class(t5)[1L], "fwd"), "gain side: fwd alone")
t5b <- rbind(mkw("e2", "oracle", 1L, 2L, FALSE, TRUE), mkw("e2", "oracle", 1L, 3L, FALSE, TRUE)); ok(identical(kn_s6r_d1_class(t5b), c("back", "none")), "gain side: back alone (a major at n + 1 with loss data)")
t6 <- rbind(mkw("e3", "oracle", 1L, 2L, TRUE, TRUE), mkw("e3", "oracle", 1L, 2L, FALSE, FALSE), mkw("e4", "oracle", 1L, 2L, TRUE, FALSE))
ok(identical(kn_s6r_d1_class(t6)[1:2], c(NA_character_, NA_character_)) && kn_s6r_d1_class(t6)[3L] == "none", "units with both sides informed or with no side have no class; a single one-sided unit alone is `none` (its own other side is not the step)")
ok(length(kn_s6r_d1_class(t1[0, ])) == 0L, "an empty table gives an empty result")
# the whole computation against an independent row-by-row count
oracle_d1 <- function(U, rd, lv) {
  u0 <- U[U$form == "U0", ]; u2 <- U[U$form == "U2", ]; u2 <- u2[match(paste(u0$dataset_id, u0$arm, u0$major, u0$chrom), paste(u2$dataset_id, u2$arm, u2$major, u2$chrom)), ]
  u0$n <- vapply(seq_len(nrow(u0)), function(i) as.integer(strsplit(u0$major[i], ".", fixed = TRUE)[[1L]][u0$chrom[i]]), 1L)
  hinge <- vapply(seq_len(nrow(u0)), function(i) { r <- as.integer(strsplit(u2$form_reference[i], ".", fixed = TRUE)[[1L]][u0$chrom[i]]); if (u0$n[i] == r) "at" else "off" }, "")
  rates <- if (rd$rate_set == "r1") "r1" else c("lit1", "lit2", "lit3")
  keep <- u0$arm == rd$arm & u0$rate_id %in% rates & u0$group %in% c("iso", "chr", "ctx") & u2$in_pair & (!rd$pilot_only | u0$in_pilot) & u0$class_p %in% c("gain_only", "loss_only")
  grp <- paste(u0$dataset_id, u0$arm, u0$chrom)
  cls <- vapply(seq_len(nrow(u0)), function(i) {
    if (!keep[i]) return(NA_character_)
    o <- which(grp == grp[i] & seq_len(nrow(u0)) != i)
    if (u0$class_p[i] == "loss_only") { f <- any(u0$n[o] == u0$n[i] & u0$gain_obs[o]); b <- any(u0$n[o] == u0$n[i] + 1L & u0$loss_obs[o]) }
    else { f <- any(u0$n[o] == u0$n[i] & u0$loss_obs[o]); b <- any(u0$n[o] == u0$n[i] - 1L & u0$gain_obs[o]) }
    if (f && b) "both" else if (f) "fwd" else if (b) "back" else "none" }, "")
  infmaj <- ifelse(u0$class_p == "gain_only", u0$gain_is_major, u0$loss_is_major)
  lvm <- switch(lv, all = TRUE, at_hinge = hinge == "at", off_hinge = hinge == "off", off_hinge_inf_major = hinge == "off" & infmaj, off_hinge_inf_nonmajor = hinge == "off" & !infmaj)
  vapply(c("fwd", "back", "both", "none"), function(cl) sum(!is.na(cls) & cls == cl & lvm), 0L)
}
d1 <- T$d1; allok <- TRUE; tot <- 0L
for (r in seq_len(nrow(rd_all))) for (lv in KS6$levels) {
  o <- oracle_d1(U, rd_all[r, ], lv); s <- d1[d1$reading == rd_all$reading[r] & d1$level == lv & d1$crossed == "any", ]; s <- setNames(s$n_units, s$d1_class)[names(o)]
  if (!identical(unname(o), unname(s))) { allok <- FALSE; cat("  D1 differs:", rd_all$reading[r], lv, o, "|", s, "\n") }; tot <- tot + sum(o)
}
ok(allok && tot > 200L, sprintf("D1 counts of 4 readings x 5 levels x 4 classes equal the independent row-by-row counts (%d one-sided units over all cells)", tot))
ok(all(c("fwd", "back", "both", "none") %in% d1$d1_class[d1$n_units > 0L]), "the synthetic table has units in every one of the four classes")
dm <- d1[d1$reading == "main" & d1$crossed == "any", ]; cm <- T$counts[T$counts$reading == "main", ]
ok(all(vapply(KS6$levels, function(lv) sum(dm$n_units[dm$level == lv]) == cm$n_one_sided[cm$level == lv], NA)), "the four classes add up to the one-sided units of every level of the main cell")
d1a <- d1[d1$crossed == "any", ]; ok(all(tapply(d1a$share_of_level, paste(d1a$reading, d1a$level), function(x) all(is.na(x)) || abs(sum(x, na.rm = TRUE) - 1) < 1e-12)), "the shares of the classes add to 1 within a reading and level (or are all NA where there is no unit)")
ok(isTRUE(kn_s6r_check_d1(d1, T$counts)$pass), "C6 passes on the real computation")
d1b <- d1; d1b$n_units[1L] <- d1b$n_units[1L] + 1L; ok(!isTRUE(kn_s6r_check_d1(d1b, T$counts)$pass), "C6: a class count that is one too high fails C6")
d1c <- d1; d1c$d1_class[2L] <- "other"; ok(!isTRUE(kn_s6r_check_d1(d1c, T$counts)$pass), "C6: a class that is not one of the four fails C6")
ok(!isTRUE(kn_s6r_check_d1(d1[d1$reading != "r1", ], T$counts)$pass), "C6: a reading with no class rows fails C6")
ok(!any(grepl("err|theta|rmse", names(d1))), "the D1 table holds counts only (no fit value)")
srcv <- readLines(file.path(study, "R", "kn_l2d_s6_hinge_Ver4.R")); fi <- grep("^kn_s6r_d1_class <- ", srcv); fe <- fi + which(srcv[(fi + 1L):length(srcv)] == "}")[1L]
ok(!any(grepl("err_|theta|p_gain|p_loss", srcv[fi:fe])), "kn_s6r_d1_class uses no error or fit column")

# ---- 4c. the six differences of the note's r2 (Ver3) ------------------------------------------------------------------------------------------------------------
cat("== 4c. assertions, crossed, split counts, [6.0-2] and [6.0-5] ==\n")
# 1 and 2: assertions C7 and C8, each made to fail once
ok(isTRUE(kn_s6r_assert_class(U)$pass) && isTRUE(kn_s6r_assert_arms(U)$pass), "C7 and C8 pass on the synthetic table")
Ua <- U; ia <- which(Ua$form == "U2")[1L]; Ua$class_p[ia] <- if (Ua$class_p[ia] == "both") "gain_only" else "both"
rA <- kn_s6r_compute(Ua, fits, s4base, avg_ids, expect = c(one_sided = ex[["one_sided"]], sides = ex[["sides"]]))
ok(!rA$ok && grepl("C7", fail_of(rA)) && grepl("differs from the flags", rA$checks$detail[rA$checks$check == "C7 class_p is the class that gain_obs and loss_obs give"]), "C7: a class_p that the flags do not give (on a U2 row) stops, and the message says so")
Ub <- U; ib <- which(Ub$form == "U0" & Ub$arm == "default" & Ub$group == "iso")[1L]; Ub$class_p[ib] <- "none"; Ub$gain_obs[ib] <- FALSE; Ub$loss_obs[ib] <- FALSE
rB <- kn_s6r_compute(Ub, fits, s4base, avg_ids, expect = c(one_sided = ex[["one_sided"]], sides = ex[["sides"]]))
ok(!rB$ok && grepl("C8", fail_of(rB)) && !grepl("C7", fail_of(rB)), "C8: a unit whose class differs between the two arms (flags consistent with the class, so not C7) stops")
ok(grepl("C7", kn_s6r_assert_class(transform(U[1:5, ], gain_obs = NA))$check), "C7 reports a table whose flags are missing as a mismatch (NA flags count as FALSE)")
# 3: the gloss
src3 <- readLines(file.path(study, "R", "kn_l2d_s6_hinge_Ver4.R"))
ok(!any(grepl("informed nowhere: U3 puts the level", src3)) && any(grepl("not the informed side of any other unit of the table", src3)), "the header glosses `none` as the note does (not seen at another unit's side), no longer `informed nowhere: U3 puts the level there`")
ok(any(grepl("none with crossed FALSE", res$info)) && all(d1$bound[d1$d1_class == "none" & d1$crossed == "FALSE"] == "upper_bound") && all(d1$bound[!(d1$d1_class == "none" & d1$crossed == "FALSE")] == "exact"), "the checks file reports `none` with crossed FALSE as an upper bound; the d1 table labels exactly that row `upper_bound`")
# 4: crossed. One chromosome, copy numbers 2 and 4 are the majors (two apart)
mkw3 <- function(ds, arm, n, g, l, gm = FALSE, lm = FALSE, chrom = 1L) { w <- mkw(ds, arm, chrom, n, g, l); w$major <- as.character(n); w$gain_is_major <- gm; w$loss_is_major <- lm; w$one_sided <- w$class_p %in% c("gain_only", "loss_only"); w }
c1 <- rbind(mkw3("x", "oracle", 2L, FALSE, TRUE), mkw3("x", "oracle", 4L, FALSE, TRUE), mkw3("x", "oracle", 2L, TRUE, FALSE), mkw3("x", "oracle", 4L, TRUE, FALSE))
c1$base_id <- "1"; c1$group <- "iso"; c1$rate_id <- "lit1"; c1$in_pilot <- FALSE
cr <- kn_s6r_crossed(c1)
ok(identical(cr, c(TRUE, FALSE, FALSE, TRUE)), "crossed: gain side missing at n = 2 with a major at 4 is TRUE, at n = 4 (nothing above) FALSE; loss side missing at n = 2 (nothing below) FALSE, at n = 4 with a major at 2 TRUE")
c2 <- rbind(mkw3("x", "oracle", 2L, FALSE, TRUE), mkw3("y", "oracle", 4L, FALSE, TRUE), mkw3("x", "default", 3L, FALSE, TRUE)); cr2 <- kn_s6r_crossed(c2)
ok(identical(cr2, c(FALSE, FALSE, FALSE)), "crossed looks inside one data set and one arm only (majors of another data set or another arm do not cross)")
c3 <- mkw3("x", "oracle", 2L, TRUE, TRUE); ok(is.na(kn_s6r_crossed(c3)), "crossed is NA for a unit that is not one-sided")
# crossed on the label range, two chromosomes
mk2 <- function(ds, lab, chrom, g, l) { n <- as.integer(strsplit(lab, ".", fixed = TRUE)[[1L]][chrom]); w <- mkw(ds, "oracle", chrom, n, g, l); w$major <- lab; w$gain_is_major <- FALSE; w$loss_is_major <- FALSE; w$one_sided <- w$class_p %in% c("gain_only", "loss_only"); w }
c5 <- rbind(mk2("z", "2.2", 1L, FALSE, TRUE), mk2("z", "4.2", 1L, FALSE, TRUE), mk2("z", "2.2", 2L, FALSE, TRUE), mk2("z", "4.2", 2L, FALSE, TRUE))
ok(identical(kn_s6r_crossed(c5), c(TRUE, FALSE, FALSE, FALSE)), "crossed with two-chromosome labels: only chromosome 1 spans 2 to 4; the unit at 2.2 on chromosome 1 is crossed, the others are not")
# the d1 table splits every class by crossed; none by crossed is what the note asks
dn <- d1[d1$d1_class == "none" & d1$reading == "main" & d1$level == "all", ]
ok(all(c("any", "TRUE", "FALSE") %in% dn$crossed) && dn$n_units[dn$crossed == "TRUE"] + dn$n_units[dn$crossed == "FALSE"] == dn$n_units[dn$crossed == "any"], "class none is split by crossed: TRUE + FALSE = any")
ok(dn$n_units[dn$crossed == "TRUE"] > 0L && dn$n_units[dn$crossed == "FALSE"] > 0L, "the synthetic table has none-units on both sides of the crossed split")
# crossed independent check on the whole table: row-by-row from the labels
u0 <- U[U$form == "U0", ]; nn <- vapply(seq_len(nrow(u0)), function(i) as.integer(strsplit(u0$major[i], ".", fixed = TRUE)[[1L]][u0$chrom[i]]), 1L)
cross_o <- vapply(seq_len(nrow(u0)), function(i) { if (!(u0$class_p[i] %in% c("gain_only", "loss_only"))) return(NA)
  lab <- unique(u0$major[u0$dataset_id == u0$dataset_id[i] & u0$arm == u0$arm[i]]); cn <- vapply(lab, function(l) as.integer(strsplit(l, ".", fixed = TRUE)[[1L]][u0$chrom[i]]), 1L)
  if (u0$class_p[i] == "loss_only") max(cn) >= nn[i] + 1L else min(cn) <= nn[i] - 1L }, NA)
Wc <- kn_s6r_wide(U[U$group %in% c("iso", "chr", "ctx"), ]); u0c <- u0[u0$group %in% c("iso", "chr", "ctx"), ]; cross_c <- cross_o[u0$group %in% c("iso", "chr", "ctx")]
ok(identical(Wc$crossed, unname(cross_c)), "crossed on the whole synthetic table equals a row-by-row recomputation from the labels")
oracle_none <- function(rd, lv, cr) { u2 <- U[U$form == "U2", ]; u2 <- u2[match(paste(u0$dataset_id, u0$arm, u0$major, u0$chrom), paste(u2$dataset_id, u2$arm, u2$major, u2$chrom)), ]
  rates <- if (rd$rate_set == "r1") "r1" else c("lit1", "lit2", "lit3"); keep <- u0$arm == rd$arm & u0$rate_id %in% rates & u0$group %in% c("iso", "chr", "ctx") & u2$in_pair & (!rd$pilot_only | u0$in_pilot) & u0$class_p %in% c("gain_only", "loss_only")
  sum(keep & !is.na(cross_o) & cross_o == cr & d1_o == "none") }
d1_o <- vapply(seq_len(nrow(u0)), function(i) { if (!(u0$class_p[i] %in% c("gain_only", "loss_only"))) return(NA_character_); o <- which(u0$dataset_id == u0$dataset_id[i] & u0$arm == u0$arm[i] & u0$chrom == u0$chrom[i])
  if (u0$class_p[i] == "loss_only") { f <- any(nn[o] == nn[i] & u0$gain_obs[o]); b <- any(nn[o] == nn[i] + 1L & u0$loss_obs[o]) } else { f <- any(nn[o] == nn[i] & u0$loss_obs[o]); b <- any(nn[o] == nn[i] - 1L & u0$gain_obs[o]) }
  if (f && b) "both" else if (f) "fwd" else if (b) "back" else "none" }, "")
okn <- TRUE; for (r in seq_len(nrow(rd_all))) for (cr in c(TRUE, FALSE)) { a <- oracle_none(rd_all[r, ], "all", cr); b <- d1$n_units[d1$reading == rd_all$reading[r] & d1$level == "all" & d1$d1_class == "none" & d1$crossed == as.character(cr)]; if (a != b) okn <- FALSE }
ok(okn, "none split by crossed, for every reading, equals the independent count")
# 5: the split counts, hand cases (copy numbers on one chromosome; label = the copy number)
sp1 <- rbind(mkw3("s1", "oracle", 2L, FALSE, FALSE), mkw3("s1", "oracle", 4L, FALSE, FALSE)); sp1$base_id <- "1"; sp1$group <- "iso"; sp1$rate_id <- "lit1"; sp1$in_pilot <- FALSE
r1s <- kn_s6r_split_counts(sp1)
ok(r1s$n_split_chrom_units == 0L && r1s$n_split_chrom == 1L && r1s$n_split_pairs == 1L && r1s$n_case_span == 1L && !r1s$silent, "two majors two copies apart with no informed side: the crossed steps 2 and 3 tell the split (case span); no unit does")
sp2 <- rbind(mkw3("s2", "oracle", 2L, TRUE, FALSE, gm = TRUE), mkw3("s2", "oracle", 3L, FALSE, FALSE)); sp2$base_id <- "1"; sp2$group <- "iso"; sp2$rate_id <- "lit1"; sp2$in_pilot <- FALSE
r2s <- kn_s6r_split_counts(sp2); ok(r2s$n_split_chrom == 0L && r2s$silent && r2s$n_split_pairs == 0L, "adjacent majors, the step between them informed from one side: one step only, silent on the split")
sp3 <- rbind(mkw3("s3", "oracle", 2L, FALSE, FALSE), mkw3("s3", "oracle", 3L, TRUE, TRUE, gm = FALSE, lm = TRUE)); sp3$base_id <- "1"; sp3$group <- "iso"; sp3$rate_id <- "lit1"; sp3$in_pilot <- FALSE
r3s <- kn_s6r_split_counts(sp3); ok(r3s$n_split_chrom_units == 1L && r3s$n_split_chrom == 1L && r3s$n_split_pairs == 1L && r3s$n_case_between == 1L && r3s$n_case_unit == 0L, "a unit with both sides informed (steps 3 and 2) with an informed side that is a major: two steps, case between (the first that applies)")
sp4 <- rbind(mkw3("s4", "oracle", 2L, TRUE, TRUE)); sp4$base_id <- "1"; sp4$group <- "iso"; sp4$rate_id <- "lit1"; sp4$in_pilot <- FALSE
r4s <- kn_s6r_split_counts(sp4); ok(r4s$n_split_chrom_units == 1L && r4s$n_case_unit == 1L && r4s$n_case_between == 0L, "a unit with both sides informed and no side a major: case unit")
sp5 <- rbind(mkw3("s5", "oracle", 2L, FALSE, TRUE), mkw3("s5", "oracle", 3L, FALSE, FALSE)); sp5$base_id <- "1"; sp5$group <- "iso"; sp5$rate_id <- "lit1"; sp5$in_pilot <- FALSE
r5s <- kn_s6r_split_counts(sp5); ok(r5s$n_split_chrom == 1L && r5s$n_case_apart == 1L && r5s$n_split_chrom_units == 0L && r5s$n_split_pairs == 1L, "a loss side informed at 2 (step 1) and the crossed step 2 between majors 2 and 3: case apart; one informed step only in I(c)")
sp6 <- rbind(sp1, transform(sp4, dataset_id = "s6a"), transform(sp2, dataset_id = "s6b")); r6s <- kn_s6r_split_counts(sp6)
ok(nrow(r6s) == 3L && identical(r6s$dataset_id, c("s1", "s6a", "s6b")), "one row per data set and arm")
sp7 <- rbind(mk2("t", "2.2", 1L, TRUE, TRUE), mk2("t", "4.3", 2L, FALSE, FALSE)); sp7$base_id <- "1"; sp7$group <- "iso"; sp7$rate_id <- "lit1"; sp7$in_pilot <- FALSE
r7s <- kn_s6r_split_counts(sp7); ok(r7s$n_split_chrom == 1L && r7s$n_split_chrom_units == 1L && r7s$n_split_pairs == 3L && r7s$n_case_span == 1L && r7s$n_case_unit == 0L, "two chromosomes: chromosome 1 has the unit's steps 1 and 2 and the crossed steps 2 and 3 (A = {1,2,3}: three pairs; case span, the first that applies); chromosome 2 spans 2 to 3 only (one step: not counted)")
# independent split counts on the whole synthetic table
split_o <- function(ds, arm) {
  ii <- which(u0$dataset_id == ds & u0$arm == arm); labs <- unique(u0$major[ii]); nchr <- 3L
  M <- t(vapply(labs, function(l) as.integer(strsplit(l, ".", fixed = TRUE)[[1L]]), integer(nchr)))
  nu <- 0L; nc <- 0L; np <- 0L
  for (c in 1:nchr) { jj <- ii[u0$chrom[ii] == c]; I <- sort(unique(c(nn[jj][u0$gain_obs[jj]], nn[jj][u0$loss_obs[jj]] - 1L))); lo <- min(M[, c]); hi <- max(M[, c]); X <- if (hi > lo) lo:(hi - 1L) else integer(0)
    A <- sort(unique(c(I, X))); if (length(I) >= 2L) nu <- nu + 1L; if (length(A) >= 2L) { nc <- nc + 1L; np <- np + length(A) * (length(A) - 1L) / 2L } }
  c(nu, nc, np) }
sd <- T$split_dataset; sd <- sd[sd$group %in% c("iso", "chr", "ctx"), ]
chk_s <- vapply(seq_len(nrow(sd)), function(i) identical(unname(as.integer(split_o(sd$dataset_id[i], sd$arm[i]))), c(sd$n_split_chrom_units[i], sd$n_split_chrom[i], sd$n_split_pairs[i])), NA)
ok(all(chk_s) && nrow(sd) > 40L, sprintf("n_split_chrom_units, n_split_chrom and n_split_pairs of %d data sets and arms equal an independent computation from the table", nrow(sd)))
ok(all(sd$n_case_span + sd$n_case_between + sd$n_case_unit + sd$n_case_apart == sd$n_split_chrom) && any(sd$n_case_span > 0L) && any(sd$n_case_between > 0L) && any(sd$n_case_unit > 0L), "the cases add up to n_split_chrom; the synthetic table shows span, between and unit")
ok(all(sd$silent == (sd$n_split_chrom == 0L)), "silent is n_split_chrom = 0")
ss <- T$split_summary[T$split_summary$reading == "main", ]; sil <- ss[ss$measure == "silent_share", ]
mds <- unique(Wc$dataset_id[kn_s6r_reading_rows(Wc, rd_all[1L, ])]); sm <- sd[sd$arm == "oracle" & sd$dataset_id %in% mds, ]
ok(sil$n_datasets == nrow(sm) && sil$sum == sum(sm$silent) && abs(sil$mean - mean(sm$silent)) < 1e-12 && ss$sum[ss$measure == "n_split_pairs"] == sum(sm$n_split_pairs), "the summary of the main reading: data sets, silent share and sums equal the per-data-set table over the reading's data sets")
dd <- T$split_dist[T$split_dist$reading == "main" & T$split_dist$measure == "n_split_chrom", ]; ok(sum(dd$n_datasets) == nrow(sm) && sum(dd$value * dd$n_datasets) == sum(sm$n_split_chrom), "the distribution of n_split_chrom adds to the data sets and to the sum")
# 6: [6.0-2] and [6.0-5]
mkr <- function(ds, grp, pilot, maj, ref, nm) data.frame(dataset_id = ds, group = grp, in_pilot = pilot, form = "U2", major = maj, form_reference = ref, n_major = nm, stringsAsFactors = FALSE)
Ur <- rbind(mkr("A", "iso", TRUE, "2.2", "2.2", 1L), mkr("B", "iso", TRUE, "3.2", "2.2", 1L), mkr(c("C", "C"), "chr", TRUE, c("2.2", "3.2"), "2.2", 2L), mkr(c("D", "D"), "chr", TRUE, c("3.2", "4.2"), "2.2", 3L),
            mkr("F", "iso", FALSE, "2.2", "2.2", 1L), mkr("G", "bg-G", TRUE, "2.2", NA_character_, 1L))
fr <- data.frame(dataset_id = c("A", "B", "C", "D", "E", "F", "G"), group = c("iso", "iso", "chr", "chr", "ctx", "iso", "bg-G"), in_pilot = c(TRUE, TRUE, TRUE, TRUE, TRUE, FALSE, TRUE), stringsAsFactors = FALSE)
rc <- kn_s6r_ref_counts(Ur, fr); pa <- rc[rc$scope == "pilot" & rc$group == "all", ]; al <- rc[rc$scope == "all" & rc$group == "all", ]
ok(pa$n_datasets == 5L && pa$n_one_major_is_r == 1L && pa$kind_one_major_is_r == "exact", "[6.0-2]: of the pilot data sets with unit rows, only A (n_major 1 and its one major is the reference) counts; B has one major that is not r; exact when n_major is in the table")
ok(pa$n_ref_not_a_unit_major == 2L && pa$kind_ref_not_a_major == "upper_bound", "[6.0-5]: B and D (the reference is the major of no unit) count, as an upper bound")
ok(pa$n_no_units == 1L && pa$n_without_reference == 1L && pa$n_multiple_references == 0L && al$n_no_units == 1L, "the pilot data set E with no unit row is counted in n_no_units; G without a reference in n_without_reference")
ok(al$n_datasets == 6L && al$n_one_major_is_r == 2L, "scope all: A and F")
ok(rc$n_datasets[rc$scope == "pilot" & rc$group == "iso"] == 2L && rc$n_one_major_is_r[rc$scope == "pilot" & rc$group == "chr"] == 0L, "the counts are given per group too")
Un <- Ur; Un$n_major <- NA_integer_; rn <- kn_s6r_ref_counts(Un, fr); pn <- rn[rn$scope == "pilot" & rn$group == "all", ]
ok(pn$kind_one_major_is_r == "upper_bound" && pn$n_one_major_is_r == 0L && pn$n_one_major_is_r_table_bound == 1L, "without n_major in the table the exact count is not made (0) and the table-only bound (A) is reported, kind upper_bound")
# C6 over crossed
d1x <- d1; ix1 <- which(d1x$crossed == "TRUE")[1L]; d1x$n_units[ix1] <- d1x$n_units[ix1] + 1L
ok(!isTRUE(kn_s6r_check_d1(d1x, T$counts)$pass), "C6: crossed TRUE + FALSE that does not equal any fails C6")

# ---- 4d. the audit's fix round (Ver4) ------------------------------------------------------------------------------------------------------------------------------
cat("== 4d. audit 6.0b: avg split, C2 on all readings, C10, bounds, n_no_units, 200,000 resamples ==\n")
# must fix 1: [6.0-1] for avg
h <- T$hng
Wm <- kn_s6r_wide(U[U$group %in% c("iso", "chr", "ctx"), ]); ixm <- kn_s6r_reading_rows(Wm, rd_all[1L, ]); ixm <- ixm[Wm$dataset_id[ixm] %in% avg_ids]
u2h <- U[U$form == "U2", ]; u2h <- u2h[match(paste(u0$dataset_id, u0$arm, u0$major, u0$chrom), paste(u2h$dataset_id, u2h$arm, u2h$major, u2h$chrom)), ]
hing_h <- vapply(seq_len(nrow(u0)), function(i) { a <- strsplit(u0$major[i], ".", fixed = TRUE)[[1L]][u0$chrom[i]]; r <- strsplit(u2h$form_reference[i], ".", fixed = TRUE)[[1L]][u0$chrom[i]]; a != r }, NA)
kk <- u0$arm == "oracle" & u0$rate_id %in% c("lit1", "lit2", "lit3") & u0$group %in% c("iso", "chr", "ctx") & u2h$in_pair & u0$dataset_id %in% avg_ids & u0$class_p %in% c("gain_only", "loss_only") & hing_h
infm <- ifelse(u0$class_p == "gain_only", u0$gain_is_major, u0$loss_is_major)
ok(h$n_one_sided_off_hinge_inf_major == sum(kk & infm) && h$n_one_sided_off_hinge_inf_nonmajor == sum(kk & !infm) && h$n_one_sided_off_hinge == sum(kk) && h$n_one_sided_off_hinge_inf_major > 0L && h$n_one_sided_off_hinge_inf_nonmajor > 0L,
   sprintf("[6.0-1] for avg: off the hinge %d = %d with the informed side a major + %d not (independent count)", h$n_one_sided_off_hinge, h$n_one_sided_off_hinge_inf_major, h$n_one_sided_off_hinge_inf_nonmajor))
ok(isTRUE(kn_s6r_check_hng(h)$pass), "C9 passes on the real computation")
hb <- h; hb$n_one_sided_off_hinge_inf_major <- hb$n_one_sided_off_hinge_inf_major + 1L; ok(!isTRUE(kn_s6r_check_hng(hb)$pass), "C9: a split that does not add up fails C9")
ok("C9 avg: off-hinge one-sided units = informed side a major + not a major" %in% res$checks$check && "C10 at most one form_reference per data set" %in% res$checks$check, "C9 and C10 are in the checks list")
# should fix: C2 on all four readings
Uc2 <- U; ic2 <- which(Uc2$form == "U2" & Uc2$arm == "default" & Uc2$group == "iso" & Uc2$dataset_id == Uc2$dataset_id[Uc2$arm == "default" & Uc2$group == "iso"][1L]); Uc2$form_reference[ic2] <- NA; Uc2$is_form_ref[ic2] <- NA
rC2 <- kn_s6r_compute(Uc2, fits, s4base, avg_ids, expect = c(one_sided = ex[["one_sided"]], sides = ex[["sides"]]))
ok(!rC2$ok && grepl("C2", fail_of(rC2)) && grepl("default_arm [0-9]+ / [1-9]", rC2$checks$detail[2L]) && grepl("main [0-9]+ / 0", rC2$checks$detail[2L]), "C2: a missing reference in the default arm only (the main cell is fine) fails C2, and the message gives the reading")
ok(isTRUE(res$checks$pass[2L]) && grepl("pilot_in", res$checks$detail[2L]), "C2 passes on the synthetic table and lists all four readings")
# should fix: bound labels
sdd <- T$split_dataset; ok(all(sdd$bound_counts == "lower_bound") && all(sdd$bound_silent == "upper_bound"), "split_dataset: bound_counts lower_bound, bound_silent upper_bound")
ssm <- T$split_summary; ok(all(ssm$bound[ssm$measure == "silent_share"] == "upper_bound") && all(ssm$bound[ssm$measure != "silent_share"] == "lower_bound") && all(T$split_dist$bound == "lower_bound"), "split_summary and split_dist: lower_bound for the counts and cases, upper_bound for silent_share")
# should fix: ref counts
Ur4 <- rbind(Ur, mkr(c("H", "H"), "iso", TRUE, c("2.2", "2.2"), c("2.2", "3.2")[1L], 2L)); Ur4$arm <- "oracle"; Ur4$form_reference[Ur4$dataset_id == "H"][2L] <- "3.2"
fr4 <- rbind(fr, data.frame(dataset_id = c("H", "K"), group = c("iso", "iso"), in_pilot = c(TRUE, FALSE), stringsAsFactors = FALSE))
rc4 <- kn_s6r_ref_counts(Ur4, fr4); a4 <- rc4[rc4$scope == "all" & rc4$group == "all", ]; p4 <- rc4[rc4$scope == "pilot" & rc4$group == "all", ]
ok(a4$n_multiple_references == 1L && a4$n_without_reference == 1L, "ref counts: G has no reference and H has two: counted apart, neither hides the other")
ok(a4$n_no_units == 2L && p4$n_no_units == 1L && rc4$n_no_units[rc4$scope == "all" & rc4$group == "iso"] == 1L, "n_no_units is computed for scope all (E and K) as well as for the pilot (E), and by group")
ok(!isTRUE(kn_s6r_check_refs(rc4)$pass) && isTRUE(kn_s6r_check_refs(rc)$pass), "C10: two references for one data set fails C10; none fails nothing")
Ucc <- U; icc <- which(Ucc$form == "U2" & Ucc$arm == "default" & Ucc$dataset_id == Ucc$dataset_id[Ucc$arm == "default" & Ucc$group == "iso"][1L])[1L]; Ucc$form_reference[icc] <- "3.3.3"; Ucc$is_form_ref[icc] <- FALSE
rCC <- kn_s6r_compute(Ucc, fits, s4base, avg_ids, expect = c(one_sided = ex[["one_sided"]], sides = ex[["sides"]]))
ok(!rCC$ok && grepl("C10", fail_of(rCC)), "C10 in the whole computation: a data set whose arms carry different references stops")
Unm <- Ur; Unm$n_major[Unm$dataset_id == "A"] <- NA_integer_; Unm$n_major[Unm$dataset_id == "C"] <- c(2L, 3L); rn4 <- kn_s6r_ref_counts(Unm, fr); pn4 <- rn4[rn4$scope == "pilot" & rn4$group == "all", ]
ok(pn4$n_n_major_na == 1L && pn4$n_n_major_conflict == 1L && pn4$n_one_major_is_r == 0L, "n_major NA (A) and n_major that differs between rows (C) are counted, not dropped silently; A no longer counts as one major")
# remark: the 200,000-resample reference
set.seed(5); bvx <- data.frame(base_id = as.character(1:12), value = c(1.02, 1.06, 1.04, 1.05, 1.08, 1.03, 1.07, 1.05, 1.04, 1.06, 1.09, 1.01), stringsAsFactors = FALSE)
keyx <- "d1|table|l2d_s6r|cell|main|all|Cu|U2"; csx <- kn_s6r_cell_stat(bvx$base_id, bvx$value, keyx)
r2k <- kn_s6r_ref200k(bvx, csx, keyx, 0.05, TRUE); refx <- km_boot_median(bvx$base_id, bvx$value, keyx, n_boot = 200000L)
ok(abs(r2k$lo_200k - refx[["ci_low"]]) < 1e-15 && abs(r2k$hi_200k - refx[["ci_high"]]) < 1e-15 && r2k$word_200k %in% c("cost", "help", "none", "open") && isTRUE(is.logical(r2k$word_differs)), "the reference is km_boot_median of the base values with 200,000 resamples under the cell's key")
ok(all(is.na(unlist(kn_s6r_ref200k(bvx, csx, keyx, 0.05, FALSE)))) && all(is.na(unlist(kn_s6r_ref200k(bvx[1:5, ], kn_s6r_cell_stat(bvx$base_id[1:5], bvx$value[1:5], keyx), keyx, 0.05, TRUE)))) && all(is.na(unlist(kn_s6r_ref200k(NULL, csx, keyx, 0.05, TRUE)))),
   "no reference where the end is not near a bound, with exactly 5 bases (nothing is resampled), or without values")
csy <- csx; csy$lo <- 1.0 + 0.05 + 0.004; csy$hi <- 1.2; csy$median <- 1.1                 # a word `cost`-like by its numbers; the 200,000 interval decides whether it differs
ry <- kn_s6r_ref200k(bvx, csy, keyx, 0.05, TRUE); ok(identical(ry$word_differs, !identical(ry$word_200k, kn_s6r_word(csy$median, csy$lo, csy$hi, csy$n_base, 0.05))), "word_differs compares the word of the 200,000 interval with the word of the 10,000 interval")
ceN <- T$cell[T$cell$end_near_bound %in% TRUE, ]; ceF <- T$cell[!(T$cell$end_near_bound %in% TRUE), ]
ok(all(is.na(ceF$word_200k)) && all(is.na(ceF$word_differs)) && all(c("lo_200k", "hi_200k", "word_200k", "word_differs") %in% names(T$cell)) && all(is.na(ceN$word_200k[ceN$n_base <= 5L])), "the cell table carries the reference columns, NA where the end is not near a bound (and with 5 bases or fewer)")
ok(all(ceN$n_base < 6L | !is.na(ceN$word_200k)), sprintf("every near-bound cell with 6 or more bases has a 200,000 reference (%d near-bound cells on the synthetic table)", nrow(ceN)))
ok(any(grepl("^reported \\(Ver4\\): [0-9]+ word\\(s\\) with an interval end within 0.005", res$info)) && any(grepl("missing flags and numbers", res$info)), "the checks file lists the near-bound words and the missing flags")
Unaf <- U; Unaf$gain_is_major[which(Unaf$form == "U0" & Unaf$gain_obs & Unaf$group == "iso")[1:3]] <- NA; Unaf$theta[which(Unaf$group == "ctx")[1L]] <- NA
rNA <- kn_s6r_compute(Unaf, fits, s4base, avg_ids, expect = c(one_sided = ex[["one_sided"]], sides = ex[["sides"]]))
ok(any(grepl("gain_is_major or loss_is_major NA: 3;", rNA$info)) && any(grepl("theta NA: 1;", rNA$info)), "NA in gain_is_major (3 informed sides) and in theta (1 unit) are reported")
src4 <- readLines(file.path(study, "R", "kn_l2d_s6_hinge_Ver4.R")); ok(any(grepl("^#   Rscript R/kn_l2d_s6_hinge_Ver4.R --l2d-root", src4)) && any(grepl("hpc/l2d_s6_hinge_job_Ver4.sh", src4[grepl("^# Usage", src4)])), "the usage lines name the Ver4 script and the Ver4 job")

# ---- 5. the command line in this process: labels, never overwrite, the checks file -----------------------------------------------------------------------------
cat("== 5. main: labels, overwriting, checks ==\n")
s4d <- file.path(tmp, "l2d_s4_synth"); dir.create(file.path(s4d, "tables"), recursive = TRUE); s3d <- file.path(tmp, "s3tables"); dir.create(s3d)
wt <- function(x, f) { con <- if (grepl("\\.gz$", f)) gzfile(f, "w") else file(f, "w"); write.table(x, con, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA"); close(con) }
wt(U, file.path(s4d, "tables", "l2d_s4_units.tsv.gz")); wt(fits, file.path(s4d, "tables", "l2d_s4_fits.tsv")); wt(s4base, file.path(s4d, "tables", "l2d_s4_base.tsv.gz"))
sel <- data.frame(stratum = rep(c("avg_core", "avg_ext", "evt", "bkg"), c(20, 17, 10, 5)), dataset_id = c(avg_ids[1:37], U$dataset_id[1:15]), stringsAsFactors = FALSE); wt(sel, file.path(s3d, "l2d_s3_select.tsv"))
ex2 <- c(one_sided = ex[["one_sided"]], sides = ex[["sides"]])
quiet <- function(expr) { out <- NULL; val <- tryCatch(withCallingHandlers({ capture.output(r <- expr); r }, warning = function(w) invokeRestart("muffleWarning")), error = function(e) e); val }
for (bad in c("l2d_s6_x", "l2d_s4_x", "l2d_s6r", "l2d_s6r_", "l2d_s3_20261218", "results_hpc")) {
  msg <- cls(kn_s6r_main(c("--l2d-root", file.path(tmp, bad), "--s4-dir", s4d, "--s3-dir", s3d), study, ex2))
  ok(grepl("refused", msg) && !dir.exists(file.path(tmp, bad, "tables")), sprintf("label refused: %s", bad))
}
msg <- cls(kn_s6r_main(c("--l2d-root", file.path(tmp, "l2d_s6r_t0"), "--s4-dir", file.path(tmp, "l2d_s3_synth"), "--s3-dir", s3d), study, ex2))
ok(grepl("refused", msg) && grepl("stage-4", msg), "a stage-4 folder that is not l2d_s4_<date> is refused")
msg <- cls(kn_s6r_main(c("--l2d-root", file.path(tmp, "l2d_s6r_t0"), "--s4-dir", s4d), study, ex2)); ok(grepl("required", msg), "a missing argument stops with a message")
msg <- cls(kn_s6r_main(c("--l2d-root", file.path(tmp, "l2d_s6r_t0"), "--s4-dir", s4d, "--s3-dir", s3d, "--force", "1"), study, ex2)); ok(grepl("unknown argument", msg), "an unknown argument (there is no switch to overwrite) stops")
Sys.setenv(KN_SUPERSEDE = "1"); msg <- cls(kn_s6r_main(c("--l2d-root", file.path(tmp, "l2d_s6r_t0"), "--s4-dir", s4d, "--s3-dir", s3d), study, ex2)); Sys.unsetenv("KN_SUPERSEDE")
ok(grepl("KN_SUPERSEDE", msg), "KN_SUPERSEDE is refused")
root <- file.path(tmp, "l2d_s6r_20261220")
out1 <- capture.output(v <- kn_s6r_main(c("--l2d-root", root, "--s4-dir", s4d, "--s3-dir", s3d), study, ex2))
want <- c("l2d_s6r_checks.txt", "l2d_s6r_counts.tsv", "l2d_s6r_d1.tsv", "l2d_s6r_base.tsv", "l2d_s6r_cell.tsv", "l2d_s6r_words.tsv", "l2d_s6r_tao.tsv", "l2d_s6r_shares.tsv", "l2d_s6r_fits_context.tsv", "l2d_s6r_chk_base.tsv", "l2d_s6r_sums_after_rule.tsv", "l2d_s6r_hng.tsv", "l2d_s6r_split_dataset.tsv", "l2d_s6r_split_summary.tsv", "l2d_s6r_split_dist.tsv", "l2d_s6r_ref_counts.tsv")
ok(identical(v, 0L) && all(file.exists(file.path(root, "tables", want))), "a run on the synthetic folder writes the checks file and the fifteen tables under <label>/tables/")
ok(all(grepl("^PASS", grep("^(PASS|FAIL)", readLines(file.path(root, "tables", "l2d_s6r_checks.txt")), value = TRUE))) && sum(grepl("^PASS", readLines(file.path(root, "tables", "l2d_s6r_checks.txt")))) == 10L, "the checks file lists ten PASS lines")
wd <- read.delim(file.path(root, "tables", "l2d_s6r_words.tsv"), stringsAsFactors = FALSE); ok(nrow(wd) == 40L && all(wd$word %in% c("cost", "help", "none", "open")), "the words table has the 4 x 5 x 2 cells with one of the four words")
h3 <- read.delim(file.path(root, "tables", "l2d_s6r_hng.tsv")); ok(h3$n_avg_in_select == 37L, "the select table's avg_core and avg_ext rows are the avg data sets (37 here); evt and bkg rows are not")
tr <- read.delim(file.path(root, "tables", "l2d_s6r_ref_counts.tsv"), stringsAsFactors = FALSE)
ok(all(c("scope", "group", "n_one_major_is_r", "kind_one_major_is_r", "n_ref_not_a_unit_major", "kind_ref_not_a_major", "n_no_units") %in% names(tr)) && any(tr$scope == "pilot") && all(tr$kind_one_major_is_r == "exact"), "l2d_s6r_ref_counts.tsv is written with both scopes and the kind of each count (n_major was in the synthetic table)")
spw <- read.delim(file.path(root, "tables", "l2d_s6r_split_summary.tsv"), stringsAsFactors = FALSE); ok(all(c("main", "default_arm", "r1", "pilot_in") %in% spw$reading) && "silent_share" %in% spw$measure, "l2d_s6r_split_summary.tsv has every reading with the share silent")
dw <- read.delim(file.path(root, "tables", "l2d_s6r_d1.tsv"), stringsAsFactors = FALSE); ok(all(c("crossed", "bound") %in% names(dw)) && nrow(dw) == 4L * 5L * 4L * 3L, "l2d_s6r_d1.tsv: 4 readings x 5 levels x 4 classes x 3 crossed levels")
# the n_major column is read when present and the call without it works
hdr_msg <- cls(kn_s6r_read(file.path(s4d, "tables", "l2d_s4_units.tsv.gz"), KS6$unit_cols, KS6$unit_cols_opt)); ok(identical(hdr_msg, "none"), "kn_s6r_read with the optional column n_major works")
ru <- kn_s6r_read(file.path(s4d, "tables", "l2d_s4_units.tsv.gz"), KS6$unit_cols, KS6$unit_cols_opt); ok("n_major" %in% names(ru) && !("n_major" %in% names(kn_s6r_read(file.path(s4d, "tables", "l2d_s4_units.tsv.gz"), KS6$unit_cols))), "n_major is read only through the optional argument")
msg <- cls(kn_s6r_main(c("--l2d-root", root, "--s4-dir", s4d, "--s3-dir", s3d), study, ex2)); ok(grepl("never overwritten", msg), "a second run on the same label is refused")
msg <- cls(kn_s6r_write_tsv(data.frame(a = 1), file.path(root, "tables", "l2d_s6r_counts.tsv"))); ok(grepl("refuses to overwrite", msg), "a table that exists is never overwritten")
root2 <- file.path(tmp, "l2d_s6r_fail")
msg <- cls(kn_s6r_main(c("--l2d-root", root2, "--s4-dir", s4d, "--s3-dir", s3d), study, c(one_sided = ex2[["one_sided"]] + 5L, sides = ex2[["sides"]])))
ok(grepl("a check failed", msg) && grepl("C4", msg), "a failed check stops with a message that names the check")
fl <- list.files(file.path(root2, "tables")); ok(identical(fl, "l2d_s6r_checks.txt") && any(grepl("^FAIL: C4", readLines(file.path(root2, "tables", "l2d_s6r_checks.txt")))), "after a failed check only the checks file exists (no table), and it says FAIL")

# ---- 6. the command line as a script (setup order, the real default sums) ------------------------------------------------------------------------------
cat("== 6. the script run as Rscript ==\n")
rs <- function(argv, env = character(0)) { o <- suppressWarnings(system2("Rscript", c(shQuote(file.path(study, "R", "kn_l2d_s6_hinge_Ver4.R")), argv), stdout = TRUE, stderr = TRUE, env = env)); st <- attr(o, "status"); list(out = o, status = if (is.null(st)) 0L else st) }
r <- rs(c("--l2d-root", shQuote(file.path(tmp, "l2d_s6_cli")), "--s4-dir", shQuote(s4d), "--s3-dir", shQuote(s3d)), paste0("KN_EXTRA_ALLOWED=", tmp))
ok(r$status == 1L && any(grepl("refused", r$out)), sprintf("Rscript: a label that is not l2d_s6r_<date> exits 1 with `refused` (status %d)", r$status))
r <- rs(c("--l2d-root", shQuote(file.path(tmp, "l2d_s6r_cli")), "--s4-dir", shQuote(s4d), "--s3-dir", shQuote(s3d)), paste0("KN_EXTRA_ALLOWED=", tmp))
ok(r$status == 1L && any(grepl("a check failed", r$out)) && any(grepl("C4", r$out)), sprintf("Rscript: on the synthetic folder the stored sums 34,801 and 68,793 are not met: exit 1, message names C4 (status %d)", r$status))
if (r$status != 1L || !any(grepl("C4", r$out))) cat(paste(utils::tail(r$out, 8L), collapse = "\n"), "\n")
ok(identical(list.files(file.path(tmp, "l2d_s6r_cli", "tables")), "l2d_s6r_checks.txt"), "Rscript: after the failed check only the checks file is there")
r <- rs(c("--l2d-root", shQuote(file.path(tmp, "l2d_s6r_cli")), "--s4-dir", shQuote(s4d), "--s3-dir", shQuote(s3d)), paste0("KN_EXTRA_ALLOWED=", tmp))
ok(r$status == 1L && any(grepl("never overwritten", r$out)), "Rscript: a second run on the same label exits 1 (never overwrites)")
sc <- kn_split_guard_static_check(file.path(study, "R", "kn_l2d_s6_hinge_Ver4.R"))
ok(sc$readers == 1L && sc$guarded == 1L && length(sc$unguarded) == 0L, "static split-guard check: the script reads data-set ids and calls kn_split_guard_start(")
src <- readLines(file.path(study, "R", "kn_l2d_s6_hinge_Ver4.R")); i_g <- grep("kn_split_guard_start\\(\\)", src); i_b <- grep("kn_boot_guard.R", src)
ok(length(i_g) >= 1L && length(i_b) >= 1L && max(i_g) > max(i_b[grepl("source", src[i_b])]), "setup order: kn_boot_guard.R is sourced first, kn_split_guard_start() last")
ok(!any(grepl("\\bhead\\(|zcat|system\\(|system2\\(", src[!grepl("^\\s*#", src)])), "the script holds no head(), zcat or shell call")

# ---- 7. the job script ---------------------------------------------------------------------------------------------------------------------------------------------
cat("== 7. hpc/l2d_s6_hinge_job_Ver4.sh ==\n")
jf <- file.path(study, "hpc", "l2d_s6_hinge_job_Ver4.sh"); jl <- readLines(jf)
ok(system2("bash", c("-n", shQuote(jf))) == 0L, "bash -n: the syntax is valid")
ok(any(jl == "#SBATCH --job-name=kn2_l2d_s6r_hinge") && any(jl == "#SBATCH --qos=xxlarge") && any(grepl("^#SBATCH --output=log/L2d_s6/", jl)) && any(grepl("^#SBATCH --error=log/L2d_s6/", jl)) && any(jl == "#SBATCH --cpus-per-task=1"),
   "one job: name kn2_l2d_s6r_hinge, qos xxlarge, one CPU, logs under log/L2d_s6/")
ok(any(grepl("--array", jl[!grepl("^#", jl)])) == FALSE && sum(grepl("kn_rscript R/kn_l2d_s6_hinge_Ver4.R", jl)) == 1L && sum(grepl("l2d_s4_20261219", jl)) >= 1L, "the job runs the R script once on stage 4's folder; it is not an array")
stub <- file.path(tmp, "stubstudy"); dir.create(file.path(stub, "hpc"), recursive = TRUE); dir.create(file.path(stub, "results_hpc", "l2d"), recursive = TRUE)
file.copy(jf, file.path(stub, "hpc", "l2d_s6_hinge_job_Ver4.sh"))
writeLines(c("KN_DIR=\"$(cd \"$(dirname \"${BASH_SOURCE[0]}\")/..\" && pwd)\"", "KN_OUT=\"${KN_DIR}/results\"", "kn_load_hpc() { :; }", "kn_verify_sif() { :; }",
             "kn_rscript() { echo \"RSCRIPT $*\"; if [[ \"$1\" == R/kn_split_guard_check.R ]]; then echo \"kn_split_guard_check: scanned 1 R file(s); 1 read populations or data sets; 1 call the guard; 0 do not\"; fi; }"), file.path(stub, "hpc", "env.sh"))
run_job <- function(env) { o <- suppressWarnings(system2("bash", shQuote(file.path(stub, "hpc", "l2d_s6_hinge_job_Ver4.sh")), stdout = TRUE, stderr = TRUE, env = c(paste0("SLURM_SUBMIT_DIR=", stub), env))); st <- attr(o, "status"); list(out = o, status = if (is.null(st)) 0L else st) }
j <- run_job("KN_L2D_LABEL=l2d_s6r_20261220")
ok(j$status == 0L && any(grepl("RSCRIPT R/kn_l2d_s6_hinge_Ver4.R --l2d-root results_hpc/l2d/l2d_s6r_20261220 --s4-dir results_hpc/l2d/l2d_s4_20261219 --s3-dir results_hpc/l2d/l2d_s3_20261218/tables", j$out)), "the job (stub environment): the guard check first, then the R script with the three folders")
j <- run_job("KN_L2D_LABEL=l2d_s6_20261220"); ok(j$status == 1L && any(grepl("refused", j$out)), "the job refuses a label that is not l2d_s6r_<date>")
j <- run_job("KN_L2D_LABEL=l2d_s4_20261219"); ok(j$status == 1L && any(grepl("refused", j$out)), "the job refuses stage 4's label")
j <- run_job(c("KN_L2D_LABEL=l2d_s6r_20261220", "KN_SUPERSEDE=1")); ok(j$status == 1L && any(grepl("KN_SUPERSEDE", j$out)), "the job refuses KN_SUPERSEDE")
j <- suppressWarnings(system2("bash", shQuote(file.path(stub, "hpc", "l2d_s6_hinge_job_Ver4.sh")), stdout = TRUE, stderr = TRUE, env = paste0("SLURM_SUBMIT_DIR=", stub))); ok(!is.null(attr(j, "status")), "the job without a label stops")
dir.create(file.path(stub, "results_hpc", "l2d", "l2d_s6r_taken", "tables"), recursive = TRUE)
j <- run_job("KN_L2D_LABEL=l2d_s6r_taken"); ok(j$status == 1L && any(grepl("never overwritten", j$out)), "the job refuses a label whose tables folder exists")

cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
if (fails > 0L) quit(status = 1L)
