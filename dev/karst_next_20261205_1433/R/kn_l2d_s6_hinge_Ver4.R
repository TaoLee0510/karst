# Ver4 (briefs/L2D_6.0a_v4.md; fix round after the audit log/L2D_6.0b.md, sha256 088eec41...; R/kn_l2d_s6_hinge.R, _Ver2.R and _Ver3.R are unchanged). Every changed or added block is marked `Ver4`. Changed or added functions:
#   must fix 1  kn_s6r_hng (adds n_one_sided_off_hinge_inf_major / _inf_nonmajor for `avg`: [6.0-1], note r2 section 19), new kn_s6r_check_hng (C9: the two add up to n_one_sided_off_hinge)
#   should fix  kn_s6r_compute (C2 on all four readings; C10: one form_reference per data set), kn_s6r_split_counts / kn_s6r_split_summary (column `bound`: lower_bound for the counts and cases, upper_bound for silent_share),
#               kn_s6r_ref_counts (n_without_reference apart from n_multiple_references; n_no_units computed for scope `all` too; n_n_major_na and n_n_major_conflict), new kn_s6r_check_refs (C10)
#   remark      near-bound words (r3 6.4, line 1033, and section 14, line 1897: an interval end within 0.005 of a bound is checked against a 200,000-resample reference; if the word differs, the report gives both in its first lines):
#               new kn_s6r_ref200k, called by kn_s6r_cells; columns lo_200k, hi_200k, word_200k, word_differs in l2d_s6r_cell.tsv and l2d_s6r_words.tsv (NA where the end is not near a bound, or with exactly 5 bases, where the
#               interval is the smallest and largest value and nothing is resampled); the checks file lists the near-bound words and every word that differs. Same key and seed rule, n_boot = 200,000.
#               Also: reported line for NA in gain_is_major / loss_is_major (informed sides), in theta and in n_major (audit item 21); the usage line names this job (audit item 24); header note on the mixed bases of the sub-level
#               columns of l2d_s6r_counts.tsv (audit item 5: n_units and n_one_sided count one-sided units; n_informed_sides counts every informed side off the hinge by whether that side is a major).
#   Not taken (audit remarks): item 10 (the 8,375 stays a reported line: r3 does not ask for a check), item 8 (C3 and C6 are consistency checks; said, not changed), item 18 (the label is not tied to results_hpc/l2d/ in the R script:
#   the job fixes it), items 3 and 11 beyond the 200,000 re-run (the independent re-computation is step 6.0c), item 4 (net ratios not asked).
# Ver3 (briefs/L2D_6.0a_v3.md; recode to design/D2d_U3U4_r2.md, sha256 083f41fe..., sections 6.2, 8.1, 19, 20; R/kn_l2d_s6_hinge.R and ..._Ver2.R are unchanged). Every changed or added line is marked `Ver3`. It closes the six differences of r2 section 20:
#   1 assertion C7: class_p is the class that gain_obs and loss_obs give, on every row read (a mismatch stops: the flags would be another status)
#   2 assertion C8: a unit's class_p is the same in each arm of its data set (units present in two arms)
#   3 the gloss of `none` is the note's: "the missing step is not the informed side of any other unit of the table". It does NOT mean informed nowhere: a lone side or a side of a triple that fails the unit rules, a major without units,
#     and a step crossed between two majors are outside the table or the class (6.2). "U3 puts the level alone" holds at most for class `none` with `crossed` FALSE: that count is an upper bound and is labelled `upper_bound`.
#   4 `crossed` (6.2 rule 9): M(c) = the copy numbers of c over the distinct major labels of the data set's units (per data set and arm); gain side missing: crossed when max M(c) >= n + 1; loss side missing: when min M(c) <= n - 1.
#     `l2d_s6r_d1.tsv` holds every class with crossed = any, TRUE, FALSE (so `none` split by crossed); check C6 adds up over crossed = any and over TRUE + FALSE.
#   5 the counts of the split ([6.0-4], 8.1): per data set and arm, per chromosome c: I(c) = S_gain(c) u {m - 1 : m in S_loss(c)}, X(c) = steps j with min M(c) <= j < max M(c), A(c) = I(c) u X(c);
#     n_split_chrom_units = #c with |I(c)| >= 2, n_split_chrom = #c with |A(c)| >= 2, n_split_pairs = sum_c choose(|A(c)|, 2); the case of a chromosome with |A(c)| >= 2, the first that applies: span (max M - min M >= 2),
#     between (an informed side of a unit of c is a major), unit (a unit of c has class both), apart. Tables l2d_s6r_split_dataset.tsv (per data set and arm), _split_summary.tsv and _split_dist.tsv (per reading;
#     the share of data sets silent on the split, as far as the table can show: n_split_chrom = 0).
#   6 [6.0-2] and [6.0-5] as far as the per-unit table allows (`l2d_s6r_ref_counts.tsv`, per scope all/pilot and group): the table carries `n_major` (read by name through the guard; if it were absent the column is NA and
#     the count falls back to the table-only bound). [6.0-2] pilot data sets with one major that is r: EXACT for data sets that have unit rows (n_major = 1 and the major of the units equals form_reference); a pilot data set with no
#     unit row is not in the table and is counted in `n_no_units` (from the fits table). [6.0-5] data sets whose dominant state is not a major: only an UPPER BOUND from the table (form_reference is the major of no unit; it also
#     counts a major that has no unit); exact only in stage 6's fits table (`r_is_major`).
# Ver2 (addition of briefs/L2D_6.0a_d1.md; R/kn_l2d_s6_hinge.R is unchanged): the D1 counts of design/D2d_U3U4.md (sha256 851a7b9a...117d) section 6, row D1, and 19 `[6.0-3]`. Every changed line is marked `Ver2`.
#   d1_class of every one-sided unit (fwd, back, both, none), from the per-unit table only (major, chrom, side flags, data set and arm): no fit value. Counts per class, per level and reading
#   (`l2d_s6r_d1.tsv`) and a sixth check C6 (the four classes add up to the one-sided units of every reading and level).
#   Definition (the note's D1 row). A one-sided unit (K, c), n = K_c, has one side without data. Its step j is the gain step n -> n+1 (side gain) or the loss step n -> n-1, which is the step n-1 -> n read backwards (side loss).
#     fwd   another major K' of the same data set and arm, with K'_c = n, has that same side informed (gain_obs for the gain side, loss_obs for the loss side)
#     back  another major K' with K'_c = n + 1 (gain side without data) or n - 1 (loss side without data) has the step as its opposite side informed (its loss side, or its gain side)
#     both  fwd and back; none  neither (Ver3: the missing step is not the informed side of any other unit of the table; it does not mean informed nowhere)
#   "Informed" and "major" are read from the unit table: a major is a K that has units in the table; a side is informed when gain_obs or loss_obs of its unit is TRUE (all units of the data set and arm count,
#   in the pair set or not). A unit dropped from the table before stage 4 (a neighbour outside the domain) cannot be seen: a limit of "the per-unit table only".
# kn_l2d_s6_hinge.R -- step 6.0 of stage 6 of line L2d: a re-reading of the stored stage-4 tables by hinge (no new fit). Code of step 6.0a (agent L2D_6.0a).
# Specification: PLAN_L2d_AMENDMENT_3_r3.md (sha256 fc19a493724ab69c3fc07dc2a222681824271f3236ca2a4216ac1ecc93fa9416) section 5.1; the words and sign words of section 6.4; stage 4's base rule and cell rule
# (R/kn_l2d_s4_score_Ver2.R, copied below where marked `copy of`, not sourced: that file runs its own main when named on the command line and sources eight libraries).
#
# What it does. For every unit of stage 4's per-unit table (data set, arm, major K, chromosome c) it sets
#   at_hinge   K_c == r_c   (r = the form reference of U2: the karyotype with the most cells over both time points; K from `major`, r from `form_reference`)
#   off_hinge  K_c != r_c
# and, within off_hinge, whether the informed side is itself a major (`off_hinge_inf_major`) or not (`off_hinge_inf_nonmajor`). The split is a property of the data (r depends on the counts only).
# Ver4 note (audit item 5): in l2d_s6r_counts.tsv the sub-levels mix two bases: n_units and n_one_sided count one-sided units only, n_informed_sides counts every informed side off the hinge by whether THAT SIDE is a major.
# Levels: all, at_hinge, off_hinge, off_hinge_inf_major, off_hinge_inf_nonmajor. For a one-sided unit the informed side is the one side with data; for a side with data (Ci) the sub-levels read whether that side
# is a major (for a one-sided unit the two are the same side).
# Readings (stage 4's cells, group set pool3 = iso, chr, ctx pooled per base, form U2 against U0 on the pair set):
#   main        oracle arm, rates lit1 to lit3           default_arm  default arm, lit1 to lit3          r1  arm `both`, rate r1
#   pilot_in    oracle arm, lit1 to lit3, the data sets of stage 3's pilot alone (column in_pilot)
# For each reading and level: counts (units, one-sided units, informed sides, bases, data sets); Cu (sides without data) and Ci (sides with data) of U2 against U0 with stage 4's base rule (at least 20 sides from
# at least 3 data sets, a positive denominator), the median over bases and a 95% interval from 10,000 resamples of whole bases (5 bases: smallest and largest; fewer than 5: none), the words of 6.4 (tolerances
# 0.05 and 0.02) and the sign words; Tao's point (one-sided units whose informed side is next to a driver event: shares wrongly low under U0 and U2, the four pooled counts, the per-base paired difference);
# the shares wrongly low and wrongly high at the side without data (all one-sided units). Seed keys begin `d1|table|l2d_s6r|`. It makes no row and decides nothing (5.1, "How it is read").
# The stratum `hng`: from stage 3's select table (stratum avg_core, avg_ext = `avg`), the counts of one-sided pair-set units off the hinge and of bases with a Cu value off the hinge; the rule of 5.1 (fewer than 200
# units or fewer than 10 bases) is applied to them. Counts only; no fit error enters the rule.
#
# Checks C1 to C5 (Ver4: C2 on all four readings), C6 (Ver2; Ver3: over crossed too), C7 and C8 (Ver3), C9 and C10 (Ver4) (a failure writes l2d_s6r_checks.txt, no table, and stops with a message):
#   C1 in_pair is the same under U0 and U2 for every unit; the two forms' rows align one to one
#   C2 every pair-set unit of the main cell has a hinge (a form reference and a copy number)
#   C3 every unit at the reference karyotype (is_form_ref) is at_hinge, and is_form_ref equals (major == form_reference)
#   C4 main cell, before the base rule: at_hinge + off_hinge = 34,801 one-sided units and 68,793 informed sides (the sums of stage 4)
#   C7 (Ver3) class_p is the class that gain_obs and loss_obs give, on every row read; C8 (Ver3) a unit has the same class_p in every arm of its data set
#   C9 (Ver4) the `avg` units off the hinge split by whether the informed side is a major add up to the off-hinge one-sided units; C10 (Ver4) every data set has at most one form_reference across its arms
#   C6 (Ver2) the four D1 classes add up to the one-sided units of every reading and level
#   C5 without the split, the per-base Cu and Ci (value, sides, data sets, the bases themselves) equal stage 4's base table to 1e-10, for every reading
# Reported, not checked: the sums after the base rule and their difference by base; the 8,375 one-sided units at the reference (stage-4 report 2.1); the number of data sets of `avg` (368).
# Refuses any output label but l2d_s6r_<date>; refuses to write into a folder that already holds tables; KN_SUPERSEDE is refused. Nothing but its own folder is written.
#
# Usage (inside the image, from the study folder; the job script hpc/l2d_s6_hinge_job_Ver4.sh does this):
#   Rscript R/kn_l2d_s6_hinge_Ver4.R --l2d-root results_hpc/l2d/l2d_s6r_<date> --s4-dir results_hpc/l2d/l2d_s4_20261219 --s3-dir results_hpc/l2d/l2d_s3_20261218/tables
# Setup order of rule 1 (PLAN_Ver5 5): kn_guard first (kn_boot_guard.R), packages and sources, kn_split_guard_start() LAST. No input table has a `split` column (stage-4 note 5.6); the guard is started all the same,
# every read goes through the guarded connections and asserts the guard first.

