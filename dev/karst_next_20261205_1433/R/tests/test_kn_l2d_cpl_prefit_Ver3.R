# test_kn_l2d_cpl_prefit_Ver3.R: Ver3 of R/tests/test_kn_l2d_cpl_prefit_Ver2.R (unchanged), fix round L2D_C.6bfix of audit L2D_C.6b: the pre-fit step is R/kn_l2d_cpl_prefit_Ver2.R; nothing else is changed (changed lines carry `L2D_C.6bfix`).   # L2D_C.6bfix
# test_kn_l2d_cpl_prefit_Ver2.R -- step C.5 (code C) of stage C of line L2d: the pre-fit unit step R/kn_l2d_cpl_prefit_Ver2.R against stage 1's own functions on SYNTHETIC data (design/D2d_COUPLING_r2.md 10.1 to 10.4, 11.6, 11.7).   # L2D_C.6afix   # L2D_C.6bfix
# Ver2 of R/tests/test_kn_l2d_cpl_prefit.R (which is unchanged), fix round L2D_C.6afix of audit L2D_C.6a (changed lines carry `L2D_C.6afix`): the qualify file Ver2, nothing else.   # L2D_C.6afix
#
#   Rscript R/tests/test_kn_l2d_cpl_prefit_Ver3.R      (KN_L2D_CPLPRE_SCRATCH names the scratch folder, else tempdir())   # L2D_C.6afix   # L2D_C.6bfix
#
# What is tested, all on made-up truth objects (22 chromosomes are not needed: the fixtures have 5), never on a data set, population, fit or table of the study:
#   1  the domain of rule 2' (the marked copy of the package's lines) against a domain written by hand, the major rule with a tier, the maximum copy number;
#   2  note 10.3 item 1 on synthetic data sets: with stage 1's own l2d_dataset() run on made-up fit records, the pre-fit triples less those that fail rule 4 are exactly stage 1's units (same keys, class and informed side), and the
#      pre-fit list is a superset when a fit has a missing prediction;
#   3  item 3: m3_split and m3_slope computed by the new code on stage 1's unit list equal stage 1's own l2d_summarise() values to 1e-12, and equal an independent plain-R computation from the unit table;
#   4  item 4: M3pre and M3 after the fits written side by side on the same cells (the difference is reported, no tolerance);
#   5  the gates of 11.6 and 11.7: a right truth passes, a flat truth, a half-compressed range at the bound 0.7, a shortfall of counts and the 5-base rule are each told apart; the count gate against step C.4's kn_l2d_cpl_count_gate();
#   6  the script itself: `units` and `summary` in fresh processes on a synthetic mirror of the study (design tables with made-up ids, a data-set table, truth files in step C.4's layout), the tables written, the gate verdict.
# One R process at a time (the line's lock).
args_ <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args_[grep("^--file=", args_)])))
study <- normalizePath(file.path(here, "..", ".."))
scratch <- Sys.getenv("KN_L2D_CPLPRE_SCRATCH", file.path(tempdir(), "cplpre_scratch")); unlink(scratch, recursive = TRUE); dir.create(scratch, recursive = TRUE)
scratch <- normalizePath(scratch)
rscript <- file.path(R.home("bin"), "Rscript")
n_ok <- 0L; fails <- 0L
ok <- function(cond, msg) { if (isTRUE(cond)) { n_ok <<- n_ok + 1L; cat("PASS", msg, "\n") } else { fails <<- fails + 1L; cat("FAIL", msg, "\n") } }
`%||%` <- function(a, b) if (is.null(a)) b else a
Sys.setenv(KN_STUDY = study)
suppressPackageStartupMessages(library(digest))
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_d4_score_lib.R", "kn_d4_table_lib.R", "kn_d4b_score_lib.R", "kn_l1e_lib_Ver3.R", "kn_l2d_cpl_lib.R", "kn_l2d_cpl_prefit_Ver2.R")) source(file.path(study, "R", f))   # L2D_C.6bfix
kn_split_guard_start()      # the guard of the study's own design tables (no table of the study is read by this test); the made-up fixtures have no sealed id
KL2D$n_boot <- 400L; KL2DP$n_boot <- 400L          # the resamples of the tests (the script keeps 10,000)

