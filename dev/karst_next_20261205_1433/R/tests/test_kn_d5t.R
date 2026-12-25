# Tests of D5-tab (step 2.6a of PLAN_Ver6 11.4): R/kn_d5t_tie_lib.R, R/kn_d5_make_tables_Ver2.R, R/kn_d5t_score_lib.R,
# R/kn_d5t_make_score_table.R, R/kn_d5t_score.R, R/kn_d5t_check.R, R/kn_d5t_table_lib.R, R/kn_d5t_tables.R.
#   Rscript R/tests/test_kn_d5t.R          (from anywhere; several minutes; one R child process at a time)
# Every record here is CONSTRUCTED: truth objects, fit records (formats of design/RECORD_SPEC.md 3, 4, 11, 14), score records,
# the L2 gate, the frozen calibration, a ledger and the tie, the modes analysis and the truth cells, written under a temporary
# folder (KN_OUT) and a temporary root (KN_D5T_ROOT, KN_D5_DESIGN_ROOT). Ids are made up ("d5ttest-..."). Section 2 runs the
# Ver2 table maker on the design tables (development rows through the split guard, as D6's tests do). No population, data
# set, fit or score of the study is read. Child processes are the scripts themselves (each installs both guards).
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
tmp_out <- file.path(tempdir(), "d5t_test"); dir.create(tmp_out, recursive = TRUE)
root <- file.path(tmp_out, "root"); dir.create(file.path(root, "design"), recursive = TRUE); dir.create(file.path(root, "log")); dir.create(file.path(root, "isolation"))
Sys.setenv(KN_STUDY = study, KN_OUT = tmp_out, KN_D5T_ROOT = root)
source(file.path(study, "R", "kn_boot_guard.R"))                   # kn_guard first
suppressPackageStartupMessages(library(digest))
source(file.path(study, "R", "kn_split_guard.R"))
source(file.path(study, "R", "kn_run2_lib.R"))
source(file.path(study, "R", "kn_measures.R"))
source(file.path(study, "R", "kn_e2_lib.R"))
source(file.path(study, "R", "kn_d2_lib.R"))
source(file.path(study, "R", "kn_d5_lib.R"))
source(file.path(study, "R", "kn_d4_score_lib.R"))
source(file.path(study, "R", "kn_d4_table_lib.R"))
source(file.path(study, "R", "kn_d4b_score_lib.R"))
source(file.path(study, "R", "kn_d4b_table_lib.R"))
source(file.path(study, "R", "kn_d5_analysis_lib.R"))
source(file.path(study, "R", "kn_d5t_score_lib.R"))
source(file.path(study, "R", "kn_d5t_tie_lib.R"))
source(file.path(study, "R", "kn_d5t_table_lib.R"))
kn_split_guard_start()                                             # last setup step: the guard is on for every read below
stopifnot(isTRUE(kn_split_guard_active()))

fails <- 0L; n_ok <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
err_msg <- function(expr) tryCatch({ expr; "" }, error = function(e) conditionMessage(e))
child <- function(script, args, env = character(0)) {
  e <- c(paste0("KN_STUDY=", study), paste0("KN_OUT=", tmp_out), paste0("KN_D5T_ROOT=", root), env)
  o <- suppressWarnings(system2("Rscript", c(file.path(study, "R", script), args), stdout = TRUE, stderr = TRUE, env = e))
  list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), out = o)
}
show <- function(r, n = 8) if (r$status != 0L) cat(paste0("   | ", utils::tail(r$out, n)), sep = "\n")
rd <- function(f) utils::read.delim(f, stringsAsFactors = FALSE, quote = "", na.strings = "NA")
sha <- function(f) digest::digest(file = f, algo = "sha256")
lab <- function(m) apply(m, 1L, paste, collapse = ".")
run2 <- file.path(tmp_out, "run2"); tdir <- file.path(run2, "tables")

# ---- 0. the constructed world ----------------------------------------------------------------------------------------------
cat("== 0. constructed world\n")
conds <- c("G-w0p2", "N-flat", "MD-G0p8-chr-x2", "MD-J3P4g-chr-x2", "MF-A-c1", "MF-A-P4-g")
designs <- c(i11 = 11, i26 = 26)
make_ds <- function(cond, base, rate, dz) {
  pid <- sprintf("d5ttest-%s-S%d-%s", gsub("[^A-Za-z0-9]", "", cond), base, rate)
  data.frame(dataset_id = paste0(pid, "__T2-", dz), population_id = pid, base_seed = base, condition_id = cond, set = if (rate == "r1") "control" else "main",
             rate_id = rate, generator = "abm_karst", design_id = paste0("T2-", dz), split = "development", cutoff_day = 10, n_tp = 2L,
             beta_own = KR2$beta_levels[[rate]], interval_days = designs[[dz]], depth = 200, stringsAsFactors = FALSE)
}
ds <- do.call(rbind, c(lapply(conds, function(c) do.call(rbind, lapply(1:12, function(b) do.call(rbind, lapply(names(designs), function(z) make_ds(c, 100 + b, "lit1", z)))))),
                       lapply(c("G-w0p2", "MD-G0p8-chr-x2"), function(c) do.call(rbind, lapply(1:3, function(b) make_ds(c, 200 + b, "r1", "i11"))))))
ds$group <- km_group_of(ds$condition_id)
ok(nrow(ds) == 150L && all(!is.na(ds$group)), sprintf("150 constructed data sets in groups %s", paste(sort(unique(ds$group)), collapse = ", ")))
truths <- list()
make_truth <- function(row, seed) {                       # 4 chromosomes; a large step on chr 1 (an event: multiplier 2 from 3 copies)
  set.seed(seed)
  g <- as.matrix(expand.grid(1:4, 1:4, 1:4, 1:4)); colnames(g) <- NULL
  near <- g[rowSums(abs(sweep(g, 2L, c(2, 2, 2, 2)))) <= 2L, , drop = FALSE]
  obs <- near[sample.int(nrow(near), 10L), , drop = FALSE]
  d <- apply(g, 1L, function(k) min(rowSums(abs(sweep(obs, 2L, k)))))
  keep <- d <= 2L; K <- g[keep, , drop = FALSE]; d <- d[keep]; n <- nrow(K)
  c0 <- ifelse(d == 0L, sample(1:20, n, TRUE), 0); c1 <- ifelse(d == 0L, sample(0:20, n, TRUE), 0); c1[d == 0L & c0 + c1 == 0] <- 1
  rate <- 0.1 + 0.006 * rowSums(K - 2) + 0.05 * (K[, 1L] >= 3) + stats::rnorm(n, 0, 0.002)
  nodes <- data.frame(karyotype = lab(K), distance = as.integer(d), count_t0 = c0, count_t1 = c1, in_benchmark = TRUE, partner = FALSE,
                      fitness = rate + 0.5, rate = rate, multiplier = ifelse(K[, 1L] >= 3, 2, 1), dominant = NA_integer_, stringsAsFactors = FALSE)
  list(dataset_id = row$dataset_id, population_id = row$population_id, base_id = row$base_seed, base_seed = row$base_seed,
       condition_id = row$condition_id, set = row$set, rate_level = row$rate_id, rate_id = row$rate_id, generator = row$generator,
       design_id = row$design_id, split = "development", beta_own = row$beta_own, group = km_group_of(row$condition_id),
       truth_valid = TRUE, truth_valid_scope = "test", scored_fit = TRUE, first_invalid_day = NA,
       component_class = NULL, patches_crossed = NA, last_training_day = 10, nodes = nodes, shell_sizes = NULL, n_partners = 0L,
       node_seed_key = paste0("nodes|", row$dataset_id))
}
write_rec <- function(obj, file, status = "ok") {
  kn_run2_atomic_rds(obj, file)
  kn_run2_write_tsv(kn_run2_info(row_id = basename(file), status = status, result_sha256 = sha(file)), paste0(file, ".run.tsv"))
}
for (i in seq_len(nrow(ds))) {
  tr <- make_truth(ds[i, ], 1000 + i); truths[[ds$dataset_id[i]]] <- tr
  write_rec(list(dataset_id = ds$dataset_id[i], row_id = paste0(ds$dataset_id[i], "__truth"), status = "ok", message = "", truth = tr),
            kn_run2_out_file(run2, list(kind = "truth", method = "truth", rate_id = ds$rate_id[i], row_id = paste0(ds$dataset_id[i], "__truth"))))
}

# gate, frozen calibration, ledger, tie
gate_file <- file.path(root, "log", "gate_d5_identity.txt")
writeLines(c("PASS", "l2_build_sha256=L-l2", "base_build_sha256=B-base", "oracle_build_sha256=B-oracle", "reference_library_hash_e2=H-base",
             "d2_gate_sha256=G2", "order_d5_sha256=O5", "time=test"), gate_file)