KS6 <- list(
  version = "L2d stage-6 hinge re-reading Ver4 (PLAN_L2d_AMENDMENT_3_r3.md fc19a493, 5.1; D1 counts and split counts of design/D2d_U3U4_r2.md 083f41fe; audit 6.0b fix round)",   # Ver4
  crossed_levels = c("any", "TRUE", "FALSE"),   # Ver3   # Ver2
  d1_classes = c("fwd", "back", "both", "none"),   # Ver2
  n_boot_ref = 200000L,   # Ver4: the reference for words near a bound
  t_u = 0.05, t_i = 0.02, min_sides = 20L, min_ds = 3L, min_base_cell = 5L, n_boot = 10000L,
  evt_min_units = 100L, evt_base_units = 20L, near_bound = 0.005, ok_tol = 1e-10,
  expect_one_sided = 34801L, expect_sides = 68793L, expect_at_reference = 8375L,     # stage 4 (main cell, pair set); the last is reported only
  hng_min_units = 200L, hng_min_bases = 10L, avg_strata = c("avg_core", "avg_ext"), avg_n = 368L,
  groups = c("iso", "chr", "ctx"), rates = c("lit1", "lit2", "lit3"),
  levels = c("all", "at_hinge", "off_hinge", "off_hinge_inf_major", "off_hinge_inf_nonmajor"),
  readings = data.frame(reading = c("main", "default_arm", "r1", "pilot_in"), arm = c("oracle", "default", "both", "oracle"), rate_set = c("lit1-3", "lit1-3", "r1", "lit1-3"),
                        pilot_only = c(FALSE, FALSE, FALSE, TRUE),
                        s4_split_by = c("none", "none", "none", "pilot"), s4_level = c("all", "all", "all", "in"), stringsAsFactors = FALSE),
  label_re = "^l2d_s6r_[A-Za-z0-9_.-]+$", s4_re = "^l2d_s4_[A-Za-z0-9_.-]+$",
  unit_cols_opt = c(n_major = "integer"),   # Ver3: read when present (the per-unit table carries it)
  unit_cols = c(dataset_id = "character", base_id = "character", group = "character", rate_id = "character", arm = "character", form = "character", major = "character", chrom = "integer",
                theta = "numeric", marked_side = "character", class_p = "character", form_reference = "character", gain_obs = "logical", loss_obs = "logical",
                gain_is_major = "logical", loss_is_major = "logical", evt_unit = "logical", is_form_ref = "logical", in_pair = "logical", in_pilot = "logical",
                err_gain = "numeric", err_loss = "numeric", err_unf = "numeric"),
  fit_cols = c(dataset_id = "character", group = "character", rate_id = "character", arm = "character", form = "character", in_pilot = "logical", status = "character", file_state = "character"),
  base_cols = c(group_set = "character", arm = "character", rate_set = "character", unit_set = "character", split_by = "character", level = "character", form = "character", measure = "character",
                base_id = "character", value = "numeric", n_sides = "integer", n_units = "integer", n_datasets = "integer")
)

# ---- 0. Setup helpers --------------------------------------------------------------------------------------------------------------------------------
kn_s6r_assert_guard <- function() {
  if (!exists("kn_split_guard_active", mode = "function") || !isTRUE(kn_split_guard_active()))
    stop("kn_l2d_s6_hinge: the split guard is not active (source R/kn_split_guard.R and call kn_split_guard_start() last in the setup)", call. = FALSE)
  invisible(TRUE)
}
kn_s6r_bind <- function(l) { l <- Filter(Negate(is.null), l); if (!length(l)) NULL else do.call(rbind, l) }

# One tab-separated table (plain or .gz), only the columns in `cols` (named by class). Through the guarded connections; stops when a column is missing.
kn_s6r_read <- function(f, cols, opt = NULL) {   # Ver3: opt = columns read when present
  kn_s6r_assert_guard()
  if (!file.exists(f)) stop(sprintf("kn_l2d_s6_hinge: input table not found: %s", f), call. = FALSE)
  con <- if (grepl("\\.gz$", f)) gzfile(f, "rt") else file(f, "rt")
  hd <- strsplit(readLines(con, n = 1L), "\t", fixed = TRUE)[[1L]]
  close(con)
  miss <- setdiff(names(cols), hd)
  if (length(miss)) stop(sprintf("kn_l2d_s6_hinge: %s lacks the column(s) %s", basename(f), paste(miss, collapse = ", ")), call. = FALSE)
  cc <- rep("NULL", length(hd)); names(cc) <- hd; cc[names(cols)] <- cols
  if (length(opt)) { o <- opt[names(opt) %in% hd]; cc[names(o)] <- o }   # Ver3
  con <- if (grepl("\\.gz$", f)) gzfile(f, "rt") else file(f, "rt")
  on.exit(close(con))
  utils::read.delim(con, stringsAsFactors = FALSE, quote = "", comment.char = "", na.strings = "NA", colClasses = unname(cc))
}

# ---- 1. The hinge --------------------------------------------------------------------------------------------------------------------------------------
# Copy number of chromosome `chrom` in the karyotype label ("c1.c2.....cn"); NA where the label or the chromosome is missing.
kn_s6r_copy_at <- function(labels, chrom) {
  labels <- as.character(labels); out <- rep(NA_integer_, length(labels))
  ok <- !is.na(labels) & !is.na(chrom)
  if (!any(ok)) return(out)
  u <- unique(labels[ok]); parts <- strsplit(u, ".", fixed = TRUE)
  if (length(unique(lengths(parts))) != 1L) stop("kn_l2d_s6_hinge: karyotype labels of different lengths", call. = FALSE)
  M <- matrix(suppressWarnings(as.integer(unlist(parts, use.names = FALSE))), nrow = length(u), byrow = TRUE)
  j <- chrom[ok]; good <- j >= 1L & j <= ncol(M)
  v <- rep(NA_integer_, sum(ok)); i <- match(labels[ok], u)
  v[good] <- M[cbind(i[good], j[good])]
  out[ok] <- v
  out
}

# The units of both forms as one row per unit (rows of U0 in the table's order; the U2 row looked up by key; stage 4's kn_l2d_wide aligns on U0 the same way).
# Adds: pair (in_pair of the U2 row), form_reference and is_form_ref (U2 row), the hinge columns, and the errors of both forms side by side.
kn_s6r_wide <- function(U) {
  need <- names(KS6$unit_cols)
  if (!all(need %in% names(U))) stop("kn_l2d_s6_hinge: the unit table lacks columns", call. = FALSE)
  U$base_id <- as.character(U$base_id)
  for (cn in c("gain_obs", "loss_obs", "gain_is_major", "loss_is_major", "evt_unit", "in_pair", "in_pilot")) U[[cn]] <- U[[cn]] %in% TRUE
  key <- function(x) paste(x$dataset_id, x$arm, x$major, x$chrom, sep = "\r")
  u0 <- U[U$form == "U0", , drop = FALSE]; u2 <- U[U$form == "U2", , drop = FALSE]
  k0 <- key(u0); k2 <- key(u2)
  align <- list(dup_U0 = sum(duplicated(k0)), dup_U2 = sum(duplicated(k2)), only_U0 = sum(!(k0 %in% k2)), only_U2 = sum(!(k2 %in% k0)))
  m <- match(k0, k2)
  W <- u0[, c("dataset_id", "base_id", "group", "rate_id", "arm", "major", "chrom", "theta", "marked_side", "class_p", "gain_obs", "loss_obs", "gain_is_major", "loss_is_major", "evt_unit", "in_pilot"), drop = FALSE]
  W$in_pair_U0 <- u0$in_pair; W$in_pair_U2 <- u2$in_pair[m]
  W$form_reference <- u2$form_reference[m]; W$is_form_ref <- u2$is_form_ref[m]
  W$err_gain_U0 <- u0$err_gain; W$err_gain_U2 <- u2$err_gain[m]
  W$err_loss_U0 <- u0$err_loss; W$err_loss_U2 <- u2$err_loss[m]
  W$err_unf_U0 <- u0$err_unf; W$err_unf_U2 <- u2$err_unf[m]
  W$k_c <- kn_s6r_copy_at(W$major, W$chrom); W$r_c <- kn_s6r_copy_at(W$form_reference, W$chrom)
  W$hinge <- ifelse(is.na(W$k_c) | is.na(W$r_c), NA_character_, ifelse(W$k_c == W$r_c, "at_hinge", "off_hinge"))
  W$one_sided <- W$class_p %in% c("gain_only", "loss_only")
  W$d1_class <- kn_s6r_d1_class(W)   # Ver2
  W$crossed <- kn_s6r_crossed(W)   # Ver3
  W$inf_major <- ifelse(W$class_p == "gain_only", W$gain_is_major, ifelse(W$class_p == "loss_only", W$loss_is_major, NA))
  attr(W, "align") <- align
  W
}