# ---- fixtures ------------------------------------------------------------------------------------------------------------------------------------------
n_chr <- 12L
lab_of <- function(M) apply(M, 1L, paste, collapse = ".")
neighbours <- function(M, lo = 1L, hi = 4L) {
  out <- list()
  for (c in seq_len(ncol(M))) for (d in c(-1L, 1L)) { X <- M; X[, c] <- X[, c] + d; out[[length(out) + 1L]] <- X[X[, c] >= lo & X[, c] <= hi, , drop = FALSE] }
  unique(do.call(rbind, out))
}
# A truth object: the founder and two majors (the founder plus one copy on chromosome 1 or 2), minors one copy away from the founder (gain on chromosomes 3 and 4, loss on 5 and 6, both on 7: so that the founder has one-sided units with
# an informed side that is not a major, and units of class none on chromosomes 8 to 12 for its levels), all the one-step neighbours of the majors as nodes (counts 0), a rate that is a made-up chromosome-wise layer, multiplier 1.
mk_truth <- function(seed, wobble = 1) {
  set.seed(seed)
  fnd <- rep(2L, n_chr); at <- function(ch, d) { x <- fnd; x[ch] <- x[ch] + d; x }
  maj <- rbind(fnd, at(1L, 1L), at(2L, 1L))
  mn <- rbind(at(3L, 1L), at(4L, 1L), at(5L, -1L), at(6L, -1L), at(7L, 1L), at(7L, -1L))
  cnt <- data.frame(k = c(lab_of(maj), lab_of(mn)), c0 = c(700, 150, 120, 0, 0, 0, 0, 0, 0), c1 = c(450, 300, 200, 2, 2, 2, 2, 1, 1), stringsAsFactors = FALSE)
  M <- rbind(maj, mn)
  nb <- neighbours(maj)
  all_k <- unique(c(cnt$k, lab_of(nb)))
  K <- matrix(as.integer(do.call(rbind, strsplit(all_k, ".", fixed = TRUE))), ncol = n_chr)
  g <- matrix(rnorm(n_chr * 4L, 0, 0.05 * wobble), n_chr, 4L)
  rate <- apply(K, 1L, function(r) sum(g[cbind(seq_len(n_chr), r)])) + 0.2
  nodes <- data.frame(karyotype = all_k, count_t0 = 0, count_t1 = 0, rate = rate, multiplier = 1, in_benchmark = TRUE, stringsAsFactors = FALSE)
  m <- match(cnt$k, nodes$karyotype); nodes$count_t0[m] <- cnt$c0; nodes$count_t1[m] <- cnt$c1
  list(nodes = nodes, summary = list(theta = 0.05), truth_valid = TRUE)
}
mk_row <- function(id, base, group = "cpl", level = "m0p25", gen = "abm_karst", cond = NULL) data.frame(dataset_id = id, base_seed = base, group = group, condition_id = cond %||% paste0("CPL-J3P4g-", level), generator = gen, rate_id = "lit2", design_id = "T2-i2-d2",
                                                                                         cpl_level_id = level, split = "development", stringsAsFactors = FALSE)
tr1 <- mk_truth(1)
cat("== 1. the domain of rule 2' ==\n")
cnt1 <- kn_cpl_counts_of_nodes(tr1$nodes)
d1 <- kn_cpl_domain(cnt1)
M1 <- km_parse_karyotypes(rownames(cnt1))
want_major <- rownames(cnt1)[pmax(cnt1[, 1] / sum(cnt1[, 1]), cnt1[, 2] / sum(cnt1[, 2])) >= 0.01 & rowSums(cnt1) >= 3]
ok(setequal(d1$majors, want_major) && setequal(kl1e_major_node(tr1$nodes), want_major), sprintf("the majors of the domain rule (0.01 of the cells, 3 cells) equal stage 1's M_node (%d majors)", length(want_major)))
hand <- unique(c(want_major, lab_of(neighbours(matrix(as.integer(do.call(rbind, strsplit(want_major, ".", fixed = TRUE))), ncol = n_chr), 1L, max(M1) + 1L))))
ok(setequal(d1$labels, hand) && d1$max_cn == max(M1) + 1L && identical(d1$labels[seq_len(d1$n_major)], d1$majors), "the domain is the majors (listed first) and every one-step neighbour inside 1 to (largest observed copy number + 1), as written by hand")
cnt_t <- cnt1; cnt_t[1L, ] <- c(8, 2)
ok(length(kn_cpl_domain(cnt_t, modifyList(KL2DP$pkg, list(max_states = 20)))$majors) <= length(d1$majors), "max_states: a tier of the share is dropped while the domain is too large (never more majors than without the limit)")
ok(identical(kn_cpl_one_step(matrix(c(1L, 8L), 1L), 1L, 8L), matrix(c(2L, 8L, 1L, 7L), 2L, byrow = TRUE)) || nrow(kn_cpl_one_step(matrix(c(1L, 8L), 1L), 1L, 8L)) == 2L, "one_step_neighbours stays inside the copy-number bounds")

