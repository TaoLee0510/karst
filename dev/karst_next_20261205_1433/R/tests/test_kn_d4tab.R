# Tests of the score and table step of package D (step D4-tab): R/kn_d4_score_lib.R, R/kn_d4_table_lib.R, R/kn_d4_make_score_table.R, R/kn_d4_score.R,
# R/kn_d4_tables.R.
#   Rscript R/tests/test_kn_d4tab.R          (from anywhere; a few minutes; one R child process at a time)
# Works on SYNTHETIC truth objects, fit records and score records that this test writes, in the formats of
# design/RECORD_SPEC.md (sections 3, 4, 11), under a temporary results root. Ids are made up ("d4tabtest-..."), never ids of
# the design tables; the one exception is the planted sealed id of the guard test, taken from the guard's own lookup and
# never read. No population, data set, fit or score of the study is read. Child processes are the scripts themselves (each
# installs both guards).
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
tmp_out <- file.path(tempdir(), "d4tab_test"); dir.create(tmp_out, recursive = TRUE)
Sys.setenv(KN_STUDY = study, KN_OUT = tmp_out)
source(file.path(study, "R", "kn_boot_guard.R"))                   # kn_guard first
suppressPackageStartupMessages(library(digest))
source(file.path(study, "R", "kn_split_guard.R"))
source(file.path(study, "R", "kn_run2_lib.R"))
source(file.path(study, "R", "kn_measures.R"))
source(file.path(study, "R", "kn_d4_score_lib.R"))
source(file.path(study, "R", "kn_d4_table_lib.R"))
kn_split_guard_start()                                             # last setup step: the guard is on for every read below
stopifnot(isTRUE(kn_split_guard_active()))

fails <- 0L; n_ok <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
err_msg <- function(expr) tryCatch({ expr; "" }, error = function(e) conditionMessage(e))
child <- function(script, args, env = character(0)) {
  e <- c(paste0("KN_STUDY=", study), paste0("KN_OUT=", tmp_out), env)
  o <- suppressWarnings(system2("Rscript", c(file.path(study, "R", script), args), stdout = TRUE, stderr = TRUE, env = e))
  list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), out = o)
}
tdir <- file.path(tmp_out, "run2", "tables"); dir.create(tdir, recursive = TRUE)
run2_root <- file.path(tmp_out, "run2")

# ---- synthetic objects in the RECORD_SPEC formats ------------------------------------------------------------------------
lab <- function(m) apply(m, 1L, paste, collapse = ".")
# A truth object (RECORD_SPEC 3; D1 9.1): 4 chromosomes, copy numbers 1 to 4; 10 observed karyotypes around 2.2.2.2; the
# rest of the grid at distance 1 and 2 (nothing farther); one large step on chromosome 1 (2 -> 3).
make_truth <- function(row, seed) {
  set.seed(seed)
  g <- as.matrix(expand.grid(1:4, 1:4, 1:4, 1:4)); colnames(g) <- NULL
  near <- g[rowSums(abs(sweep(g, 2L, c(2, 2, 2, 2)))) <= 2L, , drop = FALSE]
  obs <- near[sample.int(nrow(near), 10L), , drop = FALSE]
  d <- apply(g, 1L, function(k) min(rowSums(abs(sweep(obs, 2L, k)))))
  keep <- d <= 2L
  K <- g[keep, , drop = FALSE]; d <- d[keep]
  n <- nrow(K)
  c0 <- ifelse(d == 0L, sample(1:20, n, TRUE), 0); c1 <- ifelse(d == 0L, sample(0:20, n, TRUE), 0)
  c1[d == 0L & c0 + c1 == 0] <- 1
  rate <- 0.1 + 0.006 * rowSums(K - 2) + 0.05 * (K[, 1L] >= 3) + stats::rnorm(n, 0, 0.002)
  nodes <- data.frame(karyotype = lab(K), distance = as.integer(d), count_t0 = c0, count_t1 = c1, in_benchmark = TRUE, partner = FALSE,
                      fitness = rate + 0.5, rate = rate, multiplier = 1, dominant = NA_integer_, stringsAsFactors = FALSE)
  list(dataset_id = row$dataset_id, population_id = row$population_id, base_id = row$base_seed, base_seed = row$base_seed,
       condition_id = row$condition_id, set = row$set, rate_level = row$rate_id, rate_id = row$rate_id, generator = row$generator,
       design_id = row$design_id, split = "development", beta_own = row$beta_own, group = km_group_of(row$condition_id),
       truth_valid = TRUE, truth_valid_scope = "test", scored_fit = TRUE, first_invalid_day = NA,
       component_class = NULL, patches_crossed = NA, last_training_day = 10, nodes = nodes, shell_sizes = NULL, n_partners = 0L,
       node_seed_key = paste0("nodes|", row$dataset_id))
}
write_rec <- function(obj, file, status = "ok") {     # a result and its completed run record (RUN-2's protocol, minimal)
  kn_run2_atomic_rds(obj, file)
  kn_run2_write_tsv(kn_run2_info(row_id = basename(file), status = status, result_sha256 = digest::digest(file = file, algo = "sha256")), paste0(file, ".run.tsv"))
}
# A fit record (RECORD_SPEC 4 and 11): prediction = intercept + shrink x rate + noise on every node; status "error" gives no prediction.
make_fit <- function(row, truth, shrink, seed, status = "ok", acts_level = TRUE) {
  set.seed(seed)
  nd <- truth$nodes
  pred <- if (status == "ok") data.frame(karyotype = nd$karyotype, fitness = 0.3 + shrink * nd$rate + stats::rnorm(nrow(nd), 0, 0.001),
                                         sd = 0.01, stringsAsFactors = FALSE) else NULL
  opts <- if (row$variant == "default") character(0) else strsplit(sub("^O-all", "O-L1+O-L2+O-L3+O-L4", row$variant), "+", fixed = TRUE)[[1L]]
  extra <- if (!length(opts)) list() else
    list(patch_sha256 = "p", build_sha256 = "b", identity_gate = list(verdict = "PASS", reference_library_hash_e2 = "H-base", oracle_build_sha256 = "B-oracle"),
         oracle = list(acts = stats::setNames(ifelse(opts == "B7b", TRUE, acts_level), opts),
                                                               `O-L1` = list(n_wide = 3, n_wide_driver = 1), `O-L4` = list(n_listed = 2),
                                                               major_gap = list(n_major = 2L, n_listed = 2L, n_gap = 1L, median_abs = 0.01, max_abs = 0.02, reference_is_major = TRUE)),
         rebuild_gradient = 1e-10)
  list(dataset_id = row$dataset_id, population_id = row$population_id, base_seed = row$base_seed, base_id = row$base_seed,
       condition_id = row$condition_id, set = row$set, rate_id = row$rate_id, rate_level = row$rate_id, generator = row$generator,
       design_id = row$design_id, split = row$split, cutoff_day = row$cutoff_day, n_tp = 2L, fit_id = row$fit_id, row_id = row$fit_id,
       method = row$method, variant = row$variant, arm = row$arm, arms_served = if (row$arm == "both") c("default", "oracle") else row$arm,
       plugin = "test", beta_given = row$beta_fit, beta_fit = row$beta_fit, status = status, message = if (status == "ok") "" else "nlminb failed (test)\n\tsecond line",
       convergence = if (status == "ok") 0L else NA_integer_, map = NULL, prediction = pred, prediction_on = if (status == "ok") "nodes" else "none",
       map_status = if (status == "ok") "ok" else "none (fit error)", extra = extra, seed = 1L, seconds = 12.5, peak_memory = 210,
       memory_tier = "4G", code_hash = "fit-code-test", library_hash = if (row$variant == "default") "H-base" else "B-oracle",
       record_spec = KR2$record_spec)
}
# Data-set rows in the form of R/kn_run2_make_tables.R (development, two time points).
make_ds <- function(cond, base, rate, design = "T2-i1-d1", generator = "abm_karst") {
  pid <- sprintf("d4tabtest-%s-S%d-%s-%s", gsub("[^A-Za-z0-9]", "", cond), base, rate, generator)
  data.frame(dataset_id = paste0(pid, "__", design), population_id = pid, base_seed = base, condition_id = cond, set = "main",
             rate_id = rate, generator = generator, design_id = design, split = "development", cutoff_day = 10, n_tp = 2L,
             beta_own = KR2$beta_levels[[rate]], stringsAsFactors = FALSE)
}

