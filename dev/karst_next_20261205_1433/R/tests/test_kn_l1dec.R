# Tests of L1-DEC (briefs/L1_DEC.md): R/kn_l1dec_lib.R and R/kn_l1dec.R.
#   Rscript R/tests/test_kn_l1dec.R          (from anywhere; about a minute; one R child process at a time)
# Works on SYNTHETIC truth objects, fit records and score records written by this test under a temporary folder, in the
# formats of design/RECORD_SPEC.md (3, 4, 11, 13); ids are made up ("l1dtest-..."). No population, data set, fit or score of
# the study is read. The score records are made by the score step's own function (kd4b_score_fit of R/kn_d4b_score_lib.R).
# Helpers make_ds, write_rec and make_fit follow R/tests/test_kn_d4b.R (adapted: own truth with a controlled reference state).
# Fix round 1 (2026-12-14): reading rule Ver2 ("level shift" on centred_xref; a planted error on the reference state alone and a
# planted common shift both read "level shift") and the G-B1 check (--gb1-cells). Fix round 2 (2026-12-14, audit
# log/L1_DEC_A.md): reading rule Ver3 ("own states" on the centred not-widened RMSE; an error on a widened state of weight 0.2
# reads "own states"), acts read as G-B1 reads it (non-acting data sets; acting cells' counts and medians; the item3_act check),
# a clear stop for a group with no record read.
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
tmp_out <- file.path(tempdir(), "l1dec_test"); dir.create(tmp_out, recursive = TRUE)
Sys.setenv(KN_STUDY = study, KN_OUT = tmp_out)
source(file.path(study, "R", "kn_boot_guard.R"))                   # kn_guard first
suppressPackageStartupMessages(library(digest))
source(file.path(study, "R", "kn_split_guard.R"))
source(file.path(study, "R", "kn_run2_lib.R"))
source(file.path(study, "R", "kn_measures.R"))
source(file.path(study, "R", "kn_d4_score_lib.R"))
source(file.path(study, "R", "kn_d4_table_lib.R"))
source(file.path(study, "R", "kn_d4b_score_lib.R"))
source(file.path(study, "R", "kn_d4b_tasks_lib.R"))
source(file.path(study, "R", "kn_d4b_table_lib.R"))                # kd4b_ratio_cell: G-B1's item-3 cell, for the G-B1 check
source(file.path(study, "R", "kn_l1dec_lib.R"))
kn_split_guard_start()                                             # last setup step: the guard is on for every read below
stopifnot(isTRUE(kn_split_guard_active()))

fails <- 0L; n_ok <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
child <- function(script, args, env = character(0)) {
  e <- c(paste0("KN_STUDY=", study), paste0("KN_OUT=", tmp_out), env)
  o <- suppressWarnings(system2("Rscript", c(file.path(study, "R", script), args), stdout = TRUE, stderr = TRUE, env = e))
  list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), out = o)
}
show <- function(r, n = 8) if (r$status != 0L) cat(paste0("   | ", utils::tail(r$out, n)), sep = "\n")
rd <- function(f) utils::read.delim(f, stringsAsFactors = FALSE, quote = "", na.strings = "NA")
lab <- function(m) apply(m, 1L, paste, collapse = ".")
fires <- function(expr) inherits(tryCatch({ expr; NULL }, error = function(e) e), "kl1d_reproduction")

cat("== 1. the decomposition on planted error vectors ==\n")
set.seed(1)
k <- sprintf("s%02d", 1:20); w <- c(1, rep(0, 19)); ea <- c(0, stats::rnorm(19, 0, 0.01))
da <- kl1d_decompose(k, ea, w, wide = k[2:4], reference = k[1])
db <- kl1d_decompose(k, ea + 0.3, w, wide = k[2:4], reference = k[1])
ok(abs(db$centred_d0 / da$centred_d0 - 1) < 1e-12 && abs(db$shift_d0 - da$shift_d0 - 0.3) < 1e-12,
   "a planted common shift (e + 0.3 on every state): centred ratio 1, shift +0.3")
ok(abs(db$rmse_d0^2 - db$shift_d0^2 - db$centred_d0^2) < 1e-14 && abs(da$rmse_d0^2 - da$shift_d0^2 - da$centred_d0^2) < 1e-14,
   "rmse^2 = shift^2 + centred^2")
eb <- ea; eb[3] <- eb[3] + 0.5
dc <- kl1d_decompose(k, eb, w, wide = k[2:4], reference = k[1])
ok(abs(dc$notwide_d0 / da$notwide_d0 - 1) < 1e-12 && dc$rmse_d0 / da$rmse_d0 > 2,
   "a planted error on one widened state: not-widened ratio 1, total ratio > 2")
