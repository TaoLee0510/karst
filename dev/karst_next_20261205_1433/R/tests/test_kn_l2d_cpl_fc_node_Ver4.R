# test_kn_l2d_cpl_fc_node_Ver4.R (the node test of Ver3, run again for step L2D_C.F5r2: the score script, the job submitter and the job script are the Ver4 files, the protocol file is the one made again by hpc/l2d_cpl_fc_protocol_Ver4.sh; every other file is the Ver3 one) -- the node rule of note 6 from end to end, with TWO KINDS of node, for R2 and for C1, in fresh `Rscript --vanilla` processes on a small made-up mirror (step L2D_C.F4_fix2 of line L2d). A NEW file.
# Every case runs against the Ver2 files (it must fail there: N1, N2, S1, S2) and against the Ver3 files (it must pass).
#   C1, slot `first` (one reading): first reading (a difference -> KINDS), the kinds (--tag kinds: two kinds of the stored side's node -> OPEN, the index files), the collect step while rows wait (S1), the submission lines of the second half
#       through the FAKE sbatch (the index's rows files are relative to the study folder: N2), --eval-only on the two kinds, a rerun record on a node that was NOT in the first list, the read-back (N1: the node is to be looked up, not "of another
#       kind": exit 10, the nodes file, the next command; then the kinds extended and the read-back passes), the collect step.
#   C1, slot `all`, two parts that BOTH need the kinds (S2): the tagged readings of the parts have names of their own (--part K --of N with --rows-file).
#   R2 (the check set): the first reading, --tag kinds, the open list and its index (relative paths), the submission line of the rerun through the fake sbatch (--constraint, --check-sub), the rerun records made on a node that is not in
#       the kinds file, the read-back (--tag r2rerun): N1 as for C1.
# Two kinds of node: the new side's node is this Mac (kind kindA); the stored side's node is `mirrorA` (kindB) for one data set and `mirrorC` (kindC) for the other; the nodes of the reruns are `nodeZ1` and `nodeZ2`, which are in no first list.
# The reruns are simulated as the premise of the rule says: on a node of the stored side's kind the stored result comes out (the rerun's record is made equal to the stored one and its node is renamed). The bound of the node rule is 10% in this mirror
# (the mirror has 22 and 33 T; 2% would be 0): the libraries of the mirror are patched, nothing else. SYNTHETIC only. One R process at a time (the line's Mac lock is the caller's).
#   Rscript R/tests/test_kn_l2d_cpl_fc_node_Ver4.R      (KN_L2D_NODE_SCRATCH names the scratch folder; KN_L2D_NODE_RESUME=1 reuses the world of an earlier run)
args_ <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args_[grep("^--file=", args_)])))
study <- normalizePath(file.path(here, "..", ".."))
Sys.setenv(KN_STUDY = study)
SCR <- Sys.getenv("KN_L2D_NODE_SCRATCH", file.path(study, "results_local", "l2d_cpl_fc_dev", "node"))
rscript <- file.path(R.home("bin"), "Rscript")
n_ok <- 0L; fails <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L; invisible(p) }
`%||%` <- function(a, b) if (is.null(a)) b else a
suppressPackageStartupMessages(library(digest))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_run2_truth_lib.R", "kn_l2d_cpl_prefit_Ver2.R", "kn_l2d_cpl_fc_lib_Ver3.R", "kn_l2d_cpl_fc_units_Ver3.R", "kn_l2d_cpl_fc_make_tasks_Ver3.R"))
  source(file.path(study, "R", f))
seed_of <- function(...) strtoi(substr(digest::digest(paste(..., collapse = "|"), algo = "md5"), 1L, 6L), 16L)
source(file.path(here, "kn_l2d_cpl_fc_mirror_Ver3.R"))
resume <- nzchar(Sys.getenv("KN_L2D_NODE_RESUME", ""))
ms <- file.path(SCR, "ms"); if (!resume) { unlink(SCR, recursive = TRUE); dir.create(SCR, recursive = TRUE) }
nb <- 2L; n_ds <- nb * 11L + 11L; n_tim <- 22L; t_start <- Sys.time()
if (!resume) {
  mirror_study(ms, study, n_ds, n_tim)
  for (lib_nm in mirror_files) { lb <- file.path(ms, "R", lib_nm); x <- readLines(lb); k <- grep("node_rerun_pct = 2L", x, fixed = TRUE); stopifnot(length(k) == 1L); x[k] <- sub("node_rerun_pct = 2L", "node_rerun_pct = 10L", x[k], fixed = TRUE); writeLines(x, lb) }   # the bound of the node rule is 10% in the mirror
  W <- mirror_world(study, ms, bases = 160000L + seq_len(nb), special = list(), designs = function(bi, cid) if (bi != 1L) 1L else 1:2)
} else W <- list(ds = utils::read.delim(file.path(ms, "results_hpc", "l2d", MIRROR_LABEL, "tables", "l2d_cpl_datasets.tsv"), stringsAsFactors = FALSE), root = file.path(ms, "results_hpc", "l2d", MIRROR_LABEL))
ok(nrow(W$ds) == n_ds, sprintf("the mirror: %d data sets, built by stage C's own builders in %.0f s", n_ds, as.numeric(difftime(Sys.time(), t_start, units = "secs"))))
root <- W$root; L <- MIRROR_LABEL; tabs <- file.path(root, "tables"); run2 <- file.path(ms, "run2"); dir.create(run2, recursive = TRUE, showWarnings = FALSE)
alfak_real <- normalizePath(system.file(package = "alfakR"))
base_env <- c("KN_STUDY=", paste0("KN_RUN2_OUT=", run2), paste0("KN_RUN2_DATASETS=", file.path(root, "datasets")), paste0("KN_RUN2_POPULATIONS=", file.path(root, "populations")), paste0("KN_EXTRA_ALLOWED=", alfak_real, ":", file.path(ms, "lib_alfak_dev_f93b2d2")))
fresh <- function(script, args = character(), env = character()) {
  o <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(file.path(ms, "R", script)), vapply(args, shQuote, "")), stdout = TRUE, stderr = TRUE, env = c(base_env, env)))
  list(out = paste(o, collapse = "\n"), status = as.integer(attr(o, "status") %||% 0L))
}
task_env <- function(method, extra = character()) c(paste0("R_LIBS=", file.path(ms, "lib_alfak_dev_f93b2d2")), "KN_RUN2_KIND=forecast", paste0("KN_RUN2_METHOD=", method), "KN_RUN2_PLUGINS=R/kn_l2d_cpl_fc_plugins_Ver3.R", paste0("KN_L2D_CPL_OUT=", root),
                                                  "KN_MEM_TIER=8G", paste0("RVSIM_LIB=", file.path(ms, "lib_l2d_cpl_rvsim")), paste0("KN_CPL_CODE=", file.path(ms, "lib_l2d_cpl_code")), extra)