# Ver2: the D1 class of every one-sided unit (NA for the others). Looks only at the units' major, chrom, copy number, side flags, data set and arm.
kn_s6r_d1_class <- function(W) {
  n <- nrow(W); out <- rep(NA_character_, n)
  if (!n) return(out)
  key <- function(i, c, k) paste(W$dataset_id[i], W$arm[i], c, k, sep = "\r")
  all_i <- seq_len(n)
  kg <- unique(key(all_i[W$gain_obs & !is.na(W$k_c)], W$chrom[W$gain_obs & !is.na(W$k_c)], W$k_c[W$gain_obs & !is.na(W$k_c)]))   # steps informed from above (gain side with data) at copy number k
  kl <- unique(key(all_i[W$loss_obs & !is.na(W$k_c)], W$chrom[W$loss_obs & !is.na(W$k_c)], W$k_c[W$loss_obs & !is.na(W$k_c)]))   # loss side with data at copy number k
  gu <- which(W$class_p == "loss_only" & !is.na(W$k_c))   # the gain side has no data
  lu <- which(W$class_p == "gain_only" & !is.na(W$k_c))   # the loss side has no data
  fwd <- rep(FALSE, n); back <- rep(FALSE, n)
  fwd[gu] <- key(gu, W$chrom[gu], W$k_c[gu]) %in% kg;           back[gu] <- key(gu, W$chrom[gu], W$k_c[gu] + 1L) %in% kl
  fwd[lu] <- key(lu, W$chrom[lu], W$k_c[lu]) %in% kl;           back[lu] <- key(lu, W$chrom[lu], W$k_c[lu] - 1L) %in% kg
  os <- c(gu, lu)
  out[os] <- ifelse(fwd[os] & back[os], "both", ifelse(fwd[os], "fwd", ifelse(back[os], "back", "none")))
  out
}

# Ver3: the copy numbers of every chromosome over the distinct major labels of each data set and arm (the labels of the data set's units): the smallest and the largest, one row per (data set, arm).
kn_s6r_label_range <- function(W) {
  key <- paste(W$dataset_id, W$arm, sep = "\r")
  dm <- unique(data.frame(key = key, major = W$major, stringsAsFactors = FALSE))
  dm <- dm[!is.na(dm$major), , drop = FALSE]
  if (!nrow(dm)) return(list(min = matrix(integer(0), 0L, 0L), max = matrix(integer(0), 0L, 0L)))
  u <- unique(dm$major); parts <- strsplit(u, ".", fixed = TRUE)
  if (length(unique(lengths(parts))) != 1L) stop("kn_l2d_s6_hinge: karyotype labels of different lengths", call. = FALSE)
  P <- matrix(suppressWarnings(as.integer(unlist(parts, use.names = FALSE))), nrow = length(u), byrow = TRUE)[match(dm$major, u), , drop = FALSE]
  ks <- sort(unique(dm$key), method = "radix"); g <- factor(dm$key, levels = ks)
  mn <- vapply(seq_len(ncol(P)), function(c) as.integer(tapply(P[, c], g, min)), integer(length(ks))); mx <- vapply(seq_len(ncol(P)), function(c) as.integer(tapply(P[, c], g, max)), integer(length(ks)))
  mn <- matrix(mn, nrow = length(ks)); mx <- matrix(mx, nrow = length(ks)); rownames(mn) <- rownames(mx) <- ks
  list(min = mn, max = mx)
}
# Ver3: `crossed` of every one-sided unit (NA for the others) by 6.2 rule 9. Gain side missing (class loss_only): TRUE when max M(c) >= n + 1; loss side missing (class gain_only): TRUE when min M(c) <= n - 1.
kn_s6r_crossed <- function(W) {
  out <- rep(NA, nrow(W)); if (!nrow(W)) return(out)
  R <- kn_s6r_label_range(W); key <- paste(W$dataset_id, W$arm, sep = "\r")
  i <- which(W$one_sided & !is.na(W$k_c) & !is.na(W$chrom)); if (!length(i)) return(out)
  r <- match(key[i], rownames(R$min)); ok <- !is.na(r) & W$chrom[i] <= ncol(R$min); i <- i[ok]; r <- r[ok]
  mn <- R$min[cbind(r, W$chrom[i])]; mx <- R$max[cbind(r, W$chrom[i])]
  out[i] <- ifelse(W$class_p[i] == "loss_only", mx >= W$k_c[i] + 1L, mn <= W$k_c[i] - 1L)
  out
}
# Ver3: the assertions of 6.2 rules 2 and 3 on the rows read. Return the number of rows (units) that break them.
kn_s6r_class_of_flags <- function(g, l) ifelse(g & l, "both", ifelse(g, "gain_only", ifelse(l, "loss_only", "none")))
kn_s6r_assert_class <- function(U) {   # C7: class_p is the class the two flags give, on every row (every form)
  exp <- kn_s6r_class_of_flags(U$gain_obs %in% TRUE, U$loss_obs %in% TRUE)
  bad <- is.na(U$class_p) | U$class_p != exp
  kn_s6r_chk("C7 class_p is the class that gain_obs and loss_obs give", !any(bad), sprintf("%d rows read (all forms, arms and groups); %d rows whose class_p differs from the flags%s", nrow(U), sum(bad),
             if (any(bad)) sprintf(" (first: %s, %s, chrom %s)", U$dataset_id[which(bad)[1L]], U$major[which(bad)[1L]], U$chrom[which(bad)[1L]]) else ""))
}
kn_s6r_assert_arms <- function(U) {   # C8: a unit (data set, major, chrom) has the same class_p in every arm it appears in (rows of form U0)
  u <- U[U$form == "U0", c("dataset_id", "major", "chrom", "arm", "class_p"), drop = FALSE]
  k <- paste(u$dataset_id, u$major, u$chrom, sep = "\r"); nc <- tapply(u$class_p, k, function(x) length(unique(x))); na <- tapply(u$arm, k, function(x) length(unique(x)))
  bad <- names(nc)[nc > 1L]
  kn_s6r_chk("C8 a unit has the same class in every arm of its data set", length(bad) == 0L,
             sprintf("%d units appear in two arms or more; %d have different classes in different arms%s", sum(na > 1L), length(bad), if (length(bad)) sprintf(" (first: %s)", gsub("\r", " / ", bad[1L])) else ""))
}

# Ver3: the counts of the split ([6.0-4], 8.1), per data set and arm, from the unit rows of form U0 (every unit of the data set and arm, of any class, in the pair set or not).
kn_s6r_split_counts <- function(W) {
  key <- paste(W$dataset_id, W$arm, sep = "\r"); R <- kn_s6r_label_range(W)
  grp <- split(seq_len(nrow(W)), factor(key, levels = unique(key)))
  rows <- lapply(names(grp), function(kk) {
    i <- grp[[kk]]; r <- match(kk, rownames(R$min)); nchr <- ncol(R$min)
    nu <- 0L; nc <- 0L; npairs <- 0L; cs <- c(span = 0L, between = 0L, unit = 0L, apart = 0L)
    for (c in seq_len(nchr)) {
      ic <- i[W$chrom[i] == c & !is.na(W$k_c[i])]
      sg <- unique(W$k_c[ic][W$gain_obs[ic]]); sl <- unique(W$k_c[ic][W$loss_obs[ic]])
      I <- union(sg, sl - 1L); lo <- R$min[r, c]; hi <- R$max[r, c]
      X <- if (hi > lo) seq.int(lo, hi - 1L) else integer(0)
      A <- union(I, X)
      if (length(I) >= 2L) nu <- nu + 1L
      if (length(A) >= 2L) {
        nc <- nc + 1L; npairs <- npairs + choose(length(A), 2L)
        k <- if (hi - lo >= 2L) "span" else if (any((W$gain_obs[ic] & W$gain_is_major[ic]) | (W$loss_obs[ic] & W$loss_is_major[ic]))) "between" else if (any(W$class_p[ic] == "both")) "unit" else "apart"
        cs[[k]] <- cs[[k]] + 1L
      }
    }
    j <- i[1L]
    data.frame(dataset_id = W$dataset_id[j], arm = W$arm[j], base_id = W$base_id[j], group = W$group[j], rate_id = W$rate_id[j], in_pilot = W$in_pilot[j], n_split_chrom_units = nu, n_split_chrom = nc, n_split_pairs = as.integer(npairs),
               n_case_span = cs[["span"]], n_case_between = cs[["between"]], n_case_unit = cs[["unit"]], n_case_apart = cs[["apart"]], silent = nc == 0L,
               bound_counts = "lower_bound", bound_silent = "upper_bound", stringsAsFactors = FALSE)   # Ver4: M(c) sees only majors with units and lone sides are not in the table
  })
  kn_s6r_bind(rows)
}
# Ver3: per reading, the distribution of the counts over the data sets that have a pair-set unit in the reading (and its arm), and the share silent on the split.
kn_s6r_split_summary <- function(sp, W, rd, ix) {
  ds <- unique(W$dataset_id[ix]); d <- sp[sp$arm == rd$arm & sp$dataset_id %in% ds, , drop = FALSE]
  meas <- c("n_split_chrom_units", "n_split_chrom", "n_split_pairs", "n_case_span", "n_case_between", "n_case_unit", "n_case_apart")
  summ <- kn_s6r_bind(lapply(meas, function(m) { v <- d[[m]]
    data.frame(reading = rd$reading, measure = m, n_datasets = length(v), min = if (length(v)) min(v) else NA, q25 = if (length(v)) unname(stats::quantile(v, 0.25, type = 7)) else NA, median = if (length(v)) stats::median(v) else NA,
               q75 = if (length(v)) unname(stats::quantile(v, 0.75, type = 7)) else NA, max = if (length(v)) max(v) else NA, mean = if (length(v)) mean(v) else NA, sum = sum(v), bound = "lower_bound", stringsAsFactors = FALSE) }))
  sil <- data.frame(reading = rd$reading, measure = "silent_share", n_datasets = nrow(d), min = NA, q25 = NA, median = NA, q75 = NA, max = NA, mean = if (nrow(d)) mean(d$silent) else NA, sum = sum(d$silent), bound = "upper_bound", stringsAsFactors = FALSE)
  dist <- kn_s6r_bind(lapply(meas[1:3], function(m) { if (!nrow(d)) return(NULL); t <- table(d[[m]]); data.frame(reading = rd$reading, measure = m, value = as.integer(names(t)), n_datasets = as.integer(t), bound = "lower_bound", stringsAsFactors = FALSE) }))
  list(summary = rbind(summ, sil), dist = dist)
}