ok(da$n_d0 == 20L && da$n_wide_d0 == 3L && da$n_notwide_d0 == 17L && isTRUE(da$reference_in_d0) && da$w_ref == 1 && da$e_ref == 0,
   "counts: 20 states, 3 widened, 17 not; the reference state is in the set with weight 1 and error 0")
ex <- ea; ex[-1] <- ex[-1] + 0.3
dx <- kl1d_decompose(k, ex, w, wide = k[2:4], reference = k[1])
ok(abs(dx$centred_xref_d0 / da$centred_xref_d0 - 1) < 1e-12 && dx$centred_d0 / da$centred_d0 > 1.5,
   "anchoring: + 0.3 on every state but the reference: centred_xref ratio 1, the brief's centred ratio > 1.5 (reported beside)")
ok(is.na(kl1d_decompose(k[1:4], ea[1:4], w[1:4], character(0), k[1])$rmse_d0), "fewer than 5 states: no RMSE (D1 6)")
ok(!fires(kl1d_assert_same(1.234, 1.234 + 1e-12, "x", "id")) && !fires(kl1d_assert_same(NA_real_, NA_real_, "x", "id")),
   "the reproduction assertion passes within 1e-10 and on two NA")
ok(fires(kl1d_assert_same(1.234, 1.234 + 1e-9, "x", "id")) && fires(kl1d_assert_same(1.234, NA_real_, "x", "id")),
   "the reproduction assertion fires at 1e-9 and on NA against a value")
ok(identical(kl1d_effect(c("MD-G0p8-iso-x2", "MD-J3P4g-chr-x1p3", "G-w0p2")), c("x2", "x1.3", NA)), "effect size from the condition id")

cat("== 2. per-state errors against km_whole_landscape (D1 3.5) ==\n")
# truth: 4 chromosomes; observed: the reference 2.2.2.2 (60 cells), one state with 15 cells (the second fitted non-reference
# state: weight 0.2, reference 0.8) and 13 states with 2 cells each (below the scorer's 5, weight 0); one observed state with
# f <= 0 (left out by the scorer); neighbours at distance 1 and 2
make_truth <- function(row, seed) {
  set.seed(seed)
  g <- as.matrix(expand.grid(1:4, 1:4, 1:4, 1:4)); colnames(g) <- NULL
  near <- g[rowSums(abs(sweep(g, 2L, c(2, 2, 2, 2)))) %in% 1:2, , drop = FALSE]
  obs <- rbind(c(2, 2, 2, 2), near[sample.int(nrow(near), 15L), , drop = FALSE])
  d <- apply(g, 1L, function(k) min(rowSums(abs(sweep(obs, 2L, k)))))
  keep <- d <= 2L; K <- g[keep, , drop = FALSE]; d <- d[keep]; n <- nrow(K); L <- lab(K)
  c0 <- ifelse(d == 0L, 1, 0); c1 <- ifelse(d == 0L, 1, 0); c0[L == "2.2.2.2"] <- 30; c1[L == "2.2.2.2"] <- 30
  fit <- 0.6 + 0.006 * rowSums(K - 2) + 0.05 * (K[, 1L] >= 3) + stats::rnorm(n, 0, 0.002)
  fit[which(d == 0L & L != "2.2.2.2")[1L]] <- -0.1                 # one observed state with f <= 0
  i2 <- which(d == 0L & L != "2.2.2.2" & fit > 0)[2L]; c0[i2] <- 8; c1[i2] <- 7   # weight 15 / 75 = 0.2
  rate <- ifelse(fit > 0, fit - 0.5, NA_real_)
  nodes <- data.frame(karyotype = L, distance = as.integer(d), count_t0 = c0, count_t1 = c1, in_benchmark = TRUE, partner = FALSE,
                      fitness = fit, rate = rate, multiplier = 1, dominant = NA_integer_, stringsAsFactors = FALSE)
  list(dataset_id = row$dataset_id, population_id = row$population_id, base_id = row$base_seed, base_seed = row$base_seed,
       condition_id = row$condition_id, set = row$set, rate_level = row$rate_id, rate_id = row$rate_id, generator = row$generator,
       design_id = row$design_id, split = "development", beta_own = row$beta_own, group = km_group_of(row$condition_id),
       truth_valid = TRUE, truth_valid_scope = "test", scored_fit = TRUE, first_invalid_day = NA,
       component_class = NULL, patches_crossed = NA, last_training_day = 10, nodes = nodes, shell_sizes = NULL, n_partners = 0L,
       node_seed_key = paste0("nodes|", row$dataset_id))
}
tr0 <- make_truth(list(dataset_id = "l1dtest-x", population_id = "l1dtest-x", base_seed = 1, condition_id = "MD-G0p8-iso-x2", set = "main",
                       rate_id = "lit1", generator = "abm_karst", design_id = "T2-i1-d1", beta_own = 1e-4), 7)