cat("== 2. note 10.3 item 1 and the marked copy of stage 1's library ==\n")
# stage 1's own l2d_dataset() on made-up fit records: finite prediction everywhere (A), and missing at some neighbours of a major (B)
mk_fit <- function(truth, dom, arm, na_at = character(0)) {
  nodes <- truth$nodes; f <- stats::setNames(nodes$rate * 0 + 0.5 + 0.1 * seq_len(nrow(nodes)) %% 3, nodes$karyotype)
  f[na_at] <- NA_real_
  list(status = "ok", fit_id = paste0("fit_", arm), beta_given = if (arm == "oracle") 4.9e-4 else 5e-5, domain = dom, prediction_on = "nodes", prediction = data.frame(karyotype = names(f), fitness = unname(f), stringsAsFactors = FALSE),
       extra = list(), map = NULL)
}
dt <- 26
row1 <- cbind(mk_row("ds1", 101L), background = "MG", n_tp = 2L, stringsAsFactors = FALSE)
# KL2D$groups of the marked copy knows `cpl`; l2d_dataset() takes the row as stage 1's plan makes it
pre <- kn_cpl_prefit_dataset(mk_row("ds1", 101L), tr1, dt)
fo <- mk_fit(tr1, d1$labels, "oracle"); fd <- mk_fit(tr1, d1$labels, "default")
r1 <- l2d_dataset(cbind(row1, split = "development"), tr1, list(oracle = fo, default = fd), list(oracle = NULL, default = NULL), NULL, dt, TRUE)
ukey <- function(u) paste(u$major, u$chrom, u$class_p %||% u$cls, sep = "|")
u_s1 <- r1$units[r1$units$arm == "oracle", ]
ok(r1$ds$kept && nrow(u_s1) > 0L, sprintf("stage 1's own step keeps the made-up data set (%d units, major_check %s)", nrow(u_s1), r1$ds$major_check))
ok(identical(sort(paste(u_s1$major, u_s1$chrom, u_s1$class_p)), sort(paste(pre$units$major, pre$units$chrom, pre$units$cls))), "item 1: the pre-fit triples (domain by rule 2', majors M_node) are exactly stage 1's units, with the same class (finite predictions)")
ok(identical(sort(paste(u_s1$major, u_s1$chrom, ifelse(u_s1$class_p == "gain_only", "gain", ifelse(u_s1$class_p == "loss_only", "loss", NA)))), sort(paste(pre$units$major, pre$units$chrom, pre$units$inf_side))), "the informed side of every one-sided unit is the same")
# a missing prediction at some neighbours: stage 1 drops those triples (rule 4), the pre-fit list keeps them (a superset); the pre-fit triples less the failed ones are stage 1's list
na_at <- sample(setdiff(d1$labels, d1$majors), 6L)
fo2 <- mk_fit(tr1, d1$labels, "oracle", na_at); fd2 <- mk_fit(tr1, d1$labels, "default", na_at)
r2 <- l2d_dataset(cbind(row1, split = "development"), tr1, list(oracle = fo2, default = fd2), list(oracle = NULL, default = NULL), NULL, dt, TRUE)
u2 <- r2$units[r2$units$arm == "oracle", ]
key_u2 <- paste(u2$major, u2$chrom)
fail4 <- with(pre$units, mapply(function(m, c) { k <- km_parse_karyotypes(m); g <- k; g[1L, c] <- g[1L, c] + 1L; l <- k; l[1L, c] <- l[1L, c] - 1L; any(c(lab_of(g), lab_of(l)) %in% na_at) }, major, chrom))
ok(setequal(paste(pre$units$major, pre$units$chrom)[!fail4], key_u2) && sum(fail4) > 0L && nrow(pre$units) > nrow(u2), sprintf("item 1 with rule 4: pre-fit triples (%d) less those that fail it (%d) are stage 1's units (%d); the pre-fit list is a superset", nrow(pre$units), sum(fail4), nrow(u2)))
# the marked copy of stage 1's library differs from the original only in marked lines
diff_marked <- function(orig_file, new_file, marker) {
  a <- readLines(file.path(study, orig_file), warn = FALSE); b <- readLines(file.path(study, new_file), warn = FALSE)
  has <- grepl(marker, b); isbeg <- grepl(paste0(marker, " \\(begin"), b); isend <- grepl(paste0(marker, " \\(end\\)"), b)
  depth <- cumsum(isbeg) - cumsum(isend) + isend; marked <- has | depth > 0L
  n <- length(a); m <- length(b); L <- matrix(0, n + 1L, m + 1L); wj <- 1 + 1e-3 * !marked
  for (i in n:1) for (j in m:1) L[i, j] <- max(if (a[i] == b[j]) L[i + 1L, j + 1L] + wj[j] else 0, L[i + 1L, j], L[i, j + 1L])
  i <- 1L; j <- 1L; matched_b <- logical(m); matched_a <- logical(n)
  while (i <= n && j <= m) { if (a[i] == b[j] && abs(L[i, j] - (L[i + 1L, j + 1L] + wj[j])) < 1e-9) { matched_a[i] <- TRUE; matched_b[j] <- TRUE; i <- i + 1L; j <- j + 1L } else if (L[i + 1L, j] >= L[i, j + 1L]) i <- i + 1L else j <- j + 1L }
  unmarked_new <- which(!matched_b & !marked)
  idx_b <- which(matched_b); pos_b <- integer(n); pos_b[matched_a] <- idx_b
  prev <- 0L; bad_del <- integer(0); i <- 1L
  while (i <= n) {
    if (matched_a[i]) { prev <- pos_b[i]; i <- i + 1L; next }
    k <- i; while (k <= n && !matched_a[k]) k <- k + 1L
    nxt <- if (k <= n) pos_b[k] else m + 1L
    if (!any(marked[seq_len(m) > prev & seq_len(m) < nxt])) bad_del <- c(bad_del, i)
    i <- k
  }
  list(unmarked_new = unmarked_new, bad_del = bad_del, balanced = sum(isbeg) == sum(isend), n_new = sum(!matched_b), kept = sum(matched_a), n_old = n)
}
dm <- diff_marked("R/kn_l2d_lib_Ver3.R", "R/kn_l2d_cpl_lib.R", "L2D-CPL change")
ok(length(dm$unmarked_new) == 0L && length(dm$bad_del) == 0L && dm$balanced && dm$kept > 0.95 * dm$n_old, sprintf("R/kn_l2d_cpl_lib.R: every line that is not stage 1's is marked `L2D-CPL change` (%d new, %d kept, %d unmarked new, %d unmarked deletions)", dm$n_new, dm$kept, length(dm$unmarked_new), length(dm$bad_del)))
dm2 <- diff_marked("R/kn_l2d_profile_Ver3.R", "R/kn_l2d_cpl_profile.R", "L2D-CPL change")
ok(length(dm2$unmarked_new) == 0L && length(dm2$bad_del) == 0L && dm2$balanced && dm2$kept > 0.5 * dm2$n_old, sprintf("R/kn_l2d_cpl_profile.R: the same (%d new, %d kept, %d unmarked new, %d unmarked deletions)", dm2$n_new, dm2$kept, length(dm2$unmarked_new), length(dm2$bad_del)))
src_cpl <- new.env(); sys.source(file.path(study, "R", "kn_l2d_lib_Ver3.R"), envir = src_cpl)
same_fun <- vapply(c("l2d_skeleton", "l2d_levels", "l2d_split_levels", "l2d_view", "l2d_terms", "l2d_agg", "l2d_base_value", "l2d_cell_stat", "l2d_summarise", "l2d_load_dataset"), function(n) {
  a <- deparse(get(n, src_cpl)); b <- deparse(get(n, globalenv())); n == "l2d_summarise" || identical(a, b) }, NA)