# Ver3: [6.0-2] and [6.0-5] as far as the per-unit table allows, per scope (all data sets of the table; the data sets of the pilot) and group (and all groups). Uses the rows of form U2 (the reference) and the major labels of the units.
kn_s6r_ref_counts <- function(U, fits = NULL) {   # Ver4: no reference apart from several references; n_no_units for every scope; n_major NA and conflicts counted
  u2 <- U[U$form == "U2", , drop = FALSE]
  has_nm <- "n_major" %in% names(U) && any(!is.na(U$n_major))
  per <- do.call(rbind, lapply(split(seq_len(nrow(u2)), u2$dataset_id), function(i) {
    refs <- unique(u2$form_reference[i][!is.na(u2$form_reference[i])]); majors <- unique(u2$major[i]); nm <- if (has_nm) unique(u2$n_major[i][!is.na(u2$n_major[i])]) else NA_integer_
    data.frame(dataset_id = u2$dataset_id[i[1L]], group = u2$group[i[1L]], in_pilot = any(u2$in_pilot[i] %in% TRUE), n_refs = length(refs), has_ref = length(refs) == 1L, n_distinct_major = length(majors),
               n_major = if (length(nm) == 1L) nm else NA_integer_, n_major_conflict = length(nm) > 1L, ref_is_a_unit_major = length(refs) == 1L && refs %in% majors, stringsAsFactors = FALSE) }))
  if (is.null(per)) return(NULL)
  per$one_major_is_r_exact <- !is.na(per$n_major) & per$n_major == 1L & per$has_ref & per$n_distinct_major == 1L & per$ref_is_a_unit_major
  per$one_major_is_r_table_bound <- per$has_ref & per$n_distinct_major == 1L & per$ref_is_a_unit_major
  per$ref_not_a_unit_major <- per$has_ref & !per$ref_is_a_unit_major
  mk <- function(d, scope, grp) {
    nu <- NA_integer_
    if (!is.null(fits)) { f <- fits[(scope == "all" | fits$in_pilot %in% TRUE) & (grp == "all" | fits$group == grp), , drop = FALSE]; nu <- length(setdiff(unique(f$dataset_id), per$dataset_id)) }   # Ver4: both scopes
    data.frame(scope = scope, group = grp, n_datasets = nrow(d), n_without_reference = sum(d$n_refs == 0L), n_multiple_references = sum(d$n_refs > 1L), n_n_major_known = sum(!is.na(d$n_major)),
               n_n_major_na = if (has_nm) sum(is.na(d$n_major) & !d$n_major_conflict) else NA_integer_, n_n_major_conflict = sum(d$n_major_conflict),
               n_one_major_is_r = sum(d$one_major_is_r_exact), kind_one_major_is_r = if (has_nm) "exact" else "upper_bound",
               n_one_major_is_r_table_bound = sum(d$one_major_is_r_table_bound), n_ref_not_a_unit_major = sum(d$ref_not_a_unit_major), kind_ref_not_a_major = "upper_bound", n_no_units = nu, stringsAsFactors = FALSE)
  }
  rows <- list()
  for (scope in c("all", "pilot")) { d0 <- if (scope == "pilot") per[per$in_pilot, , drop = FALSE] else per
    for (g in c("all", sort(unique(per$group)))) rows[[length(rows) + 1L]] <- mk(if (g == "all") d0 else d0[d0$group == g, , drop = FALSE], scope, g) }
  kn_s6r_bind(rows)
}
# Ver4: C10, a data set has at most one form_reference over its rows (r is a property of the counts, the same in every arm: r3 5.1). Data sets with none are counted, not stopped.
kn_s6r_check_refs <- function(rc) { a <- rc[rc$scope == "all" & rc$group == "all", ]
  kn_s6r_chk("C10 at most one form_reference per data set", a$n_multiple_references == 0L, sprintf("%d data sets in the table; %d with two or more different form_reference values; %d with none", a$n_datasets, a$n_multiple_references, a$n_without_reference)) }

# The informed sides of the units (the gain side where it has cells, the loss side where it has cells), with the level columns of their unit and the errors of both forms.
kn_s6r_sides <- function(W) {
  one <- function(side) {
    g <- which(if (side == "gain") W$gain_obs else W$loss_obs)
    if (!length(g)) return(NULL)
    d <- data.frame(idx = g, side = side, hinge = W$hinge[g], side_major = if (side == "gain") W$gain_is_major[g] else W$loss_is_major[g],
                    base_id = W$base_id[g], dataset_id = W$dataset_id[g], stringsAsFactors = FALSE)
    d$e_U0 <- if (side == "gain") W$err_gain_U0[g] else W$err_loss_U0[g]
    d$e_U2 <- if (side == "gain") W$err_gain_U2[g] else W$err_loss_U2[g]
    d
  }
  kn_s6r_bind(list(one("gain"), one("loss")))
}

# Masks of the five levels over units (`hinge`, `one_sided`, `inf_major`) or over sides (`hinge`, `side_major`).
kn_s6r_level_masks <- function(hinge, sub_major, one_sided = rep(TRUE, length(hinge))) {
  at <- hinge %in% "at_hinge"; off <- hinge %in% "off_hinge"
  list(all = rep(TRUE, length(hinge)), at_hinge = at, off_hinge = off,
       off_hinge_inf_major = off & one_sided & sub_major %in% TRUE, off_hinge_inf_nonmajor = off & one_sided & sub_major %in% FALSE)
}

# ---- 2. Stage 4's base rule and cell rule (copies, with the stage-6 key) ------------------------------------------------------------------------------
# copy of kn_l2d_base_rule (R/kn_l2d_s4_score_Ver2.R): at least 20 sides from at least 3 data sets and a positive denominator.
kn_s6r_base_rule <- function(n_sides, n_ds, den) n_sides >= KS6$min_sides & n_ds >= KS6$min_ds & is.finite(den) & den > 0
# copy of kn_l2d_ratio_bases: per-base sqrt(sum e_f^2 / sum e_0^2) over the sides where both errors are finite; one row per base with a value.
kn_s6r_ratio_bases <- function(base, ds, e_f, e_0) {
  ok <- is.finite(e_f) & is.finite(e_0)
  if (!any(ok)) return(NULL)
  base <- base[ok]; ds <- ds[ok]; e_f <- e_f[ok]; e_0 <- e_0[ok]
  S <- rowsum(cbind(f = e_f^2, z = e_0^2, n = 1), base, reorder = TRUE)
  nds <- tapply(ds, base, function(x) length(unique(x)))[rownames(S)]
  keep <- kn_s6r_base_rule(S[, "n"], as.integer(nds), S[, "z"])
  if (!any(keep)) return(NULL)
  b <- rownames(S)[keep]
  data.frame(base_id = b, value = sqrt(S[keep, "f"] / S[keep, "z"]), E_F = sqrt(S[keep, "f"] / S[keep, "n"]), E_0 = sqrt(S[keep, "z"] / S[keep, "n"]),
             n_sides = as.integer(S[keep, "n"]), n_datasets = as.integer(nds[keep]), stringsAsFactors = FALSE)
}
# copy of kn_l2d_cell_stat: median over the bases with a value; 10,000 resamples of whole bases (km_boot_median, seed km_seed(key)); exactly 5 bases: smallest and largest; fewer than 5: no median.
kn_s6r_cell_stat <- function(base_id, value, key) {
  f <- is.finite(value); nb <- sum(f)
  out <- list(n_base = nb, status = if (nb >= KS6$min_base_cell) "ok" else "insufficient", median = NA_real_, lo = NA_real_, hi = NA_real_, key = key, seed = km_seed(key))
  if (nb >= KS6$min_base_cell) {
    b <- km_boot_median(base_id[f], value[f], key, n_boot = KS6$n_boot)
    out$median <- b[["median"]]; out$lo <- b[["ci_low"]]; out$hi <- b[["ci_high"]]
    if (nb == KS6$min_base_cell) { out$lo <- min(value[f]); out$hi <- max(value[f]) }
  }
  out
}
# copy of kn_l2d_word (section 6.4): cost, help, none, open; fewer than 5 bases or a missing number: open.
kn_s6r_word <- function(median, lo, hi, n_base, t) {
  if (!is.finite(n_base) || n_base < KS6$min_base_cell || !all(is.finite(c(median, lo, hi)))) return("open")
  if (median > 1 + t && lo > 1) "cost" else if (median < 1 - t && hi < 1) "help" else if (lo >= 1 - t && hi <= 1 + t) "none" else "open"
}
# copy of kn_l2d_sign_word with about = 1 (section 6.4, sign words): higher / lower / no difference shown; fewer than 5 bases: too little to tell.
kn_s6r_sign_word <- function(median, lo, hi, n_base, about = 1) {
  if (!is.finite(n_base) || n_base < KS6$min_base_cell || !all(is.finite(c(median, lo, hi)))) return("too little to tell")
  if (lo > about) "higher" else if (hi < about) "lower" else "no difference shown"
}
# copy of kn_l2d_evt_word: the word for the paired difference of Tao's point.
kn_s6r_evt_word <- function(median, lo, hi, n_base, n_units) {
  if (!is.finite(n_units) || n_units < KS6$evt_min_units || !is.finite(n_base) || n_base < KS6$min_base_cell || !all(is.finite(c(median, lo, hi)))) return("too little to tell")
  if (median < 0 && hi < 0) "lower" else if (median > 0 && lo > 0) "higher" else "no difference shown"
}
kn_s6r_near_bound <- function(lo, hi, t) { b <- c(1 - t, 1, 1 + t); isTRUE(any(abs(outer(c(lo, hi), b, "-")) <= KS6$near_bound, na.rm = TRUE)) }
kn_s6r_pool <- function(ef, e0) { ok <- is.finite(ef) & is.finite(e0); if (any(ok)) sqrt(sum(ef[ok]^2) / sum(e0[ok]^2)) else NA_real_ }
kn_s6r_key <- function(...) paste("d1|table|l2d_s6r", ..., sep = "|")