ok(isTRUE(km_check_truth(tr0)), "the synthetic truth passes km_check_truth")
p0 <- data.frame(karyotype = tr0$nodes$karyotype, fitness = 0.3 + tr0$nodes$fitness + stats::rnorm(nrow(tr0$nodes), 0, 0.003), sd = 0.01,
                 stringsAsFactors = FALSE)
p0$fitness[which(tr0$nodes$distance == 0L & tr0$nodes$count_t0 == 1)[3L]] <- NA     # one missing prediction on a weight-0 state (scores 0)
wl0 <- km_whole_landscape(tr0$nodes, p0)
e0 <- kl1d_errors_d0(tr0$nodes, p0)
ok(identical(sqrt(mean(e0$e^2)), wl0$rmse[wl0$distance == 0L]) && length(e0$e) == wl0$n_nodes[wl0$distance == 0L],
   sprintf("per-state errors give km_whole_landscape's rmse_d0 exactly (%d states, f <= 0 left out, a missing prediction)", length(e0$e)))
ok(abs(sum(e0$w * e0$e)) < 1e-14 && abs(e0$w[e0$karyotype == "2.2.2.2"] - 0.8) < 1e-15 && sum(e0$w == 0.2) == 1L,
   "weighted mean of e is 0; weights 0.8 (reference) and 0.2 (one state)")
p1 <- p0; p1$fitness <- p1$fitness + 5
ok(isTRUE(all.equal(kl1d_errors_d0(tr0$nodes, p1)$e, e0$e, tolerance = 1e-12)), "a constant added to the whole prediction changes no error")

cat("== 3. the runner on synthetic records (score records by kd4b_score_fit) ==\n")
make_ds <- function(cond, base, rate, design = "T2-i1-d1", generator = "abm_karst") {
  pid <- sprintf("l1dtest-%s-S%d-%s-%s", gsub("[^A-Za-z0-9]", "", cond), base, rate, generator)
  data.frame(dataset_id = paste0(pid, "__", design), population_id = pid, base_seed = base, condition_id = cond, set = if (rate == "r1") "control" else "main",
             rate_id = rate, generator = generator, design_id = design, split = "development", cutoff_day = 10, n_tp = 2L,
             beta_own = KR2$beta_levels[[rate]], stringsAsFactors = FALSE)
}
write_rec <- function(obj, file, status = "ok") {
  kn_run2_atomic_rds(obj, file)
  kn_run2_write_tsv(kn_run2_info(row_id = basename(file), status = status, result_sha256 = digest::digest(file = file, algo = "sha256")), paste0(file, ".run.tsv"))
}
gate_entry <- list(verdict = "PASS", reference_library_hash_e2 = "H-base", oracle_build_sha256 = "B-oracle", gate_sha256 = "G-stage2")
make_extra <- function(variant, wide = character(0), reference = "2.2.2.2") {
  if (variant == "default") return(list())
  b7b <- grepl("B7b", variant, fixed = TRUE)
  ex <- list(patch_sha256 = "p", build_sha256 = "B-oracle", identity_gate = gate_entry, rebuild_gradient = 1e-10, d2_version = "D2 Ver3")
  if (b7b) ex$frame_sha256 <- "F-b7b"
  if (variant %in% c("O-L1b", "O-L1b+B7b")) {
    acts <- length(wide) > 0L
    l1b <- list(wide = sort(wide, method = "radix"), theta = 0.01, n_pairs = 40L, n_steps = 30L, n_large = 4L, n_event_steps = 5L,
                n_odd_steps = length(wide), n_odd_two = 0L, n_large_unmarked = 1L, n_large_same = 0L, n_wide = length(wide),
                n_wide_marked = length(wide), n_wide_major = 0L, n_wide_observed = length(wide), n_wide_up = length(wide), n_wide_down = 0L,
                n_marked = 6L, n_marked_observed = 4L, reference_marked = reference %in% wide, reference_wide = reference %in% wide,
                mark_kind = "isolated", mark_expected = "isolated", wide_sd = 1, acts = acts)
    ex$oracle <- list(variant = variant, options = c(`O-L1` = FALSE, `O-L1b` = TRUE, `O-L2` = FALSE, `O-L3` = FALSE, `O-L4` = FALSE, B7b = b7b),
                      acts = c(`O-L1b` = acts, if (b7b) c(B7b = TRUE)), domain = list(n_states = 40L, n_major = 1L, reference = reference),
                      `O-L1b` = l1b)
    ex$d2b_version <- "D2b Ver2"; ex$record_spec <- "design/RECORD_SPEC.md Ver1 + sections 10-13 (2026-12-13)"
  } else {
    ex$oracle <- list(variant = variant, options = c(`O-L1` = FALSE, `O-L2` = FALSE, `O-L3` = FALSE, `O-L4` = FALSE, B7b = TRUE), acts = c(B7b = TRUE),
                      domain = list(n_states = 40L), B7b = list(acts = TRUE))
  }
  ex
}
make_fit <- function(row, pred, extra, status = "ok") {
  list(dataset_id = row$dataset_id, population_id = row$population_id, base_seed = row$base_seed, base_id = row$base_seed,
       condition_id = row$condition_id, set = row$set, rate_id = row$rate_id, rate_level = row$rate_id, generator = row$generator,
       design_id = row$design_id, split = row$split, cutoff_day = row$cutoff_day, n_tp = 2L, fit_id = row$fit_id, row_id = row$fit_id,
       method = "karst", variant = row$variant, arm = row$arm, arms_served = if (row$arm == "both") c("default", "oracle") else row$arm,
       plugin = "karst", beta_given = row$beta_fit, status = status, message = if (status == "ok") "" else "nlminb failed (test)",
       convergence = if (status == "ok") 0L else NA_integer_, map = NULL, domain = NULL,
       prediction = if (status == "ok") pred else NULL, prediction_on = if (status == "ok") "nodes" else "none",
       map_status = if (status == "ok") "ok" else "none (fit error)", extra = extra, seed = 1L, seconds = 1, peak_memory = 100,
       memory_tier = "128G", code_hash = "fit-code-test", runner_hash = "R-test", method_hash = "M-test",
       library_hash = if (row$variant == "default") "H-base" else "B-oracle", record_spec = KR2$record_spec)
}
conds <- c("MD-G0p8-chr-x2", "MD-J3P4g-ctx-x1p3", "MD-G0p8-iso-x2")
ds <- do.call(rbind, lapply(conds, function(cn) do.call(rbind, lapply(1:7, function(b)
  rbind(make_ds(cn, 20 + b, "lit1"), make_ds(cn, 20 + b, "r1"), make_ds(cn, 20 + b, "lit4"))))))