cat("== 1. the arm rule, the oracle fields, the consequence-4 join, the keys ==\n")
ok(isTRUE(kd4_assert_arms(data.frame(arm = c("oracle", "default", "both"), rate_level = c("lit1", "lit4", "r1"), row_id = 1:3))),
   "arm rule: oracle/default at lit levels and 'both' at r1 pass")
ok(grepl("exactly at r1", err_msg(kd4_assert_arms(data.frame(arm = "both", rate_level = "lit2", row_id = "x")))), "arm 'both' outside r1 is refused (D3 R2)")
ok(grepl("exactly at r1", err_msg(kd4_assert_arms(data.frame(arm = "oracle", rate_level = "r1", row_id = "x")))), "an r1 fit filed under 'oracle' is refused (RECORD_SPEC 1)")
of <- kd4_oracle_fields(list(oracle = list(acts = c(`O-L1` = FALSE, B7b = TRUE), `O-L1` = list(n_wide = 0L, n_wide_driver = 0L),
                                           major_gap = list(n_major = 3L, n_listed = 3L, n_gap = 2L, median_abs = 0.1, max_abs = 0.3, reference_is_major = TRUE)),
                             rebuild_gradient = 2e-10))
ok(identical(of$acts_O_L1, FALSE) && identical(of$acts_B7b, TRUE) && is.na(of$acts_O_L4) && of$n_options == 2L && identical(of$acts_all_false, FALSE) &&
   of$gap_n_gap == 2 && of$gap_max_abs == 0.3 && of$rebuild_gradient == 2e-10 && of$n_wide == 0, "oracle fields of RECORD_SPEC 11 read from extra")
of0 <- kd4_oracle_fields(list())
ok(of0$n_options == 0L && is.na(of0$acts_all_false) && is.na(of0$gap_n_gap), "a default fit has no oracle fields (NA, 0 options)")
ok(isTRUE(kd4_oracle_fields(list(oracle = list(acts = c(`O-L1` = FALSE))))$acts_all_false), "an oracle fit whose options all read FALSE is flagged")
stj <- data.frame(condition_id = c("A", "A", "B"), design_id = "T2-i1-d1", generator = "abm_karst", rate_level = c("lit1", "r1", "lit2"), truth_valid = c(TRUE, TRUE, FALSE))
cl <- data.frame(condition_id = c("A", "A", "B", "B", "A"), design_id = "T2-i1-d1", generator = "abm_karst", measure = c("fit", "fit", "fit", "fit", "forecast_h1"),
                 rate_set = c("main", "r1 control", "main", "r1 control", "main"), label = c("truth-invalid at this design", "", "", "", ""), stringsAsFactors = FALSE)
j <- kd4_join_truth_cells(stj, cl)
ok(identical(j$truth_valid, c(FALSE, TRUE, FALSE)) && identical(j$truth_cell_invalid, c(TRUE, FALSE, FALSE)) && identical(j$truth_valid_object, c(TRUE, TRUE, FALSE)),
   "consequence 4: a data set in a labelled cell (its rate set: main / r1 control) is not valid; the object's flag kept beside (D3 R1)")
ok(grepl("no consequence-4 cell", err_msg(kd4_join_truth_cells(stj, cl[-2, ]))), "a row without its consequence-4 cell stops")
ok(grepl("twice", err_msg(kd4_join_truth_cells(stj, rbind(cl, cl[1, ])))), "a cell given twice stops")
ok(identical(kd4_cell_key("oracle", "L1", "item1", "patchy", "lit1-3", "r_large_all"), "d1|level_rule|L1|patchy|rlarge|item1|lit1-3") &&
   identical(kd4_cell_key("both", "L4", "item2", "chr", "r1", "rmse_d1"), "d1|level_rule|L4|chr|rmse|rmse2|r1") &&
   identical(kd4_cell_key("oracle", "L3", "item1", "patchy", "lit1-3", "rmse_d1"), "d1|table|ceiling|oracle|L3|item1|patchy|lit1-3|rmse_d1") &&
   identical(kd4_cell_key("oracle", "all", "item1", "patchy", "lit1-3", "r_large_all"), "d1|table|ceiling|oracle|all|item1|patchy|lit1-3|r_large_all"),
   "seed keys: the cells shared with the level rule take its keys (D1 8); the others d1|table|ceiling|...")
ok(grepl("lit4 never", err_msg(kd4_rows(data.frame(arm = "oracle", rate_level = "lit4"), "oracle", "lit4"))), "lit4 is refused as a rate set of a gain")
# D3-T F1: the identity of the two builds; one test per refusal
idt <- data.frame(fit_id = paste0("f", 1:4), variant = c("default", "default", "O-L1", "B7b"), fit_library_hash = c("H", "H", "B", "B"),
                  gate_verdict = c(NA, NA, "PASS", "PASS"), gate_reference_library_hash_e2 = c(NA, NA, "H", "H"),
                  gate_oracle_build_sha256 = c(NA, NA, "B", "B"), stringsAsFactors = FALSE)
idr <- kd4_check_identity(idt)
ok(identical(idr$H, "H") && identical(idr$B, "B") && idr$n_default == 2L && idr$n_oracle == 2L, "identity (F1): one default hash H, every oracle gate PASS with reference H and own hash = oracle build")
x <- idt; x$fit_library_hash[2L] <- "H2"
ok(grepl("library hash\\(es\\)", err_msg(kd4_check_identity(x))), "identity refused: the default fits carry two library hashes")
x <- idt; x$fit_library_hash[1:2] <- NA
ok(grepl("exactly one", err_msg(kd4_check_identity(x))), "identity refused: the default fits carry no library hash")
x <- idt; x$gate_verdict[3L] <- "FAIL"
ok(grepl("verdict PASS", err_msg(kd4_check_identity(x))), "identity refused: an oracle fit whose gate is not PASS")
x <- idt; x$gate_verdict[4L] <- NA
ok(grepl("verdict PASS", err_msg(kd4_check_identity(x))), "identity refused: an oracle fit without an identity gate")
x <- idt; x$gate_reference_library_hash_e2[3L] <- "H-other"
ok(grepl("reference library hash", err_msg(kd4_check_identity(x))), "identity refused: a gate whose reference is not the default fits' hash")
x <- idt; x$fit_library_hash[4L] <- "B-other"
ok(grepl("oracle build hash", err_msg(kd4_check_identity(x))), "identity refused: an oracle fit whose library is not its gate's oracle build")
x <- idt; x$fit_library_hash[4L] <- "B2"; x$gate_oracle_build_sha256[4L] <- "B2"
ok(grepl("oracle builds", err_msg(kd4_check_identity(x))), "identity refused: oracle fits of two oracle builds")
# D3-T F7: acts_level
al <- kd4_acts_level(data.frame(variant = c("default", "B7b", "O-L1", "O-L1+B7b", "O-L4", "O-all", "O-all+B7b"),
                                acts_O_L1 = c(NA, NA, FALSE, FALSE, NA, FALSE, FALSE), acts_O_L2 = NA, acts_O_L3 = c(NA, NA, NA, NA, NA, FALSE, TRUE),
                                acts_O_L4 = c(NA, NA, NA, NA, TRUE, FALSE, FALSE), acts_B7b = c(NA, TRUE, NA, TRUE, NA, NA, TRUE)))
