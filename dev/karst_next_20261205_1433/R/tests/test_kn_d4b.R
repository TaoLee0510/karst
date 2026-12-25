# Tests of D4b-tab (step 1.5 of PLAN_Ver6 11.4): R/kn_d4b_score_lib.R, R/kn_d4b_score.R, R/kn_d4b_make_score_table.R,
# R/kn_d4b_table_lib.R, R/kn_d4b_tables.R, R/kn_d4b_free_check.R, R/kn_d4b_tasks_lib.R, R/kn_d4b_make_tasks.R.
#   Rscript R/tests/test_kn_d4b.R          (from anywhere; a few minutes; one R child process at a time)
# Sections 3 to 7 work on SYNTHETIC truth objects, fit records, score records and gate files written by this test under a
# temporary folder, in the formats of design/RECORD_SPEC.md (3, 4, 11, 13). Ids are made up ("d4btest-..."). Section 2 runs
# the task-table maker on the design tables (development rows through the split guard, as RUN-2's maker does) and compares
# its rows with the stage-2 D4 task table of results_local/run2/tables (through kn_dev_rows). No population, data set, fit or
# score of the study is read. Child processes are the scripts themselves (each installs both guards).
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
tmp_out <- file.path(tempdir(), "d4b_test"); dir.create(tmp_out, recursive = TRUE)
Sys.setenv(KN_STUDY = study, KN_OUT = tmp_out)
source(file.path(study, "R", "kn_boot_guard.R"))                   # kn_guard first
suppressPackageStartupMessages(library(digest))
source(file.path(study, "R", "kn_split_guard.R"))
source(file.path(study, "R", "kn_run2_lib.R"))
source(file.path(study, "R", "kn_measures.R"))
source(file.path(study, "R", "kn_d4_score_lib.R"))
source(file.path(study, "R", "kn_d4_table_lib.R"))
source(file.path(study, "R", "kn_d4b_score_lib.R"))
source(file.path(study, "R", "kn_d4b_table_lib.R"))
source(file.path(study, "R", "kn_d4b_tasks_lib.R"))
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
show <- function(r, n = 6) if (r$status != 0L) cat(paste0("   | ", utils::tail(r$out, n)), sep = "\n")
rd <- function(f) utils::read.delim(f, stringsAsFactors = FALSE, quote = "", na.strings = "NA")
lab <- function(m) apply(m, 1L, paste, collapse = ".")