tdir <- file.path(tmp_out, "run2", "tables"); dir.create(tdir, recursive = TRUE); run2_root <- file.path(tmp_out, "run2")
t_ol1b <- kd4b_task_table(ds); t_base <- kn_run2_table_fit_baseline(ds); t_d4 <- kn_run2_table_fit_d4(ds, km_group_of)
f_ol1b <- file.path(tdir, "tasks_d4b_fit_ol1b.tsv"); kn_run2_write_tsv(t_ol1b, f_ol1b)
sc_all <- kd4b_score_table(rbind(t_ol1b[, intersect(names(t_ol1b), names(t_base))], t_base[, intersect(names(t_ol1b), names(t_base))],
                                 t_d4[, intersect(names(t_ol1b), names(t_base))]))
f_sc <- file.path(tdir, "tasks_d4b_score.tsv"); kn_run2_write_tsv(sc_all, f_sc)
sc <- kn_split_guard_start(f_sc)
ok(nrow(sc) == 4L * 42L && all(table(sc$dataset_id) == 4L), "score table: 42 data sets (3 groups x 7 bases x lit1, r1) x 4 variants; lit4 left out")
# truth cells (consequence 4): every cell valid except ctx at r1
cells <- unique(data.frame(condition_id = ds$condition_id, design_id = ds$design_id, generator = ds$generator, measure = "fit",
                           rate_set = ifelse(ds$rate_id == "r1", "r1 control", "main"), stringsAsFactors = FALSE))