ok(identical(al, c(NA, NA, FALSE, FALSE, TRUE, FALSE, TRUE)), "acts_level (F7): the variant's own level option, not B7b; O-all = any of the four; NA for default and B7b")

cat("== 2. score table from synthetic fit tables (development rows through the split guard) ==\n")
ds <- rbind(make_ds("MG-J2-P4-g", 1, "lit1"), make_ds("MG-J2-P4-g", 2, "lit2"), make_ds("MG-J2-P4-g", 3, "r1"), make_ds("MG-J2-P4-g", 4, "lit4"),
            make_ds("N-flat", 5, "lit1"))
ds$set[ds$rate_id == "r1"] <- "control"
fb <- kn_run2_table_fit_baseline(ds)
d4 <- kn_run2_table_fit_d4(ds, km_group_of)
kn_run2_write_tsv(fb, file.path(tdir, "tasks_run2_fit_baseline.tsv")); kn_run2_write_tsv(d4, file.path(tdir, "tasks_run2_fit_d4.tsv"))
r <- child("kn_d4_make_score_table.R", c("--out", tdir, file.path(tdir, "tasks_run2_fit_baseline.tsv"), file.path(tdir, "tasks_run2_fit_d4.tsv")))
ok(r$status == 0L, sprintf("score table builder: exit 0 (%s)", utils::tail(r$out, 1)))
sc <- kn_split_guard_start(file.path(tdir, "tasks_d4_score.tsv"))
n_karst <- sum(fb$method == "karst") + nrow(d4)
ok(nrow(sc) == n_karst && all(sc$method == "karst") && max(sc$chunk) == nrow(ds),
   sprintf("one row per KARST fit (%d = %d baseline + %d D4), one chunk per data set (%d), no alfak row", nrow(sc), sum(fb$method == "karst"), nrow(d4), nrow(ds)))
ok(all(sc$arm[sc$rate_id == "r1"] == "both") && !any(sc$arm[sc$rate_id != "r1"] == "both") && !any(sc$variant != "default" & sc$rate_id == "lit4") &&
   !any(sc$variant %in% c("O-L1", "O-L1+B7b") & sc$condition_id == "N-flat"),
   "r1 rows are 'both'; lit4 and N-flat get no oracle row the D4 table does not plan")
mf <- utils::read.delim(file.path(tdir, "d4_score_tables_manifest.tsv"), stringsAsFactors = FALSE)
ok(any(mf$role == "output" & basename(mf$file) == "tasks_d4_score.tsv" & mf$sha256 == digest::digest(file = file.path(tdir, "tasks_d4_score.tsv"), algo = "sha256")),
   "the manifest holds the table's sha256 (hpc/d4_submit.sh compares it)")
r <- child("kn_d4_make_score_table.R", c("--out", file.path(tmp_out, "x"), file.path(tdir, "tasks_run2_fit_d4.tsv")))
ok(r$status == 1L && any(grepl("without the default fit", r$out)), "a D4 table without the baseline table is refused (every oracle fit needs its default)")
bad <- d4; bad$arm[bad$rate_id == "lit1"][1L] <- "both"; bad$row_id <- kn_run2_fit_id(bad$dataset_id, bad$method, bad$arm, bad$variant)
kn_run2_write_tsv(bad, file.path(tmp_out, "bad_d4.tsv"))
r <- child("kn_d4_make_score_table.R", c("--out", file.path(tmp_out, "x"), file.path(tdir, "tasks_run2_fit_baseline.tsv"), file.path(tmp_out, "bad_d4.tsv")))
ok(r$status == 1L && any(grepl("exactly at r1", r$out)), "a fit table with arm 'both' at lit1 is refused by the builder (D3 R2)")

cat("== 3. score step: one score per fit, a failed fit, a missing fit, skip, tamper, code hash, sealed row ==\n")
truths <- list()
for (i in seq_len(nrow(ds))) {
  tr <- make_truth(ds[i, ], 100 + i)
  stopifnot(isTRUE(km_check_truth(tr)))
  truths[[ds$dataset_id[i]]] <- tr
  write_rec(list(dataset_id = ds$dataset_id[i], row_id = paste0(ds$dataset_id[i], "__truth"), status = "ok", message = "", truth = tr),
            kd4_truth_file(run2_root, sc[match(ds$dataset_id[i], sc$dataset_id), ]))
}
err_fit <- sc$fit_id[sc$variant == "O-L1" & sc$rate_id == "lit1" & sc$condition_id == "MG-J2-P4-g"]
miss_fit <- sc$fit_id[sc$variant == "O-L3" & sc$rate_id == "lit2"]
nact_fit <- sc$fit_id[sc$variant == "O-L4" & sc$rate_id == "lit1" & sc$condition_id == "MG-J2-P4-g"]
for (i in seq_len(nrow(sc))) {
  if (sc$fit_id[i] == miss_fit) next
  shrink <- if (sc$variant[i] == "default") 0.5 else if (grepl("B7b", sc$variant[i])) 0.8 else 0.9
  f <- make_fit(sc[i, ], truths[[sc$dataset_id[i]]], shrink, 200 + i, status = if (sc$fit_id[i] == err_fit) "error" else "ok",
                acts_level = sc$fit_id[i] != nact_fit)
  write_rec(f, kd4_fit_file(run2_root, sc[i, ]), status = f$status)
}
hash_out <- child("kn_d4_score.R", "--code-hash")
code_hash <- utils::tail(hash_out$out, 1)
ok(hash_out$status == 0L && grepl("^[0-9a-f]{64}$", code_hash), "--code-hash prints one sha256 and reads nothing")
hf <- file.path(study, "R", c("kn_d4_score.R", "kn_d4_score_lib.R", "kn_measures.R", "kn_run2_lib.R", "kn_split_guard.R", "kn_guard.R", "kn_boot_guard.R"))
ok(identical(code_hash, kn_run2_sha_text(vapply(hf, function(f) digest::digest(file = f, algo = "sha256"), ""))),
   "the score code hash covers the score part only (F11: R/kn_d4_table_lib.R is not in it)")