ok(all(same_fun), "the functions the pre-fit step calls are textually stage 1's in the marked copy (l2d_summarise differs only in the key prefix)")
ok(any(grepl("d1|table|l2d_cpl|s1cell", deparse(l2d_cell_rows), fixed = TRUE)) && any(grepl("d1|table|l2d_cpl|m6", deparse(l2d_m6_table), fixed = TRUE)), "the seed keys of stage 1's cells in the copy begin d1|table|l2d_cpl (no key of stage 1 is used again)")

cat("== 3. note 10.3 item 3: M3 by the new code on stage 1's unit list equals stage 1's own values and an independent computation ==\n")
bases <- 7L; per_base <- 6L
all_ds <- list(); U_all <- list(); PRE <- list(); PRE_ds <- list()
k <- 0L
for (b in seq_len(bases)) for (j in seq_len(per_base)) {
  k <- k + 1L; id <- sprintf("ds_%02d_%02d", b, j); tr <- mk_truth(1000L + k)
  row <- mk_row(id, 5000L + b, gen = if (j %% 2L) "abm_karst" else "abm_alfak")
  mn <- kn_cpl_domain(kn_cpl_counts_of_nodes(tr$nodes))
  # every fourth data set has a missing prediction at some neighbours: rule 4 of stage 1 removes their units
  na_at <- if (k %% 4L == 0L) setdiff(mn$labels, mn$majors)[c(3L, 9L, 17L)] else character(0)
  fo <- mk_fit(tr, mn$labels, "oracle", na_at); fd <- mk_fit(tr, mn$labels, "default", na_at)
  r <- l2d_dataset(cbind(row, background = "MG", split = "development"), tr, list(oracle = fo, default = fd), list(oracle = NULL, default = NULL), NULL, dt, TRUE)
  stopifnot(r$ds$kept)
  U_all[[k]] <- r$units; pr <- kn_cpl_prefit_dataset(row, tr, dt); PRE[[k]] <- pr$units; PRE_ds[[k]] <- pr$ds
}
U <- do.call(rbind, U_all); Uo <- U[U$arm == "oracle", , drop = FALSE]; UVpre <- do.call(rbind, PRE); DSpre <- do.call(rbind, PRE_ds)
S <- l2d_summarise(U, strata = FALSE)
cell_s1 <- S$cell[S$cell$group_set == "cpl" & S$cell$arm == "oracle" & S$cell$rate_set == "lit1-3" & S$cell$status == "primary" & S$cell$unit_set == "all", ]
base_s1 <- S$base[S$base$group_set == "cpl" & S$base$arm == "oracle" & S$base$rate_set == "lit1-3" & S$base$status == "primary" & S$base$unit_set == "all", ]
Vs1 <- l2d_view(Uo, "primary")
UVs1 <- cbind(data.frame(dataset_id = Uo$dataset_id, base_id = Uo$base_id, group = Uo$group, level_id = "m0p25", generator = Uo$generator, major = Uo$major, chrom = Uo$chrom, at_hinge = NA, n_major = Uo$n_major, stringsAsFactors = FALSE), Vs1)
new_s1 <- kn_cpl_m3_cell(UVs1, "m0p25")
for (me in c("m3_split", "m3_slope")) {
  a <- cell_s1[cell_s1$measure == me, ]; b <- new_s1$cell[new_s1$cell$measure == me, ]
  ba <- base_s1[base_s1$measure == me, ]; bb <- new_s1$base[new_s1$base$measure == me, ]
  mm <- match(ba$base_id, bb$base_id)
  ok(nrow(a) == 1L && nrow(b) == 1L && isTRUE(all.equal(a$median, b$median, tolerance = 1e-12)) && !anyNA(mm) && max(abs(ba$value - bb$value[mm])) <= 1e-12, sprintf("%s: the cell median (%.6f) and every base value of the new code equal stage 1's l2d_summarise on stage 1's unit list to 1e-12 (%d bases)", me, a$median, nrow(ba)))
}
# the independent computation (plain R from the unit table, the definitions of the profile note 3.5 and 4.0)
indep_m3 <- function(U) {
  res <- list()
  for (ds in unique(U$dataset_id)) {
    u <- U[U$dataset_id == ds, , drop = FALSE]
    for (mj in unique(u$major)) {
      x <- u[u$major == mj, , drop = FALSE]
      nn <- x[x$class_p == "none" & !x$gain_is_major & !x$loss_is_major, , drop = FALSE]; nn <- nn[order(nn$chrom), , drop = FALSE]
      lev <- if (2L * nrow(nn) >= 5L) stats::median(c(nn$t_gain, nn$t_loss)) else NA_real_
      A <- nn[seq_len(nrow(nn)) %% 2L == 1L, , drop = FALSE]; B <- nn[seq_len(nrow(nn)) %% 2L == 0L, , drop = FALSE]
      levA <- if (2L * nrow(A) >= 3L && 2L * nrow(B) >= 3L) stats::median(c(A$t_gain, A$t_loss)) else NA_real_
      levB <- if (2L * nrow(A) >= 3L && 2L * nrow(B) >= 3L) stats::median(c(B$t_gain, B$t_loss)) else NA_real_
      os <- x[x$class_p %in% c("gain_only", "loss_only"), , drop = FALSE]
      for (i in seq_len(nrow(os))) {
        gn <- os$class_p[i] == "gain_only"
        t_inf <- if (gn) os$t_gain[i] else os$t_loss[i]; t_unf <- if (gn) os$t_loss[i] else os$t_gain[i]; inf_major <- if (gn) os$gain_is_major[i] else os$loss_is_major[i]
        if (inf_major || !is.finite(lev)) next
        res[[length(res) + 1L]] <- data.frame(base = os$base_id[i], ds = ds, slope_a = (t_unf - lev) * (t_inf - lev), slope_b = (t_inf - lev)^2,
                                              split_a = if (is.finite(levA)) (t_unf - levB) * (t_inf - levA) else NA_real_, split_b = if (is.finite(levA)) (t_inf - levA) * (t_inf - levB) else NA_real_, stringsAsFactors = FALSE)
      }
    }
  }
  R <- do.call(rbind, res)
  out <- lapply(split(R, R$base), function(d) {
    sl <- d[is.finite(d$slope_a), ]; sp <- d[is.finite(d$split_a), ]
    c(m3_slope = if (nrow(sl) >= 20L && length(unique(sl$ds)) >= 3L && sum(sl$slope_b) > 0) sum(sl$slope_a) / sum(sl$slope_b) else NA_real_,
      m3_split = if (nrow(sp) >= 20L && length(unique(sp$ds)) >= 3L && sum(sp$split_b) > 0) sum(sp$split_a) / sum(sp$split_b) else NA_real_)
  })
  do.call(rbind, out)
}
im <- indep_m3(Uo)
for (me in c("m3_split", "m3_slope")) {
  bb <- new_s1$base[new_s1$base$measure == me, ]
  ok(nrow(bb) >= 5L && max(abs(im[as.character(bb$base_id), me] - bb$value)) <= 1e-12 && sum(is.finite(im[, me])) == nrow(bb), sprintf("%s: an independent plain-R computation from the unit table gives the same base values (%d bases with a value)", me, nrow(bb)))
}
cat("== 4. item 4: M3pre against M3 on the same cell, side by side ==\n")
pre_cell <- kn_cpl_m3_cell(UVpre, "m0p25")
for (me in c("m3_split", "m3_slope")) {
  a <- new_s1$cell[new_s1$cell$measure == me, ]; b <- pre_cell$cell[pre_cell$cell$measure == me, ]
  cat(sprintf("     %s: M3 %.6f (%d bases), M3pre %.6f (%d bases), difference %+.6f\n", me, a$median, a$n_base, b$median, b$n_base, b$median - a$median))
  ok(is.finite(a$median) && is.finite(b$median) && b$n_base >= a$n_base, sprintf("%s: both values and their difference are written (no tolerance); the pre-fit list is a superset: its bases are at least stage 1's", me))
}
ok(identical(DSpre$majors_equal_domain, rep(TRUE, nrow(DSpre))) && all(DSpre$n_major == 3L) && all(DSpre$n_dropped >= 0L), "item 2: M_node equals the domain's majors on every made-up data set; no data set is left out")