sc_env <- paste0("R_LIBS=", file.path(ms, "lib_alfak_dev_f93b2d2"))
rc_env <- task_env("ref_true_landscape")[-c(2:5)]
rd_tab <- function(f) utils::read.delim(f, stringsAsFactors = FALSE, colClasses = "character")
wtab <- function(x, f) { dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); utils::write.table(x, f, sep = "\t", quote = FALSE, row.names = FALSE) }
tb <- function(k) rd_tab(file.path(tabs, KL2F$tables[[k]]))
rel <- function(p) sub(paste0("^", normalizePath(ms), "/"), "", normalizePath(p, mustWork = FALSE))
host <- Sys.info()[["nodename"]]
V <- c(Ver2 = "Ver2", Ver3 = "Ver3")
SCV <- c(Ver2 = "Ver2", Ver3 = "Ver4")   # L2D_C.F5r2: the files that Ver4 replaces (score, job submitter, job)
# ---- the world: the plan, the axis check, the two protocol files (one per version: each lists its own files), T of every data set
if (!resume) {
  mt <- function(v, kind) fresh(sprintf("kn_l2d_cpl_fc_make_tasks_%s.R", v), c(kind, "--l2d-root", root, "--datasets", file.path(tabs, "l2d_cpl_datasets.tsv"), "--populations", file.path(tabs, "l2d_cpl_populations.tsv")))
  pl <- mt("Ver3", "plan"); if (pl$status != 0L) cat(pl$out, "\n"); ok(pl$status == 0L, "make-tasks plan (Ver3): the seven tables of the plan")
  mirror_prefit(root)
  for (v in c("Ver2", "Ver3")) { pw <- fresh(sprintf("kn_l2d_cpl_fc_make_tasks_%s.R", v), c("protocol", "--l2d-root", root)); if (pw$status != 0L) cat(pw$out, "\n")
    ok(pw$status == 0L && file.exists(file.path(root, "protocol_fc_sha256.txt")), sprintf("the protocol file is written from the fixed list of %s", v)); file.rename(file.path(root, "protocol_fc_sha256.txt"), file.path(root, sprintf("protocol_%s.txt", v)))
    if (v == "Ver3") {   # L2D_C.F5r2: the protocol file made again from the Ver4 list (the ruling file is copied in first), as the commands do it; the Ver4 scripts compare the protocol file with the Ver4 list
      dir.create(file.path(ms, "log"), showWarnings = FALSE); file.copy(file.path(study, "log", "ruling_l2d_cpl_fc_R2.txt"), file.path(ms, "log"), overwrite = TRUE)
      file.copy(file.path(root, "protocol_Ver3.txt"), file.path(root, "protocol_fc_sha256.txt"), overwrite = TRUE)
      pa <- system2("/opt/homebrew/bin/bash", c(shQuote(file.path(ms, "hpc", "l2d_cpl_fc_protocol_Ver4.sh")), "--l2d-root", file.path("results_hpc/l2d", MIRROR_LABEL), "--list", "hpc/l2d_cpl_fc_protocol_list_Ver4.txt"), stdout = TRUE, stderr = TRUE, env = paste0("KN_L2D_PROTOCOL_TEST_FIRST_SHA=", digest::digest(file = file.path(root, "protocol_Ver3.txt"), algo = "sha256")))
      ok(is.null(attr(pa, "status")), "the protocol file is made again by hpc/l2d_cpl_fc_protocol_Ver4.sh (Ver4 list, the first version kept)")
      file.rename(file.path(root, "protocol_fc_sha256.txt"), file.path(root, "protocol_Ver3.txt")); file.remove(file.path(root, "protocol_fc_sha256_first.txt")) } }   # L2D_C.F5r2
}
use <- function(v) file.copy(file.path(root, sprintf("protocol_%s.txt", v)), file.path(root, "protocol_fc_sha256.txt"), overwrite = TRUE)
use("Ver3")
if (!resume) for (k in c("ref_first", "ref_main")) {
  t <- tb(k); res <- vapply(seq_len(nrow(t)), function(i) fresh("kn_l2d_cpl_fc_task_Ver3.R", c(file.path(tabs, KL2F$tables[[k]]), t$task[i]), task_env("ref_true_landscape"))$status, 0L)
  ok(all(res == 0L), sprintf("%d task(s) of %s each exit 0", length(res), KL2F$tables[[k]]))
}
ut <- file.path(tabs, KL2F$tables[["units"]]); units <- tb("units"); sc_ver <- function(v, args) fresh(sprintf("kn_l2d_cpl_fc_score_%s.R", SCV[[v]]), args, sc_env)   # L2D_C.F5r2
dir.create(file.path(ms, "bk"), showWarnings = FALSE); if (!file.exists(file.path(ms, "bk", "truths"))) system2("cp", c("-R", shQuote(file.path(root, "truths")), shQuote(file.path(ms, "bk", "truths"))))
restore <- function() { unlink(file.path(root, "truths"), recursive = TRUE); system2("cp", c("-R", shQuote(file.path(ms, "bk", "truths")), shQuote(file.path(root, "truths")))); unlink(file.path(root, "fc_check", "c1_eval"), recursive = TRUE) }
kinds_tsv <- function(f, map) wtab(data.frame(node = names(map), kind = unname(map), features = unname(map), stringsAsFactors = FALSE), f)
# a difference in C1: the truth object's fitness at one karyotype that both hold is changed in the last digits; its run record names the stored side's node
perturb_truth <- function(did, node) {
  u <- units[units$dataset_id == did, ]; tf <- file.path(root, "truths", u$generator, paste0(did, "__truth.rds")); rec <- readRDS(tf); tg <- readRDS(kl2f_target_file(root, u$rate_id, did))
  both <- intersect(as.character(tg$ref_set$karyotype[tg$ref_set$viable %in% TRUE]), as.character(rec$truth$nodes$karyotype)); both <- both[!is.na(rec$truth$nodes$fitness[match(both, rec$truth$nodes$karyotype)])]
  stopifnot(length(both) > 0L); k <- match(both[1L], rec$truth$nodes$karyotype); rec$truth$nodes$fitness[k] <- rec$truth$nodes$fitness[k] + 1e-9
  kn_run2_atomic_rds(rec, tf); mw_runrec(tf, "ok", node = node); invisible(tf)
}
# the rerun on the stored side's kind: the evaluation comes out as the stored one; its node is a node that was in no first list
fake_eval <- function(did, node) {
  u <- units[units$dataset_id == did, ]; ef <- file.path(root, "fc_check", "c1_eval", paste0(did, "__eval.rds")); e <- readRDS(ef)
  tr <- readRDS(file.path(root, "truths", u$generator, paste0(did, "__truth.rds")))$truth$nodes; m <- match(e$ref_set$karyotype, tr$karyotype); v <- e$ref_set$viable %in% TRUE & !is.na(m)
  e$ref_set$fitness[v] <- tr$fitness[m[v]]; e$node <- node; kn_run2_atomic_rds(e, ef)
}
rc <- function(v, slot, out, extra = character()) fresh(sprintf("kn_l2d_cpl_fc_refcheck_%s.R", v), c("--l2d-root", root, "--units-table", ut, "--slot", slot, "--out", out, extra), rc_env)
collect <- function(v, slot, out) sc_ver(v, c("--refcheck-collect", "--l2d-root", root, "--units-table", ut, "--slot", slot, "--refcheck-dir", out, "--out", out))
fakehpc <- file.path(here, "fake_hpc_run_Ver3.sh"); FK <- file.path(SCR, "fake")
hpc <- function(script, args) { o <- system2("/opt/homebrew/bin/bash", c(shQuote(fakehpc), shQuote(ms), shQuote(FK), shQuote(script), vapply(args, shQuote, "")), stdout = TRUE, stderr = TRUE); list(out = paste(o, collapse = "\n"), status = as.integer(attr(o, "status") %||% 0L)) }
last_sb <- function(pat) { f <- file.path(FK, "sbatch.log"); if (!file.exists(f)) return(""); x <- readLines(f); x <- x[grepl(pat, x)]; if (length(x)) x[length(x)] else "" }
tbl_rel <- sprintf("results_hpc/l2d/%s/tables", L)
newout <- function(nm) { o <- file.path(ms, nm); unlink(o, recursive = TRUE); dir.create(o, recursive = TRUE); o }
# the submission line of the second half of C1, as the commands of the log give it: one eval-only job per kind of the stored side's node
submit_eval <- function(v, idx_file, slot) {
  ix <- rd_tab(idx_file); st <- integer(0); lines <- character(0)
  for (i in seq_len(nrow(ix))) {
    r <- hpc(sprintf("hpc/l2d_cpl_fc_job_submit_%s.sh", SCV[[v]]), c("refcheck", "--fc-label", L, "--queue", "xlarge", "--constraint", ix$kind[i], "--mem", "16G", "--estimate", "C1 second half, a test", "--", "--units-table", file.path(tbl_rel, KL2F$tables[["units"]]), "--slot", slot, "--eval-only", "--rows-file", ix$rows_file[i]))
    st <- c(st, r$status); lines <- c(lines, r$out)
  }
  list(status = st, out = paste(lines, collapse = "\n"))
}
pick2 <- function(slot) { u <- if (slot == "first") units[units$stage == "timing", ] else units; u }