r0 <- sc[sc$variant == "O-L3" & sc$rate_id == "lit1", ][1L, ]; f0 <- make_fit(r0, truths[[r0$dataset_id]], 0.9, 1); f0$beta_given <- 5e-5
ok(grepl("was given the rate", err_msg(kd4_score_fit(f0, list(status = "ok", truth = truths[[r0$dataset_id]]), NULL, r0, "h", c(fit = "a", truth = "b")))),
   "a fit given another rate than planned is a defect (F10)")
st_tab <- file.path(tdir, "tasks_d4_score.tsv")
r <- child("kn_d4_score.R", c("--check", st_tab, "all"))
ok(r$status == 0L && any(r$out == sprintf("n_chunks %d", nrow(ds))) && any(r$out == sprintf("all 1-%d", nrow(ds))), "--check: every chunk of the table")
r <- child("kn_d4_score.R", c("--check", st_tab, "1-99"))
ok(r$status == 1L, "--check: a chunk that is not in the table is refused")
outs <- list()
for (ch in sort(unique(sc$chunk))) outs[[ch]] <- child("kn_d4_score.R", c(st_tab, ch), env = paste0("KN_CODE_HASH=", code_hash))
ok(all(vapply(outs, function(o) o$status, 0L) == 0L), "every chunk: exit 0"); if (!all(vapply(outs, function(o) o$status, 0L) == 0L)) print(utils::tail(outs[[1L]]$out, 8))
sfiles <- vapply(seq_len(nrow(sc)), function(i) kd4_score_file(run2_root, sc[i, ]), "")
ok(sum(file.exists(sfiles)) == nrow(sc) - 1L && !file.exists(sfiles[sc$fit_id == miss_fit]),
   sprintf("one score record per fit (%d), none for the missing fit", sum(file.exists(sfiles))))
ok(all(startsWith(basename(sfiles), sc$dataset_id)) && all(basename(sfiles) == paste0(sc$fit_id, "__score.rds")),
   "every score file name is <fit id>__score.rds and begins with its data set id (rule 5)")
ok(any(grepl("fit record missing", outs[[sc$chunk[sc$fit_id == miss_fit]]]$out)), "the missing fit is reported by its chunk, which goes on")
s_err <- readRDS(sfiles[sc$fit_id == err_fit])
ok(identical(s_err$status, "error") && is.null(s_err$measures) && identical(s_err$fit_message, "nlminb failed (test)\n\tsecond line"),
   "a failed fit gets its score record with status 'error' and no measures (D1 9.3)")
i1 <- which(sc$variant == "O-L1+B7b" & sc$rate_id == "lit2")
s1 <- readRDS(sfiles[i1])
f1 <- readRDS(kd4_fit_file(run2_root, sc[i1, ]))
m1 <- km_fit_measures(truths[[sc$dataset_id[i1]]], f1$prediction); m1$dataset_id <- NULL
ok(isTRUE(all.equal(s1$measures, m1)) && identical(s1$status, "ok") && isTRUE(s1$truth_valid) && identical(s1$score_code_hash, code_hash) &&
   identical(s1$oracle$acts_O_L1, TRUE) && identical(s1$oracle$acts_B7b, TRUE) && s1$oracle$gap_n_gap == 1 && s1$oracle$l4_n_listed == 2 &&
   identical(unname(s1$input_sha256[["fit"]]), digest::digest(file = kd4_fit_file(run2_root, sc[i1, ]), algo = "sha256")),
   "a score record: km_fit_measures() of the fit (called, not re-implemented), status, truth flag, oracle fields, code hash, input sha256")
ok(identical(s1$dataset_id, sc$dataset_id[i1]) && identical(s1$arm, sc$arm[i1]) && identical(s1$variant, "O-L1+B7b") && identical(s1$group, "patchy") &&
   identical(s1$rate_level, "lit2") && identical(as.character(s1$base_id), as.character(sc$base_seed[i1])), "identity fields of D1 9.3 (base_id = base_seed, rate_level = rate_id)")
r <- child("kn_d4_score.R", c(st_tab, 1), env = paste0("KN_CODE_HASH=", code_hash))
ok(r$status == 0L && any(grepl(sprintf("%d existed", sum(sc$chunk == 1L & sc$fit_id != miss_fit)), r$out)), "skip: a second run rescored nothing (records verify)")
r <- child("kn_d4_score.R", c(st_tab, 1), env = "KN_CODE_HASH=0000000000000000000000000000000000000000000000000000000000000000")
ok(r$status == 1L && any(grepl("code hash", r$out)), "a task whose code hash differs from the array's stops")
f_t <- sfiles[sc$chunk == 2L][1L]; saveRDS(list(junk = TRUE), f_t)
r <- child("kn_d4_score.R", c(st_tab, 2), env = paste0("KN_CODE_HASH=", code_hash))
ok(r$status == 1L && any(grepl("does not match", r$out)), "a tampered score record stops its chunk (never kept silently)")
r <- child("kn_d4_score.R", c(st_tab, 2), env = c(paste0("KN_CODE_HASH=", code_hash), "KN_SUPERSEDE=1"))
ok(r$status == 0L && identical(readRDS(f_t)$score_id, sc$row_id[sfiles == f_t]) && length(list.files(dirname(f_t), pattern = "superseded")) >= 1L,
   "KN_SUPERSEDE=1: the tampered record is moved aside and rescored")
# a fit that was refitted after its score (other sha256): the score no longer matches and stops
f_fit <- kd4_fit_file(run2_root, sc[i1, ]); ff <- readRDS(f_fit); ff$seconds <- 99; write_rec(ff, f_fit)
r <- child("kn_d4_score.R", c(st_tab, sc$chunk[i1]), env = paste0("KN_CODE_HASH=", code_hash))
ok(r$status == 1L && any(grepl("input_sha256:fit", r$out)), "a changed fit record stops the chunk (its score's input sha256 differs)")
r <- child("kn_d4_score.R", c(st_tab, sc$chunk[i1]), env = c(paste0("KN_CODE_HASH=", code_hash), "KN_SUPERSEDE=1"))
ok(r$status == 0L, "... and is rescored with KN_SUPERSEDE=1")
# truth missing: exit 3
tf <- kd4_truth_file(run2_root, sc[sc$chunk == 3L, ][1L, ]); invisible(file.rename(paste0(tf, ".run.tsv"), paste0(tf, ".run.tsv.hidden")))
r <- child("kn_d4_score.R", c(st_tab, 3), env = paste0("KN_CODE_HASH=", code_hash))
ok(r$status == 3L, "a missing (not completed) truth record: exit 3 (input missing)")
invisible(file.rename(paste0(tf, ".run.tsv.hidden"), paste0(tf, ".run.tsv")))
# a fit record that is another fit: a defect (exit 1)
i2 <- which(sc$variant == "B7b" & sc$rate_id == "lit1")[1L]
fw <- readRDS(kd4_fit_file(run2_root, sc[i2, ])); fw$variant <- "O-L4"; write_rec(fw, kd4_fit_file(run2_root, sc[i2, ]))
unlink(c(sfiles[i2], paste0(sfiles[i2], ".run.tsv")))
r <- child("kn_d4_score.R", c(st_tab, sc$chunk[i2]), env = paste0("KN_CODE_HASH=", code_hash))
ok(r$status == 1L && any(grepl("not the row's fit", r$out)), "a fit record whose variant is not the row's: a defect, exit 1")
fw$variant <- "B7b"; write_rec(fw, kd4_fit_file(run2_root, sc[i2, ]))
r <- child("kn_d4_score.R", c(st_tab, sc$chunk[i2]), env = paste0("KN_CODE_HASH=", code_hash))
ok(r$status == 0L, "... rescored once the fit record is right")
# sealed rows: a row labelled development that names a sealed id is refused at the start; a row labelled sealed is never read
lk <- .ksg_lookup()
sealed_id <- lk$sealed_ids[1L]
bad <- sc[sc$chunk == 1L, ][1L, ]; bad$dataset_id <- sealed_id; bad$fit_id <- paste0(sealed_id, "__fit__karst__oracle__default"); bad$row_id <- paste0(bad$fit_id, "__score")
bad$chunk <- max(sc$chunk) + 1L; bad$task <- max(sc$task) + 1L
kn_run2_write_tsv(rbind(sc, bad), file.path(tmp_out, "bad_score_dev.tsv"))
r <- child("kn_d4_score.R", c(file.path(tmp_out, "bad_score_dev.tsv"), bad$chunk), env = paste0("KN_CODE_HASH=", code_hash))
ok(r$status == 1L && any(grepl("contradicts the design tables", r$out)), "a score table whose 'development' row names a sealed id is refused at the start (nothing read)")
bad$split <- "sealed"
kn_run2_write_tsv(rbind(sc, bad), file.path(tmp_out, "bad_score_sealed.tsv"))
r <- child("kn_d4_score.R", c(file.path(tmp_out, "bad_score_sealed.tsv"), bad$chunk), env = paste0("KN_CODE_HASH=", code_hash))
ok(r$status == 1L && any(grepl("no development row", r$out)), "a row labelled sealed is not a row of the score step (kn_dev_rows drops it; its chunk is empty)")
ok(grepl("refused", err_msg(readRDS(kd4_score_file(run2_root, bad)))), "the guard refuses a read of the sealed row's score path in this process too")