gate_sha <- sha(gate_file)
cal_file <- file.path(root, "design", "D5_L2_calibration.tsv")
write_cal <- function(tau = "14.1", nu = "7") {
  x <- data.frame(section = c("frozen", "frozen", "cell"), form = c("S", "T", "S"), item = c("tau", "nu", "tau_cell"), cell = c(NA, NA, "C1"), arm = NA, rate_id = NA,
                  interval_days = NA, n_planned = NA, n = NA, a = NA, count = NA, value = c(tau, nu, "12.3"), status = c("calibrated", "calibrated", "meets"), note = "test",
                  stringsAsFactors = FALSE)
  kn_run2_write_tsv(x, cal_file)
}
write_cal(); cal_sha <- sha(cal_file)
ledger <- file.path(root, "isolation", "LEDGER.tsv")
lines_ledger <- c("id\tkind\tvalue\tchoice\tstatus", "L-001\tjudgement\tx\tsomething\tfixed", "L-301\tsimulation\t14.1\ttau of L2-S (D5_L2 7.4)\tfixed",
                  "L-302\tsimulation\t7\tnu of L2-T (D5_L2 7.4)\tfixed", "L-303\tjudgement\t7\tL-777\tfixed", "L-304\tjudgement\tx\t14.1\tfixed")
writeLines(lines_ledger, ledger)
lsha <- function(l) digest::digest(enc2utf8(l), algo = "sha256", serialize = FALSE)
tie_file <- file.path(root, KD5TIE$file)
write_tie <- function(over = list(), drop = character(0)) {
  kv <- list(calibration_file = KD5TIE$calibration_file, calibration_sha256 = sha(cal_file), ledger_file = "isolation/LEDGER.tsv",
             tau_row = "L-301", tau_value = "14.1", tau_line_sha256 = lsha(lines_ledger[3L]), nu_row = "L-302", nu_value = "7",
             nu_line_sha256 = lsha(lines_ledger[4L]), written_by = "test", time = "test")
  for (k in names(over)) kv[[k]] <- over[[k]]
  kv <- kv[setdiff(names(kv), drop)]
  writeLines(c(KD5TIE$title, paste0(names(kv), "=", unlist(kv))), tie_file)
}
write_tie()

# ---- 1. the ledger tie -----------------------------------------------------------------------------------------------------
cat("== 1. ledger tie (R/kn_d5t_tie_lib.R)\n")
ok(length(kd5t_tie_problems(root)) == 0L, "a valid tie holds")
for (case in list(list("missing file", function() file.remove(tie_file)),
                  list("another calibration sha256", function() write_tie(list(calibration_sha256 = strrep("0", 64)))),
                  list("tau_value not the frozen tau", function() write_tie(list(tau_value = "14.2"))),
                  list("no ledger line with the tau sha256", function() write_tie(list(tau_line_sha256 = lsha("nothing")))),
                  list("row id not a field of its line", function() write_tie(list(nu_row = "L-999"))),
                  list("a key missing", function() write_tie(drop = "nu_line_sha256")),
                  list("ledger path with ..", function() write_tie(list(ledger_file = "../LEDGER.tsv"))),
                  list("A5: ledger_file another file of the root", function() write_tie(list(ledger_file = "design/D5_L2_calibration.tsv"))),
                  list("A5: the row id in a field other than 1", function() write_tie(list(nu_row = "L-777", nu_line_sha256 = lsha(lines_ledger[5L])))),
                  list("A5: the value in a field other than 3", function() write_tie(list(tau_row = "L-304", tau_line_sha256 = lsha(lines_ledger[6L])))))) {
  case[[2L]]()
  p <- kd5t_tie_problems(root)
  ok(length(p) > 0L, sprintf("the tie is refused: %s (%s)", case[[1L]], p[1L]))
  write_tie()
}
writeLines(c(KD5TIE$title, paste0(KD5TIE$keys[1:3], "=x"), "tau_row=a", "tau_row=b"), tie_file)
ok(any(grepl("more than once", kd5t_tie_problems(root))), "a key given twice is refused")
write_tie()
ok(nzchar(err_msg(kd5t_tie_check(file.path(tmp_out, "nowhere")))), "kd5t_tie_check stops without a tie")
tie_sha <- sha(tie_file)
mf_ok <- data.frame(role = c("input", "input", "input", "output", "output"), file = c("R/kn_d5_make_tables_Ver2.R", "design/D5_L2_ledger_tie.txt", "design/D5_L2_calibration.tsv",
                    "results/run2/tables/tasks_d5_d8.tsv", "results/run2/tables/tasks_d5_d8_ref.tsv"), sha256 = c("x", tie_sha, cal_sha, "s1", "s2"), stringsAsFactors = FALSE)
ok(!length(kd5t_d8_manifest_problems(mf_ok, tie_sha, cal_sha, c(tasks_d5_d8.tsv = "s1", tasks_d5_d8_ref.tsv = "s2"))), "a d8 manifest of the Ver2 maker under the tie is accepted")
m2 <- mf_ok; m2$file[1L] <- "R/kn_d5_make_tables.R"
ok(any(grepl("Ver2", kd5t_d8_manifest_problems(m2, tie_sha, cal_sha, c(tasks_d5_d8.tsv = "s1")))), "a d8 manifest of the old maker is refused")
m3 <- mf_ok; m3$sha256[2L] <- "other"
ok(any(grepl("ledger tie", kd5t_d8_manifest_problems(m3, tie_sha, cal_sha, c(tasks_d5_d8.tsv = "s1")))), "a d8 manifest under another tie is refused")
ok(any(grepl("tasks_d5_d8.tsv", kd5t_d8_manifest_problems(mf_ok, tie_sha, cal_sha, c(tasks_d5_d8.tsv = "changed")))), "a d8 table that is not the manifest's output is refused")

# ---- 2. the Ver2 table maker refuses the stage d8 without the tie ----------------------------------------------------------
cat("== 2. R/kn_d5_make_tables_Ver2.R d8 (design tables through the split guard)\n")
dsr <- kn_dev_rows(utils::read.delim(file.path(study, "design", "tables", "datasets.tsv"), stringsAsFactors = FALSE))
two <- dsr[dsr$n_tp == 2L, , drop = FALSE]
v2_out <- file.path(tmp_out, "v2tables"); dir.create(v2_out)
smp <- do.call(rbind, lapply(split(two, two$rate_id), utils::head, 28L))[, c("dataset_id", "population_id", "condition_id", "set", "split", "base_seed", "rate_id", "generator", "design_id", "interval_days", "depth")]
smp$group <- km_group_of(smp$condition_id); smp$class <- "x"; smp$modes_order <- "x"
kn_run2_write_tsv(smp, file.path(v2_out, "d5_modes_sample.tsv"))
rm(dsr, two)
invisible(file.rename(tie_file, paste0(tie_file, ".away")))
r <- child("kn_d5_make_tables_Ver2.R", c("d8", "--out", v2_out), c(paste0("KN_D5_DESIGN_ROOT=", root)))
ok(r$status == 1L && any(grepl("TIE REFUSED", r$out)) && !file.exists(file.path(v2_out, "tasks_d5_d8.tsv")), "Ver2 d8 without the tie: exit 1, TIE REFUSED, nothing written")
invisible(file.rename(paste0(tie_file, ".away"), tie_file))
write_tie(list(nu_value = "10"))
r <- child("kn_d5_make_tables_Ver2.R", c("d8", "--out", v2_out), c(paste0("KN_D5_DESIGN_ROOT=", root)))
ok(r$status == 1L && any(grepl("nu_value", r$out)), "Ver2 d8 with a tie for another nu: refused")
write_tie()
r <- child("kn_d5_make_tables_Ver2.R", c("d8", "--out", v2_out), c(paste0("KN_D5_DESIGN_ROOT=", root))); show(r)
ok(r$status == 0L && file.exists(file.path(v2_out, "tasks_d5_d8.tsv")), "Ver2 d8 with the tie: exit 0, the d8 tables written")
if (file.exists(file.path(v2_out, "d5_tables_manifest_d8.tsv"))) {
  mv <- rd(file.path(v2_out, "d5_tables_manifest_d8.tsv"))
  ok(!length(kd5t_d8_manifest_problems(mv, sha(tie_file), sha(cal_file), c(tasks_d5_d8.tsv = sha(file.path(v2_out, "tasks_d5_d8.tsv")),
                                                                            tasks_d5_d8_ref.tsv = sha(file.path(v2_out, "tasks_d5_d8_ref.tsv"))))),
     "the Ver2 manifest names the Ver2 maker, the tie and the calibration, and its tables")
  r <- child("kn_d5t_tie_check.R", v2_out)
  ok(r$status == 0L && any(r$out == "TIE CHECK PASS"), "A2: R/kn_d5t_tie_check.R (run by hpc/d5_submit_Ver2.sh) passes on the Ver2 tables under the tie")
  write_tie(list(time = "rewritten"))
  r <- child("kn_d5t_tie_check.R", v2_out)
  ok(r$status == 1L && any(grepl("ledger tie", r$out)), "A2: the tie check refuses the D8 tables after the tie changed")
  write_tie()
  old_dir <- file.path(tmp_out, "v2old"); dir.create(old_dir)
  invisible(file.copy(file.path(v2_out, c("tasks_d5_d8.tsv", "tasks_d5_d8_ref.tsv", "tasks_d5_modes_forms.tsv", "d5_modes_sample.tsv")), old_dir))
  mo <- mv; mo$file[basename(mo$file) == "kn_d5_make_tables_Ver2.R"] <- "R/kn_d5_make_tables.R"; kn_run2_write_tsv(mo, file.path(old_dir, "d5_tables_manifest_d8.tsv"))
  r <- child("kn_d5t_tie_check.R", old_dir)
  ok(r$status == 1L && any(grepl("Ver2", r$out)), "A2: the tie check refuses D8 tables of the old maker")
  r <- child("kn_d5_make_tables_Ver2.R", c("d8", "--out", old_dir), c(paste0("KN_D5_DESIGN_ROOT=", root)))
  ok(r$status == 1L && any(grepl("another maker", r$out)), "A2: the Ver2 maker refuses a folder that holds d8 tables of another maker")
}