cat("== 5. the gates of 11.6 and 11.7: each condition and each shortfall told apart ==\n")
set.seed(77)
levs <- KL2DP$levels; set_lv <- c(str = NA, m0p50 = -0.5, m0p25 = -0.25, p0p00 = 0, p0p25 = 0.25)
mk_axis <- function(nb) do.call(rbind, lapply(seq_len(nb), function(b) data.frame(base_id = sprintf("b%02d", b), level_id = levs, axis = c(-0.82 + rnorm(1, 0, 0.03), unname(set_lv[-1L])), stringsAsFactors = FALSE)))
mk_vals <- function(ax, slope, sd = 0.04, drop = 0) {
  v <- data.frame(base_id = ax$base_id, level_id = ax$level_id, value = slope * ax$axis + rnorm(nrow(ax), 0, sd), stringsAsFactors = FALSE)
  if (drop > 0) v <- v[runif(nrow(v)) > drop, , drop = FALSE]; v
}
ax15 <- mk_axis(15L)
g_right <- kn_cpl_gate_m3(mk_vals(ax15, 1.2), ax15); ok(g_right$verdict == "PASS" && g_right$rises$pass && g_right$spans$pass && !g_right$counts$shortfall, sprintf("a right truth (realised range 1.2 times the set one, 15 bases) passes both conditions: %s", g_right$text))
g_flat <- kn_cpl_gate_m3(mk_vals(ax15, 0), ax15); ok(g_flat$verdict == "MISS (coupling)" && !g_flat$rises$pass && !g_flat$spans$pass, "a flat truth misses both: a miss of the coupling, not of counts")
g_half <- kn_cpl_gate_m3(mk_vals(ax15, 0.55), ax15)
g_half5 <- kn_cpl_gate_m3(mk_vals(ax15, 0.55), ax15, bound = 0.5)
ok(g_half$rises$pass && !g_half$spans$pass && g_half$verdict == "MISS (coupling)" && g_half5$spans$pass, sprintf("a range compressed to about a half: 'rises' passes, 'spans' misses at the bound 0.7 (required %.3f, difference %.3f) and would pass at the first note's 0.5", g_half$spans$required, g_half$spans$difference))
ax4 <- ax15[ax15$base_id %in% sprintf("b%02d", 1:4), ]
g4 <- kn_cpl_gate_m3(mk_vals(ax4, 1.2), ax4); ok(g4$verdict == "MISS (counts)" && g4$counts$shortfall && !g4$rises$pass, "4 bases with a slope: a shortfall of counts, reported apart from a miss of the coupling (stop S-C2 either way)")
ax5 <- ax15[ax15$base_id %in% sprintf("b%02d", 1:5), ]
g5 <- kn_cpl_gate_m3(mk_vals(ax5, 1.2, sd = 0.01), ax5); ok(g5$counts$n_base_slope == 5L && !g5$counts$shortfall && g5$rises$n_base_lt10 && g5$verdict == "PASS", "5 bases with a slope are enough (5 to 9: n_base_lt10 = TRUE)")
v_end <- mk_vals(ax15, 1.2); v_end <- v_end[!(v_end$level_id == "p0p25" & v_end$base_id %in% sprintf("b%02d", 1:11)), ]
g_end <- kn_cpl_gate_m3(v_end, ax15); ok(g_end$counts$n_base_top == 4L && g_end$verdict == "MISS (counts)", "an end cell (+0.25) with fewer than 5 bases is a shortfall of counts")
v2 <- mk_vals(ax15, 1.2); v2 <- v2[!(v2$level_id %in% c("m0p50", "m0p25", "p0p00") & v2$base_id %in% sprintf("b%02d", 1:11)), ]     # 11 bases have only 2 levels
g_sl <- kn_cpl_gate_m3(v2, ax15); ok(g_sl$counts$n_base_slope == 4L && g_sl$verdict == "MISS (counts)", "a base needs a value at 3 levels for a slope (4 bases do)")
sl <- kn_cpl_base_slopes(data.frame(base_id = "x", level_id = c("str", "m0p50", "p0p25"), value = c(1, 2, 4)), data.frame(base_id = "x", level_id = c("str", "m0p50", "p0p25"), axis = c(0, 1, 3)))
ok(abs(sl$slope - stats::coef(stats::lm(c(1, 2, 4) ~ c(0, 1, 3)))[[2L]]) < 1e-12 && sl$n_levels == 3L, "the per-base slope is the least-squares slope")
ok(identical(g_right$rises$key, "d1|table|l2d_cpl|gate|m3pre|slope") && identical(kn_cpl_gate_m3(mk_vals(ax15, 1.2), ax15, after = TRUE)$rises$key, "d1|table|l2d_cpl|gate|m3|slope"), "the resample keys of the two gates are those of note 15.7")
ok(identical(kn_cpl_m3_cell(UVpre, "m0p50")$cell$key, c("d1|table|l2d_cpl|prefit|m0p50|m3_split", "d1|table|l2d_cpl|prefit|m0p50|m3_slope")) && identical(kn_cpl_m3_cell(UVpre, "m0p50", KL2DP$key_cell_after)$cell$key[1L], "d1|table|l2d_cpl|m3|m0p50|m3_split"), "the cell keys are d1|table|l2d_cpl|prefit|<level>|<measure> before and d1|table|l2d_cpl|m3|... after the fits")
# the count gate against step C.4's own function
cg <- data.frame(level_id = c("str", "m0p50", "hng", "m0p25"), n_bases_cu = c(10L, 9L, 8L, 12L), n_onesided = c(200L, 400L, 500L, 199L), stringsAsFactors = FALSE)
mine <- kn_cpl_count_gate(cg)
ok(identical(mine$outcome, c("ok", "stop S-C2", "open (counts)", "stop S-C2")), "the count gate: 10 bases and 200 one-sided units pass; a miss at a level is stop S-C2; a miss at the hinge twin only makes its rows `open (counts)`")
qf <- file.path(study, "R", "kn_l2d_cpl_qualify_Ver2.R")   # L2D_C.6afix
theirs <- tryCatch({ e <- new.env(); sys.source(qf, envir = e); e$kn_l2d_cpl_count_gate(cg) }, error = function(err) conditionMessage(err))
ok(is.data.frame(theirs) && identical(theirs$outcome, mine$outcome) && identical(theirs$pass, mine$pass), if (is.data.frame(theirs)) "the same table as step C.4's kn_l2d_cpl_count_gate() on the same counts" else paste("step C.4's gate could not be sourced here:", substr(theirs, 1, 100)))
# the counts of 10.4 on the made-up pre-fit list
cnt <- kn_cpl_counts(UVpre, DSpre)
ok(cnt$n_bases_cu == 7L && cnt$n_onesided > 0L && cnt$n_datasets == bases * per_base && is.finite(cnt$share_onesided_at_hinge) && cnt$share_datasets_ref_founder %in% c(0, 1) && cnt$n_both_units >= 0L, sprintf("the counts of 10.4: %d bases for Cu, %d one-sided units, %.2f one-sided units at the hinge, %.2f data sets with the founder most abundant", cnt$n_bases_cu, cnt$n_onesided, cnt$share_onesided_at_hinge, cnt$share_datasets_ref_founder))
cnt_off <- kn_cpl_counts(UVpre, DSpre, off_hinge = TRUE)
ok(cnt_off$n_onesided_all == sum(UVpre$cls %in% c("gain_only", "loss_only") & !UVpre$at_hinge) && cnt_off$n_onesided <= cnt$n_onesided, "the twin's counts (off the hinge) are the one-sided units off the hinge")