# ---- 3. The rows of a reading --------------------------------------------------------------------------------------------------------------------------
# The pair-set units of a reading (stage 4's group set pool3, arm and rate set; the data sets of the pilot for `pilot_in`).
kn_s6r_reading_rows <- function(W, rd) {
  rates <- if (identical(rd$rate_set, "r1")) "r1" else KS6$rates
  m <- W$arm == rd$arm & W$rate_id %in% rates & W$group %in% KS6$groups & (W$in_pair_U2 %in% TRUE)
  if (isTRUE(rd$pilot_only)) m <- m & (W$in_pilot %in% TRUE)
  which(m)
}

# ---- 4. Counts, cells, Tao's point, shares -------------------------------------------------------------------------------------------------------------
kn_s6r_counts <- function(W, S, rd, ix) {
  Wr <- W[ix, , drop = FALSE]
  um <- kn_s6r_level_masks(Wr$hinge, Wr$inf_major, Wr$one_sided)
  Sr <- if (is.null(S)) NULL else { j <- which(S$idx %in% ix); S[j, , drop = FALSE] }
  sm <- if (is.null(Sr)) NULL else kn_s6r_level_masks(Sr$hinge, Sr$side_major)
  rows <- lapply(KS6$levels, function(lv) {
    m <- um[[lv]]; sub <- lv %in% c("off_hinge_inf_major", "off_hinge_inf_nonmajor")
    ms <- if (is.null(sm)) logical(0) else sm[[lv]]
    data.frame(reading = rd$reading, level = lv, n_units = sum(m), n_one_sided = sum(m & Wr$one_sided), n_both_sided = if (sub) NA_integer_ else sum(m & Wr$class_p == "both"),
               n_neither_side = if (sub) NA_integer_ else sum(m & !(Wr$class_p %in% c("both", "gain_only", "loss_only"))),
               n_informed_sides = sum(ms), n_bases_with_units = length(unique(Wr$base_id[m])), n_datasets = length(unique(Wr$dataset_id[m])), stringsAsFactors = FALSE)
  })
  kn_s6r_bind(rows)
}

# Ver2, Ver3: counts of the one-sided units of a reading by D1 class, per level and per `crossed` (any, TRUE, FALSE; the same unit masks as the other tables; the sub-levels hold one-sided units only).
# `bound`: `upper_bound` for class none with crossed FALSE (the units where "U3 puts the level alone" can hold at most; 6.2), else `exact` (of the table).
kn_s6r_d1_counts <- function(W, rd, ix) {
  Wr <- W[ix, , drop = FALSE]
  um <- kn_s6r_level_masks(Wr$hinge, Wr$inf_major, Wr$one_sided)
  rows <- list()
  for (lv in KS6$levels) for (cl in KS6$d1_classes) for (cr in KS6$crossed_levels) {
    m <- um[[lv]] & Wr$one_sided & Wr$d1_class %in% cl & (cr == "any" | as.character(Wr$crossed) %in% cr)
    rows[[length(rows) + 1L]] <- data.frame(reading = rd$reading, level = lv, d1_class = cl, crossed = cr, n_units = sum(m), n_datasets = length(unique(Wr$dataset_id[m])), n_bases = length(unique(Wr$base_id[m])),
                                            bound = if (cl == "none" && cr == "FALSE") "upper_bound" else "exact", stringsAsFactors = FALSE)
  }
  r <- kn_s6r_bind(rows)
  tot <- tapply(r$n_units[r$crossed == "any"], r$level[r$crossed == "any"], sum)[r$level]
  r$share_of_level <- ifelse(tot > 0, r$n_units / tot, NA_real_)
  r
}
# Ver2, Ver3: C6, over crossed = any the four classes add up to the one-sided units of the counts table, for every reading and level; and crossed TRUE + FALSE = any for every class.
kn_s6r_check_d1 <- function(d1, counts) {
  a <- d1[d1$crossed == "any", , drop = FALSE]
  s <- tapply(a$n_units, paste(a$reading, a$level), sum)
  c1 <- setNames(counts$n_one_sided, paste(counts$reading, counts$level))
  ids <- names(c1); sv <- ifelse(ids %in% names(s), s[ids], NA)
  bad <- ids[is.na(sv) | abs(sv - c1[ids]) > 0]
  kx <- paste(d1$reading, d1$level, d1$d1_class); ta <- tapply(d1$n_units[d1$crossed == "any"], kx[d1$crossed == "any"], sum)
  tf <- tapply(d1$n_units[d1$crossed %in% c("TRUE", "FALSE")], kx[d1$crossed %in% c("TRUE", "FALSE")], sum)
  bad_x <- names(ta)[!(names(ta) %in% names(tf)) | abs(ifelse(names(ta) %in% names(tf), tf[names(ta)], NA) - ta) > 0 | is.na(ifelse(names(ta) %in% names(tf), tf[names(ta)], NA))]
  kn_s6r_chk("C6 the D1 classes add up to the one-sided units", length(bad) == 0L && length(bad_x) == 0L && !anyNA(d1$d1_class) && all(d1$d1_class %in% KS6$d1_classes) && all(d1$crossed %in% KS6$crossed_levels),
             sprintf("%d (reading, level) pairs; %d where the four classes do not sum to the one-sided units%s; %d (reading, level, class) cells where crossed TRUE + FALSE is not the whole%s", length(ids), length(bad),
                     if (length(bad)) paste0(" (", paste(bad[seq_len(min(3L, length(bad)))], collapse = ", "), ")") else "", length(bad_x), if (length(bad_x)) paste0(" (", paste(bad_x[seq_len(min(3L, length(bad_x)))], collapse = ", "), ")") else ""))
}

# Ver4: the 200,000-resample reference of a word whose interval end lies within 0.005 of a bound (r3 6.4 and section 14; stage 4's practice). Returns NA fields when the end is not near a bound or when nothing is resampled
# (fewer than 6 bases: no interval, or exactly 5: the smallest and largest value). Same key (so the same seed rule) as the cell's own interval.
kn_s6r_ref200k <- function(bv, cs, key, t, near) {
  na <- list(lo_200k = NA_real_, hi_200k = NA_real_, word_200k = NA_character_, word_differs = NA)
  if (!isTRUE(near) || is.null(bv) || cs$n_base < KS6$min_base_cell + 1L) return(na)
  b <- km_boot_median(bv$base_id, bv$value, key, n_boot = KS6$n_boot_ref)
  w <- kn_s6r_word(cs$median, b[["ci_low"]], b[["ci_high"]], cs$n_base, t)
  list(lo_200k = b[["ci_low"]], hi_200k = b[["ci_high"]], word_200k = w, word_differs = !identical(w, kn_s6r_word(cs$median, cs$lo, cs$hi, cs$n_base, t)))
}

# Cu and Ci of U2 against U0 per level: the per-base table and the cell table (with the words).
kn_s6r_cells <- function(W, S, rd, ix) {
  Wr <- W[ix, , drop = FALSE]; os <- Wr$one_sided
  um <- kn_s6r_level_masks(Wr$hinge, Wr$inf_major, Wr$one_sided)
  Sr <- if (is.null(S)) NULL else S[S$idx %in% ix, , drop = FALSE]
  sm <- if (is.null(Sr)) NULL else kn_s6r_level_masks(Sr$hinge, Sr$side_major)
  base_rows <- list(); cell_rows <- list()
  add <- function(lv, me, bv, pooled) {
    key <- kn_s6r_key("cell", rd$reading, lv, me, "U2")
    nb <- if (is.null(bv)) 0L else nrow(bv)
    cs <- if (is.null(bv)) kn_s6r_cell_stat(character(0), numeric(0), key) else kn_s6r_cell_stat(bv$base_id, bv$value, key)
    t <- if (me == "Cu") KS6$t_u else KS6$t_i
    nb200 <- kn_s6r_ref200k(bv, cs, key, t, kn_s6r_near_bound(cs$lo, cs$hi, t))   # Ver4
    if (!is.null(bv)) base_rows[[length(base_rows) + 1L]] <<- cbind(data.frame(reading = rd$reading, level = lv, measure = me, stringsAsFactors = FALSE),
                                                                  bv[, c("base_id", "value", "n_sides", "n_datasets", "E_F", "E_0")])
    cell_rows[[length(cell_rows) + 1L]] <<- data.frame(reading = rd$reading, level = lv, measure = me, n_base = cs$n_base, n_units = if (is.null(bv)) 0L else sum(bv$n_sides),
                                                       n_datasets = if (is.null(bv)) 0L else sum(bv$n_datasets), median = cs$median, lo = cs$lo, hi = cs$hi, pooled = pooled, status = cs$status,
                                                       t = t, word = kn_s6r_word(cs$median, cs$lo, cs$hi, cs$n_base, t), sign_word = kn_s6r_sign_word(cs$median, cs$lo, cs$hi, cs$n_base),
                                                       end_near_bound = kn_s6r_near_bound(cs$lo, cs$hi, t),
                                                       lo_200k = nb200$lo_200k, hi_200k = nb200$hi_200k, word_200k = nb200$word_200k, word_differs = nb200$word_differs, key = cs$key, seed = cs$seed, stringsAsFactors = FALSE)   # Ver4
  }
  for (lv in KS6$levels) {
    ru <- which(um[[lv]] & os)                                           # one-sided units: the side without data (Cu)
    bu <- if (length(ru)) kn_s6r_ratio_bases(Wr$base_id[ru], Wr$dataset_id[ru], Wr$err_unf_U2[ru], Wr$err_unf_U0[ru]) else NULL
    add(lv, "Cu", bu, if (length(ru)) kn_s6r_pool(Wr$err_unf_U2[ru], Wr$err_unf_U0[ru]) else NA_real_)
    ri <- if (is.null(sm)) integer(0) else which(sm[[lv]])               # every side with data (Ci)
    bi <- if (length(ri)) kn_s6r_ratio_bases(Sr$base_id[ri], Sr$dataset_id[ri], Sr$e_U2[ri], Sr$e_U0[ri]) else NULL
    add(lv, "Ci", bi, if (length(ri)) kn_s6r_pool(Sr$e_U2[ri], Sr$e_U0[ri]) else NA_real_)
  }
  list(base = kn_s6r_bind(base_rows), cell = kn_s6r_bind(cell_rows))
}