cells$label <- ifelse(grepl("-ctx-", cells$condition_id) & cells$rate_set == "r1 control", KD4T$cell_label, "")
f_cells <- file.path(tdir, "truth_cells.tsv"); kn_run2_write_tsv(cells, f_cells)
# records. default: truth + noise. O-L1b on bases 23-27 (acting): chr -> + 0.5 on the widened state of weight 0.2; iso -> - 0.05
# on the reference state alone (the reference widened); ctx -> + 0.07 on every state (a common shift of the whole prediction).
# Bases 21 and 22: O-L1b does not act (no widened state) and has the default's prediction.
truths <- list(); preds <- list(); plant <- list()
for (d in unique(sc$dataset_id)) {
  r1 <- sc[sc$dataset_id == d, ][1L, ]; i <- match(d, unique(sc$dataset_id))
  tr <- make_truth(r1, 100 + i); truths[[d]] <- tr
  write_rec(list(dataset_id = d, row_id = paste0(d, "__truth"), status = "ok", message = "", truth = tr), kd4_truth_file(run2_root, r1))
  set.seed(500 + i)
  nd <- tr$nodes
  pdef <- data.frame(karyotype = nd$karyotype, fitness = 0.3 + nd$fitness + stats::rnorm(nrow(nd), 0, 0.003), sd = 0.01, stringsAsFactors = FALSE)
  obs <- nd$karyotype[nd$distance == 0L & is.finite(nd$rate) & nd$karyotype != "2.2.2.2"]
  g <- km_group_of(r1$condition_id)
  acting <- r1$base_seed >= 23
  wide <- if (!acting) character(0) else if (g == "iso") c("2.2.2.2", obs[1:2]) else obs[1:3]
  pl1b <- pdef
  if (acting) {
  if (g == "chr") pl1b$fitness[pl1b$karyotype == obs[2L]] <- pl1b$fitness[pl1b$karyotype == obs[2L]] + 0.5
  if (g == "iso") pl1b$fitness[pl1b$karyotype == "2.2.2.2"] <- pl1b$fitness[pl1b$karyotype == "2.2.2.2"] - 0.05
  if (g == "ctx") pl1b$fitness <- pl1b$fitness + 0.07
  }
  preds[[d]] <- list(default = pdef, `O-L1b` = pl1b); plant[[d]] <- list(wide = wide, group = g)
}
code_hash <- "test-score-hash"
for (i in seq_len(nrow(sc))) {
  row <- sc[i, ]; v <- row$variant; d <- row$dataset_id
  pred <- if (v %in% c("default", "B7b")) preds[[d]]$default else preds[[d]]$`O-L1b`
  f <- make_fit(row, pred, make_extra(v, wide = if (v %in% KD4B$variants) plant[[d]]$wide else character(0)))
  ff <- kd4_fit_file(run2_root, row); write_rec(f, ff)
  trec <- readRDS(kd4_truth_file(run2_root, row))
  s <- kd4b_score_fit(f, trec, km_edge_truth(trec$truth), row, code_hash, c(fit = "x", truth = "y"))
  write_rec(s, kd4b_score_file(run2_root, row))
}
ok(TRUE, "fit and score records written (score records by kd4b_score_fit, the score step's function)")
r <- child("kn_l1dec.R", c(f_ol1b, f_sc, f_cells, "--check-only")); show(r)
ok(r$status == 0L && any(grepl("planned: 42 O-L1b rows .*; 42 in chr, ctx, iso", r$out)) && !dir.exists(file.path(run2_root, "l1dec")),
   "--check-only: plans 42 data sets, writes nothing")
r <- child("kn_l1dec.R", c(f_ol1b, f_sc, f_cells, "--label", "t1")); show(r)
od <- file.path(run2_root, "l1dec", "t1")
ok(r$status == 0L && file.exists(file.path(od, "l1dec_rows.tsv")), "the runner: exit 0, rows written")
ck <- readLines(file.path(od, "checks.txt"))
ok(any(grepl("reproduction assertion .*PASS for all 42", ck)), "checks.txt: the reproduction assertion PASSED on all 42 data sets")
rows <- kn_dev_rows(rd(file.path(od, "l1dec_rows.tsv")))
ok(nrow(rows) == 42L && all(abs(rows$rmse_d0_ol1b - rows$stored_rmse_d0_ol1b) <= 1e-10) && all(abs(rows$rmse_d0_default - rows$stored_rmse_d0_default) <= 1e-10),
   "rows: 42; rmse_d0 = the stored score for both fits")
act <- rows$base_id >= 23
ok(identical(rows$acts, act) && all(rows$n_d0 == 15L) && all(abs(rows$w_ref - 0.8) < 1e-15) && all(rows$n_wide_d0 == ifelse(act, 3L, 0L)) &&
   all(rows$reference_wide == (rows$group == "iso" & act)),
   "per row: acts read as G-B1 reads it (TRUE on bases 23-27, FALSE on 21-22); 15 scored states, reference weight 0.8, 3 widened when acting")
ok(all(abs(rows$rmse_d0_ol1b[!act] / rows$rmse_d0_default[!act] - 1) < 1e-14), "non-acting data sets: ratio 1")
ch <- rows[rows$group == "chr" & act, ]; is <- rows[rows$group == "iso" & act, ]; cx <- rows[rows$group == "ctx" & act, ]
ok(all(abs(ch$centred_notwide_d0_ol1b / ch$centred_notwide_d0_default - 1) < 1e-12) && all(ch$notwide_d0_ol1b / ch$notwide_d0_default > 1.02) &&
   all(ch$rmse_d0_ol1b / ch$rmse_d0_default > 2),
   "chr (error on a widened state of weight 0.2): centred not-widened ratio 1, plain not-widened ratio > 1.02 (anchoring, F2), total > 2")