cat("== 4. table step on the scored synthetic set ==\n")
cells <- unique(data.frame(condition_id = ds$condition_id, design_id = ds$design_id, generator = ds$generator, measure = "fit",
                           rate_set = ifelse(ds$rate_id == "r1", "r1 control", "main"), label = "", stringsAsFactors = FALSE))
cells$label[cells$condition_id == "N-flat" & cells$rate_set == "main"] <- KD4T$cell_label
cells_file <- file.path(tmp_out, "truth_cells.tsv"); kn_run2_write_tsv(cells, cells_file)
r <- child("kn_d4_tables.R", c(st_tab, cells_file, "--label", "e2e_strict"))
ok(r$status == 1L && any(grepl("more than 5%", r$out)) && file.exists(file.path(run2_root, "d4_tables", "e2e_strict", "missing_shares.tsv")) &&
   !file.exists(file.path(run2_root, "d4_tables", "e2e_strict", "stats.tsv")), "F2: a group missing more than 5% of its fits stops the table step (no table)")
r <- child("kn_d4_tables.R", c(st_tab, cells_file, "--label", "e2e", "--allow-missing"))
ok(r$status == 0L, sprintf("table step with --allow-missing: exit 0 (%s)", utils::tail(r$out, 1)))
r <- child("kn_d4_tables.R", c(st_tab, cells_file, "--label", "e2e", "--allow-missing"))
ok(r$status == 1L && any(grepl("never overwritten", r$out)), "F3: an existing output folder is refused")
r <- child("kn_d4_tables.R", c(st_tab, cells_file, "--label", "e2e", "--check-only"))
ok(r$status == 1L && any(grepl("never overwritten", r$out)), "F3: ... also with --check-only")
odir <- file.path(run2_root, "d4_tables", "e2e")
st <- readRDS(file.path(odir, "stats.rds"))
ok(nrow(st) == nrow(sc) - 1L && all(st$method == "karst") && !anyDuplicated(st$fit_id), "statistics table: one row per scored KARST fit")
ok(all(!st$truth_valid[st$condition_id == "N-flat"]) && all(st$truth_valid_object[st$condition_id == "N-flat"]) && all(st$truth_cell_invalid[st$condition_id == "N-flat"]) &&
   all(st$truth_valid[st$condition_id != "N-flat"]), "truth_valid of the statistics table = object flag and not a consequence-4 cell (D3 R1)")
ok(all(is.na(st$r_large_all[st$fit_id == err_fit])) && st$status[st$fit_id == err_fit] == "error", "the failed fit's row has missing measures")
stsv <- utils::read.delim(file.path(odir, "stats.tsv"), stringsAsFactors = FALSE, quote = "")
ok(nrow(stsv) == nrow(st) && ncol(stsv) == ncol(st), "stats.tsv: a message with a tab and a newline does not break the table")
h <- utils::read.delim(file.path(odir, "health.tsv"), stringsAsFactors = FALSE)
hr <- h[h$rate_level == "lit1" & h$arm == "oracle" & h$variant == "O-L1", ]
ok(nrow(hr) == 1L && hr$n_error == 1L && hr$n_planned == 1L && hr$n_records == 1L && hr$n_ok == 0L, "health: the failed fit is counted as a recorded error (by rate level, arm, variant)")
hm <- h[h$rate_level == "lit2" & h$variant == "O-L3", ]
ok(nrow(hm) == 1L && hm$n_missing == 1L && hm$n_records == 0L, "health: the missing fit is counted as missing (5% rule), not as an error")
ok(any(h$arm == "both" & h$rate_level == "r1") && any(h$rate_level == "lit4") && all(h$arm[h$rate_level == "r1"] == "both"),
   "health: lit4 included; 'both' is its own arm at r1")
ok(sum(h$n_truth_invalid[h$rate_level == "lit1"]) > 0L, "health counts fits whose truth is not valid")
chk4 <- readLines(file.path(odir, "checks.txt"))
ok(any(grepl("identity \\(D3-T F1\\): [0-9]+ default fits, one library hash H-base", chk4)) && any(grepl("rate given = rate planned: ([0-9]+) of \\1$", chk4)) &&
   any(grepl("fit unchanged ([0-9]+) of \\1; truth unchanged \\1 of \\1", chk4)) && any(grepl("largest share 1.0000", chk4)),
   "checks.txt: identity hashes, rate given = planned, scores match their inputs (F4), the largest missing share (F2)")
h4 <- h[h$rate_level == "lit1" & h$arm == "oracle" & h$variant == "O-L4", ]
ok(h4$n_level_not_acting == 1L && "median_rebuild_gradient" %in% names(h) && h4$max_rebuild_gradient == 1e-10 && h4$n_grad_above_1e3 == 0L,
   "health: the fit whose own level option did not act (F7); rebuild_gradient summaries and flags (F8)")
ce <- utils::read.delim(file.path(odir, "ceiling.tsv"), stringsAsFactors = FALSE)
ok(nrow(ce) > 0L && !any(ce$rate_set == "lit4") && all(ce$arm[ce$rate_set == "r1"] == "both") && !any(ce$decides),
   "ceiling: never lit4; r1 beside as arm 'both'; no ceiling cell decides")