# ---- 3. the task tables, fit records and the score lib ------------------------------------------------------------------------
cat("== 3. constructed task tables and fit records; R/kn_d5t_score_lib.R\n")
fz <- list(sha256 = cal_sha, tau = 14.1, tau_status = "calibrated", nu = 7, nu_status = "calibrated")
rows_of <- function(d, purpose, arm, variant) {
  if (!nrow(d)) return(NULL)
  x <- kn_run2_rows(d, "fit", purpose, "karst", arm, variant)
  m <- match(x$dataset_id, d$dataset_id); x$interval_days <- d$interval_days[m]; x$depth <- d$depth[m]; x$group <- d$group[m]
  x
}
both <- function(d, purpose, v) list(rows_of(d, purpose, "default", v), rows_of(d[d$rate_id != "r1", , drop = FALSE], purpose, "oracle", v))
fin <- function(l) kn_run2_finish(l)
null <- ds[ds$group %in% c("ctrl", "flat"), , drop = FALSE]; chr <- ds[ds$group == "chr", , drop = FALSE]; oth <- ds[ds$group %in% c("fpure", "fmix"), , drop = FALSE]
chr_main <- chr[chr$rate_id != "r1", , drop = FALSE]
gainrows <- function(v, purpose) list(rows_of(chr, purpose, "oracle", v), rows_of(chr_main, purpose, "default", v))
tabs <- list(
  tasks_d5_cal = fin(c(both(null, "CAL-S", "L2-S-cal"), unlist(lapply(paste0("L2-T-nu", c(5, 7, 10)), function(v) both(null, "CAL-T", v)), recursive = FALSE))),
  tasks_d5_d8 = fin(c(both(null, "D8-null", "L2-S"), unlist(lapply(c("L2-S", "L2-T-nu7"), function(f) c(gainrows(f, "D8-gain"), gainrows(paste0(f, "+B7b"), "D8-crossed"),
                                                                                                    gainrows(paste0(f, "+O-L2"), "D8-crossed"))), recursive = FALSE))),
  tasks_d5_d8_ref = fin(list(rows_of(chr_main, "D8-ref", "default", "B7b"), rows_of(chr_main, "D8-ref", "default", "O-L2"))),
  tasks_run2_fit_baseline = fin(c(both(ds, "E2", "default"), list(transform(rows_of(ds, "E2", "default", "default"), method = "alfak-dev",
                                                                             row_id = sub("__karst__", "__alfak-dev__", row_id))))),
  tasks_run2_fit_d4 = fin(list(rows_of(chr, "D4", "oracle", "B7b"), rows_of(chr, "D4", "oracle", "O-L2"))),
  tasks_d5_de8 = fin(unlist(lapply(c("L2-S", "L2-T-nu7"), function(f) both(oth, "DE8", f)), recursive = FALSE)))
for (t in names(tabs)) kn_run2_write_tsv(tabs[[t]], file.path(tdir, paste0(t, ".tsv")))
ok(nrow(tabs$tasks_d5_cal) == 4L * 99L && nrow(tabs$tasks_d5_d8) == 99L + 6L * 99L && nrow(tabs$tasks_d5_de8) == 2L * 96L,
   sprintf("tables: cal %d, d8 %d, d8_ref %d, baseline %d, d4 %d, de8 %d", nrow(tabs$tasks_d5_cal), nrow(tabs$tasks_d5_d8), nrow(tabs$tasks_d5_d8_ref),
           nrow(tabs$tasks_run2_fit_baseline), nrow(tabs$tasks_run2_fit_d4), nrow(tabs$tasks_d5_de8)))
mkman <- function(name, outs, extra_in = character(0)) {
  ins <- c(extra_in)
  kn_run2_write_tsv(data.frame(role = c(rep("input", length(ins)), rep("output", length(outs))), file = c(ins, file.path("results/run2/tables", outs)),
                               sha256 = c(vapply(ins, function(f) if (file.exists(f)) sha(f) else "code", ""), vapply(file.path(tdir, outs), sha, "")),
                               stringsAsFactors = FALSE), file.path(tdir, name))
}
mkman_d8 <- function(maker = "R/kn_d5_make_tables_Ver2.R") {
  kn_run2_write_tsv(data.frame(role = c("input", "input", "input", "output", "output"), file = c(maker, tie_file, cal_file, "tasks_d5_d8.tsv", "tasks_d5_d8_ref.tsv"),
                               sha256 = c("code", sha(tie_file), sha(cal_file), sha(file.path(tdir, "tasks_d5_d8.tsv")), sha(file.path(tdir, "tasks_d5_d8_ref.tsv"))),
                               stringsAsFactors = FALSE), file.path(tdir, "d5_tables_manifest_d8.tsv"))
}
mkman("d5_tables_manifest_cal.tsv", "tasks_d5_cal.tsv"); mkman_d8()
mkman("run2_tables_manifest.tsv", c("tasks_run2_fit_baseline.tsv", "tasks_run2_fit_d4.tsv")); mkman("d5_tables_manifest_de8.tsv", "tasks_d5_de8.tsv")

# fit records: prediction slope c (R-large ~ c) and an optional tiny shift
gate_l2 <- list(verdict = "PASS", l2_build_sha256 = "L-l2", base_build_sha256 = "B-base", oracle_build_sha256 = "B-oracle",
                reference_library_hash_e2 = "H-base", gate_sha256 = gate_sha)
