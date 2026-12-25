# test_kn_l2d_cpl_group_Ver2.R -- step C.5 (code C): tests 4 to 6 of design/D2d_COUPLING_r2.md 15.6 (`group` for the new condition ids and every reader of it), on SYNTHETIC rows only.   # L2D_C.6afix
# Ver2 of R/tests/test_kn_l2d_cpl_group.R (which is unchanged), fix round L2D_C.6afix of audit L2D_C.6a (changed lines carry `L2D_C.6afix`): the tables file Ver2, nothing else.   # L2D_C.6afix
#   (tests 1 to 3 of 15.6 are step C.4's: R/tests/test_kn_l2d_cpl_tasks_Ver2.R)   # L2D_C.6afix
#   4  the original l2d_plan() keeps no row of a synthetic stage-C table; the marked copy keeps every two-time-point row (and hands the L2d-U0 fit on under the name stage 1 reads);
#   5  the event part of M6 runs for `cpl-chr` and gives no row for `cpl` or `cpl-hng`; the study's `chr` is unchanged;
#   6  no table written by the marked unit step holds a `group` that is NA or one of the study's groups for a stage-C data set; the group of every condition id of stage C equals step C.4's kn_l2d_cpl_group();
#   7  the cross-check's groups: the wavelengths 0.2, 0.4 and 1.6 get their own label, 0.8 keeps stage 1's `bg-G`.
#   Rscript R/tests/test_kn_l2d_cpl_group_Ver2.R   # L2D_C.6afix
args_ <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args_[grep("^--file=", args_)])))
study <- normalizePath(file.path(here, "..", ".."))
n_ok <- 0L; fails <- 0L
ok <- function(cond, msg) { if (isTRUE(cond)) { n_ok <<- n_ok + 1L; cat("PASS", msg, "\n") } else { fails <<- fails + 1L; cat("FAIL", msg, "\n") } }
Sys.setenv(KN_STUDY = study)
suppressPackageStartupMessages(library(digest))
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_d4_score_lib.R", "kn_d4_table_lib.R", "kn_d4b_score_lib.R", "kn_l1e_lib_Ver3.R")) source(file.path(study, "R", f))
orig <- new.env(); sys.source(file.path(study, "R", "kn_l2d_lib_Ver3.R"), envir = orig)       # stage 1's library as it is
cpl <- new.env(); sys.source(file.path(study, "R", "kn_l2d_cpl_lib.R"), envir = cpl)          # the marked copy
.kl1e_ids <- get(".kl1e_ids", globalenv())
ids <- c("CPL-J3P4g-str", "CPL-J3P4g-m0p50", "CPL-J3P4g-m0p25", "CPL-J3P4g-p0p00", "CPL-J3P4g-p0p25", "CPL-J3P4g-str-chr-x2", "CPL-J3P4g-m0p50-chr-x2", "CPL-J3P4g-m0p25-chr-x2", "CPL-J3P4g-p0p00-chr-x2", "CPL-J3P4g-p0p25-chr-x2", "CPL-J3P4g-hng")
cat("== 4. l2d_plan: the original plans nothing for stage C, the marked copy plans every two-time-point row ==\n")
mk_tab <- function() {
  d <- expand.grid(dataset_id = sprintf("syn%02d", seq_along(ids)), arm = c("oracle", "default"), variant = c("L2d-U0", "L2d-U2", "L2d-U3"), stringsAsFactors = FALSE)
  d$condition_id <- ids[match(d$dataset_id, sprintf("syn%02d", seq_along(ids)))]
  d$row_id <- paste(d$dataset_id, "fit", "karst", d$arm, d$variant, sep = "__"); d$method <- "karst"; d$kind <- "fit"; d$rate_id <- "lit2"; d$base_seed <- 169001L; d$generator <- "abm_karst"; d$design_id <- "T2-i2-d2"
  d$set <- "L2d-cpl"; d$split <- "development"; d$population_id <- paste0("pop_", d$dataset_id); d$cutoff_day <- 126L; d$n_tp <- 2L
  d
}
tab <- mk_tab()
r_orig <- tryCatch(orig$l2d_plan(list(tab)), error = function(e) conditionMessage(e))
ok(is.character(r_orig) && grepl("no planned row", r_orig), "the original l2d_plan() stops with `no planned row`: every group label of a stage-C data set is NA, so it plans nothing (note 15.6)")
r_cpl <- cpl$l2d_plan(list(tab))
ok(nrow(r_cpl$ds) == length(ids) && !anyNA(r_cpl$ds$group) && setequal(r_cpl$ds$group, c("cpl", "cpl-chr", "cpl-hng")) && all(r_cpl$plan$variant == "default") && all(grepl("__L2d-U0$", r_cpl$plan$row_id)),
   sprintf("the marked copy plans all %d data sets, both arms; the L2d-U0 rows are handed on as variant `default` with their own fit ids", nrow(r_cpl$ds)))