# =====================================================================================================================================================================================
cat("\n== C1, slot first: two kinds of the stored side's node (kindB, kindC), the new side's node kindA ==\n")
for (v in V) {
  use(v); restore(); out <- newout(paste0("out_c1first_", v)); u1 <- pick2("first")$dataset_id
  d1 <- u1[1L]; d2 <- u1[2L]; perturb_truth(d1, "mirrorA"); perturb_truth(d2, "mirrorC")
  kf <- file.path(out, "kinds.tsv"); kinds_tsv(kf, c(setNames("kindA", host), mirrorA = "kindB", mirrorC = "kindC"))
  r1 <- rc(v, "first", out)
  x1 <- rd_tab(file.path(out, "l2d_cpl_fc_refcheck_first_1_of_1.tsv")); c1 <- x1[x1$item == "C1" & x1$dataset_id %in% c(d1, d2), ]
  ok(r1$status == 0L && all(grepl("^KINDS", c1$verdict)) && nrow(c1) == 2L && file.exists(file.path(out, "l2d_cpl_fc_refcheck_first_1_of_1_rows_kinds.txt")), sprintf("%s C1 first reading: two differences between two nodes, no kinds yet: KINDS, exit 0, the rows file written", v))
  nodes <- readLines(file.path(out, "l2d_cpl_fc_refcheck_first_1_of_1_nodes.txt")); ok(setequal(nodes, c(host, "mirrorA", "mirrorC")), sprintf("%s the node names for hpc/l2d_form_nodekinds.sh are the three nodes", v))
  r2 <- rc(v, "first", out, c("--tag", "kinds", "--rows-file", rel(file.path(out, "l2d_cpl_fc_refcheck_first_1_of_1_rows_kinds.txt")), "--node-kinds", kf))
  x2 <- rd_tab(file.path(out, "l2d_cpl_fc_refcheck_first_1_of_1_kinds.tsv")); ok(r2$status == 0L && all(grepl("^OPEN", x2$verdict[x2$item == "C1"])) && setequal(x2$kind_old[x2$item == "C1"], c("kindB", "kindC")), sprintf("%s --tag kinds: both rows OPEN (two kinds of the stored side's node), exit 0", v))
  idx_f <- file.path(out, "l2d_cpl_fc_refcheck_first_1_of_1_kinds_second_index.tsv"); idx <- rd_tab(idx_f)
  rel_ok <- !any(startsWith(idx$rows_file, "/")) && all(file.exists(file.path(ms, idx$rows_file)))
  if (v == "Ver2") ok(!rel_ok && nrow(idx) == 2L, "Ver2, N2: the index holds ABSOLUTE paths of the rows files (the defect)") else ok(rel_ok && nrow(idx) == 2L, "Ver3, N2: the index holds paths relative to the study folder, and the files are there")
  co <- collect(v, "first", out)
  if (v == "Ver2") ok(co$status == 1L && !grepl("WAITING", co$out), "Ver2, S1: only OPEN rows wait and the bound holds, the collect step exits 1 as for a stop, with no line of its own (the defect)")
  else ok(co$status == KL2F$exit_waiting && grepl("WAITING: 2 row\\(s\\) wait", co$out) && grepl("the bound holds", co$out), "Ver3, S1: only OPEN rows wait and the bound holds: a line of its own and exit 11")
  # the submission lines through the fake sbatch
  unlink(file.path(FK, "sbatch.log")); sub1 <- submit_eval(v, idx_f, "first")
  if (v == "Ver2") ok(all(sub1$status != 0L) && grepl("ARGS must be relative paths", sub1$out), "Ver2, N2: the job submitter refuses the absolute rows file of the index: `ARGS must be relative paths under KN_DIR` (the defect)")
  else { cl <- last_sb("script=l2d_cpl_fc_job_Ver4.sh"); ok(all(sub1$status == 0L) && grepl("constraint=kindC", last_sb("constraint=kindC")) && grepl("constraint=kindB", last_sb("constraint=kindB")) && grepl("qos=xlarge", cl) && grepl("time=04:00:00", cl), "Ver3, N2: both eval-only jobs (one per kind, --constraint kindB and kindC) are submitted through the fake sbatch, qos xlarge, 04:00:00") }
  # the second half runs (on this Mac) and makes the evaluation records; the nodes of the reruns are made nodes that no first list has
  for (i in seq_len(nrow(idx))) { r <- rc(v, "first", out, c("--eval-only", "--rows-file", idx$rows_file[i])); if (r$status != 0L) cat(r$out, "\n") }
  ok(all(file.exists(file.path(root, "fc_check", "c1_eval", paste0(c(d1, d2), "__eval.rds")))), sprintf("%s --eval-only: the evaluation records of the two rows are written", v))
  if (v == "Ver3") ok(file.exists(file.path(root, "fc_check", "c1_eval", paste0("node_", gsub("[^A-Za-z0-9._-]", "_", host), ".txt"))), "Ver3, N1: --eval-only writes the node it ran on (fc_check/c1_eval/node_<node>.txt) for the look-up step of the commands")
  fake_eval(d1, "nodeZ1"); fake_eval(d2, "nodeZ2")
  rows_open <- rel(file.path(out, "l2d_cpl_fc_refcheck_first_1_of_1_kinds_rows_open.txt"))
  r3 <- rc(v, "first", out, c("--tag", "second", "--rows-file", rows_open, "--node-kinds", kf)); second_f <- file.path(out, "l2d_cpl_fc_refcheck_first_1_of_1_second.tsv")
  if (v == "Ver2") ok(r3$status == 1L && grepl("different there too, or not made on the stored side's kind", r3$out) && !grepl("NODE KINDS NEEDED", r3$out), "Ver2, N1: the read-back of a rerun on a node that is not in the kinds file stops with `not made on the stored side's kind` although the evaluation is identical (the defect)")
  else {
    nm <- file.path(out, "l2d_cpl_fc_refcheck_first_1_of_1_second_nodes_missing.txt")
    ok(r3$status == KL2F$exit_nodekinds && grepl("NODE KINDS NEEDED", r3$out) && grepl("hpc/l2d_form_nodekinds.sh", r3$out) && file.exists(nm) && setequal(readLines(nm), c("nodeZ1", "nodeZ2")) && !file.exists(second_f), "Ver3, N1: the read-back finds nodes that are not in the kinds file: exit 10 of its own, the nodes written to a file, the next command named, no table written")
  }
  if (v == "Ver3") {
    kbad <- file.path(out, "kinds_bad.tsv"); kinds_tsv(kbad, c(setNames("kindA", host), mirrorA = "kindB", mirrorC = "kindC", nodeZ1 = "kindA", nodeZ2 = "kindC"))
    outb <- newout("out_c1first_Ver3_bad"); for (f in list.files(out, pattern = "^l2d_cpl_fc_refcheck_first", full.names = TRUE)) file.copy(f, outb); unlink(file.path(outb, basename(second_f)))
    rb <- rc(v, "first", outb, c("--tag", "second", "--rows-file", rows_open, "--node-kinds", kbad)); xb <- rd_tab(file.path(outb, basename(second_f)))
    ok(rb$status == 1L && any(grepl("ran on a node of kind kindA, not of the stored side's kind kindB", xb$verdict)), "Ver3: a rerun that really ran on another kind is a stop that says so (kind kindA, not kindB)")
    kinds_tsv(kf, c(setNames("kindA", host), mirrorA = "kindB", mirrorC = "kindC", nodeZ1 = "kindB", nodeZ2 = "kindC"))   # the look-up step: what `tail -n +2 >> kinds file` appends
    r4 <- rc(v, "first", out, c("--tag", "second", "--rows-file", rows_open, "--node-kinds", kf)); x4 <- rd_tab(second_f)
    ok(r4$status == 0L && all(grepl("^ok after the evaluation", x4$verdict[x4$item == "C1"])), "Ver3, N1: the kinds file extended by the look-up, the same read-back passes: ok after the evaluation on a node of the stored side's kind")
    co2 <- collect(v, "first", out); ok(co2$status == 0L && grepl("the node rule was needed for 2 of 22 T \\(bound 2\\)", co2$out), "Ver3: the collect step passes (the node rule was needed for 2 of 22 T, bound 2)")
  }
}