gate_d2 <- list(verdict = "PASS", reference_library_hash_e2 = "H-base", oracle_build_sha256 = "B-oracle", gate_sha256 = "G2")
pred_of <- function(tr, c, eps = 0) { nd <- tr$nodes; data.frame(karyotype = nd$karyotype, fitness = 0.3 + c * nd$rate + eps, sd = 0.01, stringsAsFactors = FALSE) }
l2_block <- function(v, n_moved = 0L, T1 = 3.25, moved = if (n_moved) 1L else integer(0), given = integer(0)) {
  core <- kd5t_form_of(v)
  if (startsWith(core, "L2-T")) {
    tab <- data.frame(chromosome = 1:4, pair = TRUE, r = c(if (grepl("O-L2", v)) 0 else 6, 1, 1, 1), weight = 1)
    tab$pair[1L] <- !grepl("O-L2", v)
    rel <- tab$chromosome[tab$pair & tab$r > 5]
    return(list(form = "T", nu = as.numeric(sub("^L2-T-nu", "", core)), table = tab, r_max = max(tab$r[tab$pair]), released = rel, n_released = length(rel), scales = c(1, 1)))
  }
  st <- data.frame(stage = 1L, S_before = "", chromosome = 1L, R = 9, status = "ok", eligible = TRUE, T = T1, dof = 2L, refit_status = if (n_moved) "ok" else NA_character_,
                   stringsAsFactors = FALSE)
  list(form = "S", tau = if (core == "L2-S-cal") Inf else 14.1, max = if (core == "L2-S-cal") 1L else 3L, moved = as.integer(moved), n_moved = length(moved),
       given = as.integer(given), chromosomes = as.integer(c(given, moved)), T1 = T1, dof1 = 2L, stop = "test", constant = 4.7, stages = st, scales = c(1, 1))
}
make_fit <- function(row, pred, extra, library_hash, status = "ok") {
  list(dataset_id = row$dataset_id, population_id = row$population_id, base_seed = row$base_seed, base_id = row$base_seed, condition_id = row$condition_id,
       set = row$set, rate_id = row$rate_id, rate_level = row$rate_id, generator = row$generator, design_id = row$design_id, split = row$split,
       cutoff_day = row$cutoff_day, n_tp = 2L, fit_id = row$row_id, row_id = row$row_id, method = "karst", variant = row$variant, arm = row$arm,
       arms_served = if (row$arm == "both") c("default", "oracle") else row$arm, plugin = "karst", beta_given = row$beta_fit, status = status,
       message = if (status == "ok") "" else "nlminb failed (test)", convergence = if (status == "ok") 0L else NA_integer_, map = NULL,
       domain = NULL, prediction = if (status == "ok") pred else NULL, prediction_on = if (status == "ok") "nodes" else "none",
       map_status = "ok", extra = extra, seed = 1L, seconds = 12.5, peak_memory = 210, memory_tier = "16G", code_hash = "fit-code-test",
       runner_hash = "R-test", method_hash = "M-test", library_hash = library_hash, record_spec = KR2$record_spec)
}
# the slope of each variant in chr (the gain group); elsewhere every variant is the default (slope 0.6) or near it
slope_chr <- c(default = 0.6, B7b = 0.6, `O-L2` = 1.0, `L2-S` = 1.0, `L2-S+B7b` = 0.9, `L2-S+O-L2` = 1.0,
               `L2-T-nu7` = 0.8, `L2-T-nu7+B7b` = 0.75, `L2-T-nu7+O-L2` = 1.2)
fit_of <- function(row, status = "ok") {
  tr <- truths[[row$dataset_id]]; v <- row$variant; g <- km_group_of(row$condition_id)
  c <- if (g == "chr" && v %in% names(slope_chr)) slope_chr[[v]] else 0.6
  eps <- if (v %in% c("L2-T-nu7", "L2-T-nu10") && g != "chr") 1e-4 else 0
  if (v == "L2-T-nu5" && g != "chr") c <- 0.3                                    # a nu whose N-d fails (beside the freeze)
  if (v == "L2-T-nu7" && g %in% c("fpure", "fmix")) c <- 0.6
  pred <- pred_of(tr, c, eps)
  if (v == "default") return(make_fit(row, pred, list(), "H-base", status))
  if (v %in% KD5S$refs) {
    ex <- list(patch_sha256 = "p", build_sha256 = "B-oracle", identity_gate = gate_d2, rebuild_gradient = 1e-10,
               oracle = list(variant = v, options = c(`O-L2` = v == "O-L2", B7b = v == "B7b"), acts = stats::setNames(TRUE, v), `O-L2` = list(chromosomes = 1L, acts = TRUE)))
    if (v == "B7b") { ex$oracle$`O-L2` <- NULL; ex$frame_sha256 <- "F" }
    return(make_fit(row, pred, ex, "B-oracle", status))
  }
  cal <- if (row$purpose %in% c("CAL-S", "CAL-T")) NA_character_ else cal_sha
  n_moved <- if (startsWith(v, "L2-S") && !grepl("O-L2", v) && g == "chr") 1L else 0L
  l2 <- if (status == "ok") l2_block(v, n_moved, given = if (grepl("O-L2", v)) 1L else integer(0)) else list(form = if (grepl("^L2-T", v)) "T" else "S", status = "error")
  ex <- list(patch_sha256 = "p", build_sha256 = "L-l2", identity_gate = gate_l2, calibration_sha256 = cal, d5_version = "D6 Ver1", l2 = l2, rebuild_gradient = 1e-10)
  if (grepl("[+]", v)) {
    ov <- sub("^.*[+]", "", v)
    ex$oracle <- list(variant = ov, options = c(`O-L2` = ov == "O-L2", B7b = ov == "B7b"), acts = stats::setNames(TRUE, ov), `O-L2` = if (ov == "O-L2") list(chromosomes = 1L, acts = TRUE))
    if (ov == "B7b") ex$frame_sha256 <- "F"
  }
  make_fit(row, pred, ex, "L-l2", status)
}
allfit <- do.call(rbind, lapply(tabs, function(t) t[t$method == "karst", c("row_id", "dataset_id", "population_id", "base_seed", "condition_id", "set", "rate_id",
                                                                             "generator", "design_id", "split", "cutoff_day", "arm", "variant", "purpose", "beta_fit")]))
allfit <- allfit[!duplicated(allfit$row_id), , drop = FALSE]
fit_path <- function(id, rate) kn_run2_out_file(run2, list(kind = "fit", method = "karst", rate_id = rate, row_id = id))
for (i in seq_len(nrow(allfit))) write_rec(fit_of(allfit[i, ]), fit_path(allfit$row_id[i], allfit$rate_id[i]))
ok(nrow(allfit) == 99L * 4L + 99L + 99L * 6L + 96L + 294L + 2L * 51L + 192L, sprintf("%d constructed fit records", nrow(allfit)))

# the score lib on single records
tr1 <- truths[[chr$dataset_id[1L]]]; e1 <- km_edge_truth(tr1)
f1 <- fit_of(allfit[allfit$variant == "L2-S" & allfit$purpose == "D8-gain" & allfit$arm == "oracle", ][1L, ])
lf <- kd5t_l2_fields(f1$extra, e1)
ok(identical(lf$l2_truth_events, "1") && identical(lf$l2_moved, "1") && lf$l2_n_moved_true == 1 && lf$l2_T1 == 3.25 && lf$l2_form == "S",
   "L2 fields: moved chromosome 1 is the true event chromosome of the truth object; T1, form")
f2 <- fit_of(allfit[allfit$variant == "L2-T-nu7" & allfit$purpose == "D8-gain", ][1L, ])
lt <- kd5t_l2_fields(f2$extra, e1)
ok(lt$l2_n_released == 1 && lt$l2_n_released_true == 1 && lt$l2_r_max == 6 && is.na(lt$l2_T1), "L2 fields of L2-T: released 1 (a true driver), r_max")
ok(is.na(kd5t_l2_fields(list(), NULL)$l2_form) && is.na(kd5t_l2_fields(list(), NULL)$l2_truth_events), "no L2 block, no truth: every L2 field NA")
code_files <- file.path(study, "R", c("kn_d5t_score.R", "kn_d5t_score_lib.R", "kn_d4b_score_lib.R", "kn_d4_score_lib.R", "kn_measures.R", "kn_run2_lib.R", "kn_split_guard.R", "kn_guard.R", "kn_boot_guard.R"))
score_hash <- kn_run2_sha_text(vapply(code_files, function(f) digest::digest(file = f, algo = "sha256"), ""))
rowx <- data.frame(row_id = paste0(f2$fit_id, "__score"), fit_id = f2$fit_id, dataset_id = f2$dataset_id, population_id = f2$population_id, base_seed = f2$base_seed,
                   condition_id = f2$condition_id, set = f2$set, rate_id = f2$rate_id, generator = f2$generator, design_id = f2$design_id, split = "development",
                   method = "karst", arm = f2$arm, variant = "L2-S", beta_fit = f2$beta_given, fit_purpose = "D8-gain", interval_days = 11, depth = 200, stringsAsFactors = FALSE)
ok(nzchar(err_msg(kd5t_score_fit(f2, list(status = "ok", truth = tr1), e1, rowx, "h", c(fit = "a", truth = "b")))), "a record filed under another L2 variant stops")
harm <- function(x) { for (k in c("interval_days", "depth")) if (!(k %in% names(x))) x[[k]] <- NA; x[, c(names(tabs$tasks_run2_fit_baseline), "interval_days", "depth")] }
ok(is.data.frame(kd5t_stage_rows("cal", rbind(harm(tabs$tasks_d5_cal), harm(tabs$tasks_run2_fit_baseline)))), "stage cal: the composition holds")
ok(grepl("lacks 1 of the 99", err_msg(kd5t_stage_rows("cal", rbind(harm(tabs$tasks_d5_cal)[-1L, ], harm(tabs$tasks_run2_fit_baseline))))), "stage cal: a missing CAL row stops (composition)")
ok(grepl("twice", err_msg(kd5t_stage_rows("cal", rbind(harm(tabs$tasks_d5_cal), harm(tabs$tasks_d5_cal)[1L, ], harm(tabs$tasks_run2_fit_baseline))))), "stage cal: a row given twice stops")