cat("== 6. the script: `units` and `summary` in fresh processes on a synthetic mirror of the study ==\n")
ms <- file.path(scratch, "mstudy"); dir.create(file.path(ms, "R"), recursive = TRUE)
invisible(file.copy(list.files(file.path(study, "R"), pattern = "\\.(R|patch)$", full.names = TRUE), file.path(ms, "R")))
dir.create(file.path(ms, "isolation")); invisible(file.copy(file.path(study, "isolation", "SEALED.tsv"), file.path(ms, "isolation")))
dir.create(file.path(ms, "design", "tables"), recursive = TRUE)
mk_design <- function(f, idcol, dev, sealed) writeLines(c(paste0(idcol, "\tsplit"), paste0(dev, "\tdevelopment"), paste0(sealed, "\tsealed")), file.path(ms, "design", "tables", f))
mk_design("populations.tsv", "population_id", "syn_pop_dev", "syn_pop_sealed"); mk_design("datasets.tsv", "dataset_id", "syn_ds_dev", "syn_ds_sealed")
mk_design("datasets_bias.tsv", "bias_dataset_id", "syn_bias_dev", "syn_bias_sealed"); mk_design("landscapes.tsv", "landscape_id", "syn_ls_dev", "syn_ls_sealed")
lab <- "l2d_cpl_syn"; L <- file.path(ms, "results_hpc", "l2d", lab); dir.create(file.path(L, "tables"), recursive = TRUE)
nb <- 10L; levels_all <- c("str", "m0p50", "m0p25", "p0p00", "p0p25")
rows <- list(); k <- 0L
for (lv in c(levels_all, "hng")) for (b in seq_len(nb)) for (j in seq_len(6L)) {
  k <- k + 1L; id <- sprintf("synds_%s_%02d_%d", lv, b, j); gen <- if (j %% 2L) "abm_karst" else "abm_alfak"
  wob <- 1 + 0.4 * match(lv, c(levels_all, "hng"))
  tr <- mk_truth(5000L + k, wobble = wob)
  dir.create(file.path(L, "truths", gen), recursive = TRUE, showWarnings = FALSE)
  f <- file.path(L, "truths", gen, paste0(id, "__truth.rds")); saveRDS(list(dataset_id = id, row_id = paste0(id, "__truth"), status = "ok", truth = tr), f); writeLines("run", paste0(f, ".run.tsv"))
  rows[[k]] <- data.frame(dataset_id = id, base_seed = 169000L + b, group = if (lv == "hng") "cpl-hng" else "cpl", condition_id = if (lv == "hng") "CPL-J3P4g-hng" else paste0("CPL-J3P4g-", lv), generator = gen, rate_id = "lit2", design_id = "T2-i2-d2",
                          cpl_level_id = lv, split = "development", n_tp = 2L, cutoff_day = 126L, t0 = 100L, stage = if (b == 1L) "timing" else "main", landscape_id = paste0("ls_", lv, "_", b), stringsAsFactors = FALSE)
}
dsT <- do.call(rbind, rows); writeLines(c(paste(names(dsT), collapse = "\t"), apply(dsT, 1L, function(r) paste(trimws(r), collapse = "\t"))), file.path(L, "tables", "l2d_cpl_datasets.tsv"))
ls_rows <- do.call(rbind, lapply(levels_all, function(lv) do.call(rbind, lapply(seq_len(nb), function(b) data.frame(landscape_id = paste0("ls_", lv, "_", b), base_seed = 169000L + b, cpl_level_id = lv, condition_id = paste0("CPL-J3P4g-", lv), cpl_event = "none",
                                                                                                                       cpl_axis = c(str = -0.82, m0p50 = -0.5, m0p25 = -0.25, p0p00 = 0, p0p25 = 0.25)[[lv]] + if (lv == "str") 0.01 * b else 0, split = "development", stringsAsFactors = FALSE)))))