# =====================================================================================================================================================================================
cat("\n== C1, slot all: two parts that both need the kinds (S2) ==\n")
pops_all <- sort(unique(units$population_id), method = "radix"); part_of <- function(d) ((match(units$population_id[units$dataset_id == d], pops_all) - 1L) %% 2L) + 1L
ids_all <- units$dataset_id; pp <- vapply(ids_all, part_of, 0L); dA <- ids_all[pp == 1L][1L]; dB <- ids_all[pp == 2L][1L]
for (v in V) {
  use(v); restore(); out <- newout(paste0("out_c1all_", v)); perturb_truth(dA, "mirrorA"); perturb_truth(dB, "mirrorC")
  kf <- file.path(out, "kinds.tsv"); kinds_tsv(kf, c(setNames("kindA", host), mirrorA = "kindB", mirrorC = "kindC"))
  for (k in 1:2) { r <- rc(v, "all", out, c("--part", as.character(k), "--of", "2")); ok(r$status == 0L, sprintf("%s part %d of 2: first reading, exit 0", v, k)) }
  rk <- sprintf("l2d_cpl_fc_refcheck_all_%d_of_2_rows_kinds.txt", 1:2)
  ok(all(file.exists(file.path(out, rk))) && identical(readLines(file.path(out, rk[1L])), dA) && identical(readLines(file.path(out, rk[2L])), dB), sprintf("%s both parts name their data set for the kinds (part 1: the one of part 1, part 2: the one of part 2)", v))
  if (v == "Ver2") {
    t1 <- rc(v, "all", out, c("--part", "1", "--of", "2", "--tag", "kinds", "--rows-file", rel(file.path(out, rk[1L])), "--node-kinds", kf))
    t0 <- rc(v, "all", out, c("--tag", "kinds", "--rows-file", rel(file.path(out, rk[1L])), "--node-kinds", kf)); t2 <- rc(v, "all", out, c("--tag", "kinds", "--rows-file", rel(file.path(out, rk[2L])), "--node-kinds", kf))
    ok(t1$status != 0L && grepl("no --part and --of", t1$out) && t0$status == 0L && t2$status != 0L && grepl("a reading is never overwritten", t2$out), "Ver2, S2: --tag kinds with --part is refused, and without it the two parts' readings share one name (`all_1_of_1_kinds`): the second is refused as `exists` (the defect)")
  } else {
    for (k in 1:2) { r <- rc(v, "all", out, c("--part", as.character(k), "--of", "2", "--tag", "kinds", "--rows-file", rel(file.path(out, rk[k])), "--node-kinds", kf)); ok(r$status == 0L && file.exists(file.path(out, sprintf("l2d_cpl_fc_refcheck_all_%d_of_2_kinds.tsv", k))), sprintf("Ver3, S2: part %d, --tag kinds with --part %d --of 2: written under its own name, OPEN, exit 0", k, k)) }
    bad <- rc(v, "all", out, c("--part", "2", "--of", "2", "--tag", "second", "--rows-file", rel(file.path(out, rk[1L])), "--node-kinds", kf)); ok(bad$status != 0L && grepl("not rows of part 2 of 2", bad$out), "Ver3, S2: a rows file of part 1 under --part 2 is refused")
    co <- collect(v, "all", out); ok(co$status == KL2F$exit_waiting && grepl("WAITING: 2 row\\(s\\) wait", co$out), "Ver3, S1: two parts both OPEN, the bound holds (2 of 33, bound 3): exit 11")
    # the second half per kind over BOTH parts: the index files of the parts, one rows file per kind (the commands' correction 5)
    ix <- do.call(rbind, lapply(1:2, function(k) rd_tab(file.path(out, sprintf("l2d_cpl_fc_refcheck_all_%d_of_2_kinds_second_index.tsv", k)))))
    ok(all(!startsWith(ix$rows_file, "/")) && setequal(ix$kind, c("kindB", "kindC")), "Ver3, N2: the index files of both parts hold relative paths, one kind each")
    merged <- list(); for (kd in unique(ix$kind)) { f <- file.path(out, sprintf("second_rows_%s.txt", kd)); writeLines(unlist(lapply(file.path(ms, ix$rows_file[ix$kind == kd]), readLines)), f); merged[[kd]] <- f }
    wtab(data.frame(kind = names(merged), rows_file = vapply(merged, rel, ""), n = 1L), file.path(out, "merged_index.tsv"))
    unlink(file.path(FK, "sbatch.log")); sb <- submit_eval(v, file.path(out, "merged_index.tsv"), "all")
    ok(all(sb$status == 0L) && grepl("constraint=kindB", last_sb("constraint=kindB")) && grepl("constraint=kindC", last_sb("constraint=kindC")), "Ver3: the two eval-only jobs of slot all (one per kind, over both parts) are submitted through the fake sbatch")
    for (kd in names(merged)) { r <- rc(v, "all", out, c("--eval-only", "--rows-file", rel(merged[[kd]]))); if (r$status != 0L) cat(r$out, "\n") }
    fake_eval(dA, "nodeZ1"); fake_eval(dB, "nodeZ2")
    miss <- lapply(1:2, function(k) rc(v, "all", out, c("--part", as.character(k), "--of", "2", "--tag", "second", "--rows-file", rel(file.path(out, sprintf("l2d_cpl_fc_refcheck_all_%d_of_2_kinds_rows_open.txt", k))), "--node-kinds", kf)))
    ok(all(vapply(miss, function(z) z$status, 0L) == KL2F$exit_nodekinds) && all(file.exists(file.path(out, sprintf("l2d_cpl_fc_refcheck_all_%d_of_2_second_nodes_missing.txt", 1:2)))), "Ver3, N1: both parts' read-backs find the reruns' nodes missing from the kinds file: exit 10 each, a nodes file per part")
    cat_nodes <- sort(unique(unlist(lapply(1:2, function(k) readLines(file.path(out, sprintf("l2d_cpl_fc_refcheck_all_%d_of_2_second_nodes_missing.txt", k)))))))
    kinds_tsv(kf, c(setNames("kindA", host), mirrorA = "kindB", mirrorC = "kindC", nodeZ1 = "kindB", nodeZ2 = "kindC")); ok(identical(cat_nodes, c("nodeZ1", "nodeZ2")), "Ver3, N1: the missing nodes are the two of the reruns; the look-up appends their kinds")
    for (k in 1:2) { r <- rc(v, "all", out, c("--part", as.character(k), "--of", "2", "--tag", "second", "--rows-file", rel(file.path(out, sprintf("l2d_cpl_fc_refcheck_all_%d_of_2_kinds_rows_open.txt", k))), "--node-kinds", kf)); ok(r$status == 0L, sprintf("Ver3: part %d read back: exit 0", k)) }
    co2 <- collect(v, "all", out); ok(co2$status == 0L && grepl("the node rule was needed for 2 of 33 T \\(bound 3\\)", co2$out), "Ver3: the collect step of slot all passes: 33 data sets, two parts, the node rule was needed for 2 of 33 T (bound 3)")
  }
}