# ---- 4. the score-table maker ---------------------------------------------------------------------------------------------
cat("== 4. R/kn_d5t_make_score_table.R\n")
st_dir <- file.path(tmp_out, "score_tables")
r <- child("kn_d5t_make_score_table.R", c("--stage", "cal", "--out", st_dir, file.path(tdir, c("tasks_d5_cal.tsv", "tasks_run2_fit_baseline.tsv")))); show(r)
ok(r$status == 0L && nrow(rd(file.path(st_dir, "tasks_d5t_score_cal.tsv"))) == 5L * 99L, "stage cal: 495 score rows (4 calibration variants and the default on 99 keys)")
d8_tables <- file.path(tdir, c("tasks_d5_d8.tsv", "tasks_d5_d8_ref.tsv", "tasks_d5_cal.tsv", "tasks_run2_fit_baseline.tsv", "tasks_run2_fit_d4.tsv"))
mkman_d8("R/kn_d5_make_tables.R")
r <- child("kn_d5t_make_score_table.R", c("--stage", "d8", "--out", st_dir, d8_tables))
ok(r$status != 0L && any(grepl("Ver2", r$out)), "stage d8 refused when the d8 tables were made by the old maker")
mkman_d8()
invisible(file.rename(tie_file, paste0(tie_file, ".away")))
r <- child("kn_d5t_make_score_table.R", c("--stage", "d8", "--out", st_dir, d8_tables))
ok(r$status != 0L && any(grepl("ledger tie", r$out)), "stage d8 refused without the ledger tie")
invisible(file.rename(paste0(tie_file, ".away"), tie_file))
r <- child("kn_d5t_make_score_table.R", c("--stage", "d8", "--out", st_dir, d8_tables)); show(r)
n8 <- if (r$status == 0L) nrow(rd(file.path(st_dir, "tasks_d5t_score_d8.tsv"))) else NA
ok(r$status == 0L && n8 == 99L * 3L + 99L * 9L, sprintf("stage d8: %s score rows (null keys x 3, gain keys x 9)", n8))
r <- child("kn_d5t_make_score_table.R", c("--stage", "de8", "--out", st_dir, file.path(tdir, c("tasks_d5_de8.tsv", "tasks_d5_d8.tsv", "tasks_d5_cal.tsv", "tasks_run2_fit_baseline.tsv")))); show(r)
n9 <- if (r$status == 0L) nrow(rd(file.path(st_dir, "tasks_d5t_score_de8.tsv"))) else NA
ok(r$status == 0L && n9 == 294L * 3L, sprintf("stage de8: %s score rows (every key: default and the two forms)", n9))

# ---- 5. scores: in process for all, the script on two chunks ---------------------------------------------------------------
cat("== 5. scores (kd5t_score_fit; R/kn_d5t_score.R)\n")
score_all <- function(tab) {
  for (ch in sort(unique(tab$chunk))) {
    rows <- tab[tab$chunk == ch, , drop = FALSE]
    tf <- kd4_truth_file(run2, rows[1L, ]); trec <- readRDS(tf); edges <- km_edge_truth(trec$truth); tsha <- sha(tf)
    for (i in seq_len(nrow(rows))) {
      row <- rows[i, ]; out <- kd5t_score_file(run2, row)
      if (file.exists(out)) next
      ff <- kd4_fit_file(run2, row); fit <- readRDS(ff)
      s <- kd5t_score_fit(fit, trec, edges, row, score_hash, c(fit = sha(ff), truth = tsha))
      write_rec(s, out)
    }
  }
}
stabs <- lapply(c(cal = "cal", d8 = "d8", de8 = "de8"), function(s) rd(file.path(st_dir, sprintf("tasks_d5t_score_%s.tsv", s))))
t0 <- proc.time()[["elapsed"]]
for (s in names(stabs)) score_all(stabs[[s]])
cat(sprintf("   scored in process: %.0f s\n", proc.time()[["elapsed"]] - t0))
t8 <- stabs$d8; ch <- t8$chunk[t8$variant == "L2-S+O-L2"][1L]                     # a chr data set: every crossing
keep <- lapply(kd5t_score_file(run2, t8[t8$chunk == ch, ]), readRDS)
for (f in kd5t_score_file(run2, t8[t8$chunk == ch, ])) file.remove(f, paste0(f, ".run.tsv"))
r <- child("kn_d5t_score.R", c(file.path(st_dir, "tasks_d5t_score_d8.tsv"), ch)); show(r)
again <- lapply(kd5t_score_file(run2, t8[t8$chunk == ch, ]), readRDS)
strip <- function(s) { s$seconds_score <- NULL; s }
ok(r$status == 0L && identical(lapply(keep, strip), lapply(again, strip)), sprintf("the score script on chunk %d gives the in-process records (%d fits)", ch, length(again)))
xn <- t8$dataset_id[t8$fit_purpose == "D8-null" & t8$rate_id == "lit1"][1L]; c8 <- t8$chunk[t8$dataset_id == xn][1L]   # a null data set
cc <- stabs$cal$chunk[stabs$cal$dataset_id == xn][1L]
for (f in unique(c(kd5t_score_file(run2, t8[t8$chunk == c8, ]), kd5t_score_file(run2, stabs$cal[stabs$cal$chunk == cc, ])))) invisible(file.remove(f, paste0(f, ".run.tsv")))
r1 <- child("kn_d5t_score.R", c(file.path(st_dir, "tasks_d5t_score_d8.tsv"), c8))
r <- child("kn_d5t_score.R", c(file.path(st_dir, "tasks_d5t_score_cal.tsv"), cc)); show(r)
ok(r1$status == 0L && r$status == 0L && any(grepl("6 scored, 4 existed", r$out)),
   "the default and L2-T-nu7 fits scored as rows of stage d8 are skipped (not rescored) as rows of stage cal (6 scored, 4 existed)")
r <- child("kn_d5t_score.R", "--code-hash")
ok(r$status == 0L && identical(trimws(r$out[length(r$out)]), score_hash), "the code hash of the score step is the in-process one")

# ---- 6. the free check and the T1 reproduction --------------------------------------------------------------------------
cat("== 6. R/kn_d5t_check.R\n")
chk_dir <- file.path(tmp_out, "check")
r <- child("kn_d5t_check.R", c(file.path(st_dir, "tasks_d5t_score_d8.tsv"), "--label", "clean", "--out", chk_dir)); show(r)
v <- if (file.exists(file.path(chk_dir, "clean", "free_check_verdict.txt"))) readLines(file.path(chk_dir, "clean", "free_check_verdict.txt")) else ""
fct <- if (r$status == 0L) rd(file.path(chk_dir, "clean", "free_check.tsv")) else data.frame(check = character(0), result = character(0))
ok(r$status == 0L && v[1L] == "PASS" && "t1=PASS" %in% v, "d8: free check PASS and T1 reproduction PASS")
ok(sum(fct$check == "S_default" & fct$result == "same") == 99L && sum(fct$check == "S_OL2" & fct$result == "same") == 99L &&
   sum(fct$check == "SO_OL2" & fct$result == "same") == 99L && sum(fct$check == "SB_B7b" & fct$result == "not applicable") == 99L,
   "classes: 99 L2-S null records = default; 99 L2-S chr records = O-L2 (moved = O-L2's chromosomes); 99 L2-S+O-L2 = O-L2; L2-S+B7b moved: not applicable")