ok(all(abs(is$centred_xref_d0_ol1b / is$centred_xref_d0_default - 1) < 1e-12) && all(abs(is$shift_d0_ol1b - is$shift_d0_default - (14 * 0.04 - 0.01) / 15) < 1e-12),
   "iso (-0.05 on the reference state alone, weight 0.8): centred_xref ratio 1; shift + (14 x 0.04 - 0.01) / 15")
ok(all(abs(cx$rmse_d0_ol1b / cx$rmse_d0_default - 1) < 1e-12) && all(abs(cx$centred_xref_d0_ol1b / cx$centred_xref_d0_default - 1) < 1e-12),
   "ctx (+0.07 on the whole prediction): total and centred_xref ratio 1")
ok(sum(rows$truth_valid) == 35L && all(!rows$truth_valid[rows$group == "ctx" & rows$rate_id == "r1"]), "consequence 4 joined: ctx r1 truth-invalid (7 rows)")
cl <- rd(file.path(od, "l1dec_cells.tsv"))
cget <- function(g, ratio, pairs = "all", rs = "lit1-3") cl[cl$group == g & cl$ratio == ratio & cl$pairs == pairs & cl$rate_set == rs, ]
ok(abs(cget("chr", "centred_notwide")$median - 1) < 1e-12 && cget("chr", "total")$median > 2 && abs(cget("ctx", "total")$median - 1) < 1e-12 &&
   abs(cget("iso", "centred_xref")$median - 1) < 1e-12 && cget("iso", "total")$n_base == 7L && cget("iso", "total")$n_evaluable == 7L,
   "cells (lit1-3, all pairs): chr centred not-widened 1, total > 2; ctx total 1; iso centred_xref 1; 7 pairs, 7 base landscapes")
ia <- rows[rows$group == "iso" & rows$rate_id == "lit1" & act, ]
ok(all(vapply(c("chr", "ctx", "iso"), function(g) cget(g, "total", "acting")$n_evaluable == 5L && cget(g, "total", "acting")$n_base == 5L, TRUE)) &&
   abs(cget("iso", "total", "acting")$median - stats::median(ia$rmse_d0_ol1b / ia$rmse_d0_default)) < 1e-14 &&
   cget("chr", "total", "acting")$median > 2 && abs(cget("ctx", "total", "acting")$median - 1) < 1e-12,
   "acting cells (F1): 5 pairs, 5 base landscapes in each group; iso median = the median of its 5 acting ratios; chr > 2; ctx 1")
ok(cget("iso", "centred")$median > 1.02 && cget("chr", "notwide")$median > 1.02,
   "beside: iso's plain centred ratio and chr's plain not-widened ratio are above 1.02 (the anchoring that Ver2 and Ver3 avoid)")
ok(is.na(cget("ctx", "total", rs = "r1")$median) && cget("ctx", "total", rs = "r1")$n_not_evaluable == 7L && grepl("truth_invalid:7", cget("ctx", "total", rs = "r1")$reasons),
   "ctx r1: all 7 pairs not evaluable (truth_invalid), no median")
ok(cget("iso", "total")$key == "d1|level_rule|L1b|iso|rmse0|item3|lit1-3" && cget("iso", "total", "acting")$key == "d1|level_rule|L1b|iso|rmse0|item3_act|lit1-3",
   "the total ratio uses G-B1's own bootstrap keys (item3, item3_act)")
# the item-3 cell of the total ratio equals the cell built from km_pair(rmse_gain) as G-B1 builds it (1 - median g)
st <- kl1d_stats_long(rows[rows$group == "iso" & rows$rate_id == "lit1", ])
pg <- km_pair(st, "O-L1b", "default", "rmse_d0", "rmse_gain")
cg <- km_cell(pg$base_id[pg$evaluable], pg$paired[pg$evaluable], "d1|level_rule|L1b|iso|rmse0|item3|lit1-3")
ok(abs((1 - cg$median) - cget("iso", "total")$median) < 1e-12, "total ratio cell = 1 - the item-3 gain cell (G-B1's construction)")
rdg <- rd(file.path(od, "l1dec_reading.tsv"))
ok(nrow(rdg) == 3L && rdg$role[rdg$group == "iso"] == "named (exploratory)" && rdg$reading[rdg$group == "iso"] == "level shift" &&
   rdg$reading[rdg$group == "chr"] == "own states" && rdg$reading[rdg$group == "ctx"] == "level shift" &&
   all(rdg$reading_rule == "reading rule Ver3 (2026-12-14, before any run)") && rdg$median_centred_beside[rdg$group == "iso"] > 1.02 &&
   rdg$median_notwide_beside[rdg$group == "chr"] > 1.02,
   "reading rule Ver3: iso (error on the reference alone) and ctx (common shift) read 'level shift'; chr (error on a widened state of weight 0.2) 'own states'")