ev <- utils::read.delim(file.path(odir, "evaluable.tsv"), stringsAsFactors = FALSE)
e1 <- ev[ev$arm == "oracle" & ev$rate_set == "lit1" & ev$group == "patchy" & ev$level == "L1" & ev$comparison == "item1" & ev$measure == "r_large_all", ]
ok(nrow(e1) == 1L && e1$n_error_a == 1L && e1$n_evaluable == 0L, "evaluable pairs: the failed oracle fit leaves its pair as error_a")
e2 <- ev[ev$arm == "oracle" & ev$rate_set == "lit1-3" & ev$group == "flat" & ev$level == "L3" & ev$comparison == "item1" & ev$measure == "r_large_all", ]
ok(nrow(e2) == 1L && e2$n_truth_invalid == 1L, "evaluable pairs: a data set of a labelled cell leaves as truth_invalid")
e4 <- ev[ev$arm == "oracle" & ev$rate_set == "lit1" & ev$group == "patchy" & ev$level == "L4" & ev$comparison == "item1" & ev$measure == "r_large_all", ]
ok(nrow(e4) == 1L && e4$n_evaluable == 1L && e4$n_a_not_acting == 1L, "evaluable pairs: the pair whose O-L4 did not act is counted (F7)")
e3 <- ev[ev$arm == "oracle" & ev$rate_set == "lit2" & ev$group == "patchy" & ev$level == "L3" & ev$comparison == "item1" & ev$measure == "r_large_all", ]
ok(nrow(e3) == 1L && e3$n_missing_a == 1L, "evaluable pairs: the missing oracle fit leaves as missing_a")
lv <- utils::read.delim(file.path(odir, "level_rule_verdict.tsv"), stringsAsFactors = FALSE)
ok(nrow(lv) == 4L && !any(lv$goes_on), "level rule on 2 data sets: every level not evaluable, none goes on")
dl <- utils::read.delim(file.path(odir, "default_levels.tsv"), stringsAsFactors = FALSE)
ok(!nrow(dl) || all(dl$decides == FALSE), "default levels: decide nothing")
# a completed fit without a score: the table step stops and names the chunk
i3 <- which(sc$variant == "O-L4" & sc$rate_id == "lit2")
invisible(file.rename(sfiles[i3], paste0(sfiles[i3], ".hidden"))); invisible(file.rename(paste0(sfiles[i3], ".run.tsv"), paste0(sfiles[i3], ".run.tsv.hidden")))
r <- child("kn_d4_tables.R", c(st_tab, cells_file, "--label", "unscored"))
rc <- utils::read.delim(file.path(run2_root, "d4_tables", "unscored", "rerun_chunks.tsv"), stringsAsFactors = FALSE)
ok(r$status == 1L && any(grepl("without a score", r$out)) && rc$chunks == as.character(sc$chunk[i3]) && !file.exists(file.path(run2_root, "d4_tables", "unscored", "stats.tsv")),
   "a completed fit without a score: no table, the chunk to rerun is listed")
r <- child("kn_d4_tables.R", c(st_tab, cells_file, "--label", "check", "--check-only"))
ok(r$status == 0L && file.exists(file.path(run2_root, "d4_tables", "check", "rerun_chunks.tsv")), "--check-only writes the missing list and the rerun chunks")
invisible(file.rename(paste0(sfiles[i3], ".hidden"), sfiles[i3])); invisible(file.rename(paste0(sfiles[i3], ".run.tsv.hidden"), paste0(sfiles[i3], ".run.tsv")))
# F4: a fit replaced after its score, and a score file changed without its run record: the table step stops
i5 <- which(sc$variant == "O-all" & sc$rate_id == "lit2")
f5 <- kd4_fit_file(run2_root, sc[i5, ]); keep5 <- readRDS(f5); g5 <- keep5; g5$seconds <- 1; write_rec(g5, f5)
r <- child("kn_d4_tables.R", c(st_tab, cells_file, "--label", "f4fit", "--allow-missing"))
ok(r$status == 1L && any(grepl("no longer match", r$out)), "F4: a fit replaced after its score stops the table step")
write_rec(keep5, f5)
r <- child("kn_d4_tables.R", c(st_tab, cells_file, "--label", "f4fit2", "--allow-missing"))
ok(r$status == 0L, "... and passes once the fit is the scored one again")
s6 <- readRDS(sfiles[i5]); s6$score_note <- "edited"; saveRDS(s6, sfiles[i5])
r <- child("kn_d4_tables.R", c(st_tab, cells_file, "--label", "f4score", "--allow-missing"))
ok(r$status == 1L && any(grepl("no longer match", r$out)), "F4: a score file changed without its run record stops the table step")
s6$score_note <- ""; write_rec(s6, sfiles[i5])
# arm "both" outside r1 in the score table: refused by the table step
bt <- sc; bt$arm[bt$rate_id == "lit1"][1L] <- "both"
kn_run2_write_tsv(bt, file.path(tmp_out, "bad_both.tsv"))
r <- child("kn_d4_tables.R", c(file.path(tmp_out, "bad_both.tsv"), cells_file, "--label", "both"))
ok(r$status == 1L && any(grepl("exactly at r1", r$out)), "the table step refuses arm 'both' outside r1 (D3 R2)")
# score records of two codes: refused
s2 <- readRDS(sfiles[1L]); s2$score_code_hash <- "other"; write_rec(s2, sfiles[1L])
r <- child("kn_d4_tables.R", c(st_tab, cells_file, "--label", "mixed", "--allow-missing"))
ok(r$status == 1L && any(grepl("code hashes", r$out)), "score records of two code hashes are refused")

cat("== 5. the level rule on constructed score records (both routes; lit4 and r1 kept out) ==\n")
# Two judged groups (patchy, chr), 12 base landscapes, one data set per base and level lit1..lit3 (36 per group), oracle arm.
# patchy: L1 passes the R-large route; L3 fails item 2 (no gain with B7b on); L4 fails R-large but passes the RMSE route.
# chr: L2 fails; L4's RMSE route fails its crossing item. lit4 and r1 rows with large gains in chr must change no verdict.
set.seed(7)
cdir <- file.path(tmp_out, "constructed"); croot <- file.path(cdir, "run2")
dsc <- do.call(rbind, c(lapply(1:12, function(b) do.call(rbind, lapply(c("lit1", "lit2", "lit3"), function(l) rbind(make_ds("MG-J2-P4-g", 1000 + b, l), make_ds("MD-G0p8-chr-x2", 2000 + b, l))))),
                        lapply(1:12, function(b) rbind(make_ds("MD-G0p8-chr-x2", 2000 + b, "lit4"), make_ds("MD-G0p8-chr-x2", 2000 + b, "r1"),
                                               make_ds("MD-G0p8-chr-x2", 2000 + b, "r1", design = "T2-i2-d2")))))