# a planted mismatch: one L2-S D8-null record whose fitness differs by 1e-12 from the default's
pl <- allfit[allfit$variant == "L2-S" & allfit$purpose == "D8-null", ][1L, ]
fp <- fit_path(pl$row_id, pl$rate_id); orig <- readRDS(fp)
bad <- orig; bad$prediction$fitness[3L] <- bad$prediction$fitness[3L] + 1e-12; write_rec(bad, fp)
r <- child("kn_d5t_check.R", c(file.path(st_dir, "tasks_d5t_score_d8.tsv"), "--label", "planted", "--out", chk_dir))
v <- readLines(file.path(chk_dir, "planted", "free_check_verdict.txt"))
ok(r$status == 1L && v[1L] == "FAIL" && "mismatch=1" %in% v, "a planted difference of 1e-12 in one fitness: FAIL (exit 1), mismatch=1")
bad <- orig; bad$extra$l2$T1 <- orig$extra$l2$T1 + 1e-9; write_rec(bad, fp)
r <- child("kn_d5t_check.R", c(file.path(st_dir, "tasks_d5t_score_d8.tsv"), "--label", "t1", "--out", chk_dir))
v <- readLines(file.path(chk_dir, "t1", "free_check_verdict.txt"))
ok(r$status == 1L && "t1=FAIL" %in% v && "t1_differ=1" %in% v, "a T1 of the L2-S record that differs from the L2-S-cal record's by 1e-9: T1 FAIL (exit 1)")
write_rec(orig, fp)
cfp <- fit_path(kn_run2_fit_id_for(pl$dataset_id, "karst", pl$arm, "L2-S-cal", pl$rate_id), pl$rate_id)
invisible(file.rename(paste0(cfp, ".run.tsv"), paste0(cfp, ".run.tsv.away")))
r <- child("kn_d5t_check.R", c(file.path(st_dir, "tasks_d5t_score_d8.tsv"), "--label", "missing", "--out", chk_dir))
v <- readLines(file.path(chk_dir, "missing", "free_check_verdict.txt"))
ok(r$status == 2L && v[1L] == "INCOMPLETE" && "t1_missing=1" %in% v, "an L2-S-cal record not completed: INCOMPLETE (exit 2)")
invisible(file.rename(paste0(cfp, ".run.tsv.away"), paste0(cfp, ".run.tsv")))
chk_run <- function(label) { r <- child("kn_d5t_check.R", c(file.path(st_dir, "tasks_d5t_score_d8.tsv"), "--label", label, "--out", chk_dir))
  list(status = r$status, out = r$out, v = readLines(file.path(chk_dir, label, "free_check_verdict.txt"))) }
# A3: an L2-S D8-null record in error against an ok L2-S-cal record whose T1 (3.25) is at most tau (14.1): CONFLICT
bad <- orig; bad$status <- "error"; bad$prediction <- NULL; bad$extra$l2 <- list(form = "S", nu = NA_real_, tau = 14.1, status = "error"); write_rec(bad, fp, "error")
x <- chk_run("a3")
ok(x$status == 1L && "t1_conflict=1" %in% x$v, "A3: L2-S error, L2-S-cal ok with T1 at most tau: CONFLICT (FAIL)")
cal_orig <- readRDS(cfp); cal_hi <- cal_orig; cal_hi$extra$l2$T1 <- 20; write_rec(cal_hi, cfp)
x <- chk_run("a3b")
ok(x$status == 0L && "t1_not_comparable=1" %in% x$v && any(grepl("^NOTE", x$out)), "A3: with T1 of L2-S-cal above tau: not comparable, counted, NOTE printed")
write_rec(cal_orig, cfp)
# A6: an ok L2-S record without extra$l2$n_moved
bad <- orig; bad$extra$l2$n_moved <- NULL; write_rec(bad, fp)
x <- chk_run("a6")
ok(x$status == 1L && "mismatch=1" %in% x$v, "A6: an ok L2-S record without n_moved is a defect (mismatch, FAIL)")
write_rec(orig, fp)
# A7: an L2-S record in chr that moved, whose O-L2 record is not completed
pc <- allfit[allfit$variant == "L2-S" & allfit$purpose == "D8-gain" & allfit$arm == "oracle", ][1L, ]
ofp <- fit_path(kn_run2_fit_id_for(pc$dataset_id, "karst", "oracle", "O-L2", pc$rate_id), pc$rate_id)
invisible(file.rename(paste0(ofp, ".run.tsv"), paste0(ofp, ".run.tsv.away")))
x <- chk_run("a7")
ok(x$status == 2L && x$v[1L] == "INCOMPLETE" && any(grepl("^missing=[1-9]", x$v)), "A7: a moved L2-S record without its O-L2 record: missing (INCOMPLETE), not skipped")
invisible(file.rename(paste0(ofp, ".run.tsv.away"), paste0(ofp, ".run.tsv")))
r <- child("kn_d5t_check.R", c(file.path(st_dir, "tasks_d5t_score_de8.tsv"), "--label", "de8", "--out", chk_dir)); show(r)
ok(r$status == 0L, "de8: free check PASS")
r <- child("kn_d5t_check.R", c(file.path(st_dir, "tasks_d5t_score_d8.tsv"), "--label", "clean2", "--out", chk_dir))
ok(r$status == 0L, "d8: free check PASS again on the restored records")

# ---- 7. the modes analysis and the truth cells (constructed) ----------------------------------------------------------------
modes_dir <- file.path(tmp_out, "modes"); dir.create(modes_dir)
kn_run2_write_tsv(data.frame(arm = rep(c("default", "oracle"), each = 2L), form = rep(c("S", "T"), 2L), data_sets = 140, failed_either = 1, compared = 139,
                             peaks_default = 0.1, peaks_form = 0.11, peaks_difference = 0.01, flat_default = 0, flat_form = 0, flat_difference = 0, evaluable = TRUE,
                             peaks_pass = TRUE, flat_pass = TRUE, verdict = "pass", partial = FALSE), file.path(modes_dir, "d5_modes_verdict.tsv"))
mfits <- data.frame(row_id = paste0("d5ttest-m", 1:6), dataset_id = paste0("d5ttest-m", 1:6), variant = c("MM-default", "MM-default", "MM-L2-S", "MM-L2-S", "MM-L2-T-nu7", "MM-L2-T-nu7"),
                    form = c("default", "default", "S", "S", "T", "T"), arm_key = c("default", "both", "default", "both", "oracle", "both"), rate_id = "lit1",
                    interval_days = 11, group = "chr", class_stratum = "chr", status = "ok", failed = FALSE, class = "single", stored_flat = FALSE,
                    self_return = TRUE, undetermined = FALSE, l2_starts = c(5L, 4L, 5L, 5L, 5L, NA), l2_error = c(NA, "wide failed", NA, NA, NA, NA), stringsAsFactors = FALSE)
mfits$failed[6L] <- TRUE
kn_run2_write_tsv(mfits, file.path(modes_dir, "d5_modes_fits.tsv"))
cells_file <- file.path(tmp_out, "truth_cells.tsv")
uc <- unique(ds[, c("condition_id", "design_id", "generator", "rate_id")])
kn_run2_write_tsv(data.frame(condition_id = uc$condition_id, design_id = uc$design_id, generator = uc$generator, measure = "fit",
                             rate_set = ifelse(uc$rate_id == "r1", "r1 control", "main"), label = "ok", stringsAsFactors = FALSE), cells_file)

# ---- 8. the tables: nd -----------------------------------------------------------------------------------------------------
cat("== 8. R/kn_d5t_tables.R nd\n")
tab_out <- file.path(tmp_out, "tables")
r <- child("kn_d5t_tables.R", c("nd", file.path(st_dir, "tasks_d5t_score_cal.tsv"), cells_file, "--label", "nd1", "--out", tab_out)); show(r, 12)
ndf <- file.path(tab_out, "nd1", "nd_for_freeze.tsv")
ok(r$status == 0L && file.exists(ndf), "stage nd: exit 0, nd_for_freeze.tsv written")
if (file.exists(ndf)) {
  nd <- utils::read.delim(ndf, stringsAsFactors = FALSE)
  ndc <- rd(file.path(tab_out, "nd1", "nd_cells.tsv"))
  ok(!anyNA(nd$nu) && setequal(unique(nd$nu), KD5$nu_grid) && is.numeric(nd$value) && !any(grepl("L2-S-cal|status", nd$item)),
     "A4: the --nd file holds the three nu only, numeric values, no status rows")
  ok(any(ndc$form == "L2-S-cal") && "status" %in% names(ndc), "A4: the L2-S-cal cells and the statuses stay in nd_cells.tsv")
  ok(identical(names(nd), c("nu", "cell", "arm", "item", "value")) && all(KD5$nu_grid %in% suppressWarnings(as.numeric(nd$nu))),
     "the --nd file has the reader's columns and a row for every nu of the grid (the two conditions of kn_d5_cal_freeze_problems)")
  probs <- kn_d5_cal_freeze_problems(data.frame(), list(empty_cells = 0L, status = "x"), list(empty_cells = 0L, status = "x"), character(0), NULL, nd, list(n = 1L, differ = 0L))
  ok(!any(grepl("N-d", probs)), "kn_d5_cal_freeze_problems (D6) raises no N-d problem on it")
  cl <- function(f, it) ndc[ndc$form == f & ndc$cell == "ctrl+flat" & ndc$arm == "oracle" & ndc$rate_set == "lit1-4" & ndc$item == it, , drop = FALSE]
  st5 <- cl("L2-T-nu5", "edge_rmse_ratio_d1")$status; st7 <- cl("L2-T-nu7", "edge_rmse_ratio_d1")$status; sS <- cl("L2-S-cal", "share_called_diff")$median
  ok(identical(st5, "fail") && identical(st7, "pass") && identical(sS, 0), sprintf("N-d: nu5 (slope 0.3) %s, nu7 %s; L2-S-cal share-called difference %s (moves nothing)", st5, st7, sS))
  ok(isTRUE(abs(nd$value[nd$nu == 7 & nd$cell == "ctrl+flat" & nd$arm == "oracle" & nd$item == "edge_rmse_ratio_d1"] - cl("L2-T-nu7", "edge_rmse_ratio_d1")$median) < 1e-12),
     "the --nd median equals the cell's")
  ok(any(nd$cell == "ctrl+flat r1" & nd$arm == "both"), "r1 is shown beside as its own cell (arm both)")
  long <- kn_d5_cal_long(list(tau = 14.1, raw = 14.0, status = "calibrated", cells = data.frame(cell = "C1", arm = "a", rate_id = "r", interval_days = 11, n_planned = 1, n = 1, a = 0,
                                                                                               count = 0, tau_cell = 1, meets = TRUE, missing = 0, default_error = 0, failed = 0)),
                         list(nu = 7, status = "calibrated", meets = c(`5` = FALSE, `7` = TRUE, `10` = TRUE),
                              cells = data.frame(nu = 7, cell = "C1", arm = "a", rate_id = "r", interval_days = 11, n_planned = 1, n = 1, a = 0, count = 0, meets = TRUE,
                                                 missing = 0, default_error = 0, failed = 0)),
                         list(), list(tau = 14.2, status = "calibrated"), nd, list(n = 1L, differ = 0L))
  ok(sum(grepl("^N-d nu", long$item)) == nrow(nd), "kn_d5_cal_long (D6) writes every row of the --nd file into section beside")
}