# Tao's point per level: one-sided units whose informed side is next to a driver event (evt_unit): wrongly low at the side without data (error at most -theta) under U0 and under U2.
kn_s6r_tao <- function(W, rd, ix) {
  Wr <- W[ix, , drop = FALSE]
  um <- kn_s6r_level_masks(Wr$hinge, Wr$inf_major, Wr$one_sided)
  rows <- lapply(KS6$levels, function(lv) {
    i <- which(um[[lv]] & Wr$one_sided & Wr$evt_unit & is.finite(Wr$err_unf_U2) & is.finite(Wr$err_unf_U0))
    key <- kn_s6r_key("evt", rd$reading, lv, "low_evt_diff", "U2")
    if (!length(i)) { cs <- kn_s6r_cell_stat(character(0), numeric(0), key); n_in <- 0L; bv <- NULL
      return(data.frame(reading = rd$reading, level = lv, n_units = 0L, n_units_in_bases = 0L, n_base = 0L, share_U0 = NA_real_, share_U2 = NA_real_, median_diff = NA_real_, lo = NA_real_, hi = NA_real_,
                        word = kn_s6r_evt_word(NA, NA, NA, 0, 0), low_U0_only = 0L, low_U2_only = 0L, low_both = 0L, low_neither = 0L, key = key, stringsAsFactors = FALSE)) }
    low_f <- Wr$err_unf_U2[i] <= -Wr$theta[i]; low_0 <- Wr$err_unf_U0[i] <= -Wr$theta[i]
    d <- data.frame(base_id = Wr$base_id[i], ds = Wr$dataset_id[i], lf = low_f, l0 = low_0, stringsAsFactors = FALSE)
    by <- split(d, d$base_id)
    bv <- kn_s6r_bind(lapply(names(by), function(b) { x <- by[[b]]
      if (nrow(x) < KS6$evt_base_units || length(unique(x$ds)) < KS6$min_ds) return(NULL)
      data.frame(base_id = b, value = mean(x$lf) - mean(x$l0), n_units = nrow(x), n_datasets = length(unique(x$ds)), stringsAsFactors = FALSE) }))
    cs <- if (is.null(bv)) kn_s6r_cell_stat(character(0), numeric(0), key) else kn_s6r_cell_stat(bv$base_id, bv$value, key)
    n_in <- if (is.null(bv)) 0L else sum(bv$n_units)
    data.frame(reading = rd$reading, level = lv, n_units = length(i), n_units_in_bases = n_in, n_base = cs$n_base, share_U0 = mean(low_0), share_U2 = mean(low_f), median_diff = cs$median, lo = cs$lo, hi = cs$hi,
               word = kn_s6r_evt_word(cs$median, cs$lo, cs$hi, cs$n_base, n_in), low_U0_only = sum(low_0 & !low_f), low_U2_only = sum(low_f & !low_0), low_both = sum(low_f & low_0), low_neither = sum(!low_f & !low_0),
               key = key, stringsAsFactors = FALSE)
  })
  kn_s6r_bind(rows)
}

# The shares of wrongly low (error at most -theta) and wrongly high (error at least theta) at the side without data, over every one-sided unit of the level, pooled, under U0 and under U2.
kn_s6r_shares <- function(W, rd, ix) {
  Wr <- W[ix, , drop = FALSE]
  um <- kn_s6r_level_masks(Wr$hinge, Wr$inf_major, Wr$one_sided)
  rows <- lapply(KS6$levels, function(lv) {
    i <- which(um[[lv]] & Wr$one_sided & is.finite(Wr$err_unf_U2) & is.finite(Wr$err_unf_U0))
    th <- Wr$theta[i]; e0 <- Wr$err_unf_U0[i]; e2 <- Wr$err_unf_U2[i]
    data.frame(reading = rd$reading, level = lv, n_units = length(i), n_low_U0 = sum(e0 <= -th), n_low_U2 = sum(e2 <= -th), n_high_U0 = sum(e0 >= th), n_high_U2 = sum(e2 >= th),
               share_low_U0 = if (length(i)) mean(e0 <= -th) else NA_real_, share_low_U2 = if (length(i)) mean(e2 <= -th) else NA_real_,
               share_high_U0 = if (length(i)) mean(e0 >= th) else NA_real_, share_high_U2 = if (length(i)) mean(e2 >= th) else NA_real_, stringsAsFactors = FALSE)
  })
  kn_s6r_bind(rows)
}

# The stratum `hng` by the rule of 5.1: stage 3's `avg` data sets, oracle arm. Counts only.
kn_s6r_hng <- function(W, S, avg_ids, n_select_avg) {
  rd <- KS6$readings[KS6$readings$reading == "main", ]
  ix <- kn_s6r_reading_rows(W, rd); ix <- ix[W$dataset_id[ix] %in% avg_ids]
  Wr <- W[ix, , drop = FALSE]
  off <- Wr$hinge %in% "off_hinge" & Wr$one_sided
  at <- Wr$hinge %in% "at_hinge" & Wr$one_sided
  ro <- which(off)
  bu <- if (length(ro)) kn_s6r_ratio_bases(Wr$base_id[ro], Wr$dataset_id[ro], Wr$err_unf_U2[ro], Wr$err_unf_U0[ro]) else NULL
  n_off <- sum(off); n_base <- if (is.null(bu)) 0L else nrow(bu)
  n_off_maj <- sum(off & Wr$inf_major %in% TRUE); n_off_non <- sum(off & Wr$inf_major %in% FALSE)   # Ver4 ([6.0-1] for `avg`: within off_hinge, is the informed side a major)
  data.frame(n_avg_in_select = n_select_avg, n_avg_expected = KS6$avg_n, n_avg_with_pair_units = length(unique(Wr$dataset_id)), n_bases_with_units = length(unique(Wr$base_id)),
             n_one_sided_at_hinge = sum(at), n_one_sided_off_hinge = n_off, n_one_sided_off_hinge_inf_major = n_off_maj, n_one_sided_off_hinge_inf_nonmajor = n_off_non, n_base_Cu_off_hinge = n_base,
             rule_units = n_off < KS6$hng_min_units, rule_bases = n_base < KS6$hng_min_bases, draw_hng = (n_off < KS6$hng_min_units) || (n_base < KS6$hng_min_bases),
             threshold_units = KS6$hng_min_units, threshold_bases = KS6$hng_min_bases, stringsAsFactors = FALSE)
}

# Ver4: C9, within off_hinge the one-sided units of `avg` split by whether the informed side is a major add up to the off-hinge one-sided units.
kn_s6r_check_hng <- function(h) kn_s6r_chk("C9 avg: off-hinge one-sided units = informed side a major + not a major", h$n_one_sided_off_hinge_inf_major + h$n_one_sided_off_hinge_inf_nonmajor == h$n_one_sided_off_hinge,
  sprintf("avg: %d off the hinge = %d with the informed side a major + %d not a major; %d at the hinge", h$n_one_sided_off_hinge, h$n_one_sided_off_hinge_inf_major, h$n_one_sided_off_hinge_inf_nonmajor, h$n_one_sided_at_hinge))

# Sums after the base rule, by base (reported, not checked): units counted in the level cells against the units of the reading before the rule.
kn_s6r_sums_after_rule <- function(cells, counts, W, S, ix_main) {
  Wr <- W[ix_main, , drop = FALSE]; os <- Wr$one_sided
  Sr <- S[S$idx %in% ix_main, , drop = FALSE]
  bs <- sort(unique(Wr$base_id), method = "radix")
  before_u <- tapply(os, factor(Wr$base_id, levels = bs), sum); before_s <- table(factor(Sr$base_id, levels = bs))
  b <- cells$base[cells$base$reading == "main", , drop = FALSE]
  cnt <- function(me, lv) { x <- b[b$measure == me & b$level == lv, , drop = FALSE]; v <- x$n_sides[match(bs, x$base_id)]; v[is.na(v)] <- 0L; v }
  tab <- data.frame(base_id = bs, n_one_sided_before = as.integer(before_u), n_Cu_all = cnt("Cu", "all"), n_Cu_at = cnt("Cu", "at_hinge"), n_Cu_off = cnt("Cu", "off_hinge"),
                    n_informed_sides_before = as.integer(before_s), n_Ci_all = cnt("Ci", "all"), n_Ci_at = cnt("Ci", "at_hinge"), n_Ci_off = cnt("Ci", "off_hinge"), stringsAsFactors = FALSE)
  tab$diff_Cu_levels <- tab$n_one_sided_before - (tab$n_Cu_at + tab$n_Cu_off)
  tab$diff_Ci_levels <- tab$n_informed_sides_before - (tab$n_Ci_at + tab$n_Ci_off)
  tab
}

# ---- 5. The checks ---------------------------------------------------------------------------------------------------------------------------------------
kn_s6r_chk <- function(name, pass, detail) data.frame(check = name, pass = isTRUE(pass), detail = detail, stringsAsFactors = FALSE)