dsc$set[dsc$rate_id == "r1"] <- "control"
rows <- list()
for (v in c("default", km_variants[-1L])) {
  for (arm in "oracle") {
    d <- dsc
    if (v == "O-L2" || v == "O-L2+B7b") d <- d[km_group_of(d$condition_id) == "chr", , drop = FALSE]
    if (v != "default") d <- d[d$rate_id != "lit4" | grepl("^O-L2", v), , drop = FALSE]     # planted: lit4 oracle rows (never planned by D4)
    rows[[length(rows) + 1L]] <- kn_run2_rows(d, "fit", "test", "karst", arm, v)
  }
}
fits_c <- do.call(rbind, rows); fits_c$fit_table <- "constructed"
tab_c <- kd4_score_table(fits_c)
ctab <- file.path(cdir, "tasks_d4_score.tsv"); kn_run2_write_tsv(tab_c, ctab)
val <- function(row) {
  g <- km_group_of(row$condition_id); b <- row$base_seed; v <- row$variant
  e <- (b %% 5) * 0.01
  rl0 <- 0.30 + e; rb <- 0.40 + e; m0 <- 0.10 + e / 10; mb <- 0.09 + e / 10
  jit <- stats::rnorm(1, 0, 0.01)
  if (row$rate_id %in% c("lit4", "r1")) return(if (v %in% c("default", "B7b")) c(rl0, m0) else c(rl0 + 0.8 + jit, m0 * 0.2))
  if (g == "patchy") switch(v,
    default = c(rl0, m0), B7b = c(rb, mb),
    `O-L1` = c(rl0 + 0.20 + jit, m0), `O-L1+B7b` = c(rb + 0.10 + jit, mb),
    `O-L3` = c(rl0 + 0.20 + jit, m0), `O-L3+B7b` = c(rb + 0.01 + jit / 10, mb),
    `O-L4` = c(rl0 + jit / 10, m0 * (0.90 + jit / 10)), `O-L4+B7b` = c(rb + jit / 10, mb * (0.95 + jit / 10)),
    `O-all` = c(rl0 + 0.3, m0), `O-all+B7b` = c(rb + 0.3, mb), c(rl0, m0))
  else switch(v,
    default = c(rl0, m0), B7b = c(rb, mb),
    `O-L2` = c(rl0 + 0.02 + jit / 10, m0), `O-L2+B7b` = c(rb + 0.02 + jit / 10, mb),
    `O-L4` = c(rl0 + jit / 10, m0 * (0.90 + jit / 10)), `O-L4+B7b` = c(rb + jit / 10, mb * (0.99 + jit / 100)),
    c(rl0 + jit / 10, m0))
}
err_c <- tab_c$fit_id[tab_c$variant == "O-L1" & tab_c$condition_id == "MG-J2-P4-g" & tab_c$rate_id == "lit1"][1L]
miss_c <- tab_c$fit_id[tab_c$variant == "O-L1" & tab_c$condition_id == "MG-J2-P4-g" & tab_c$rate_id == "lit2"][1L]
nact_c <- tab_c$fit_id[tab_c$variant == "O-L4" & tab_c$condition_id == "MG-J2-P4-g" & tab_c$rate_id == "lit1"][1:2]
grad_c <- tab_c$fit_id[tab_c$variant == "O-L3" & tab_c$condition_id == "MG-J2-P4-g" & tab_c$rate_id == "lit3"][1:2]
oracle_c <- function(row) {
  if (row$variant == "default") return(kd4_oracle_fields(NULL))
  opts <- strsplit(sub("^O-all", "O-L1+O-L2+O-L3+O-L4", row$variant), "+", fixed = TRUE)[[1L]]
  kd4_oracle_fields(list(oracle = list(acts = stats::setNames(!(opts != "B7b" & row$fit_id %in% nact_c), opts), `O-L4` = list(n_listed = 1L + row$base_seed %% 2),
                                       major_gap = list(n_major = 2L, n_listed = 2L, n_gap = 1L, median_abs = c(0.01, 0.1, 0.5)[1L + row$base_seed %% 3], max_abs = 1, reference_is_major = TRUE)),
                         rebuild_gradient = if (row$fit_id == grad_c[1L]) 1e-5 else if (row$fit_id == grad_c[2L]) 1e-2 else 1e-10))
}
for (i in seq_len(nrow(tab_c))) {
  row <- tab_c[i, ]
  if (row$fit_id == miss_c) next                                              # neither fit nor score: a missing fit
  ff <- kd4_fit_file(croot, row); tf <- kd4_truth_file(croot, row)
  write_rec(list(fit_id = row$fit_id), ff)                                    # stand-ins: only their run records are read (F4)
  if (!file.exists(tf)) write_rec(list(dataset_id = row$dataset_id), tf)
  v <- val(row); st_i <- if (row$fit_id == err_c) "error" else "ok"
  s <- list(score_id = row$row_id, fit_id = row$fit_id, dataset_id = row$dataset_id, population_id = row$population_id, base_seed = row$base_seed,
            base_id = row$base_seed, condition_id = row$condition_id, group = km_group_of(row$condition_id), set = row$set, rate_id = row$rate_id,
            rate_level = row$rate_id, generator = row$generator, design_id = row$design_id, split = row$split, method = "karst", arm = row$arm,
            variant = row$variant, beta_given = row$beta_fit, status = st_i, not_defined = FALSE, fit_message = "", convergence = 0, seconds = 5,
            peak_memory = 100, memory_tier = "4G", map_status = "ok", prediction_on = "nodes", truth_status = "ok", truth_valid = TRUE,
            patches = if (km_group_of(row$condition_id) == "patchy") c("1", "2+")[1L + row$base_seed %% 2] else "no gate", score_note = "",
            oracle = oracle_c(row), measures = if (st_i == "ok") data.frame(r_large_all = v[[1L]], rmse_d1 = v[[2L]]) else NULL,
            fit_code_hash = "x", fit_record_spec = "x", fit_library_hash = if (row$variant == "default") "H-base" else "B-oracle",
            gate_verdict = if (row$variant == "default") NA else "PASS", gate_reference_library_hash_e2 = if (row$variant == "default") NA else "H-base",
            gate_oracle_build_sha256 = if (row$variant == "default") NA else "B-oracle",
            score_code_hash = "constructed", measures_version = km_rules$version, measures_note = KD4$measures_note,
            input_sha256 = c(fit = digest::digest(file = ff, algo = "sha256"), truth = digest::digest(file = tf, algo = "sha256")))
  write_rec(s, kd4_score_file(croot, row), status = st_i)
}
ccells <- unique(data.frame(condition_id = dsc$condition_id, design_id = dsc$design_id, generator = dsc$generator, measure = "fit",
                            rate_set = ifelse(dsc$rate_id == "r1", "r1 control", "main"), label = "", stringsAsFactors = FALSE))
kn_run2_write_tsv(ccells, file.path(cdir, "truth_cells.tsv"))
r <- child("kn_d4_tables.R", c(ctab, file.path(cdir, "truth_cells.tsv"), "--label", "rule"), env = paste0("KN_RUN2_OUT=", croot))
ok(r$status == 0L, sprintf("table step on constructed records: exit 0 (%s)", utils::tail(r$out, 1)))
rdir <- file.path(croot, "d4_tables", "rule")
vd <- utils::read.delim(file.path(rdir, "level_rule_verdict.tsv"), stringsAsFactors = FALSE, na.strings = "NA", colClasses = "character")
cl <- utils::read.delim(file.path(rdir, "level_rule_cells.tsv"), stringsAsFactors = FALSE)
V <- function(l, k) vd[[k]][vd$level == l]
ok(V("L1", "goes_on") == "TRUE" && V("L1", "rlarge_groups_passed") == "patchy", "L1 goes on by the R-large route in patchy (item 1 >= 0.10 with CI > 0; item 2 >= 0.05)")
ok(V("L2", "goes_on") == "FALSE" && V("L2", "rlarge_groups_passed") == "", "L2 closes: a gain of 0.02 in chr (lit4 and r1 gains of 0.8 change nothing)")
ok(V("L3", "goes_on") == "FALSE", "L3 closes: item 1 passes, item 2 (with B7b on, 0.01 < 0.05) fails")
c3 <- cl[cl$level == "L3" & cl$group == "patchy" & cl$rate_set == "lit1-3", ]
ok(all(c3$status[c3$item == "item1"] == "pass") && all(c3$status[c3$item == "item2"] == "fail"), "L3 patchy: item1 pass, item2 fail")
ok(V("L4", "goes_on") == "TRUE" && V("L4", "rlarge_groups_passed") == "" && V("L4", "rmse_groups_passed") == "patchy",
   "L4 goes on by the RMSE route only, in patchy (g = 0.10 >= g* = 0.05 with CI > 0; crossing 0.05 >= 0.025)")