# ---- 9. the tables: d8 ------------------------------------------------------------------------------------------------------
cat("== 9. R/kn_d5t_tables.R d8\n")
targs <- c("d8", file.path(st_dir, "tasks_d5t_score_d8.tsv"), cells_file, "--modes", modes_dir, "--out", tab_out)
r <- child("kn_d5t_tables.R", c(targs, "--free-check", file.path(chk_dir, "planted"), "--label", "d8bad"))
ok(r$status != 0L && any(grepl("free check reads FAIL", r$out)), "d8 tables refused with a FAIL free check")
targs <- c(targs, "--free-check", file.path(chk_dir, "clean2"))
r <- child("kn_d5t_tables.R", c(targs, "--label", "d8a")); show(r, 14)
vS <- file.path(tab_out, "d8a", "d8_verdict_L2-S.tsv"); vT <- file.path(tab_out, "d8a", "d8_verdict_L2-T-nu7.tsv")
ok(r$status == 0L && file.exists(vS) && file.exists(vT), "stage d8: exit 0, one verdict file per form")
if (file.exists(vS) && file.exists(vT)) {
  a8 <- rd(vS); b8 <- rd(vT)
  ok(a8$value[a8$check == "D8"] == "PASS", sprintf("L2-S passes D8 (%d deciding items)", sum(a8$decides)))
  fo <- b8[b8$check == "crossed" & b8$decides, ]
  ok(b8$value[b8$check == "D8"] == "FAIL" && fo$status[grepl("overshoot", fo$item)] == "fail" && fo$status[grepl("gD", fo$item)] == "pass",
     "L2-T-nu7 fails D8 by reading A item 2 only (form + O-L2 at R-large 1.2 > 1.15; gD = 0.2 passes)")
  ok(any(grepl("8.3 T1", a8$item)) && !any(grepl("8.3 T1", b8$item)), "the T1 reproduction is an item of L2-S only")
  md <- rd(file.path(tab_out, "d8a", "d8_modes.tsv"))
  ok(md$n_short_l2_starts_default[md$form == "L2-S" & md$arm == "default"] == 1L && md$n_short_l2_starts_default[md$form == "L2-S" & md$arm == "oracle"] == 1L &&
     md$n_short_l2_starts_form[md$form == "L2-T-nu7" & md$arm == "oracle"] == 0L, "F12: the fits with short L2 starts per arm (a failed fit is not counted)")
  cl <- rd(file.path(tab_out, "d8a", "d8_cells.tsv"))
  g0 <- cl$median[cl$form == "L2-S" & cl$item == "g0" & cl$arm == "oracle"]
  ok(abs(g0 - 0.4) < 0.01 && any(cl$status == "not evaluable"), sprintf("g0 of L2-S = %.3f (slope 1.0 - 0.6); r1 cells not evaluable (3 base landscapes)", g0))
  ev <- rd(file.path(tab_out, "d8a", "l2_events.tsv"))
  ok(any(ev$variant == "L2-S" & ev$by == "group" & ev$level == "chr" & ev$n_true_driver == ev$n_chromosomes & ev$n_chromosomes > 0),
     "beside: the moved chromosomes in chr are true drivers (from the truth object)")
}
write_tie(list(time = "rewritten"))
r <- child("kn_d5t_tables.R", c(targs, "--label", "d8tie"))
ok(r$status != 0L && any(grepl("another ledger tie", r$out)), "d8 tables refused when the tie changed after the score table was made")
write_tie()

# ---- 10. cell kinds, reading A and the choice of 9.3, in process ------------------------------------------------------------
cat("== 10. cell kinds (R/kn_d5t_table_lib.R)\n")
st <- readRDS(file.path(tab_out, "d8a", "stats.rds"))
planned <- kd4_planned(stabs$d8); planned$group <- km_group_of(planned$condition_id); planned$interval_days <- stabs$d8$interval_days
or13 <- kd5t_rows(st, "oracle", "lit1-3"); po <- kd5t_rows(planned, "oracle", "lit1-3")
k <- function(x) paste("d5|test", x, sep = "|")
ok(kd5t_cell(or13, po, "L2-S", "default", "r_large_all", "gain", 0.10, k(1), "chr")$status == "pass", "gain: median 0.4 >= 0.10, interval above 0: pass")
ok(kd5t_cell(or13, po, "L2-S", "default", "r_large_all", "diff_gt", 0.5, k(2), "chr")$status == "fail", "diff_gt: 0.4 > 0.5 fails")
ok(kd5t_cell(or13, po, "L2-S", "default", "rmse_d1", "ratio_max", 1.02, k(3), "chr")$status == "pass", "ratio_max: a lower RMSE passes")
ok(kd5t_cell(or13, po, "default", "L2-S", "rmse_d1", "ratio_max", 1.02, k(4), "chr")$status == "fail", "ratio_max: the reverse (higher RMSE) fails")
ok(kd5t_cell(or13, po, "L2-S+O-L2", "O-L2", "r_large_all", "diff_max", 0.01, k(5), "chr")$status == "pass", "diff_max: 0 <= 0.01 passes")
ok(kd5t_cell(or13, po, "L2-S+O-L2", "O-L2", "r_large_all", "diff_min", NA_real_, k(6), "chr")$status == "not evaluable", "no threshold (g0 not finite): not evaluable")
few <- or13[or13$base_id %in% unique(or13$base_id)[1:8], ]
ok(kd5t_cell(few, po, "L2-S", "default", "r_large_all", "gain", 0.10, k(7), "chr")$status == "not evaluable", "8 base landscapes: not evaluable")
ok(kd5t_level_cell(or13, po, "L2-T-nu7+O-L2", "r_large_all", 1.15, k(8), "chr")$status == "fail", "level_max: R-large 1.2 of form + O-L2 > 1.15 fails")
st2 <- st; i <- st2$variant == "L2-T-nu7+O-L2"; st2$r_large_all[i] <- st2$r_large_all[i] - 0.25     # R-large 0.95: gD = -0.05
cr <- kd5t_crossed_cells(st2, planned, "L2-T-nu7")
ok(cr$status[cr$item == "gD" & cr$arm == "oracle"] == "fail" && cr$status[cr$item == "overshoot" & cr$arm == "oracle"] == "pass",
   "reading A item 1: gD = -0.05 < -0.03 fails while the overshoot passes")