# `s4base`: stage 4's base table (columns of KS6$base_cols). `cells$base`: this script's per-base values. Returns a data frame (one row per reading and measure, pass or not, the largest difference).
kn_s6r_check_base <- function(base, s4base) {
  if (is.null(base)) base <- data.frame(reading = character(0), level = character(0), measure = character(0), base_id = character(0), value = numeric(0), n_sides = integer(0), n_datasets = integer(0), stringsAsFactors = FALSE)
  rows <- list()
  for (r in seq_len(nrow(KS6$readings))) {
    rd <- KS6$readings[r, ]
    for (me in c("Cu", "Ci")) {
      s <- s4base[s4base$group_set == "pool3" & s4base$arm == rd$arm & s4base$rate_set == rd$rate_set & s4base$unit_set == "pair" & s4base$split_by == rd$s4_split_by & s4base$level == rd$s4_level &
                    s4base$form == "U2" & s4base$measure == me, , drop = FALSE]
      o <- base[base$reading == rd$reading & base$level == "all" & base$measure == me, , drop = FALSE]
      ids <- sort(unique(c(as.character(s$base_id), o$base_id)), method = "radix")
      ms <- match(ids, as.character(s$base_id)); mo <- match(ids, o$base_id)
      same_bases <- identical(is.na(ms), is.na(mo)); both <- !is.na(ms) & !is.na(mo)
      dv <- if (any(both)) max(abs(s$value[ms[both]] - o$value[mo[both]])) else 0                        # no base with a value in either table: nothing to differ (both empty passes)
      dn <- if (any(both)) max(abs(s$n_sides[ms[both]] - o$n_sides[mo[both]]), abs(s$n_datasets[ms[both]] - o$n_datasets[mo[both]])) else 0
      pass <- same_bases && is.finite(dv) && dv <= KS6$ok_tol && is.finite(dn) && dn == 0
      rows[[length(rows) + 1L]] <- data.frame(reading = rd$reading, measure = me, n_stage4_bases = nrow(s), n_here_bases = nrow(o), same_bases = same_bases, max_abs_diff_value = dv, max_abs_diff_counts = dn, pass = pass, stringsAsFactors = FALSE)
    }
  }
  kn_s6r_bind(rows)
}

# The whole computation on the three tables. Returns list(checks, tables, ok). Stops on nothing: the caller writes the checks and stops when `ok` is FALSE.
#   U: the per-unit table (columns of KS6$unit_cols); fits: the fits table; s4base: stage 4's base table; avg_ids: the data sets of stage 3's `avg`; expect: c(one_sided, sides) of the main cell.
kn_s6r_compute <- function(U, fits, s4base, avg_ids, n_select_avg = length(avg_ids), expect = c(one_sided = KS6$expect_one_sided, sides = KS6$expect_sides), say = function(...) invisible(NULL)) {
  chk <- list()
  chk[[7L]] <- kn_s6r_assert_class(U)   # Ver3: on every row read, before any filter
  chk[[8L]] <- kn_s6r_assert_arms(U)    # Ver3
  tab_ref <- kn_s6r_ref_counts(U, fits)   # Ver3: [6.0-2], [6.0-5] (all groups)
  U <- U[U$group %in% KS6$groups, , drop = FALSE]
  W <- kn_s6r_wide(U)
  al <- attr(W, "align")
  chk[[1L]] <- kn_s6r_chk("C1 forms align and in_pair agrees", sum(unlist(al)) == 0L && all(W$in_pair_U0 == W$in_pair_U2, na.rm = TRUE) && !anyNA(W$in_pair_U2),
                          sprintf("duplicate keys U0 %d, U2 %d; keys only in U0 %d, only in U2 %d; units whose in_pair differs between the forms: %d", al$dup_U0, al$dup_U2, al$only_U0, al$only_U2, sum(W$in_pair_U0 != W$in_pair_U2, na.rm = TRUE)))
  say("units: %d rows of U0 (pool3 groups)", nrow(W))
  main <- KS6$readings[KS6$readings$reading == "main", ]
  ix_main <- kn_s6r_reading_rows(W, main)
  nh <- vapply(seq_len(nrow(KS6$readings)), function(r) sum(is.na(W$hinge[kn_s6r_reading_rows(W, KS6$readings[r, ])])), 0L)   # Ver4: C2 on all four readings
  np <- vapply(seq_len(nrow(KS6$readings)), function(r) length(kn_s6r_reading_rows(W, KS6$readings[r, ])), 0L)
  chk[[2L]] <- kn_s6r_chk("C2 every pair-set unit of every reading has a hinge", np[1L] > 0L && all(nh == 0L),
                          sprintf("pair-set units / without a hinge (no reference or no copy number), by reading: %s", paste(sprintf("%s %d / %d", KS6$readings$reading, np, nh), collapse = "; ")))
  rf <- which(W$is_form_ref %in% TRUE)
  n_eq_bad <- sum(!is.na(W$form_reference) & ((W$is_form_ref %in% TRUE) != (W$major == W$form_reference)))
  chk[[3L]] <- kn_s6r_chk("C3 every unit at the reference is at_hinge", all(W$hinge[rf] %in% "at_hinge") && n_eq_bad == 0L,
                          sprintf("%d units with is_form_ref; %d of them not at_hinge; is_form_ref differs from (major == form_reference) in %d units", length(rf), sum(!(W$hinge[rf] %in% "at_hinge")), n_eq_bad))
  S <- kn_s6r_sides(W)
  Sm <- S[S$idx %in% ix_main, , drop = FALSE]
  osm <- W$one_sided[ix_main]; hm <- W$hinge[ix_main]
  n_os <- sum(osm); n_os_lv <- sum(osm & hm %in% "at_hinge") + sum(osm & hm %in% "off_hinge")
  n_sd <- nrow(Sm); n_sd_lv <- sum(Sm$hinge %in% "at_hinge") + sum(Sm$hinge %in% "off_hinge")
  chk[[4L]] <- kn_s6r_chk("C4 main cell sums before the base rule", n_os == expect[["one_sided"]] && n_os_lv == expect[["one_sided"]] && n_sd == expect[["sides"]] && n_sd_lv == expect[["sides"]],
                          sprintf("one-sided units %d (at %d + off %d = %d; expected %d); informed sides %d (at %d + off %d = %d; expected %d)", n_os, sum(osm & hm %in% "at_hinge"), sum(osm & hm %in% "off_hinge"), n_os_lv, expect[["one_sided"]],
                                  n_sd, sum(Sm$hinge %in% "at_hinge"), sum(Sm$hinge %in% "off_hinge"), n_sd_lv, expect[["sides"]]))
  split_ds <- kn_s6r_split_counts(W)   # Ver3: per data set and arm
  tabs <- list(counts = list(), base = list(), cell = list(), tao = list(), shares = list(), fits = list(), d1 = list(), split_summary = list(), split_dist = list())
  for (r in seq_len(nrow(KS6$readings))) {
    rd <- KS6$readings[r, ]; ix <- kn_s6r_reading_rows(W, rd)
    say("reading %s: %d pair-set units", rd$reading, length(ix))
    tabs$counts[[r]] <- kn_s6r_counts(W, S, rd, ix)
    ce <- kn_s6r_cells(W, S, rd, ix); tabs$base[[r]] <- ce$base; tabs$cell[[r]] <- ce$cell
    tabs$d1[[r]] <- kn_s6r_d1_counts(W, rd, ix)   # Ver2
    ss <- kn_s6r_split_summary(split_ds, W, rd, ix); tabs$split_summary[[r]] <- ss$summary; tabs$split_dist[[r]] <- ss$dist   # Ver3
    tabs$tao[[r]] <- kn_s6r_tao(W, rd, ix); tabs$shares[[r]] <- kn_s6r_shares(W, rd, ix)
    if (!is.null(fits)) {
      f <- fits[fits$form == "U2" & fits$arm == rd$arm & fits$group %in% KS6$groups & fits$rate_id %in% (if (rd$rate_set == "r1") "r1" else KS6$rates) & (!isTRUE(rd$pilot_only) | fits$in_pilot %in% TRUE), , drop = FALSE]
      tabs$fits[[r]] <- data.frame(reading = rd$reading, n_U2_fits = nrow(f), n_status_ok = sum(f$status %in% "ok"), n_file_state_ok = sum(f$file_state %in% "ok"), n_datasets = length(unique(f$dataset_id)), stringsAsFactors = FALSE)
    }
  }
  tabs <- lapply(tabs, kn_s6r_bind)
  cb <- kn_s6r_check_base(tabs$base, s4base)
  tabs$chk_base <- cb
  tabs$split_dataset <- split_ds; tabs$ref_counts <- tab_ref   # Ver3
  chk[[5L]] <- kn_s6r_chk("C5 per-base Cu and Ci without the split equal stage 4's base table", nrow(cb) == 2L * nrow(KS6$readings) && all(cb$pass),
                          sprintf("%d of %d (reading, measure) pairs pass; largest value difference %s", sum(cb$pass), nrow(cb), format(max(cb$max_abs_diff_value, 0, na.rm = TRUE), digits = 3)))
  chk[[6L]] <- kn_s6r_check_d1(tabs$d1, tabs$counts)   # Ver2
  tabs$sums_after_rule <- kn_s6r_sums_after_rule(list(base = tabs$base), tabs$counts, W, S, ix_main)
  tabs$hng <- kn_s6r_hng(W, S, avg_ids, n_select_avg)
  chk[[9L]] <- kn_s6r_check_hng(tabs$hng)   # Ver4
  chk[[10L]] <- kn_s6r_check_refs(tab_ref)   # Ver4
  at_ref <- sum(W$is_form_ref[ix_main] %in% TRUE & W$one_sided[ix_main])
  sa <- tabs$sums_after_rule
  info <- c(sprintf("reported: main cell, one-sided units at the reference karyotype: %d (stage-4 report 2.1: %d)", at_ref, KS6$expect_at_reference),
            sprintf("reported: main cell, after the base rule: units counted at the two hinge levels of Cu: %d of %d one-sided units (difference %d; bases with a difference: %d)",
                    sum(sa$n_Cu_at + sa$n_Cu_off), sum(sa$n_one_sided_before), sum(sa$diff_Cu_levels), sum(sa$diff_Cu_levels != 0)),
            sprintf("reported: main cell, after the base rule: informed sides counted at the two hinge levels of Ci: %d of %d (difference %d; bases with a difference: %d)",
                    sum(sa$n_Ci_at + sa$n_Ci_off), sum(sa$n_informed_sides_before), sum(sa$diff_Ci_levels), sum(sa$diff_Ci_levels != 0)),
            sprintf("reported: stage 3 `avg`: %d data sets in the select table (expected %d)%s", n_select_avg, KS6$avg_n, if (n_select_avg == KS6$avg_n) "" else "  NOTE: differs"))
  m_s <- tabs$split_summary[tabs$split_summary$reading == "main" & tabs$split_summary$measure == "silent_share", ]
  dm <- tabs$d1[tabs$d1$reading == "main" & tabs$d1$level == "all" & tabs$d1$crossed == "any", ]
  info <- c(info, sprintf("reported (Ver3): D1 `none` = the missing step is not the informed side of any other unit of the table; it does not mean informed nowhere. Main cell, all levels: fwd %d, back %d, both %d, none %d; none with crossed FALSE (an upper bound for `U3 puts the level alone`): %d",
                          dm$n_units[dm$d1_class == "fwd"], dm$n_units[dm$d1_class == "back"], dm$n_units[dm$d1_class == "both"], dm$n_units[dm$d1_class == "none"],
                          tabs$d1$n_units[tabs$d1$reading == "main" & tabs$d1$level == "all" & tabs$d1$crossed == "FALSE" & tabs$d1$d1_class == "none"]),
            sprintf("reported (Ver3): main cell, data sets silent on the split as far as the table can show (n_split_chrom = 0): %d of %d (share %.4f)", m_s$sum, m_s$n_datasets, m_s$mean),
            sprintf("reported (Ver3): [6.0-2] pilot data sets with one major that is r (exact, for data sets with unit rows): %d of %d; [6.0-5] pilot data sets whose form_reference is the major of no unit (an upper bound): %d; pilot data sets with no unit row: %d; n_major in the table: %s",
                    tab_ref$n_one_major_is_r[tab_ref$scope == "pilot" & tab_ref$group == "all"], tab_ref$n_datasets[tab_ref$scope == "pilot" & tab_ref$group == "all"], tab_ref$n_ref_not_a_unit_major[tab_ref$scope == "pilot" & tab_ref$group == "all"],
                    tab_ref$n_no_units[tab_ref$scope == "pilot" & tab_ref$group == "all"], if (tab_ref$kind_one_major_is_r[1L] == "exact") "yes" else "no"))
  nb <- tabs$cell[tabs$cell$end_near_bound %in% TRUE, , drop = FALSE]
  info <- c(info, sprintf("reported (Ver4): %d word(s) with an interval end within %.3f of a bound, checked against %d resamples; %d of them differ%s", nrow(nb), KS6$near_bound, KS6$n_boot_ref, sum(nb$word_differs %in% TRUE),
                          if (nrow(nb)) paste0(": ", paste(sprintf("%s/%s/%s %s [%.4f, %.4f] -> %s [%s, %s]", nb$reading, nb$level, nb$measure, nb$word, nb$lo, nb$hi, ifelse(is.na(nb$word_200k), "(not resampled)", nb$word_200k),
                                                                   ifelse(is.na(nb$lo_200k), "-", sprintf("%.4f", nb$lo_200k)), ifelse(is.na(nb$hi_200k), "-", sprintf("%.4f", nb$hi_200k))), collapse = "; ")) else ""),
            sprintf("reported (Ver4): missing flags and numbers (pool3 groups): informed sides with gain_is_major or loss_is_major NA: %d; units with theta NA: %d; units with n_major NA: %s; avg: %d one-sided units off the hinge, %d with the informed side a major, %d not",
                    sum((U$gain_obs %in% TRUE & is.na(U$gain_is_major)) | (U$loss_obs %in% TRUE & is.na(U$loss_is_major))), sum(is.na(U$theta)), if ("n_major" %in% names(U)) as.character(sum(is.na(U$n_major))) else "column absent",
                    tabs$hng$n_one_sided_off_hinge, tabs$hng$n_one_sided_off_hinge_inf_major, tabs$hng$n_one_sided_off_hinge_inf_nonmajor))
  chk <- kn_s6r_bind(chk)
  list(checks = chk, info = info, tables = tabs, ok = all(chk$pass))
}