c4 <- cl[cl$level == "L4" & cl$group == "chr" & cl$rate_set == "lit1-3" & cl$route == "rmse", ]
ok(c4$status[c4$item == "rmse1"] == "pass" && c4$status[c4$item == "rmse2"] == "fail", "L4 chr: RMSE item 1 passes, the V15 crossing (g = 0.01 < 0.025) fails")
cr1 <- cl[cl$level == "L2" & cl$rate_set == "r1" & cl$group == "chr", ]
ok(nrow(cr1) == 2L && all(cr1$status == "pass") && !any(cr1$decides), "r1 cells with large gains are shown beside (pass) and decide nothing")
ok(!any(cl$rate_set == "lit4"), "no level-rule cell at lit4")
ce <- utils::read.delim(file.path(rdir, "ceiling.tsv"), stringsAsFactors = FALSE)
ok(!any(ce$rate_set == "lit4"), "ceiling: the planted lit4 oracle rows enter no gain")
c1 <- ce[ce$arm == "oracle" & ce$rate_set == "lit1-3" & ce$group == "patchy" & ce$level == "L1" & ce$comparison == "item1" & ce$measure == "r_large_all", ]
l1 <- cl[cl$level == "L1" & cl$group == "patchy" & cl$item == "item1" & cl$rate_set == "lit1-3", ]
ok(nrow(c1) == 1L && isTRUE(all.equal(c(c1$median, c1$ci_low, c1$ci_high, c1$n_base), c(l1$median, l1$ci_low, l1$ci_high, l1$n_base))) && c1$in_level_rule,
   "the ceiling cell shared with the level rule gives the same median, interval and base landscapes")
ok(c1$n_error_a == 1L && c1$n_missing_a == 1L && c1$n_pairs_planned == 36L && c1$n_evaluable == 34L, "ceiling cell: 36 planned pairs, 1 error, 1 missing, 34 evaluable")
h <- utils::read.delim(file.path(rdir, "health.tsv"), stringsAsFactors = FALSE)
hh <- h[h$variant == "O-L1" & h$arm == "oracle", ]
ok(sum(hh$n_error) == 1L && sum(hh$n_missing) == 1L && sum(hh$n_planned) == 72L, "health: O-L1 oracle arm, lit1-3: 72 planned (patchy and chr), 1 recorded error, 1 missing")
# lit4 and r1 out of the gains, in process: removing them changes no deciding cell
stc <- readRDS(file.path(rdir, "stats.rds"))
lr_all <- kd4_level_rule(stc, kd4_planned(tab_c))
keep <- !(stc$rate_level %in% c("lit4", "r1")); pk <- !(tab_c$rate_id %in% c("lit4", "r1"))
lr_no <- kd4_level_rule(stc[keep, ], kd4_planned(tab_c[pk, ]))
dc <- function(x) x$cells[x$cells$decides, c("key", "median", "ci_low", "ci_high", "n_base", "status")]
ok(isTRUE(all.equal(dc(lr_all), dc(lr_no), check.attributes = FALSE)) && identical(lr_all$verdict, lr_no$verdict),
   "lit4 and r1 kept out of every gain statistic: without them every deciding cell and the verdict are the same")
ks <- utils::read.delim(file.path(rdir, "ceiling_strata.tsv"), stringsAsFactors = FALSE)
ok(nrow(ks) > 0L && all(c("patches", "generator") %in% ks$stratum) && !any(ks$decides), "strata beside (patches crossed, generator): decide nothing")
chk <- readLines(file.path(rdir, "checks.txt"))
ok(any(grepl("equal in both tables", chk)) && any(grepl("L4 goes on", chk)), "checks.txt records the shared-cell check and the verdict")
mfc <- utils::read.delim(file.path(rdir, "manifest.tsv"), stringsAsFactors = FALSE)
ok(any(mfc$role == "score_code_hash" & mfc$sha256 == "constructed") && sum(mfc$role == "output") >= 10L, "the manifest names the score code hash and every output")

# fix round after D3-T: F7, F8, F2, F3 on the constructed set
c4r <- cl[cl$level == "L4" & cl$group == "patchy" & cl$rate_set == "lit1-3" & cl$item == "rmse1", ]
ok(nrow(c4r) == 1L && c4r$n_a_not_acting == 2L, "level-rule cell: 2 evaluable pairs whose O-L4 did not act are counted (F7)")
cc4 <- ce[ce$arm == "oracle" & ce$rate_set == "lit1-3" & ce$group == "patchy" & ce$level == "L4" & ce$comparison == "item1" & ce$measure == "rmse_d1", ]
ok(nrow(cc4) == 1L && cc4$n_a_not_acting == 2L, "ceiling cell: the same count (F7)")
ok(all(c("l4_listed", "l4_gap") %in% ks$stratum) && all(ks$level[ks$stratum %in% c("l4_listed", "l4_gap")] == "L4") &&
   setequal(unique(ks$stratum_value[ks$stratum == "l4_gap"]), c("<=0.05", "0.05-0.2", ">0.2")) && setequal(unique(ks$stratum_value[ks$stratum == "l4_listed"]), c("1", "2+")),
   "strata of L4 by n_listed (1, 2+) and by the majors' level gap (cuts 0.05, 0.2) (F8)")
h3 <- h[h$rate_level == "lit3" & h$arm == "oracle" & h$variant == "O-L3", ]
ok(nrow(h3) == 1L && h3$n_grad_conv0_above_1e6 == 2L && h3$n_grad_above_1e3 == 1L && h3$max_rebuild_gradient == 1e-2, "health: rebuild_gradient flags (convergence 0 and > 1e-6: 2; > 1e-3: 1) (F8)")
vdm <- utils::read.delim(file.path(rdir, "level_rule_verdict.tsv"), stringsAsFactors = FALSE)
msc <- utils::read.delim(file.path(rdir, "missing_shares.tsv"), stringsAsFactors = FALSE)
ok(all(abs(vdm$largest_missing_share - 1 / 24) < 1e-12) && all(vdm$largest_missing_group == "lit2 oracle O-L1") && msc$n_missing[1L] == 1L,
   "the verdict file names the largest missing share (1 of 24, under 5%: no flag needed) (F2)")
r <- child("kn_d4_tables.R", c(ctab, file.path(cdir, "truth_cells.tsv"), "--label", "rule"), env = paste0("KN_RUN2_OUT=", croot))
ok(r$status == 1L && any(grepl("never overwritten", r$out)), "F3: the finished tables of a label are never overwritten")
cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
if (fails > 0L) quit(status = 1L)