st3 <- st; i <- st3$variant == "L2-T-nu7"; st3$r_large_all[i] <- st3$r_large_all[i] - 0.25            # g0 <= 0
cr <- kd5t_crossed_cells(st3, planned, "L2-T-nu7")
ok(cr$status[cr$item == "g0" & cr$arm == "oracle"] == "fail", "g0 <= 0 does not pass (note 8.4)")
st4 <- st; i <- st4$variant == "L2-S+B7b"; st4$r_large_all[i] <- st4$r_large_all[i] - 0.15             # gB = 0.15 < 0.5 x 0.4
cr <- kd5t_crossed_cells(st4, planned, "L2-S")
ok(cr$status[cr$item == "gB" & cr$arm == "oracle"] == "fail" && abs(cr$threshold[cr$item == "gB" & cr$arm == "oracle"] - 0.2) < 0.01, "gB < 0.5 g0 fails (threshold 0.5 x g0)")
# A1: a modes verdict with form "T" only, read as text (a plain read makes the column logical)
mv1 <- file.path(tmp_out, "modes_T"); dir.create(mv1)
vt <- rd(file.path(modes_dir, "d5_modes_verdict.tsv")); vt <- vt[vt$form %in% c("T", TRUE), ]; vt$form <- "T"
kn_run2_write_tsv(vt, file.path(mv1, "d5_modes_verdict.tsv"))
ok(is.logical(utils::read.delim(file.path(mv1, "d5_modes_verdict.tsv"))$form), "A1: a plain read makes the form column logical")
mt <- kd5t_modes_rows(utils::read.delim(file.path(mv1, "d5_modes_verdict.tsv"), colClasses = "character"),
                      utils::read.delim(file.path(modes_dir, "d5_modes_fits.tsv"), colClasses = "character"), "L2-T-nu7")
ok(nrow(mt) == 2L && all(mt$verdict == "pass"), "A1: read as text, the L2-T-only modes verdict gives both arms")
# A8: a D8 verdict without its null or crossed rows stops
cf8 <- rd(file.path(tab_out, "d8a", "d8_cells.tsv")); cf8 <- cf8[cf8$form == "L2-S", ]
md8 <- rd(file.path(tab_out, "d8a", "d8_modes.tsv")); md8 <- md8[md8$form == "L2-S", ]
fr <- list(verdict = "PASS", note = "", t1 = "PASS", t1_note = "")
vv <- kd5t_d8_verdict("L2-S", cf8, md8, fr)
ok(utils::tail(vv$check, 1L) == "D8" && utils::tail(vv$value, 1L) == "PASS", "A8: the full verdict (8 null, 4 crossed, 2 modes rows) builds and passes")
ok(grepl("A8", err_msg(kd5t_d8_verdict("L2-S", cf8[cf8$criterion != "N-d", ], md8, fr))) &&
   grepl("A8", err_msg(kd5t_d8_verdict("L2-S", cf8[cf8$criterion != "crossed", ], md8, fr))) &&
   grepl("A8", err_msg(kd5t_d8_verdict("L2-S", cf8, md8[1L, ], fr))), "A8: no null rows, no crossed rows or one modes row: stop")
gate <- kd4b_parse_gate(readLines(gate_file))
ok(kd5t_check_identity(st, gate, gate_sha, cal_sha, "d8")$n_l2 > 0L, "identity: the constructed d8 records pass")
s5 <- st; s5$fit_build_sha256[which(kd5t_is_l2(s5$variant))[1L]] <- "other"
ok(grepl("L2 build", err_msg(kd5t_check_identity(s5, gate, gate_sha, cal_sha, "d8"))), "identity: an L2 record of another build is refused")
s6 <- st; s6$fit_calibration_sha256[which(s6$variant == "L2-S")[1L]] <- NA
ok(grepl("calibration", err_msg(kd5t_check_identity(s6, gate, gate_sha, cal_sha, "d8"))), "identity: an L2-S D8 record without the frozen calibration's sha256 is refused")
s7 <- st; s7$gate_sha256[which(kd5t_is_l2(s7$variant))[1L]] <- "old-gate"
ok(grepl("another L2 gate", err_msg(kd5t_check_identity(s7, gate, gate_sha, cal_sha, "d8"))), "identity: an L2 record under another gate file is refused")
ok(identical(kd5t_keep(data.frame(form = c("L2-S", "L2-T-nu7"), criterion = "eligible", status = "pass", value = c(0.20, 0.195)))$kept, "L2-T-nu7"), "9.3: within 0.01, L2-T is kept")
ok(identical(kd5t_keep(data.frame(form = c("L2-S", "L2-T-nu7"), criterion = "eligible", status = "pass", value = c(0.25, 0.19)))$kept, "L2-S"), "9.3: the larger dev-G-1 median is kept")
ok(is.na(kd5t_keep(data.frame(form = "L2-S", criterion = "eligible", status = "fail", value = 0.3))$kept), "9.3: no eligible form, none kept")
h <- data.frame(rate_level = "lit1", arm = "oracle", variant = c("default", "L2-S"), n_error = c(1L, 2L), n_missing = 0L, share_code1 = c(0, 0.04), median_seconds = c(10, 25))
nc <- kd5t_dev_nc(h, "L2-S")
ok(nc$status[nc$item == "errors_and_missing"] == "fail" && nc$status[nc$item == "share_code1"] == "pass" && nc$status[nc$item == "median_seconds"] == "fail",
   "dev-N-c: more errors fails; code 1 +0.04 passes; 2.5 x seconds fails")

# ---- 11. the tables: de8 ----------------------------------------------------------------------------------------------------
cat("== 11. R/kn_d5t_tables.R de8\n")
r <- child("kn_d5t_tables.R", c("de8", file.path(st_dir, "tasks_d5t_score_de8.tsv"), cells_file, "--free-check", file.path(chk_dir, "de8"), "--modes", modes_dir,
                                "--d8", file.path(tab_out, "d8a"), "--out", tab_out, "--label", "de8a")); show(r, 14)
vf <- file.path(tab_out, "de8a", "de8_verdict.tsv")
ok(r$status == 0L && file.exists(vf), "stage de8: exit 0")
if (file.exists(vf)) {
  v9 <- rd(vf)
  ok(identical(sort(unique(v9$form)), "L2-S"), "only the form that passed D8 (L2-S) enters DE8 (note 9.3 item 1)")
  ok(v9$status[v9$criterion == "eligible"] == "pass", sprintf("L2-S eligible (%s)", paste(v9$criterion, v9$status, collapse = ", ")))
  ok(identical(readLines(file.path(tab_out, "de8a", "de8_kept.txt"))[1L], "L2-S"), "kept: L2-S (the only eligible form)")
  c9 <- rd(file.path(tab_out, "de8a", "de8_cells.tsv"))
  ok(all(c("dev-G-1", "dev-N-a", "dev-N-b", "dev-N-d", "dev-N-f beside") %in% c9$criterion) && any(c9$cell == "chr 11d"), "DE8 cells: G-1, N-a, N-b (11-day), N-d, fmix beside")
}

# ---- 11b. A10 and A9 ---------------------------------------------------------------------------------------------------
cat("== 11b. A10, A9\n")
d8b <- file.path(tmp_out, "d8copy"); dir.create(d8b); invisible(file.copy(list.files(file.path(tab_out, "d8a"), full.names = TRUE), d8b))
m8 <- rd(file.path(d8b, "manifest.tsv")); m8$sha256[basename(m8$file) == basename(KD5TIE$file)] <- strrep("0", 64); kn_run2_write_tsv(m8, file.path(d8b, "manifest.tsv"))
de8args <- c("de8", file.path(st_dir, "tasks_d5t_score_de8.tsv"), cells_file, "--free-check", file.path(chk_dir, "de8"), "--modes", modes_dir, "--out", tab_out)
r <- child("kn_d5t_tables.R", c(de8args, "--d8", d8b, "--label", "de8tie"))
ok(r$status != 0L && any(grepl("A10", r$out)), "A10: a D8 folder made under another tie is refused")
invisible(file.copy(file.path(tab_out, "d8a", "manifest.tsv"), d8b, overwrite = TRUE))
v8 <- rd(file.path(d8b, "d8_verdict_L2-S.tsv")); v8$note[1L] <- "edited"; kn_run2_write_tsv(v8, file.path(d8b, "d8_verdict_L2-S.tsv"))
r <- child("kn_d5t_tables.R", c(de8args, "--d8", d8b, "--label", "de8edit"))
ok(r$status != 0L && any(grepl("not the output", r$out)), "A10: an edited D8 verdict file is refused")
cal_orig <- readRDS(cfp); cal2 <- cal_orig; cal2$seconds <- 99; write_rec(cal2, cfp)
r <- child("kn_d5t_tables.R", c(targs, "--label", "d8a9"))
ok(r$status != 0L && any(grepl("changed after the free check", r$out)), "A9: an L2-S-cal record (not a row of the score table) changed after the free check: refused")
write_rec(cal_orig, cfp)

# ---- 12. static checks on every new file --------------------------------------------------------------------------------
cat("== 12. done\n")
cat(sprintf("RESULT: %d passed, %d failed\n", n_ok, fails))
quit(status = if (fails) 1L else 0L)