ok(all(c("n_pairs_centred_xref", "n_base_centred_xref", "n_pairs_centred_notwide", "n_base_centred_notwide", "n_pairs_total_beside") %in% names(rdg)) &&
   all(rdg$n_pairs_centred_xref == 7L) && all(rdg$n_base_centred_notwide == 7L), "F7: pairs and base landscapes of each ratio beside the reading")
ok(any(grepl("reading rule Ver3 (2026-12-14, before any run)", ck, fixed = TRUE)) && any(grepl("G-B1 cells: not given", ck)),
   "checks.txt names reading rule Ver3; no G-B1 check without --gb1-cells (the submitter requires it)")
# F1: an O-L1b record with status ok whose oracle$acts lacks O-L1b is a defect; F4: a clear stop for a group with no record read
d1 <- rows$dataset_id[1L]; s1 <- sc[sc$dataset_id == d1, ]; gr <- function(v) s1[s1$variant == v, ][1L, ]
fl1 <- readRDS(kd4_fit_file(run2_root, gr("O-L1b"))); fl1$extra$oracle$acts <- c(B7b = TRUE)
emsg <- tryCatch({ kl1d_dataset_row(t_ol1b[t_ol1b$dataset_id == d1 & t_ol1b$variant == "O-L1b", ], readRDS(kd4_truth_file(run2_root, gr("default"))),
                                    readRDS(kd4_fit_file(run2_root, gr("default"))), fl1, readRDS(kd4b_score_file(run2_root, gr("default"))),
                                    readRDS(kd4b_score_file(run2_root, gr("O-L1b")))); "" }, error = function(e) conditionMessage(e))
ok(grepl("acts of O-L1b is NA", emsg), "F1: acts missing on an O-L1b record with status ok: stop")
pl_all <- data.frame(dataset_id = rows$dataset_id, base_id = rows$base_id, group = rows$group, rate_id = rows$rate_id, stringsAsFactors = FALSE)
emsg <- tryCatch({ kl1d_cells(rows[rows$group != "chr", ], pl_all); "" }, error = function(e) conditionMessage(e))
ok(grepl("no record was read for chr at lit1-3 although 7 data set", emsg), "F4: a group x rate set with planned rows and no record read: a clear stop")
sm <- rd(file.path(od, "l1dec_summary.tsv"))
ok(nrow(sm) > 0L && all(c("group", "rate_set", "effect", "reference_wide", "median_ratio_total", "median_ratio_centred", "median_ratio_notwide") %in% names(sm)) &&
   "median_ratio_centred_notwide" %in% names(sm) && sum(sm$n_datasets) == 35L && sum(sm$n_acting) == 25L,
   "summary: group x rate set x effect x reference widened over the 35 evaluable pairs (25 acting)")
ok(file.exists(file.path(od, "manifest.tsv")) && !file.exists(file.path(od, "l1dec_missing.tsv")), "manifest written; no missing record")
r <- child("kn_l1dec.R", c(f_ol1b, f_sc, f_cells, "--label", "t1"))
ok(r$status != 0L && any(grepl("output folder exists", r$out)), "an existing output folder is refused (never overwritten)")

cat("== 3b. the G-B1 check (--gb1-cells) ==\n")
# G-B1's item-3 cell as R/kn_d4b_table_lib.R builds it (km_pair + kd4b_ratio_cell), iso at lit1-3 (lit1 here), truth joined
key3 <- "d1|level_rule|L1b|iso|rmse0|item3|lit1-3"
pl3 <- data.frame(dataset_id = rows$dataset_id, base_id = rows$base_id, stringsAsFactors = FALSE)[rows$group == "iso" & rows$rate_id == "lit1", ]
p3 <- km_pair(kl1d_stats_long(rows[rows$group == "iso" & rows$rate_id == "lit1", ]), "O-L1b", "default", "rmse_d0", "rmse_gain", planned = pl3)
c3 <- kd4b_ratio_cell(p3, key3)$cell
key3a <- "d1|level_rule|L1b|iso|rmse0|item3_act|lit1-3"         # G-B1's acting cell: pairs whose O-L1b acts (kd4b_gb1_cells)
c3a <- kd4b_ratio_cell(p3[p3$dataset_id %in% rows$dataset_id[rows$acts %in% TRUE], ], key3a)$cell
gb1 <- data.frame(level = "L1b", group = c("iso", "iso", "chr"), route = "rmse0", item = c("item3", "item3_act", "item3"), rate_set = "lit1-3",
                  key = c(key3, key3a, sub("iso", "chr", key3)), median = c(c3$median, c3a$median, 9), ci_low = c(c3$ci_low, c3a$ci_low, 9),
                  ci_high = c(c3$ci_high, c3a$ci_high, 9), stringsAsFactors = FALSE)