# ---- 6. Writing, labels, the command line -----------------------------------------------------------------------------------------------------------------
kn_s6r_write_tsv <- function(x, f) {
  if (file.exists(f)) stop(sprintf("kn_l2d_s6_hinge: refuses to overwrite %s", f), call. = FALSE)
  dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
  tmp <- paste0(f, ".tmp", Sys.getpid())
  con <- if (grepl("\\.gz$", f)) gzfile(tmp, "w") else file(tmp, "w")
  utils::write.table(x, con, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  close(con)
  if (!file.rename(tmp, f)) stop("could not write ", f, call. = FALSE)
  invisible(f)
}
kn_s6r_abs <- function(p, study) if (grepl("^/", p)) p else file.path(study, p)
kn_s6r_args <- function(argv) {
  A <- list(); i <- 1L
  while (i <= length(argv)) {
    a <- argv[i]
    if (a %in% c("--l2d-root", "--s4-dir", "--s3-dir")) { if (i == length(argv)) stop(sprintf("%s needs a value", a), call. = FALSE); A[[sub("^--", "", a)]] <- argv[i + 1L]; i <- i + 2L }
    else stop(sprintf("unknown argument: %s", a), call. = FALSE)
  }
  A
}

kn_s6r_main <- function(argv, study = Sys.getenv("KN_STUDY"), expect = c(one_sided = KS6$expect_one_sided, sides = KS6$expect_sides)) {
  say <- function(...) cat(sprintf(...), "\n", sep = "")
  A <- kn_s6r_args(argv)
  for (k in c("l2d-root", "s4-dir", "s3-dir")) if (is.null(A[[k]])) stop(sprintf("--%s is required", k), call. = FALSE)
  if (nzchar(Sys.getenv("KN_SUPERSEDE", ""))) stop("refused: KN_SUPERSEDE is set; a stage-6 re-reading label is never overwritten", call. = FALSE)
  root <- sub("/+$", "", A[["l2d-root"]])
  if (!grepl(KS6$label_re, basename(root))) stop(sprintf("refused: %s is not a stage-6 re-reading label folder (l2d_s6r_<date>)", A[["l2d-root"]]), call. = FALSE)
  s4 <- sub("/+$", "", A[["s4-dir"]])
  if (!grepl(KS6$s4_re, basename(s4))) stop(sprintf("refused: %s is not a stage-4 label folder (l2d_s4_<date>)", A[["s4-dir"]]), call. = FALSE)
  root <- kn_s6r_abs(root, study); s4 <- kn_s6r_abs(s4, study); s3 <- kn_s6r_abs(sub("/+$", "", A[["s3-dir"]]), study)
  out <- file.path(root, "tables")
  if (dir.exists(out) && length(list.files(out, all.files = TRUE, no.. = TRUE))) stop(sprintf("refused: %s already holds files; a label is never overwritten", out), call. = FALSE)
  kn_s6r_assert_guard()
  tb <- file.path(s4, "tables")
  say("%s", KS6$version)
  say("reading %s (columns needed only)", tb)
  U <- kn_s6r_read(file.path(tb, "l2d_s4_units.tsv.gz"), KS6$unit_cols, KS6$unit_cols_opt)   # Ver3
  fits <- kn_s6r_read(file.path(tb, "l2d_s4_fits.tsv"), KS6$fit_cols)
  s4base <- kn_s6r_read(file.path(tb, "l2d_s4_base.tsv.gz"), KS6$base_cols)
  sel <- kn_s6r_read(file.path(s3, "l2d_s3_select.tsv"), c(dataset_id = "character", stratum = "character"))
  avg_ids <- unique(sel$dataset_id[sel$stratum %in% KS6$avg_strata])
  say("units table: %d rows; fits table: %d rows; stage-4 base table: %d rows; stage-3 avg data sets: %d", nrow(U), nrow(fits), nrow(s4base), length(avg_ids))
  res <- kn_s6r_compute(U, fits, s4base, avg_ids, length(avg_ids), expect, say)
  lines <- c(KS6$version, sprintf("stage-4 folder: %s", basename(s4)), sprintf("%s: %s -- %s", ifelse(res$checks$pass, "PASS", "FAIL"), res$checks$check, res$checks$detail), res$info)
  ck <- file.path(out, "l2d_s6r_checks.txt")
  if (file.exists(ck)) stop(sprintf("kn_l2d_s6_hinge: refuses to overwrite %s", ck), call. = FALSE)
  dir.create(out, recursive = TRUE, showWarnings = FALSE); writeLines(lines, ck)
  for (l in lines) say("%s", l)
  if (!res$ok) stop(sprintf("a check failed: %s. No table was written; see %s", paste(res$checks$check[!res$checks$pass], collapse = "; "), file.path(out, "l2d_s6r_checks.txt")), call. = FALSE)
  T <- res$tables
  names_out <- c(counts = "l2d_s6r_counts.tsv", d1 = "l2d_s6r_d1.tsv", base = "l2d_s6r_base.tsv", cell = "l2d_s6r_cell.tsv", tao = "l2d_s6r_tao.tsv", shares = "l2d_s6r_shares.tsv", fits = "l2d_s6r_fits_context.tsv",
                 chk_base = "l2d_s6r_chk_base.tsv", sums_after_rule = "l2d_s6r_sums_after_rule.tsv", hng = "l2d_s6r_hng.tsv",
                 split_dataset = "l2d_s6r_split_dataset.tsv", split_summary = "l2d_s6r_split_summary.tsv", split_dist = "l2d_s6r_split_dist.tsv", ref_counts = "l2d_s6r_ref_counts.tsv")   # Ver3
  for (k in names(names_out)) if (!is.null(T[[k]])) kn_s6r_write_tsv(T[[k]], file.path(out, names_out[[k]]))
  words <- T$cell[, c("reading", "level", "measure", "n_base", "median", "lo", "hi", "t", "word", "sign_word", "end_near_bound", "lo_200k", "hi_200k", "word_200k", "word_differs")]   # Ver4
  kn_s6r_write_tsv(words, file.path(out, "l2d_s6r_words.tsv"))
  h <- T$hng
  say("hng rule: %d one-sided units off the hinge in avg (threshold %d), %d bases with a Cu value off the hinge (threshold %d): hng %s", h$n_one_sided_off_hinge, h$threshold_units, h$n_base_Cu_off_hinge, h$threshold_bases,
      if (h$draw_hng) "IS DRAWN" else "is not drawn")
  say("done: tables under %s", out)
  invisible(0L)
}

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_s6_hinge_Ver4.R")) {
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_measures.R")) source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    kn_split_guard_start()                                                             # (3) the guard, LAST
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    quit(status = tryCatch(kn_s6r_main(commandArgs(trailingOnly = TRUE)), error = function(e) { cat("STOP: ", conditionMessage(e), "\n", sep = "", file = stderr()); 1L }))
  }
})