# ---- synthetic objects (formats of RECORD_SPEC 3, 4, 11, 13) ---------------------------------------------------------------
make_truth <- function(row, seed) {                       # as R/tests/test_kn_d4tab.R: 4 chromosomes, a large step on chr 1
  set.seed(seed)
  g <- as.matrix(expand.grid(1:4, 1:4, 1:4, 1:4)); colnames(g) <- NULL
  near <- g[rowSums(abs(sweep(g, 2L, c(2, 2, 2, 2)))) <= 2L, , drop = FALSE]
  obs <- near[sample.int(nrow(near), 10L), , drop = FALSE]
  d <- apply(g, 1L, function(k) min(rowSums(abs(sweep(obs, 2L, k)))))
  keep <- d <= 2L; K <- g[keep, , drop = FALSE]; d <- d[keep]; n <- nrow(K)
  c0 <- ifelse(d == 0L, sample(1:20, n, TRUE), 0); c1 <- ifelse(d == 0L, sample(0:20, n, TRUE), 0); c1[d == 0L & c0 + c1 == 0] <- 1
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
write_rec <- function(obj, file, status = "ok") {
  kn_run2_atomic_rds(obj, file)
  kn_run2_write_tsv(kn_run2_info(row_id = basename(file), status = status, result_sha256 = digest::digest(file = file, algo = "sha256")), paste0(file, ".run.tsv"))
}
make_ds <- function(cond, base, rate, design = "T2-i1-d1", generator = "abm_karst") {
  pid <- sprintf("d4btest-%s-S%d-%s-%s", gsub("[^A-Za-z0-9]", "", cond), base, rate, generator)
  data.frame(dataset_id = paste0(pid, "__", design), population_id = pid, base_seed = base, condition_id = cond, set = if (rate == "r1") "control" else "main",
             rate_id = rate, generator = generator, design_id = design, split = "development", cutoff_day = 10, n_tp = 2L,
             beta_own = KR2$beta_levels[[rate]], stringsAsFactors = FALSE)
}
gate_entry <- list(verdict = "PASS", reference_library_hash_e2 = "H-base", oracle_build_sha256 = "B-oracle", gate_sha256 = "G-stage2")
l1b_block <- function(acts, n_wide = if (acts) 3L else 0L) list(wide = if (acts) c("1.2.2.2", "3.2.2.2", "3.3.2.2")[seq_len(n_wide)] else character(0),
  theta = 0.01, n_pairs = 40L, n_steps = 30L, n_large = 4L, n_event_steps = 5L, n_odd_steps = if (acts) 2L else 0L, n_odd_two = 0L,
  n_large_unmarked = if (acts) 2L else 4L, n_large_same = 0L, n_wide = n_wide, n_wide_marked = n_wide, n_wide_major = 1L * acts,
  n_wide_observed = if (acts) 2L else 0L, n_wide_up = n_wide, n_wide_down = 0L, n_marked = 6L, n_marked_observed = 4L,
  reference_marked = FALSE, reference_wide = FALSE, mark_kind = "chromosome", mark_expected = "chromosome", wide_sd = 1, acts = acts)
# the extra of an oracle record (RECORD_SPEC 11 / 13); `variant` default gives none (E2's default fit)
make_extra <- function(variant, acts = TRUE, frame = "F-l1b") {
  if (variant == "default") return(list())
  b7b <- grepl("B7b", variant, fixed = TRUE)
  ex <- list(patch_sha256 = "p", build_sha256 = "B-oracle", identity_gate = gate_entry, rebuild_gradient = 1e-10,
             major_gap = NULL, d2_version = "D2 Ver3")
  if (b7b) ex$frame_sha256 <- "F-b7b"
  if (variant %in% c("O-L1b", "O-L1b+B7b")) {
    on <- c(`O-L1` = FALSE, `O-L1b` = TRUE, `O-L2` = FALSE, `O-L3` = FALSE, `O-L4` = FALSE, B7b = b7b)
    ex$oracle <- list(variant = variant, options = on, acts = c(`O-L1b` = acts, if (b7b) c(B7b = TRUE)),
                      domain = list(n_states = 40L, n_major = 2L, reference = "2.2.2.2"), `O-L1b` = l1b_block(acts),
                      major_gap = list(n_major = 2L, n_listed = 2L, n_gap = 1L, median_abs = 0.01, max_abs = 0.02, reference_is_major = TRUE))
    ex$oracle_frame_sha256 <- c(if (acts) c(`O-L1b` = frame), if (b7b) c(B7b = "F-b7b"))
    ex$d2b_version <- "D2b Ver2"; ex$record_spec <- "design/RECORD_SPEC.md Ver1 + sections 10-13 (2026-12-13)"
  } else {
    ex$oracle <- list(variant = variant, options = c(`O-L1` = FALSE, `O-L2` = FALSE, `O-L3` = FALSE, `O-L4` = FALSE, B7b = TRUE), acts = c(B7b = TRUE),
                      domain = list(n_states = 40L), B7b = list(acts = TRUE))
  }
  ex
}
make_fit <- function(row, truth, seed, extra, method_hash = "M-test", pred = NULL, domain = NULL, status = "ok") {
  set.seed(seed)
  nd <- truth$nodes
  if (is.null(pred) && status == "ok") pred <- data.frame(karyotype = nd$karyotype, fitness = 0.3 + 0.6 * nd$rate + stats::rnorm(nrow(nd), 0, 0.001),
                                                          sd = 0.01, stringsAsFactors = FALSE)
  if (is.null(domain)) domain <- nd$karyotype[nd$distance == 0L]
  list(dataset_id = row$dataset_id, population_id = row$population_id, base_seed = row$base_seed, base_id = row$base_seed,
       condition_id = row$condition_id, set = row$set, rate_id = row$rate_id, rate_level = row$rate_id, generator = row$generator,
       design_id = row$design_id, split = row$split, cutoff_day = row$cutoff_day, n_tp = 2L, fit_id = row$fit_id, row_id = row$fit_id,
       method = "karst", variant = row$variant, arm = row$arm, arms_served = if (row$arm == "both") c("default", "oracle") else row$arm,
       plugin = "karst", beta_given = row$beta_fit, status = status, message = if (status == "ok") "" else "nlminb failed (test)",
       convergence = if (status == "ok") 0L else NA_integer_, map = NULL, domain = if (status == "ok") domain else NULL,
       prediction = if (status == "ok") pred else NULL, prediction_on = if (status == "ok") "nodes" else "none",
       map_status = if (status == "ok") "ok" else "none (fit error)", extra = extra, seed = 1L, seconds = 12.5, peak_memory = 210,
       memory_tier = "128G", code_hash = "fit-code-test", runner_hash = "R-test", method_hash = method_hash,
       library_hash = if (row$variant == "default") "H-base" else "B-oracle", record_spec = KR2$record_spec)
}
# gate files in a folder of the test (R/kn_d4b_tables.R reads them through KN_D4B_GATE_D2B / KN_D4B_GATE_D2)
write_gates <- function(dir, d2b_verdict = "PASS", build = "B-oracle", ref = "H-base", stage2_sha = NULL, file_sha = list()) {
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  f2 <- file.path(dir, "gate_d2_identity.txt"); fb <- file.path(dir, "gate_d2b_identity.txt")
  writeLines(c("PASS", paste0("oracle_build_sha256=", build), "base_build_sha256=B-base", paste0("reference_library_hash_e2=", ref)), f2)
  s2 <- if (is.null(stage2_sha)) digest::digest(file = f2, algo = "sha256") else stage2_sha
  fl <- vapply(KD4BT$gate_files, function(f) if (!is.null(file_sha[[f]])) file_sha[[f]] else digest::digest(file = file.path(study, f), algo = "sha256"), "")
  writeLines(c(d2b_verdict, paste0("oracle_build_sha256=", build), "oracle_library_hash_e2=E-oracle", "memory_tier=128G",
               paste0("stage2_gate_sha256=", s2), paste0(sub("[.]R$", "", basename(KD4BT$gate_files)), "_sha256=", fl), "results=test", "time=test"), fb)
  c(KN_D4B_GATE_D2B = fb, KN_D4B_GATE_D2 = f2)
}
genv <- function(g) paste0(names(g), "=", g)

cat("== 1. O-L1b fields with exact names (F5); acts_level; the method files of the O-L1b plug-in ==\n")
ex_b <- make_extra("O-L1b", acts = TRUE)
of2 <- kd4_oracle_fields(ex_b)                                       # stage 2's reader, unchanged
ok(identical(of2$n_wide, 3), "F5 shown: stage 2's kd4_oracle_fields puts O-L1b's n_wide into O-L1's column (partial $ matching)")
ofb <- kd4b_oracle_fields(ex_b)
ok(is.na(ofb$n_wide) && is.na(ofb$n_wide_driver) && is.na(ofb$acts_O_L1) && identical(ofb$acts_O_L1b, TRUE) && ofb$l1b_n_wide == 3 &&
   ofb$l1b_n_wide_marked == 3 && ofb$l1b_n_odd_steps == 2 && ofb$l1b_n_marked == 6 && ofb$l1b_n_wide_observed == 2 && identical(ofb$l1b_reference_wide, FALSE) &&
   identical(ofb$l1b_mark_kind, "chromosome") && identical(ofb$l1b_frame_sha256, "F-l1b") && ofb$n_states == 40,
   "kd4b_oracle_fields: no leak into O-L1's columns; the O-L1b fields of note 3 under their own names; frame hash; n_states")
ok(is.na(kd4b_oracle_fields(make_extra("O-L1b", acts = FALSE))$l1b_frame_sha256) && identical(kd4b_oracle_fields(make_extra("O-L1b", acts = FALSE))$acts_O_L1b, FALSE),
   "a non-acting O-L1b record: acts FALSE, no frame hash")
ex1 <- list(oracle = list(acts = c(`O-L1` = TRUE, B7b = TRUE), `O-L1` = list(n_wide = 7L, n_wide_driver = 2L), `O-L4` = list(n_listed = 2L),
                          major_gap = list(n_major = 3L, n_listed = 3L, n_gap = 2L, median_abs = 0.1, max_abs = 0.3, reference_is_major = TRUE)),
            rebuild_gradient = 2e-10)
ok(identical(kd4b_oracle_fields(ex1)[names(kd4_oracle_fields(ex1))], kd4_oracle_fields(ex1)) && identical(kd4b_oracle_fields(list())[names(kd4_oracle_fields(list()))], kd4_oracle_fields(list())),
   "on a stage-2 record (O-L1+B7b) and a default record the stage-2 columns are identical to kd4_oracle_fields")
ok(is.na(kd4b_oracle_fields(ex1)$acts_O_L1b) && is.na(kd4b_oracle_fields(ex1)$l1b_n_wide), "a stage-2 record has no O-L1b fields")
alb <- kd4b_acts_level(data.frame(variant = c("default", "B7b", "O-L1", "O-L1+B7b", "O-L1b", "O-L1b+B7b", "O-L1b"),
                                  acts_O_L1 = c(NA, NA, TRUE, FALSE, NA, NA, NA), acts_O_L2 = NA, acts_O_L3 = NA, acts_O_L4 = NA, acts_B7b = NA,
                                  acts_O_L1b = c(NA, NA, NA, NA, TRUE, FALSE, NA)))
ok(identical(alb, c(NA, NA, TRUE, FALSE, TRUE, FALSE, FALSE)), "kd4b_acts_level: O-L1b variants by acts[O-L1b]; stage-2 variants as kd4_acts_level")
find_arg <- function(e, name) {
  if (is.call(e)) { nm <- names(e); if (!is.null(nm) && name %in% nm) return(e[[name]]); for (x in as.list(e)) { r <- find_arg(x, name); if (!is.null(r)) return(r) } }
  NULL
}
fun_expr <- function(file, fname) { ex <- parse(file); for (e in ex) if (is.call(e) && identical(as.character(e[[2L]]), fname)) return(e[[3L]]); NULL }
d2_files <- eval(find_arg(fun_expr(file.path(study, "R", "kn_d2_fit.R"), "kn_d2_fit_plugin"), "code_files"))
d2b_files <- eval(find_arg(fun_expr(file.path(study, "R", "kn_d2b_fit.R"), "kn_d2b_fit_plugin"), "code_files"), list(base = list(code_files = d2_files)))
ok(identical(KD4BT$method_files, unique(c("R/kn_d2b_plugins.R", d2b_files))), "KD4BT$method_files = unique(c(plug-in file, kn_d2b_fit_plugin()$code_files)), read from the plug-in's code")
g_now <- write_gates(file.path(tmp_out, "gates_now"))
mh <- kd4b_expected_method_hash(kd4b_parse_gate(readLines(g_now[["KN_D4B_GATE_D2B"]])), study)
rh <- kn_run2_code_hashes(list(code_files = d2b_files), "R/kn_d2b_plugins.R", study)
ok(identical(mh, rh$method), "the expected method hash equals the runner's kn_run2_code_hashes()$method for the O-L1b plug-in (same files, same formula)")

cat("== 2. the task table of step 1.9 (design tables through the split guard) and the pilot of 1.8 ==\n")
td <- file.path(tmp_out, "tasks1"); td2 <- file.path(tmp_out, "tasks2")
r <- child("kn_d4b_make_tasks.R", c("--out", td)); show(r)
ok(r$status == 0L, sprintf("task-table maker: exit 0 (%s)", utils::tail(r$out, 1)))
tt <- kn_split_guard_start(file.path(td, "tasks_d4b_fit_ol1b.tsv"))
ck <- rd(file.path(td, "d4b_tasks_check.tsv"))
ok(nrow(tt) == 4680L && all(ck$status == "PASS") && sum(tt$rate_id != "r1") == 3240L && sum(tt$rate_id == "r1") == 1440L,
   sprintf("4,680 rows (3,240 main, 1,440 r1); every count of note 5 and every row-format check PASS (%d checks)", nrow(ck)))
ok(all(tt$arm == ifelse(tt$rate_id == "r1", "both", "oracle")) && all(tt$kind == "fit") && all(tt$method == "karst") && all(tt$purpose == "D2b") &&
   all(tt$beta_fit == tt$beta_own) && setequal(unique(tt$variant), c("O-L1b", "O-L1b+B7b")) && all(km_group_of(tt$condition_id) %in% c("chr", "ctx", "iso")) &&
   all(endsWith(tt$row_id, ifelse(tt$variant == "O-L1b", "__O-L1b", "__O-L1b_B7b"))), "row format: arm, kind, method, purpose D2b, own rate, ids <data set>__fit__karst__<arm>__O-L1b(_B7b)")
d4s <- kn_dev_rows(utils::read.delim(file.path(study, "results_local", "run2", "tables", "tasks_run2_fit_d4.tsv"), stringsAsFactors = FALSE))
o1 <- d4s[d4s$variant == "O-L1" & d4s$dataset_id %in% tt$dataset_id, , drop = FALSE]
mine <- tt[tt$variant == "O-L1b", , drop = FALSE]
cmpc <- setdiff(names(tt), c("task", "row_id", "purpose", "variant", "seed_key"))
o1 <- o1[match(mine$dataset_id, o1$dataset_id), cmpc]; rownames(o1) <- NULL; m2 <- mine[, cmpc]; rownames(m2) <- NULL
ok(nrow(o1) == 2340L && isTRUE(all.equal(o1, m2, check.attributes = FALSE)) && identical(names(tt), names(d4s)),
   "every O-L1b row equals the stage-2 D4 O-L1 row of its data set in every column but task, id, purpose, variant and seed key; same columns (the runner's format)")
pl <- rd(file.path(td, "d4b_pilot_tasks.tsv")); pc <- rd(file.path(td, "d4b_pilot_cells.tsv"))
ok(nrow(pl) == 96L && all(pl$row_id == tt$row_id[match(pl$task, tt$task)]) && nrow(pc) == 24L && all(pc$n_taken == 2L) &&
   all(table(pl$dataset_id) == 2L) && length(unique(paste(km_group_of(pl$condition_id), pl$rate_id, pl$generator))) == 24L,
   "pilot: 96 fits = both variants of 2 data sets in each of 24 cells (group x rate x generator); rows of the production table")
ok(identical(readLines(file.path(td, "d4b_pilot_list.txt")), kn_run2_compress(pl$task)), "pilot list file = the compressed task numbers")
r2 <- child("kn_d4b_make_tasks.R", c("--out", td2))
same_file <- function(f) identical(digest::digest(file = file.path(td, f), algo = "sha256"), digest::digest(file = file.path(td2, f), algo = "sha256"))
ok(r2$status == 0L && same_file("tasks_d4b_fit_ol1b.tsv") && same_file("d4b_pilot_tasks.tsv"), "a second run gives the same table and the same pilot (seeded from SHA-256 keys)")
mf <- rd(file.path(td, "d4b_tasks_manifest.tsv"))
ok(any(mf$role == "output" & basename(mf$file) == "tasks_d4b_fit_ol1b.tsv" & mf$sha256 == digest::digest(file = file.path(td, "tasks_d4b_fit_ol1b.tsv"), algo = "sha256")),
   "the manifest holds the table's sha256 (hpc/run2_submit.sh --manifest compares it)")
bad <- kd4b_task_check(tt[-1L, ])
ok(any(bad$status == "FAIL") && bad$status[bad$item == "fits"] == "FAIL", "count rule: a table with 4,679 rows FAILS (the maker then writes no table)")
bad2 <- tt; bad2$arm[1L] <- if (bad2$arm[1L] == "both") "oracle" else "both"
ok(any(kd4b_task_check(bad2)$status == "FAIL"), "row-format rule: a wrong arm FAILS")
rm(tt, d4s, o1, mine, m2)

cat("== 3. score step on synthetic records: O-L1b rows scored, own folder, exact fields ==\n")
ds3 <- do.call(rbind, lapply(c("MD-G0p8-chr-x2", "MD-J3P4g-ctx-x1p3", "MD-G0p8-iso-x2"), function(cn) do.call(rbind, lapply(1:2, function(b)
  rbind(make_ds(cn, 10 + b, "lit1"), make_ds(cn, 10 + b, "r1"), make_ds(cn, 10 + b, "lit4"))))))
tdir <- file.path(tmp_out, "run2", "tables"); dir.create(tdir, recursive = TRUE); run2_root <- file.path(tmp_out, "run2")
t_ol1b <- kd4b_task_table(ds3); t_base <- kn_run2_table_fit_baseline(ds3); t_d4 <- kn_run2_table_fit_d4(ds3, km_group_of)
ok(nrow(t_ol1b) == 24L && !any(t_ol1b$rate_id == "lit4"), "kd4b_task_table on synthetic rows: both variants, lit4 left out")
f_ol1b <- file.path(tdir, "tasks_d4b_fit_ol1b.tsv"); kn_run2_write_tsv(t_ol1b, f_ol1b)
kn_run2_write_tsv(t_base, file.path(tdir, "tasks_run2_fit_baseline.tsv")); kn_run2_write_tsv(t_d4, file.path(tdir, "tasks_run2_fit_d4.tsv"))
r <- child("kn_d4b_make_score_table.R", c("--out", tdir, f_ol1b, file.path(tdir, "tasks_run2_fit_baseline.tsv"), file.path(tdir, "tasks_run2_fit_d4.tsv"))); show(r)
ok(r$status == 0L, sprintf("D4b score table: exit 0 (%s)", utils::tail(r$out, 1)))
sc <- kn_split_guard_start(file.path(tdir, "tasks_d4b_score.tsv"))
ok(nrow(sc) == 48L && max(sc$chunk) == 12L && all(table(sc$dataset_id) == 4L) && setequal(sc$variant, c("default", "B7b", "O-L1b", "O-L1b+B7b")) &&
   all(sc$arm[sc$variant == "default"] %in% c("oracle", "both")) && all(sc$purpose == "D4b-tab"),
   "48 rows = 12 data sets x (default of the oracle arm, B7b, O-L1b, O-L1b+B7b); lit4 and the default arm left out; one chunk per data set")
t_d4x <- t_d4[!(t_d4$variant == "B7b" & t_d4$dataset_id == t_ol1b$dataset_id[1L]), ]; kn_run2_write_tsv(t_d4x, file.path(tmp_out, "d4x.tsv"))
r <- child("kn_d4b_make_score_table.R", c("--out", file.path(tmp_out, "x"), f_ol1b, file.path(tdir, "tasks_run2_fit_baseline.tsv"), file.path(tmp_out, "d4x.tsv")))
ok(r$status == 1L && any(grepl("exactly one row of each", r$out)), "a data set without its B7b row is refused (every pair needs its planned partner)")
# fits: partners first (default, B7b); O-L1b acts in chr only; a non-acting O-L1b fit copies its partner's mode
g3 <- write_gates(file.path(tmp_out, "gates3"))
mh3 <- kd4b_expected_method_hash(kd4b_parse_gate(readLines(g3[["KN_D4B_GATE_D2B"]])), study)
truths <- list()
for (d in unique(sc$dataset_id)) {
  row1 <- sc[sc$dataset_id == d, ][1L, ]
  tr <- make_truth(row1, 100 + match(d, unique(sc$dataset_id))); stopifnot(isTRUE(km_check_truth(tr))); truths[[d]] <- tr
  write_rec(list(dataset_id = d, row_id = paste0(d, "__truth"), status = "ok", message = "", truth = tr), kd4_truth_file(run2_root, row1))
}
fits3 <- list()
for (v in c("default", "B7b", "O-L1b", "O-L1b+B7b")) for (i in which(sc$variant == v)) {
  row <- sc[i, ]; acts <- km_group_of(row$condition_id) == "chr"
  pv <- c(`O-L1b` = "default", `O-L1b+B7b` = "B7b")[v]
  partner <- if (!is.na(pv)) fits3[[kn_run2_fit_id_for(row$dataset_id, "karst", "oracle", pv, row$rate_id)]] else NULL
  f <- make_fit(row, truths[[row$dataset_id]], 300 + i, make_extra(v, acts = acts), method_hash = if (v %in% KD4B$variants) mh3 else "M-other",
                pred = if (!is.null(partner) && !acts) partner$prediction else NULL, domain = if (!is.null(partner) && !acts) partner$domain else NULL)
  fits3[[row$fit_id]] <- f
  write_rec(f, kd4_fit_file(run2_root, row), status = f$status)
}
hash_out <- child("kn_d4b_score.R", "--code-hash"); code_hash <- utils::tail(hash_out$out, 1)
hf <- file.path(study, "R", c("kn_d4b_score.R", "kn_d4b_score_lib.R", "kn_d4_score_lib.R", "kn_measures.R", "kn_run2_lib.R", "kn_split_guard.R", "kn_guard.R", "kn_boot_guard.R"))
ok(hash_out$status == 0L && identical(code_hash, kn_run2_sha_text(vapply(hf, function(f) digest::digest(file = f, algo = "sha256"), ""))),
   "--code-hash: the D4b score files and stage 2's score library, measures, runner library and guards")
st_tab <- file.path(tdir, "tasks_d4b_score.tsv")
outs <- lapply(sort(unique(sc$chunk)), function(ch) child("kn_d4b_score.R", c(st_tab, ch), env = paste0("KN_CODE_HASH=", code_hash)))
ok(all(vapply(outs, function(o) o$status, 0L) == 0L), "every chunk scored: exit 0"); if (!all(vapply(outs, function(o) o$status, 0L) == 0L)) show(outs[[1L]], 10)
sfiles <- vapply(seq_len(nrow(sc)), function(i) kd4b_score_file(run2_root, sc[i, ]), "")
ok(all(file.exists(sfiles)) && all(grepl("/scores_d4b/karst/", sfiles)) && !dir.exists(file.path(run2_root, "scores")) &&
   all(basename(sfiles) == paste0(sc$fit_id, "__score.rds")), "one score record per fit under scores_d4b/ (<fit id>__score.rds); stage 2's scores/ untouched")
i1 <- which(sc$variant == "O-L1b" & km_group_of(sc$condition_id) == "chr" & sc$rate_id == "lit1")[1L]
s1 <- readRDS(sfiles[i1]); m1 <- km_fit_measures(truths[[sc$dataset_id[i1]]], fits3[[sc$fit_id[i1]]]$prediction); m1$dataset_id <- NULL
ok(isTRUE(all.equal(s1$measures, m1)) && identical(s1$variant, "O-L1b") && identical(s1$oracle$acts_O_L1b, TRUE) && s1$oracle$l1b_n_wide == 3 &&
   is.na(s1$oracle$n_wide) && is.na(s1$oracle$acts_O_L1) && identical(s1$fit_build_sha256, "B-oracle") && identical(s1$fit_method_hash, mh3) &&
   identical(s1$fit_d2b_version, "D2b Ver2") && identical(s1$d4tab_version, KD4B$version) && identical(s1$score_code_hash, code_hash),
   "an O-L1b score: measures = km_fit_measures(), label O-L1b, O-L1b fields, O-L1 columns NA (no leak), build, method hash, plug-in version")
s0 <- readRDS(sfiles[which(sc$variant == "default")[1L]])
ok(identical(s0$fit_library_hash, "H-base") && is.na(s0$oracle$acts_O_L1b) && s0$oracle$n_options == 0L, "a reused default fit is scored by the same code (no oracle fields)")
rw <- sc[i1, ]; fw <- fits3[[rw$fit_id]]; fw$extra$oracle$options[["O-L1b"]] <- FALSE
ok(grepl("does not set the option O-L1b", err_msg(kd4b_score_fit(fw, list(status = "ok", truth = truths[[rw$dataset_id]]), km_edge_truth(truths[[rw$dataset_id]]), rw, "h", c(fit = "a", truth = "b")))),
   "a record filed as O-L1b that does not set O-L1b is a defect")

cat("== 4. table step end to end on the scored synthetic set (gates, free check, identity, refusals) ==\n")
cells3 <- unique(data.frame(condition_id = ds3$condition_id, design_id = ds3$design_id, generator = ds3$generator, measure = "fit",
                            rate_set = ifelse(ds3$rate_id == "r1", "r1 control", "main"), label = "", stringsAsFactors = FALSE))
cf3 <- file.path(tmp_out, "truth_cells3.tsv"); kn_run2_write_tsv(cells3, cf3)
fc <- function(lbl, extra = character(0)) child("kn_d4b_free_check.R", c(f_ol1b, "--label", lbl, extra))
fcd <- function(lbl) file.path(run2_root, "d4b", "free_check", lbl)
r <- fc("fc1"); ok(r$status == 0L, "the free check over all rows of the O-L1b table: PASS (before the tables, A3)")
tb <- function(lbl, fcl = "fc1", env = genv(g3), extra = character(0)) child("kn_d4b_tables.R", c(st_tab, cf3, "--label", lbl, if (!is.null(fcl)) c("--free-check", fcd(fcl)), extra), env = env)
r <- tb("e2e"); show(r, 10)
ok(r$status == 0L, sprintf("table step on the scored set: exit 0 (%s)", utils::tail(r$out, 1)))
od3 <- file.path(run2_root, "d4b", "tables", "e2e")
c3 <- rd(file.path(od3, "gb1_cells.tsv")); v3 <- rd(file.path(od3, "gb1_verdict.tsv")); chk3 <- readLines(file.path(od3, "checks.txt"))
ok(nrow(c3) == 72L && ncol(c3) == 25L && nrow(v3) == 5L && all(c3$status[c3$rate_set == "lit1-3" & c3$item %in% c("item1", "item2", "item3")] == "not evaluable") &&
   !any(v3$passes), "2 base landscapes: 72 cells, every deciding cell not evaluable, G-B1 does not pass")
ok(any(grepl("identity against the O-L1b gate \\(ruling 1\\): 36 oracle records name build B-oracle; 12 default records", chk3)) &&
   any(grepl("agree in all 12 data sets", chk3)) && any(grepl("test only", chk3)) && any(grepl("free check \\(note 5.2, A3\\): .*: PASS over 24 O-L1b fits \\(16 same, 8 acting", chk3)) &&
   any(grepl("oracle\\$O-L1b\\$acts on all 24 records", chk3)),
   "checks.txt: the records against the gate; the pair agreement; the free check (A3) and the two acts fields (A4); the test gate files named")
st3 <- readRDS(file.path(od3, "stats.rds"))
ok(all(c("acts_O_L1b", "l1b_n_wide", "fit_method_hash", "fit_build_sha256", "n_states") %in% names(st3)) && all(st3$acts_level[st3$variant == "O-L1b"] == (km_group_of(st3$condition_id[st3$variant == "O-L1b"]) == "chr")),
   "statistics table: O-L1b fields and acts_level per row")
ga <- rd(file.path(od3, "gb1_acts.tsv"))
ok(nrow(ga) == 12L && all(ga$share_acting[ga$group == "chr"] == 1) && all(ga$share_acting[ga$group != "chr"] == 0) && !any(ga$decides), "gb1_acts: acting share and widening per variant x group x rate (beside)")
refused <- function(lbl, env, pat, fcl = "fc1") { r <- tb(lbl, fcl, env); r$status == 1L && any(grepl(pat, r$out)) && !file.exists(file.path(run2_root, "d4b", "tables", lbl, "gb1_cells.tsv")) }
ok(refused("nogate", genv(c(KN_D4B_GATE_D2B = file.path(tmp_out, "none.txt"), KN_D4B_GATE_D2 = g3[["KN_D4B_GATE_D2"]])), "no O-L1b identity gate"), "refused: no O-L1b gate file (no table)")
ok(refused("gfail", genv(write_gates(file.path(tmp_out, "g_fail"), d2b_verdict = "FAIL")), "does not read PASS"), "refused: the O-L1b gate reads FAIL")
ok(refused("gs2", genv(write_gates(file.path(tmp_out, "g_s2"), stage2_sha = "0000")), "another stage-2 gate"), "refused: the O-L1b gate names another stage-2 gate")
ok(refused("gbuild", genv(write_gates(file.path(tmp_out, "g_b"), build = "B-other")), "oracle build"), "refused: the gates name another oracle build than the records")
ok(refused("gref", genv(write_gates(file.path(tmp_out, "g_r"), ref = "H-other")), "reference"), "refused: the stage-2 gate names another reference library than the default records")
ok(refused("gfile", genv(write_gates(file.path(tmp_out, "g_f"), file_sha = list(`R/kn_d2b_fit.R` = "0123"))), "method hash"),
   "refused: the O-L1b records' method hash is not the one of the O-L1b files the gate names")
ok(refused("slurm", c(genv(g3), "SLURM_JOB_ID=123"), "refused inside a Slurm job"), "A5: a gate-file override inside a Slurm job is refused")
# A3: the free check is required, over all rows, PASS, on the fits as they are now
r <- tb("nofc", fcl = NULL); ok(r$status == 1L && any(grepl("--free-check DIR is required", r$out)), "A3: refused without --free-check")
r <- fc("fcsub", c("--tasks", kn_run2_compress(t_ol1b$task[1:4])))
ok(r$status == 0L && refused("fcsub", genv(g3), "did not run over all rows", fcl = "fcsub"), "A3: refused on a free check over a subset of the rows (tasks=all needed)")
inon3 <- which(sc$variant == "O-L1b+B7b" & km_group_of(sc$condition_id) == "ctx")[1L]
f3n <- fits3[[sc$fit_id[inon3]]]; f3p <- f3n; f3p$prediction$fitness[3L] <- f3p$prediction$fitness[3L] * (1 + .Machine$double.eps)
write_rec(f3p, kd4_fit_file(run2_root, sc[inon3, ])); r <- fc("fcfail"); write_rec(f3n, kd4_fit_file(run2_root, sc[inon3, ]))
ok(r$status == 1L && refused("fcfail", genv(g3), "free check of note 5.2 reads FAIL", fcl = "fcfail"), "A3: a planted failed free check (one ulp) stops the table step")
ok(isTRUE(kd4b_check_free_check(c("INCOMPLETE", "mismatch=0", "acts_unknown=0", "not_comparable=0", "acts_differ=0", "tasks=all"),
                                data.frame(fit_id = c("a", "b"), class = c("same", "missing"), sha256_a = c("s", NA), partner_fit_id = c("pa", "pb"), sha256_b = c("t", NA)),
                                c("a", "b"), c(a = "s", b = NA, pa = "t", pb = NA), allow_missing = TRUE)$n_missing == 1L) &&
   grepl("without --allow-missing", err_msg(kd4b_check_free_check(c("INCOMPLETE", "mismatch=0", "acts_unknown=0", "not_comparable=0", "acts_differ=0", "tasks=all"),
                                data.frame(fit_id = c("a", "b"), class = c("same", "missing"), sha256_a = c("s", NA), partner_fit_id = c("pa", "pb"), sha256_b = c("t", NA)),
                                c("a", "b"), c(a = "s", b = NA, pa = "t", pb = NA)))) &&
   grepl("not checked, or changed", err_msg(kd4b_check_free_check(c("PASS", "tasks=all"),
                                data.frame(fit_id = c("a", "b"), class = c("same", "missing"), sha256_a = c("s", NA), partner_fit_id = c("pa", "pb"), sha256_b = c("t", NA)),
                                c("a", "b"), c(a = "s", b = "new", pa = "t", pb = NA)))),
   "A3 in process: INCOMPLETE passes only with --allow-missing and no difference; a fit completed after the check is refused")
# a B7b record of another build (a partner of acting fits only, so the free check is not touched); the O-L1b pair whose frames differ
redo <- function(i, f) { write_rec(f, kd4_fit_file(run2_root, sc[i, ])); child("kn_d4b_score.R", c(st_tab, sc$chunk[i]), env = c(paste0("KN_CODE_HASH=", code_hash), "KN_SUPERSEDE=1")) }
ib <- which(sc$variant == "B7b" & km_group_of(sc$condition_id) == "chr")[1L]; fb0 <- fits3[[sc$fit_id[ib]]]; fb1 <- fb0; fb1$extra$build_sha256 <- "B-other"
rr <- redo(ib, fb1)
ok(rr$status == 0L && refused("b7bbuild", genv(g3), "extra\\$build_sha256"), "refused: a reused B7b record of another oracle build")
invisible(redo(ib, fb0))
ip <- which(sc$variant == "O-L1b+B7b" & km_group_of(sc$condition_id) == "chr")[1L]; fp0 <- fits3[[sc$fit_id[ip]]]; fp1 <- fp0
fp1$extra$oracle_frame_sha256[["O-L1b"]] <- "F-other"
invisible(redo(ip, fp1))
ok(refused("changed", genv(g3), "changed since the free check"), "A3: a fit changed after the free check: refused (rerun the free check)")
r <- fc("fc_frame")
ok(r$status == 0L && refused("frame", genv(g3), "differ in acts, n_wide or the O-L1b frame hash", fcl = "fc_frame"), "a defect: O-L1b and O-L1b+B7b of one data set with different O-L1b frames (note 4.2)")
fp2 <- fp0; fp2$extra$oracle$`O-L1b`$acts <- FALSE
invisible(redo(ip, fp2)); r <- fc("fc_acts"); t4 <- rd(file.path(fcd("fc_acts"), "free_check.tsv"))
ok(r$status == 1L && sum(t4$class == "acts differ") == 1L, "A4: an acting record whose oracle$O-L1b$acts reads FALSE: the free check FAILS (acts differ, a defect)")
x4 <- st3; i4 <- which(x4$variant == "O-L1b")[1L]; x4$l1b_acts[i4] <- !x4$l1b_acts[i4]
ok(grepl("acts differ", err_msg(kd4b_check_acts_fields(x4)), fixed = TRUE) && kd4b_check_acts_fields(st3) == 24L,
   "A4: the table step's check stops when the two acts fields of an O-L1b record differ (24 records agree in the scored set)")
invisible(redo(ip, fp0))
r <- tb("e2e", "fc_frame"); ok(r$status == 1L && any(grepl("never overwritten", r$out)), "an existing output folder is refused")
r <- fc("fc_again"); r <- tb("e2e_again", "fc_again")
c3b <- rd(file.path(run2_root, "d4b", "tables", "e2e_again", "gb1_cells.tsv"))
ok(r$status == 0L && isTRUE(all.equal(c3, c3b)), "after the restored records the cells are the same as before (seeded bootstrap)")

cat("== 5. G-B1 cells and verdict on constructed score records: readings A and B ==\n")
# 12 base landscapes x 2 designs x (lit1, lit2, lit3, r1) per group.
# chr: O-L1b acts at lit1 only (gain 0.45, ratio 1.05); non-acting pairs equal the default (gain 0, ratio 1): items 1-3 pass on
#      all pairs (reading A), item3_act fails (reading B). ctx: acting everywhere, gain 0.02: item 1 fails. iso: acting,
#      gain 0.20, crossed 0.10, ratio 0.98: passes both readings. r1 gains of 0.8 are beside only. One O-L1b fit missing (chr
#      lit2), one error (chr lit3).
set.seed(11)
cdir <- file.path(tmp_out, "constructed"); croot <- file.path(cdir, "run2")
conds <- c(chr = "MD-G0p8-chr-x2", ctx = "MD-G0p8-ctx-x2", iso = "MD-G0p8-iso-x2")
dsc <- do.call(rbind, lapply(conds, function(cn) do.call(rbind, lapply(1:12, function(b) do.call(rbind, lapply(c("lit1", "lit2", "lit3", "r1"), function(l)
  rbind(make_ds(cn, 1000 + b, l), make_ds(cn, 1000 + b, l, design = "T2-i2-d2"))))))))
fits_c <- rbind(kd4b_task_table(dsc), kn_run2_rows(dsc, "fit", "E2", "karst", "oracle", "default"), kn_run2_rows(dsc, "fit", "D4", "karst", "oracle", "B7b"))
tab_c <- kd4b_score_table(fits_c)
ctab <- file.path(cdir, "tasks_d4b_score.tsv"); dir.create(cdir, recursive = TRUE); kn_run2_write_tsv(tab_c, ctab)
gc_ <- write_gates(file.path(cdir, "gates")); mhc <- kd4b_expected_method_hash(kd4b_parse_gate(readLines(gc_[["KN_D4B_GATE_D2B"]])), study)
acts_c <- function(row) { g <- km_group_of(row$condition_id); if (g == "chr") row$rate_id == "lit1" else TRUE }
jit <- stats::setNames(stats::rnorm(nrow(tab_c), 0, 0.01), tab_c$fit_id)
val <- function(row) {
  g <- km_group_of(row$condition_id); b <- row$base_seed; v <- row$variant; e <- (b %% 5) * 0.01
  d0 <- c(0.30 + e, 0.10 + e / 10); b0 <- c(0.40 + e, 0.09 + e / 10)
  if (v == "default") return(d0); if (v == "B7b") return(b0)
  base <- if (v == "O-L1b") d0 else b0; j <- jit[[row$fit_id]]
  if (row$rate_id == "r1") return(c(base[1L] + 0.8, base[2L] * 0.5))
  if (!acts_c(row)) return(base)
  gain <- switch(g, chr = if (v == "O-L1b") 0.45 else 0.30, ctx = 0.02, iso = if (v == "O-L1b") 0.20 else 0.10)
  ratio <- switch(g, chr = 1.05, ctx = 0.99, iso = 0.98)
  c(base[1L] + gain + j / 10, base[2L] * ratio)
}
miss_c <- tab_c$fit_id[tab_c$variant == "O-L1b" & km_group_of(tab_c$condition_id) == "chr" & tab_c$rate_id == "lit2"][1L]
err_c <- tab_c$fit_id[tab_c$variant == "O-L1b" & km_group_of(tab_c$condition_id) == "chr" & tab_c$rate_id == "lit3"][2L]
for (i in seq_len(nrow(tab_c))) {
  row <- tab_c[i, ]
  if (row$fit_id == miss_c) next
  ff <- kd4_fit_file(croot, row); tf <- kd4_truth_file(croot, row)
  write_rec(list(fit_id = row$fit_id), ff)
  if (!file.exists(tf)) write_rec(list(dataset_id = row$dataset_id), tf)
  v <- val(row); st_i <- if (row$fit_id == err_c) "error" else "ok"
  ex <- make_extra(row$variant, acts = acts_c(row))
  s <- list(score_id = row$row_id, fit_id = row$fit_id, dataset_id = row$dataset_id, population_id = row$population_id, base_seed = row$base_seed,
            base_id = row$base_seed, condition_id = row$condition_id, group = km_group_of(row$condition_id), set = row$set, rate_id = row$rate_id,
            rate_level = row$rate_id, generator = row$generator, design_id = row$design_id, split = row$split, method = "karst", arm = row$arm,
            variant = row$variant, beta_given = row$beta_fit, status = st_i, not_defined = FALSE, fit_message = "", convergence = 0, seconds = 5,
            peak_memory = 100, memory_tier = "128G", map_status = "ok", prediction_on = "nodes", truth_status = "ok", truth_valid = TRUE,
            patches = "no gate", score_note = "", oracle = kd4b_oracle_fields(ex),
            measures = if (st_i == "ok") data.frame(r_large_all = v[[1L]], rmse_d0 = v[[2L]]) else NULL,
            fit_code_hash = "x", fit_record_spec = "x", fit_library_hash = if (row$variant == "default") "H-base" else "B-oracle",
            gate_verdict = if (row$variant == "default") NA else "PASS", gate_reference_library_hash_e2 = if (row$variant == "default") NA else "H-base",
            gate_oracle_build_sha256 = if (row$variant == "default") NA else "B-oracle",
            fit_build_sha256 = if (row$variant == "default") NA else "B-oracle", fit_patch_sha256 = "p", fit_frame_sha256 = NA,
            fit_method_hash = if (row$variant %in% KD4B$variants) mhc else "M-other", fit_runner_hash = "R", fit_d2b_version = if (row$variant %in% KD4B$variants) "D2b Ver2" else NA,
            fit_extra_record_spec = NA, gate_sha256 = "G-stage2",
            score_code_hash = "constructed", measures_version = km_rules$version, measures_note = KD4$measures_note, d4tab_version = KD4B$version,
            input_sha256 = c(fit = digest::digest(file = ff, algo = "sha256"), truth = digest::digest(file = tf, algo = "sha256")))
  write_rec(s, kd4b_score_file(croot, row), status = st_i)
}
ccells <- unique(data.frame(condition_id = dsc$condition_id, design_id = dsc$design_id, generator = dsc$generator, measure = "fit",
                            rate_set = ifelse(dsc$rate_id == "r1", "r1 control", "main"), label = "", stringsAsFactors = FALSE))
kn_run2_write_tsv(ccells, file.path(cdir, "truth_cells.tsv"))
# a free check over all rows as R/kn_d4b_free_check.R writes it (the stand-in fit files have no content to compare): the
# missing fit is "missing", the verdict INCOMPLETE with no difference, so the table step runs with --allow-missing (A3)
fcc <- file.path(cdir, "fc"); dir.create(fcc)
ol <- tab_c[tab_c$variant %in% KD4B$variants, , drop = FALSE]
pid_c <- kn_run2_fit_id_for(ol$dataset_id, "karst", "oracle", ifelse(ol$variant == "O-L1b", "default", "B7b"), ol$rate_id)
shf <- function(id, rate) { f <- kd4_fit_file(croot, list(method = "karst", rate_id = rate, fit_id = id)); if (file.exists(f)) digest::digest(file = f, algo = "sha256") else NA_character_ }
fct <- data.frame(task = ol$task, fit_id = ol$fit_id, dataset_id = ol$dataset_id, variant = ol$variant, partner_fit_id = pid_c,
                  class = ifelse(ol$fit_id == miss_c, "missing", ifelse(vapply(seq_len(nrow(ol)), function(i) acts_c(ol[i, ]), NA), "acting", "same")),
                  sha256_a = mapply(shf, ol$fit_id, ol$rate_id), sha256_b = mapply(shf, pid_c, ol$rate_id), stringsAsFactors = FALSE)
kn_run2_write_tsv(fct, file.path(fcc, "free_check.tsv"))
writeLines(c("INCOMPLETE", "mismatch=0", "acts_unknown=0", "not_comparable=0", "acts_differ=0", "missing=1", "tasks=all"), file.path(fcc, "free_check_verdict.txt"))
r <- child("kn_d4b_tables.R", c(ctab, file.path(cdir, "truth_cells.tsv"), "--label", "rule_strict", "--free-check", fcc), env = c(paste0("KN_RUN2_OUT=", croot), genv(gc_)))
ok(r$status == 1L && any(grepl("reads INCOMPLETE without --allow-missing", r$out)), "A3: a free check that reads INCOMPLETE refuses the tables without --allow-missing")
r <- child("kn_d4b_tables.R", c(ctab, file.path(cdir, "truth_cells.tsv"), "--label", "rule", "--free-check", fcc, "--allow-missing"), env = c(paste0("KN_RUN2_OUT=", croot), genv(gc_))); show(r, 10)
ok(r$status == 0L, sprintf("table step on constructed records: exit 0 (%s)", utils::tail(r$out, 1)))
rdir <- file.path(croot, "d4b", "tables", "rule")
cl <- rd(file.path(rdir, "gb1_cells.tsv")); vd <- rd(file.path(rdir, "gb1_verdict.tsv")); clB <- rd(file.path(rdir, "gb1_cells_B.tsv")); clA <- rd(file.path(rdir, "gb1_cells_A.tsv"))
want_cols <- c("level", "group", "route", "item", "rate_set", "variant_a", "variant_b", "value", "judged_group", "decides", "key", "n_datasets", "n_base",
               "median", "ci_low", "ci_high", "few", "n_pairs_planned", "n_not_evaluable", "n_error", "n_missing", "threshold", "needs_interval_above_0",
               "status", "n_a_not_acting")
ok(nrow(cl) == 72L && identical(names(cl), want_cols), "gb1_cells.tsv: exactly 72 rows and the 25 columns of note 4.4")
ok(sum(cl$group == "patchy") == 3L && all(cl$status[cl$group == "patchy"] == "not evaluable") && all(cl$n_pairs_planned[cl$group == "patchy"] == 0L) &&
   sum(grepl("_act$", cl$item)) == 9L && all(cl$rate_set[grepl("_act$", cl$item)] == "lit1-3") && sum(cl$item == "item3x") == 15L,
   "rows: patchy x 3 (counts 0, not evaluable); chr/ctx/iso x item1-3, item3x x 5 rate sets; 9 acting-only rows")
dec <- clA[clA$decides, ]
ok(nrow(dec) == 12L && all(dec$rate_set == "lit1-3") && setequal(unique(dec$item), c("item1", "item2", "item3")) && sum(clB$decides) == 15L &&
   all(clB$item[clB$decides & !clA$decides] == "item3_act") && identical(cl$decides, clB$decides) && identical(cl[, names(cl) != "decides"], clA[, names(clA) != "decides"]),
   "decides: 12 cells under reading A (gb1_cells_A.tsv); 15 under reading B (plus item3_act), which is gb1_cells.tsv (B in force)")
ok(all(cl$threshold[cl$item %in% c("item1", "item1_act")] == 0.1) && all(cl$threshold[cl$item %in% c("item2", "item2_act")] == 0.05) &&
   all(cl$threshold[cl$route == "rmse0"] == 1.02) && all(cl$needs_interval_above_0 == (cl$item %in% c("item1", "item1_act"))) &&
   all(cl$value[cl$route == "rmse0"] == "rmse_d0_ratio") && all(grepl("^d1\\|level_rule\\|L1b\\|", cl$key)) &&
   "d1|level_rule|L1b|chr|rmse0|item3_act|lit1-3" %in% cl$key, "thresholds, interval rule, value names and bootstrap keys of note 4.2-4.4")
C <- function(g, it, s = "lit1-3") cl[cl$group == g & cl$item == it & cl$rate_set == s, ]
# the item-3 value computed here independently: per data set rho, mean per base landscape, median over base landscapes
rv <- do.call(rbind, lapply(seq_len(nrow(tab_c)), function(i) { r <- tab_c[i, ]; data.frame(fit_id = r$fit_id, dataset_id = r$dataset_id, base = r$base_seed,
          g = km_group_of(r$condition_id), rate = r$rate_id, variant = r$variant, rmse = val(r)[2L], rl = val(r)[1L], acts = acts_c(r), stringsAsFactors = FALSE) }))
rv <- rv[!(rv$fit_id %in% c(miss_c, err_c)), ]
exp_med <- function(g, va, vb, what, acting_only = FALSE, ratio = TRUE) {
  a <- rv[rv$g == g & rv$variant == va & rv$rate != "r1", ]; b <- rv[rv$g == g & rv$variant == vb & rv$rate != "r1", ]
  if (acting_only) a <- a[a$acts, ]
  m <- merge(a, b, by = "dataset_id"); x <- if (ratio) m[[paste0(what, ".x")]] / m[[paste0(what, ".y")]] else m[[paste0(what, ".x")]] - m[[paste0(what, ".y")]]
  stats::median(tapply(x, m$base.x, mean))
}
ok(abs(C("chr", "item3")$median - exp_med("chr", "O-L1b", "default", "rmse")) < 1e-12 && C("chr", "item3")$status == "pass" &&
   abs(C("chr", "item3_act")$median - 1.05) < 1e-12 && C("chr", "item3_act")$status == "fail",
   sprintf("chr item 3: median ratio %.4f (computed here the same) passes; on acting pairs only %.4f fails (F2)", C("chr", "item3")$median, C("chr", "item3_act")$median))
ok(abs(C("chr", "item1")$median - exp_med("chr", "O-L1b", "default", "rl", ratio = FALSE)) < 1e-12 && C("chr", "item1")$status == "pass" && C("chr", "item1")$ci_low > 0 &&
   C("chr", "item2")$status == "pass" && C("chr", "item1_act")$status == "pass", "chr items 1 and 2 pass (median gain >= 0.10 with CI > 0; crossed >= 0.05)")
ok(C("chr", "item1")$n_pairs_planned == 72L && C("chr", "item1")$n_missing == 1L && C("chr", "item1")$n_error == 1L && C("chr", "item1")$n_a_not_acting == 46L &&
   C("chr", "item1_act")$n_pairs_planned == 24L && C("chr", "item1_act")$n_a_not_acting == 0L && C("chr", "item1_act")$n_datasets == 24L,
   "chr counts: 72 planned, 1 missing, 1 error, 46 evaluable non-acting pairs; the acting-only cell plans the 24 acting pairs, n_a_not_acting 0")
ok(C("ctx", "item1")$status == "fail" && C("iso", "item1")$status == "pass" && C("iso", "item2")$status == "pass" && C("iso", "item3")$status == "pass" &&
   C("iso", "item3_act")$status == "pass" && !C("chr", "item1", "lit1")$decides && C("chr", "item1", "lit1")$n_base == 12L &&
   C("chr", "item1", "r1")$median > 0.7 && !C("chr", "item1", "r1")$decides, "ctx fails item 1; iso passes all; single levels and r1 beside, not deciding")
V <- function(g, k) vd[[k]][vd$group == g]
ok(nrow(vd) == 5L && identical(vd$group, c("patchy", "chr", "ctx", "iso", "any")) && identical(vd$mark[1:4], c("none", "chromosome", "context", "isolated")),
   "gb1_verdict.tsv: patchy, chr, ctx, iso, any; marks from the group")
ok(V("chr", "passes_A") == TRUE && V("chr", "passes_B") == FALSE && V("ctx", "passes_A") == FALSE && V("iso", "passes_A") == TRUE && V("iso", "passes_B") == TRUE &&
   V("patchy", "passes_A") == FALSE && V("patchy", "item1_status") == "not evaluable",
   "per group: chr passes reading A only, iso both, ctx none, patchy not evaluable")
ok(V("any", "passes_A") == TRUE && V("any", "passes_B") == TRUE && V("any", "groups_passed_A") == "chr;iso" && V("any", "groups_passed_B") == "iso" &&
   all(vd$reading == "B") && identical(vd$passes, vd$passes_B) && V("chr", "passes") == FALSE && V("any", "passes") == TRUE &&
   V("any", "n_groups_not_evaluable") == 1L && abs(V("any", "largest_missing_share") - 1 / 72) < 1e-12,
   "any: G-B1 passes under A (chr, iso) and B (iso); reading B in force (chr does not pass); 1 group not evaluable; largest missing share 1/72")
ok(abs(V("chr", "share_not_acting") - 46 / 70) < 1e-12 && V("chr", "n_base_min") == 12 && V("chr", "n_datasets_min") == 70 && V("chr", "item3_act_status") == "fail" &&
   V("chr", "n_datasets_act_min") == 24, "share not acting (46 of 70 evaluable), smallest numbers, acting-only status")
stc <- readRDS(file.path(rdir, "stats.rds")); plc <- kd4_planned(tab_c)
ok(identical(KD4BT$reading, "B"), "A1: reading B is in force (KD4BT$reading; Tao 2026-12-13 21:2x)")
cA <- kd4b_gb1_cells(stc, plc, "A"); vA <- kd4b_gb1_verdict(cA, "A")
ok(identical(vA$passes, vA$passes_A) && vA$passes[vA$group == "chr"] == TRUE && vA$passes[vA$group == "any"] == TRUE && all(vA$reading == "A") &&
   sum(cA$decides) == 12L, "reading A as the parameter: chr passes, 12 deciding cells (shown beside)")
# A1, the scenario of the audit: a group that passes reading A but whose item3_act is not evaluable does not pass reading B
s1 <- stc; s1$acts_level <- NULL
ia <- which(s1$variant %in% KD4B$variants & km_group_of(s1$condition_id) == "chr" & s1$acts_O_L1b %in% TRUE)
s1$acts_O_L1b[ia[-(1:4)]] <- FALSE; s1$l1b_acts[ia[-(1:4)]] <- FALSE
cs1 <- kd4b_gb1_cells(s1, plc, "B"); vs1 <- kd4b_gb1_verdict(cs1, "B")
ok(cs1$status[cs1$group == "chr" & cs1$item == "item3_act"] == "not evaluable" && vs1$passes_A[vs1$group == "chr"] == TRUE &&
   vs1$passes_B[vs1$group == "chr"] == FALSE && vs1$passes[vs1$group == "chr"] == FALSE,
   "A1: chr passes reading A, its item3_act is not evaluable (4 acting data sets): chr does not pass (reading B)")
ok(grepl("reading of G-B1", err_msg(kd4b_gb1_cells(stc, plc, "C"))), "a reading other than A or B is refused")
chk <- readLines(file.path(rdir, "checks.txt"))
ok(any(grepl("check beside item 3 .*at most [0-9.e-]+ over [0-9]+ cells", chk)) && any(grepl("G-B1 \\(reading in force B\\): PASSES; groups passing reading A: chr;iso; reading B: iso", chk)),
   "checks.txt: 1 - median(g) = median(ratio) checked on every item-3 cell with a median; the verdict line")
cei <- rd(file.path(rdir, "gb1_ceiling.tsv"))
ok(nrow(cei) > 0L && !any(cei$decides) && all(cei$level == "L1b") && any(grepl("gb1_ceiling: .* with the same median", chk)) && !any(cei$rate_set == "lit4"),
   "gb1_ceiling: every measure beside, no cell decides, its R-large cells equal the G-B1 cells (median, counts)")
# a planted O-L1b record outside chr/ctx/iso is a defect
x <- stc[stc$variant == "O-L1b", ][1L, ]; x$condition_id <- "MG-J2-P4-g"; x$dataset_id <- "d4btest-x"
ok(grepl("outside chr, ctx, iso", err_msg(kd4b_gb1_cells(rbind(stc, x), plc))), "an O-L1b record in patchy is a defect (O-L1b is not defined there)")

cat("== 6. stage-2 L1-L4 rows unchanged when O-L1b records are added (D1b-R ruling 4) ==\n")
# stage 2's own table step (R/kn_d4_tables.R) on constructed stage-2 records, without and with O-L1b records of the same data sets
set.seed(23)
sdir <- file.path(tmp_out, "stage2"); sroot <- file.path(sdir, "run2"); dir.create(sdir, recursive = TRUE)
ds2 <- do.call(rbind, lapply(1:12, function(b) do.call(rbind, lapply(c("lit1", "lit2", "lit3"), function(l) rbind(make_ds("MG-J2-P4-g", 3000 + b, l), make_ds("MD-G0p8-chr-x2", 4000 + b, l))))))
ds2 <- rbind(ds2, do.call(rbind, lapply(1:12, function(b) make_ds("MD-G0p8-chr-x2", 4000 + b, "r1"))))
rows2 <- list()
for (v in km_variants) {
  d <- if (grepl("^O-L2", v)) ds2[km_group_of(ds2$condition_id) == "chr", ] else ds2
  rows2[[length(rows2) + 1L]] <- kn_run2_rows(d, "fit", "test", "karst", "oracle", v)
}
f0 <- do.call(rbind, rows2)
f1 <- rbind(f0, kd4b_task_table(ds2))                                   # O-L1b in chr only (kd4b_task_table keeps chr/ctx/iso)
T0 <- kd4_score_table(f0); T1 <- kd4_score_table(f1)
ok(nrow(T1) - nrow(T0) == 2L * sum(km_group_of(ds2$condition_id) == "chr"), sprintf("the second score table adds %d O-L1b rows (chr)", nrow(T1) - nrow(T0)))
v2 <- function(row) {
  b <- row$base_seed; e <- (b %% 5) * 0.01; v <- row$variant; j <- stats::rnorm(1, 0, 0.01)
  base <- if (grepl("B7b", v)) c(0.40 + e, 0.09 + e / 10) else c(0.30 + e, 0.10 + e / 10)
  if (v %in% c("default", "B7b")) return(base)
  gain <- if (grepl("^O-L1b", v)) 0.6 else if (grepl("^O-L1", v)) 0.2 else if (grepl("^O-all", v)) 0.3 else 0.03
  c(base[1L] + gain + j, base[2L] * (0.95 + j))
}
for (i in seq_len(nrow(T1))) {
  row <- T1[i, ]; ff <- kd4_fit_file(sroot, row); tf <- kd4_truth_file(sroot, row)
  write_rec(list(fit_id = row$fit_id), ff); if (!file.exists(tf)) write_rec(list(dataset_id = row$dataset_id), tf)
  vv <- v2(row); ex <- make_extra(if (row$variant %in% KD4B$variants) row$variant else "default", acts = TRUE)
  orc <- if (row$variant %in% KD4B$variants) kd4b_oracle_fields(ex) else if (row$variant == "default") kd4_oracle_fields(NULL) else {
    opts <- strsplit(sub("^O-all", "O-L1+O-L2+O-L3+O-L4", row$variant), "+", fixed = TRUE)[[1L]]
    kd4_oracle_fields(list(oracle = list(acts = stats::setNames(rep(TRUE, length(opts)), opts), `O-L1` = list(n_wide = 4L, n_wide_driver = 1L)), rebuild_gradient = 1e-10)) }
  s <- list(score_id = row$row_id, fit_id = row$fit_id, dataset_id = row$dataset_id, population_id = row$population_id, base_seed = row$base_seed,
            base_id = row$base_seed, condition_id = row$condition_id, group = km_group_of(row$condition_id), set = row$set, rate_id = row$rate_id,
            rate_level = row$rate_id, generator = row$generator, design_id = row$design_id, split = row$split, method = "karst", arm = row$arm,
            variant = row$variant, beta_given = row$beta_fit, status = "ok", not_defined = FALSE, fit_message = "", convergence = 0, seconds = 5,
            peak_memory = 100, memory_tier = "4G", map_status = "ok", prediction_on = "nodes", truth_status = "ok", truth_valid = TRUE,
            patches = "no gate", score_note = "", oracle = orc, measures = data.frame(r_large_all = vv[[1L]], rmse_d1 = vv[[2L]]),
            fit_code_hash = "x", fit_record_spec = "x", fit_library_hash = if (row$variant == "default") "H-base" else "B-oracle",
            gate_verdict = if (row$variant == "default") NA else "PASS", gate_reference_library_hash_e2 = if (row$variant == "default") NA else "H-base",
            gate_oracle_build_sha256 = if (row$variant == "default") NA else "B-oracle", score_code_hash = "constructed2",
            measures_version = km_rules$version, measures_note = KD4$measures_note,
            input_sha256 = c(fit = digest::digest(file = ff, algo = "sha256"), truth = digest::digest(file = tf, algo = "sha256")))
  write_rec(s, kd4_score_file(sroot, row))
}
kn_run2_write_tsv(T0, file.path(sdir, "T0.tsv")); kn_run2_write_tsv(T1, file.path(sdir, "T1.tsv"))
sc2 <- unique(data.frame(condition_id = ds2$condition_id, design_id = ds2$design_id, generator = ds2$generator, measure = "fit",
                         rate_set = ifelse(ds2$rate_id == "r1", "r1 control", "main"), label = "", stringsAsFactors = FALSE))
kn_run2_write_tsv(sc2, file.path(sdir, "truth_cells.tsv"))
ra <- child("kn_d4_tables.R", c(file.path(sdir, "T0.tsv"), file.path(sdir, "truth_cells.tsv"), "--label", "without"), env = paste0("KN_RUN2_OUT=", sroot)); show(ra)
rb <- child("kn_d4_tables.R", c(file.path(sdir, "T1.tsv"), file.path(sdir, "truth_cells.tsv"), "--label", "with"), env = paste0("KN_RUN2_OUT=", sroot)); show(rb)
ok(ra$status == 0L && rb$status == 0L, "stage 2's table step runs on both inputs (exit 0)")
A <- function(lbl, f) rd(file.path(sroot, "d4_tables", lbl, f))
la <- A("without", "level_rule_cells.tsv"); lb <- A("with", "level_rule_cells.tsv")
ok(nrow(la) > 0L && identical(la, lb) && all(c("L1", "L2", "L3", "L4") %in% la$level) && any(la$status == "pass"),
   sprintf("level_rule_cells.tsv (L1-L4, %d rows, some passing) identical with O-L1b records added", nrow(la)))
va <- A("without", "level_rule_verdict.tsv"); vb <- A("with", "level_rule_verdict.tsv")
keep <- setdiff(names(va), c("largest_missing_share", "largest_missing_group"))
ok(identical(va[, keep], vb[, keep]), "level_rule_verdict.tsv identical (the missing-share columns aside: the planned set grows)")
ok(identical(A("without", "ceiling.tsv"), A("with", "ceiling.tsv")) && identical(A("without", "evaluable.tsv"), A("with", "evaluable.tsv")),
   "ceiling.tsv and evaluable.tsv of stage 2 identical: no stage-2 comparison picks up an O-L1b row")
la2 <- kd4_level_rule(readRDS(file.path(sroot, "d4_tables", "with", "stats.rds")), kd4_planned(T1))
lb2 <- kd4_level_rule(readRDS(file.path(sroot, "d4_tables", "without", "stats.rds")), kd4_planned(T0))
ok(identical(la2$cells, lb2$cells) && identical(la2$verdict, lb2$verdict), "in process: km_level_rule gives the same cells and verdict with and without O-L1b rows")

cat("== 7. the free identity check of note 5.2 (fit records of section 3) ==\n")
fc <- function(lbl, extra = character(0)) child("kn_d4b_free_check.R", c(f_ol1b, "--label", lbl, extra))
r <- fc("pass"); show(r)
fcd <- function(lbl) file.path(run2_root, "d4b", "free_check", lbl)
t7 <- rd(file.path(fcd("pass"), "free_check.tsv"))
ok(r$status == 0L && readLines(file.path(fcd("pass"), "free_check_verdict.txt"))[1L] == "PASS" && sum(t7$class == "same") == 16L && sum(t7$class == "acting") == 8L &&
   all(t7$partner_fit_id[t7$variant == "O-L1b"] == sub("__O-L1b$", "__default", t7$fit_id[t7$variant == "O-L1b"])),
   "PASS: 16 non-acting fits equal their reused fit (default / B7b), 8 acting fits not compared; partners by id")
inon <- which(sc$variant == "O-L1b+B7b" & km_group_of(sc$condition_id) == "ctx")[1L]
f0n <- fits3[[sc$fit_id[inon]]]; fpl <- f0n; k <- 3L
fpl$prediction$fitness[k] <- fpl$prediction$fitness[k] * (1 + .Machine$double.eps)
ok(!identical(fpl$prediction$fitness[k], f0n$prediction$fitness[k]), "(planted: one ulp in one node's fitness of a non-acting O-L1b+B7b fit)")
write_rec(fpl, kd4_fit_file(run2_root, sc[inon, ]))
r <- fc("ulp"); t7 <- rd(file.path(fcd("ulp"), "free_check.tsv"))
ok(r$status == 1L && readLines(file.path(fcd("ulp"), "free_check_verdict.txt"))[1L] == "FAIL" && sum(t7$class == "MISMATCH") == 1L &&
   t7$differs[t7$class == "MISMATCH"] == "prediction$fitness" && any(grepl("BIT IDENTITY STOP", r$out)), "a planted one-ulp difference: FAIL, MISMATCH prediction$fitness, the bit-identity stop")
fpl <- f0n; fpl$prediction$fitness[k] <- NA_real_; write_rec(fpl, kd4_fit_file(run2_root, sc[inon, ]))
r <- fc("na"); ok(r$status == 1L, "a planted NA (NA pattern differs): FAIL")
fpl <- f0n; fpl$domain <- rev(fpl$domain); write_rec(fpl, kd4_fit_file(run2_root, sc[inon, ]))
r <- fc("dom"); t7 <- rd(file.path(fcd("dom"), "free_check.tsv")); ok(r$status == 1L && any(t7$differs == "domain"), "a planted domain order: FAIL (domain)")
fpl <- f0n; fpl$extra$oracle$acts <- c(B7b = TRUE); write_rec(fpl, kd4_fit_file(run2_root, sc[inon, ]))
r <- fc("unk"); t7 <- rd(file.path(fcd("unk"), "free_check.tsv")); ok(r$status == 1L && sum(t7$class == "acts unknown") == 1L, "a record without acts[O-L1b]: FAIL (acts unknown, a defect)")
write_rec(f0n, kd4_fit_file(run2_root, sc[inon, ]))
ipart <- which(sc$variant == "default" & km_group_of(sc$condition_id) == "iso")[1L]; pf <- paste0(kd4_fit_file(run2_root, sc[ipart, ]), ".run.tsv")
invisible(file.rename(pf, paste0(pf, ".hidden")))
r <- fc("inc"); ok(r$status == 2L && readLines(file.path(fcd("inc"), "free_check_verdict.txt"))[1L] == "INCOMPLETE", "a partner record not completed: INCOMPLETE (exit 2), not a pass")
invisible(file.rename(paste0(pf, ".hidden"), pf))
tsel <- t_ol1b$task[t_ol1b$dataset_id %in% sc$dataset_id[inon]]
r <- fc("sub", c("--tasks", kn_run2_compress(tsel))); t7 <- rd(file.path(fcd("sub"), "free_check.tsv"))
ok(r$status == 0L && nrow(t7) == length(tsel), "--tasks: only the listed rows (the pilot's list) are checked")
r <- fc("pass"); ok(r$status == 1L && any(grepl("never overwritten", r$out)), "an existing output folder is refused")
r <- fc("bad", c("--tasks", "99999")); ok(r$status == 1L && any(grepl("not development rows", r$out)), "a task that is not a row of the table is refused")

cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
if (fails > 0L) quit(status = 1L)