ok(identical(r_cpl$ds$group[match(ids, r_cpl$ds$condition_id)], c(rep("cpl", 5L), rep("cpl-chr", 5L), "cpl-hng")) && all(r_cpl$ds$background == "MG"), "the groups are G1's: cpl, cpl-chr, cpl-hng; the background is MG")
ok(!any(r_cpl$plan$variant == "default" & grepl("__L2d-U2$|__L2d-U3$", r_cpl$plan$row_id)), "no row of the forms (L2d-U2, L2d-U3) is taken for U0")

cat("== 5. the event part of M6 ==\n")
n_chr <- 12L; lab_of <- function(M) apply(M, 1L, paste, collapse = ".")
fnd <- rep(2L, n_chr); at <- function(ch, d) { x <- fnd; x[ch] <- x[ch] + d; x }
mk_truth <- function(seed, event = TRUE) {
  set.seed(seed)
  maj <- rbind(fnd, at(1L, 1L), at(2L, 1L)); mn <- rbind(at(3L, 1L), at(4L, 1L), at(5L, -1L), at(6L, -1L), at(7L, 1L), at(7L, -1L))
  cnt <- data.frame(k = c(lab_of(maj), lab_of(mn)), c0 = c(700, 150, 120, 0, 0, 0, 0, 0, 0), c1 = c(450, 300, 200, 2, 2, 2, 2, 1, 1), stringsAsFactors = FALSE)
  M <- rbind(maj, mn); nb <- unique(do.call(rbind, lapply(seq_len(n_chr), function(c) do.call(rbind, lapply(c(-1L, 1L), function(d) { X <- maj; X[, c] <- X[, c] + d; X[X[, c] >= 1L & X[, c] <= 4L, , drop = FALSE] })))))
  all_k <- unique(c(cnt$k, lab_of(nb))); K <- matrix(as.integer(do.call(rbind, strsplit(all_k, ".", fixed = TRUE))), ncol = n_chr)
  rate <- apply(K, 1L, function(r) sum(rnorm(n_chr, 0, 0.02))) + 0.2
  nodes <- data.frame(karyotype = all_k, count_t0 = 0, count_t1 = 0, rate = rate, multiplier = 1, in_benchmark = TRUE, stringsAsFactors = FALSE)
  m <- match(cnt$k, nodes$karyotype); nodes$count_t0[m] <- cnt$c0; nodes$count_t1[m] <- cnt$c1
  if (event) nodes$multiplier[nodes$karyotype == paste(at(3L, 1L), collapse = ".")] <- 2        # the gain neighbour of the founder on chromosome 3 is marked (the event)
  list(nodes = nodes, summary = list(theta = 0.05), truth_valid = TRUE)
}
mk_fit <- function(truth, dom, arm) { f <- stats::setNames(0.5 + 0.1 * (seq_len(nrow(truth$nodes)) %% 3), truth$nodes$karyotype); list(status = "ok", fit_id = paste0("fit_", arm), beta_given = 5e-5, domain = dom, prediction_on = "nodes", prediction = data.frame(karyotype = names(f), fitness = unname(f), stringsAsFactors = FALSE), extra = list()) }
dom_of <- function(tr) { cn <- cbind(tr$nodes$count_t0, tr$nodes$count_t1); rownames(cn) <- tr$nodes$karyotype; cn <- cn[rowSums(cn) > 0, , drop = FALSE]; sub <- cn; mj <- rownames(sub)[pmax(sub[, 1] / sum(sub[, 1]), sub[, 2] / sum(sub[, 2])) >= 0.01 & rowSums(sub) >= 3]; M <- matrix(as.integer(do.call(rbind, strsplit(mj, ".", fixed = TRUE))), ncol = n_chr)
  nb <- unique(do.call(rbind, lapply(seq_len(n_chr), function(c) do.call(rbind, lapply(c(-1L, 1L), function(d) { X <- M; X[, c] <- X[, c] + d; X[X[, c] >= 1L & X[, c] <= 4L, , drop = FALSE] }))))); union(mj, lab_of(nb)) }