# =====================================================================================================================================================================================
cat("\n== R2: the check set, two kinds of the stored side's node ==\n")
src <- tb("fc_main"); src <- src[src$variant == "F-L2d-U0", ]; src$n_tp <- as.integer(src$n_tp); for (cn in c("beta_own", "beta_fit", "beta_forecast", "cutoff_day")) src[[cn]] <- as.numeric(src[[cn]])
src <- src[!duplicated(src$dataset_id), ][1:2, ]; r2ids <- src$dataset_id
ck <- kl2f_finish(list(kl2f_ref_rows(src, KL2F$purpose_check)), "check"); ck_f <- file.path(tabs, KL2F$tables[["check"]]); kn_run2_write_tsv(ck, ck_f); kl2f_mk_manifest(tabs, ck_f, file.path(tabs, "l2d_cpl_datasets.tsv"), nrow(ck))
set_runrec <- function(f, node, status = "ok") { rf <- paste0(f, ".run.tsv"); x <- if (file.exists(rf)) kn_run2_read_record(rf) else data.frame(item = character(0), value = character(0), stringsAsFactors = FALSE)
  set1 <- function(x, it, val) { if (it %in% x$item) x$value[x$item == it] <- val else x <- rbind(x, data.frame(item = it, value = val, stringsAsFactors = FALSE)); x }
  x <- set1(x, "status", status); x <- set1(x, "result_sha256", digest::digest(file = f, algo = "sha256")); x <- set1(x, "node", node); kn_run2_write_tsv(x, rf) }