writeLines(c(paste(names(ls_rows), collapse = "\t"), apply(ls_rows, 1L, function(r) paste(trimws(r), collapse = "\t"))), file.path(L, "tables", "l2d_cpl_landscapes.tsv"))
fresh <- function(script, args = character(), env = character()) {
  o <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(file.path(ms, "R", script)), vapply(args, shQuote, "")), stdout = TRUE, stderr = TRUE, env = c("KN_STUDY=", env)))
  list(out = paste(o, collapse = "\n"), status = as.integer(attr(o, "status") %||% 0L))
}
resolution <- "could not find function|object '[^']+' not found|unused argument|attempt to apply non-function|argument \".*\" is missing, with no default"
out_pre <- file.path(L, "prefit")
ru <- fresh("kn_l2d_cpl_prefit_Ver2.R", c("units", "--datasets", file.path(L, "tables", "l2d_cpl_datasets.tsv"), "--truth-root", file.path(L, "truths"), "--part", "1", "--of", "2", "--out", out_pre))   # L2D_C.6bfix
ru2 <- fresh("kn_l2d_cpl_prefit_Ver2.R", c("units", "--datasets", file.path(L, "tables", "l2d_cpl_datasets.tsv"), "--truth-root", file.path(L, "truths"), "--part", "2", "--of", "2", "--out", out_pre))   # L2D_C.6bfix
ok(ru$status == 0L && ru2$status == 0L && !grepl(resolution, paste(ru$out, ru2$out)) && file.exists(file.path(out_pre, "parts", "prefit_units_001.tsv.gz")) && file.exists(file.path(out_pre, "parts", "prefit_ds_002.tsv")), sprintf("units: two parts run in fresh processes past the guard set-up (exit %d, %d; last line: %s)", ru$status, ru2$status, utils::tail(strsplit(ru2$out, "\n")[[1L]], 1L)))
rs <- fresh("kn_l2d_cpl_prefit_Ver2.R", c("summary", "--out", out_pre, "--of", "2", "--landscapes", file.path(L, "tables", "l2d_cpl_landscapes.tsv")))   # L2D_C.6bfix
pf <- file.path(out_pre, c("prefit_base.tsv", "prefit_cell.tsv", "prefit_counts.tsv", "prefit_gate.txt", "prefit_gate_rises.tsv", "prefit_gate_spans.tsv", "prefit_gate_counts.tsv", "prefit_gate_slopes.tsv", "prefit_axis.tsv"))
cat(rs$out, "\n")
ok(!grepl(resolution, rs$out) && all(file.exists(pf[1:8])) && grepl("(PASS|MISS)", readLines(pf[4])[1L]), sprintf("summary: the cell, base, counts and gate tables are written (exit %d); the verdict line reads: %s", rs$status, substr(readLines(pf[4])[1L], 1, 60)))
cell <- utils::read.delim(file.path(out_pre, "prefit_cell.tsv")); cn <- utils::read.delim(file.path(out_pre, "prefit_counts.tsv"))
ok(all(c("cpl", "cpl-hng") %in% cell$group) && all(levels_all %in% cell$level_id[cell$group == "cpl"]) && all(grepl("^d1\\|table\\|l2d_cpl\\|prefit\\|", cell$key)) && any(cn$group == "cpl-hng" & cn$off_hinge), "a cell for each of the five levels and the twin, with the keys of 15.7; the twin's counts are off the hinge")
dsall <- do.call(rbind, lapply(1:2, function(i) utils::read.delim(file.path(out_pre, "parts", sprintf("prefit_ds_%03d.tsv", i)))))
ok(nrow(dsall) == nrow(dsT) && all(dsall$majors_equal_domain) && !any(grepl("split", names(dsall))), "every data set of the table was read (2 parts), no `split` column is written to a part")
# the same units step through the real entry (a refused option, a table that is not a development table)
r_bad <- fresh("kn_l2d_cpl_prefit_Ver2.R", c("units", "--supersede", "--datasets", file.path(L, "tables", "l2d_cpl_datasets.tsv"), "--truth-root", file.path(L, "truths"), "--out", file.path(L, "x")))   # L2D_C.6bfix
ok(r_bad$status != 0L && grepl("not accepted", r_bad$out), "--supersede is refused")
r_mode <- fresh("kn_l2d_cpl_prefit_Ver2.R", c("bogus", "--out", file.path(L, "x")))   # L2D_C.6bfix
ok(r_mode$status != 0L && grepl("usage", r_mode$out) && !grepl(resolution, r_mode$out), "a bogus mode stops at the usage line")

cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
quit(status = if (fails > 0L) 1L else 0L)