run_ds <- function(env, group, cond, id = "synm6", event = TRUE) {
  tr <- mk_truth(11L, event); dom <- dom_of(tr)
  row <- data.frame(dataset_id = id, split = "development", base_seed = 169001L, group = group, condition_id = cond, background = "MG", rate_id = "lit2", generator = "abm_karst", stringsAsFactors = FALSE)
  env$l2d_dataset(row, tr, list(oracle = mk_fit(tr, dom, "oracle"), default = mk_fit(tr, dom, "default")), list(oracle = NULL, default = NULL), NULL, 26, TRUE)
}
r_chr <- run_ds(cpl, "cpl-chr", "CPL-J3P4g-m0p25-chr-x2"); r_cpl <- run_ds(cpl, "cpl", "CPL-J3P4g-m0p25", event = FALSE); r_hng <- run_ds(cpl, "cpl-hng", "CPL-J3P4g-hng", event = FALSE)
ok(!is.na(r_chr$ds$m6_status) && is.na(r_cpl$ds$m6_status) && is.na(r_hng$ds$m6_status), sprintf("the event part of M6 runs for cpl-chr (status `%s`) and not for cpl or cpl-hng", r_chr$ds$m6_status))
V <- cpl$l2d_view(r_chr$units[r_chr$units$arm == "oracle", ], "primary")
ok(sum(!is.na(V$m6_case)) >= 1L, sprintf("the marked founder unit is an event unit: %d event unit(s) of the made-up data set", sum(!is.na(V$m6_case))))
Uall <- rbind(r_chr$units, r_cpl$units, r_hng$units)
m6 <- cpl$l2d_m6_table(Uall)
ok(!is.null(m6) && all(m6$group_set == "cpl-chr") && nrow(m6) > 0L, sprintf("l2d_m6_table() gives %d rows, every one for cpl-chr, none for cpl or cpl-hng", if (is.null(m6)) 0L else nrow(m6)))
ok(any(grepl("d1|table|l2d_cpl|m6", deparse(cpl$l2d_m6_table), fixed = TRUE)), "the resample keys of M6 begin d1|table|l2d_cpl|m6")
r_old <- run_ds(orig, "chr", "MD-J3P4g-chr-x2")
ok(!is.na(r_old$ds$m6_status) && !is.null(orig$l2d_m6_table(r_old$units)), "stage 1's original still runs M6 for `chr` (the copy changes a list, not the rule)")
rc <- run_ds(cpl, "chr", "MD-J3P4g-chr-x2"); ok(identical(rc$ds$m6_status, r_old$ds$m6_status), "the marked copy gives the same M6 status for `chr` as the original")

cat("== 6. no table written holds a group that is NA or one of the study's groups for a stage-C data set ==\n")
tabs_groups <- list(DS = rbind(r_chr$ds, r_cpl$ds, r_hng$ds)$group, U = Uall$group)
study_groups <- c("chr", "ctx", "iso", "bg-G", "bg-MG", "ctrl", "patchy")
ok(!anyNA(unlist(tabs_groups)) && !any(unlist(tabs_groups) %in% study_groups) && all(unlist(tabs_groups) %in% c("cpl", "cpl-chr", "cpl-hng")), "the data-set table and the units table of the marked step hold only the three labels of G1")
tq <- file.path(study, "R", "kn_l2d_cpl_tables_Ver2.R"); e <- new.env()   # L2D_C.6afix
okq <- tryCatch({ sys.source(tq, envir = e); TRUE }, error = function(err) FALSE)
if (okq) ok(identical(e$kn_l2d_cpl_group(ids), cpl$l2d_group_label(ids)), "the label of the marked library equals step C.4's kn_l2d_cpl_group() on all 11 condition ids") else ok(FALSE, "step C.4's R/kn_l2d_cpl_tables_Ver2.R could not be sourced")   # L2D_C.6afix
ok(all(is.na(cpl$l2d_group_label(c("MG-J3-P4", "CPL-J3P4g-xx", "CPL-J3P4g-str-chr-x3", NA)))), "a malformed id has no group in the unit step (NA: it is then dropped by the plan, never given the label of another)")
ok(identical(cpl$l2d_group_label("MD-J3P4g-chr-x2"), "chr") && identical(cpl$l2d_group_label("G-w0p8"), "bg-G") && identical(cpl$l2d_group_label("MG-J3-P4-g"), "bg-MG"), "the study's own labels are unchanged in the copy (the original's rule)")
cat("== 7. the cross-check's groups ==\n")
ok(identical(cpl$l2d_group_label(c("G-w0p2", "G-w0p4", "G-w0p8", "G-w1p6")), c("xw-0p2", "xw-0p4", "bg-G", "xw-1p6")) && identical(cpl$l2d_background(c("G-w0p2", "G-w0p8", "G-w1p6")), rep("G", 3L)), "the wavelengths 0.2, 0.4 and 1.6 have their own label; 0.8 keeps stage 1's `bg-G`; the background is G")
ok(setequal(cpl$KL2D$groups, c("iso", "chr", "ctx", "bg-G", "bg-MG", "cpl", "cpl-chr", "cpl-hng", "xw-0p2", "xw-0p4", "xw-1p6")) && !any(c("pool3", "pool5", "iso", "chr", "ctx", "bg-MG") %in% names(cpl$KL2D$group_sets)), "the groups of the copy: the study's five, the three of stage C and the three of the cross-check; the study's group sets (pool3, pool5, ...) do not exist (note 15.6 G4)")
cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
quit(status = if (fails > 0L) 1L else 0L)