f_gb1 <- file.path(tdir, "gb1_cells.tsv"); kn_run2_write_tsv(gb1, f_gb1)
r <- child("kn_l1dec.R", c(f_ol1b, f_sc, f_cells, "--label", "t4", "--gb1-cells", f_gb1)); show(r)
ck4 <- readLines(file.path(run2_root, "l1dec", "t4", "checks.txt"))
ok(r$status == 0L && any(grepl("G-B1 check: .*all pairs = G-B1's item3 cell.*PASS", ck4)) && any(grepl("G-B1 check: .*acting pairs = G-B1's item3_act cell.*5 pairs.*PASS", ck4)),
   "--gb1-cells with G-B1's own item3 and item3_act cells: both PASS, exit 0")
gb1$median[1L] <- gb1$median[1L] + 1e-6; f_gb1b <- file.path(tdir, "gb1_cells_wrong.tsv"); kn_run2_write_tsv(gb1, f_gb1b)
r <- child("kn_l1dec.R", c(f_ol1b, f_sc, f_cells, "--label", "t5", "--gb1-cells", f_gb1b))
ok(r$status != 0L && any(grepl("G-B1 check FAILED", readLines(file.path(run2_root, "l1dec", "t5", "checks.txt")))) &&
   !file.exists(file.path(run2_root, "l1dec", "t5", "l1dec_rows.tsv")), "a G-B1 cell off by 1e-6: exit != 0, FAILED in checks.txt, no table")
gb1$median[1L] <- gb1$median[1L] - 1e-6; gb1$median[2L] <- gb1$median[2L] + 1e-6; f_gb1c <- file.path(tdir, "gb1_cells_wrong_act.tsv"); kn_run2_write_tsv(gb1, f_gb1c)
r <- child("kn_l1dec.R", c(f_ol1b, f_sc, f_cells, "--label", "t6", "--gb1-cells", f_gb1c))
ok(r$status != 0L && any(grepl("G-B1 check FAILED.*acting pairs.*item3_act", readLines(file.path(run2_root, "l1dec", "t6", "checks.txt")))) &&
   !file.exists(file.path(run2_root, "l1dec", "t6", "l1dec_rows.tsv")), "the item3_act cell off by 1e-6: exit != 0, FAILED, no table (F1 cross-check)")

cat("== 4. the reproduction assertion fires on a wrong stored score; a missing record is counted ==\n")
i <- which(sc$variant == "O-L1b")[5L]; sf <- kd4b_score_file(run2_root, sc[i, ])
s <- readRDS(sf); s$measures$rmse_d0 <- s$measures$rmse_d0 + 1e-6; write_rec(s, sf)
r <- child("kn_l1dec.R", c(f_ol1b, f_sc, f_cells, "--label", "t2"))
ck2 <- readLines(file.path(run2_root, "l1dec", "t2", "checks.txt"))
ok(r$status != 0L && any(grepl("not reproduced for 1 data set", r$out)) && any(grepl("REFUSED", ck2)) &&
   !file.exists(file.path(run2_root, "l1dec", "t2", "l1dec_rows.tsv")), "a stored rmse_d0 off by 1e-6: exit != 0, REFUSED in checks.txt, no table")
s$measures$rmse_d0 <- s$measures$rmse_d0 - 1e-6; write_rec(s, sf)
i2 <- which(sc$variant == "default")[7L]; ff2 <- kd4_fit_file(run2_root, sc[i2, ]); invisible(file.rename(paste0(ff2, ".run.tsv"), paste0(ff2, ".run.tsv.off")))
r <- child("kn_l1dec.R", c(f_ol1b, f_sc, f_cells, "--label", "t3")); show(r)
ms <- kn_dev_rows(rd(file.path(run2_root, "l1dec", "t3", "l1dec_missing.tsv")))
ok(r$status == 0L && nrow(ms) == 1L && ms$missing == "fit_default" && any(grepl("missing a record: 1", readLines(file.path(run2_root, "l1dec", "t3", "checks.txt")))),
   "a fit record without its completed run record: counted as missing (fit_default), the run goes on")

cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
unlink(tmp_out, recursive = TRUE)
quit(status = if (fails) 1L else 0L)