# our side: the T of the check rows made under fc_check/; the stored side: package E's records (run2): copies of the label's T, the one of the first data set changed in one field
check_run <- function(extra = character()) for (i in seq_len(nrow(ck))) fresh("kn_l2d_cpl_fc_task_Ver3.R", c(ck_f, ck$task[i]), task_env("ref_true_landscape", extra))
make_stored <- function() {
  for (j in seq_along(r2ids)) { d <- r2ids[j]; tid <- kn_run2_fc_id(d, "ref_true_landscape", "both", "none")
    from <- kn_run2_out_file(root, list(kind = "forecast", method = "ref_true_landscape", rate_id = "lit2", row_id = tid)); to <- kn_run2_out_file(run2, list(kind = "forecast", method = "ref_true_landscape", rate_id = "lit2", row_id = tid))
    dir.create(dirname(to), recursive = TRUE, showWarnings = FALSE); file.copy(from, to, overwrite = TRUE); file.copy(paste0(from, ".run.tsv"), paste0(to, ".run.tsv"), overwrite = TRUE); dir.create(dirname(kl2f_target_file(run2, "lit2", d)), recursive = TRUE, showWarnings = FALSE); file.copy(kl2f_target_file(root, "lit2", d), kl2f_target_file(run2, "lit2", d), overwrite = TRUE)
    tg <- readRDS(kl2f_target_file(root, "lit2", d)); th <- ke4_target_horizons(tg); sf <- kl2f_score_file(run2, "T", "lit2", tid); dir.create(dirname(sf), recursive = TRUE, showWarnings = FALSE); saveRDS(list(units = kl2f_units_of(readRDS(from), tg, th$scored)), sf)
    rec <- readRDS(to); rec$beta_forecast <- rec$beta_forecast * (1 + 1e-12); kn_run2_atomic_rds(rec, to); set_runrec(to, c("mirrorA", "mirrorC")[j]) }   # a difference in one field; the stored node
}
for (v in V) {
  use(v); unlink(file.path(root, "fc_check"), recursive = TRUE); unlink(run2, recursive = TRUE); dir.create(run2, recursive = TRUE); make_stored(); check_run()
  out <- newout(paste0("out_r2_", v)); kf <- file.path(out, "kinds.tsv"); kinds_tsv(kf, c(setNames("kindA", host), mirrorA = "kindB", mirrorC = "kindC"))
  ch <- function(extra) sc_ver(v, c("--checks", "--l2d-root", root, "--tasks", ck_f, "--out", out, extra))
  if (v == "Ver3") {   # a reading without a tag that is given a kinds file that lacks a node: the look-up, not "unknown"
    outx <- newout("out_r2_Ver3_x"); kx <- file.path(outx, "kinds_partial.tsv"); kinds_tsv(kx, c(setNames("kindA", host), mirrorA = "kindB"))
    rx <- sc_ver(v, c("--checks", "--l2d-root", root, "--tasks", ck_f, "--out", outx, "--node-kinds", kx))
    ok(rx$status == KL2F$exit_nodekinds && grepl("NODE KINDS NEEDED", rx$out) && identical(readLines(file.path(outx, "l2d_cpl_fc_checks_first_nodes_missing.txt")), "mirrorC") && !file.exists(file.path(outx, "l2d_cpl_fc_checks.tsv")), "Ver3, N1: a first reading given a kinds file that lacks the node mirrorC: exit 10, the node written, no table")
  }
  r1 <- ch(character()); x1 <- rd_tab(file.path(out, "l2d_cpl_fc_checks.tsv"))
  ok(r1$status == 0L && sum(grepl("^KINDS", x1$verdict[x1$item == "R2"])) == 2L && all(x1$pass[x1$item == "S"] == "TRUE") && file.exists(file.path(out, "l2d_cpl_fc_checks_nodes.txt")), sprintf("%s R2 first reading: two differences between two nodes: KINDS, exit 0, the node names written; S passes", v))
  r2 <- ch(c("--tag", "kinds", "--node-kinds", kf)); x2 <- rd_tab(file.path(out, "l2d_cpl_fc_checks_kinds.tsv")); idx_f <- file.path(out, "l2d_cpl_fc_checks_open_r2_index.tsv"); idx <- rd_tab(idx_f)
  ok(r2$status == 0L && sum(grepl("^OPEN", x2$verdict)) == 2L && setequal(idx$kind, c("kindB", "kindC")), sprintf("%s R2 --tag kinds: both rows OPEN, one list of task numbers per kind of the stored side's node", v))
  rel_ok <- !any(startsWith(idx$list_file, "/")) && all(file.exists(file.path(ms, idx$list_file)))
  if (v == "Ver2") ok(!rel_ok, "Ver2, N2: the R2 index holds ABSOLUTE paths of the list files (the defect)") else ok(rel_ok, "Ver3, N2: the R2 index holds paths relative to the study folder, and the files are there")
  # the submission line of the rerun, as the commands give it (--list "$(cat list file)")
  unlink(file.path(FK, "sbatch.log")); lists <- character(0)
  for (i in seq_len(nrow(idx))) { lf <- if (startsWith(idx$list_file[i], "/")) idx$list_file[i] else file.path(ms, idx$list_file[i]); lists <- c(lists, readLines(lf))
    sbm <- hpc(sprintf("hpc/l2d_cpl_fc_submit_%s.sh", v), c("forecast", file.path(tbl_rel, KL2F$tables[["check"]]), "--fc-label", L, "--queue", "xlarge", "--mem", "8G", "--method", "ref_true_landscape", "--list", readLines(lf), "--constraint", idx$kind[i], "--check-sub", "r2rerun", "--lib", "lib_alfak_dev_f93b2d2", "--estimate", "R2 again, a test"))
    if (sbm$status != 0L) cat(sbm$out, "\n") }
  arr <- grep("name=kn2_l2d_cpl_fc_check", readLines(file.path(FK, "sbatch.log")), value = TRUE)
  ok(length(arr) == 2L && any(grepl("constraint=kindB", arr)) && any(grepl("constraint=kindC", arr)) && all(grepl("KN_L2D_CHECK_SUB=r2rerun", arr)) && all(grepl("qos=xlarge", arr)) && all(grepl("time=04:00:00", arr)), sprintf("%s the two rerun arrays (one per kind, --constraint, --check-sub r2rerun) go through the fake sbatch with qos xlarge and 04:00:00", v))
  # the reruns run (here) and make records under fc_check/r2rerun/; on a stored-kind node the stored result comes out, and the node is one that no first list has
  for (tk in as.integer(unlist(strsplit(lists, ",")))) fresh("kn_l2d_cpl_fc_task_Ver3.R", c(ck_f, tk), task_env("ref_true_landscape", "KN_L2D_CHECK_SUB=r2rerun"))
  for (j in seq_along(r2ids)) { d <- r2ids[j]; tid <- kn_run2_fc_id(d, "ref_true_landscape", "both", "none"); rr <- kn_run2_out_file(file.path(root, "fc_check", "r2rerun"), list(kind = "forecast", method = "ref_true_landscape", rate_id = "lit2", row_id = tid))
    stored <- kn_run2_out_file(run2, list(kind = "forecast", method = "ref_true_landscape", rate_id = "lit2", row_id = tid)); stopifnot(file.exists(rr)); file.copy(stored, rr, overwrite = TRUE); set_runrec(rr, c("nodeZ1", "nodeZ2")[j]) }
  r3 <- ch(c("--tag", "r2rerun", "--node-kinds", kf)); third_f <- file.path(out, "l2d_cpl_fc_checks_r2rerun.tsv")
  if (v == "Ver2") ok(r3$status == 1L && grepl("the rerun did not run on a node of the stored side's kind", r3$out) && !grepl("NODE KINDS NEEDED", r3$out), "Ver2, N1: the R2 read-back of a rerun on a node that is not in the kinds file stops with `the rerun did not run on a node of the stored side's kind` although the rerun is identical (the defect)")
  else {
    nm <- file.path(out, "l2d_cpl_fc_checks_r2rerun_nodes_missing.txt")
    ok(r3$status == KL2F$exit_nodekinds && grepl("NODE KINDS NEEDED", r3$out) && grepl("hpc/l2d_form_nodekinds.sh", r3$out) && file.exists(nm) && setequal(readLines(nm), c("nodeZ1", "nodeZ2")) && !file.exists(third_f), "Ver3, N1: the R2 read-back finds nodes that are not in the kinds file: exit 10 of its own, the nodes written, the next command named, no table written")
    kinds_tsv(kf, c(setNames("kindA", host), mirrorA = "kindB", mirrorC = "kindC", nodeZ1 = "kindB", nodeZ2 = "kindC")); r4 <- ch(c("--tag", "r2rerun", "--node-kinds", kf)); x4 <- rd_tab(third_f)
    ok(r4$status == 0L && all(grepl("^identical on a node of the stored side's kind", x4$verdict)) && nrow(x4) == 2L, "Ver3, N1: the kinds extended by the look-up, the same read-back passes: identical on a node of the stored side's kind (2 rows)")
  }
}
cat(sprintf("\nnode: %d passed, %d failed, %.0f s\n", n_ok, fails, as.numeric(difftime(Sys.time(), t_start, units = "secs"))))
quit(status = if (fails) 1L else 0L)
