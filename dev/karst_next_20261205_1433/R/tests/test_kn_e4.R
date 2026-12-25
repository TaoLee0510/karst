# Tests of step E4 (code): R/kn_e4_lib.R, R/kn_e4_plugins.R, R/kn_e4_task.R, R/kn_e4_make_score_table.R, R/kn_e4_score.R,
# R/kn_e4_tables.R, R/kn_e4_make_att_tables.R.
#   Rscript R/tests/test_kn_e4.R          (from anywhere; a few minutes; one R child process at a time)
# Works on SYNTHETIC target records and forecast run records in the formats of design/RECORD_SPEC.md (6, 7) and E1 10, under a
# temporary results root. Ids are made up ("e4test-..."), never ids of the design tables; the one exception is the planted sealed
# id of the guard test, taken from the guard's own lookup and never read. No population, data set, fit, forecast or score of the
# study is read. Child processes are the scripts themselves (each installs both guards). No forecast engine runs (the plug-in
# test replaces kn_e2_engine by a stub that returns the map it was given).
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
tmp_out <- file.path(tempdir(), "e4_test"); dir.create(tmp_out, recursive = TRUE)
Sys.setenv(KN_STUDY = study, KN_OUT = tmp_out)
source(file.path(study, "R", "kn_boot_guard.R"))
suppressPackageStartupMessages({ library(digest); library(transport) })
source(file.path(study, "R", "kn_split_guard.R"))
source(file.path(study, "R", "kn_run2_lib.R"))
source(file.path(study, "R", "kn_measures.R"))
source(file.path(study, "R", "kn_forecast_measures.R"))
source(file.path(study, "R", "kn_e4_lib.R"))
kn_split_guard_start()
stopifnot(isTRUE(kn_split_guard_active()))

fails <- 0L; n_ok <- 0L
last_out <- character(0)
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else { fails <<- fails + 1L; if (length(last_out)) cat(paste0("   | ", utils::tail(last_out, 6)), sep = "\n") } }
err_msg <- function(expr) tryCatch({ expr; "" }, error = function(e) conditionMessage(e))
child <- function(script, args, env = character(0)) {
  e <- c(paste0("KN_STUDY=", study), paste0("KN_OUT=", tmp_out), env)
  o <- suppressWarnings(system2("Rscript", c(file.path(study, "R", script), args), stdout = TRUE, stderr = TRUE, env = e))
  last_out <<- o
  list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), out = o)
}
run2_root <- file.path(tmp_out, "run2"); tdir <- file.path(run2_root, "tables"); dir.create(tdir, recursive = TRUE)
write_rec <- function(obj, file, status = "ok", extra_outputs = "") {
  kn_run2_atomic_rds(obj, file)
  kn_run2_write_tsv(kn_run2_info(row_id = basename(file), status = status, message = "", result_sha256 = digest::digest(file = file, algo = "sha256"),
                                 extra_outputs = extra_outputs), paste0(file, ".run.tsv"))
}
# the extra_outputs item of a true-landscape reference run: its target record and that record's sha256 (RECORD_SPEC 5)
ref_extra <- function(row) { tf <- ke4_target_file(run2_root, row); paste0(basename(tf), "=", digest::digest(file = tf, algo = "sha256")) }

# ---- synthetic data sets, targets and runs ------------------------------------------------------------------------------
make_ds <- function(cond, set, base, rate, design) {
  pid <- sprintf("e4test-%s-S%d-%s", gsub("[^A-Za-z0-9]", "", cond), base, rate)
  data.frame(dataset_id = paste0(pid, "__", design), population_id = pid, base_seed = base, condition_id = cond, set = set,
             rate_id = rate, generator = "abm_karst", design_id = design, split = "development", cutoff_day = 10, n_tp = 2L,
             beta_own = KR2$beta_levels[[rate]], stringsAsFactors = FALSE)
}
designs <- c("T2-i1-d1", "T2-i1-d2", "T2-i2-d1")
ds <- do.call(rbind, c(lapply(1:8, function(b) do.call(rbind, lapply(designs, function(d) make_ds("MG-J2-P4-g", "M-G patchy", 100 + b, c("lit1", "lit2")[1 + b %% 2], d)))),
                       lapply(1:2, function(b) make_ds("MG-J2-P4-g", "M-G patchy", 200 + b, "lit4", "T2-i1-d1"))))
G <- as.matrix(expand.grid(1:3, 1:3, 1:3, 1:3)); U <- apply(G, 1L, paste, collapse = ".")
dist_to <- function(k) rowSums(abs(sweep(G, 2L, k)))
make_target <- function(row, i) {
  set.seed(1000 + i)
  par <- stats::setNames(as.numeric(stats::rmultinom(1, 65, exp(-1.5 * dist_to(c(2, 2, 2, 2))))), U); par <- par[par > 0]
  speed <- 0.3 + 0.1 * (i %% 7)
  hz <- lapply(KE4$horizons, function(h) {
    p <- exp(-1.2 * dist_to(c(2, 2, 2, 2) + pmin(1, speed * h / 70) * c(1, 1, 0, 0)))
    tr <- stats::setNames(round(1e5 * p / sum(p)), U); tr <- tr[tr > 0]
    dr <- stats::setNames(as.numeric(stats::rmultinom(1, 640, tr)), names(tr)); dr <- dr[dr > 0]
    list(target_day = 10 + h, scored_forecast = TRUE, draw = dr, truth_on_U = tr, truth_out_cells = 0, truth_out_karyotypes = 0,
         S_size = length(U), truth_cells = sum(tr))
  })
  names(hz) <- as.character(KE4$horizons)
  list(dataset_id = row$dataset_id, parent = par, U = U, ref_set = data.frame(karyotype = U, fitness = 0.5, viable = TRUE), f0 = 0.5,
       horizons = hz, unscored_horizons = character(0))
}
# a forecast near the truth (quality 0.9) or near the parent ("karst-like", quality 0.1), on U; 5 equal replicates
make_run <- function(row, target, quality, method = row$method, variant = row$variant, arm = row$arm, extra = list()) {
  q <- lapply(as.character(KE4$horizons), function(h) {
    tr <- fm_on(target$horizons[[h]]$truth_on_U, U); pa <- fm_on(target$parent, U)
    v <- quality * tr / sum(tr) + (1 - quality) * pa / sum(pa); v <- v[v > 0]; v / sum(v)
  }); names(q) <- as.character(KE4$horizons)
  reps <- rep(list(q), 5L)
  list(dataset_id = row$dataset_id, method = method, arm = arm, variant = variant, beta_fit = row$beta_fit, beta_forecast = row$beta_forecast,
       fit_ids = data.frame(fit_id = character(0), sha256 = character(0)), map = data.frame(k = U, mean = 0.5), x0 = NULL, start_share = 1,
       engine = list(build = list(package = "test")), replicates = reps, q = q, status = c(`11` = "ok", `26` = "ok", `70` = "ok"),
       run_status = "ok", message = "", extra = extra)
}
quality_of <- function(method, variant = "none") {
  if (method %in% c("alfak-dev", "alfak-main", "ref_true_landscape")) return(if (method == "alfak-main") 0.8 else 0.9)
  if (method == "ref_neutral") return(0.05)
  if (variant == "L_in") return(0.92)
  0.1
}

cat("== 1. ids, the arm rule, the score table ==\n")
p <- ke4_parse_fit_id(c("abm_karst__G-w0p2__S165001__lit1__T2-i1-d1__fit__alfak-dev__default__default", "x__y__fit__karst__both__O-L1_B7b"))
ok(identical(p$method, c("alfak-dev", "karst")) && p$dataset_id[1] == "abm_karst__G-w0p2__S165001__lit1__T2-i1-d1" && p$tag[2] == "O-L1_B7b",
   "fit ids are read from their end (data set ids hold '__')")
fc <- kn_run2_table_forecast_baseline(ds)
ok(grepl("arm rule", err_msg(ke4_assert_arms(transform(fc[fc$method == "karst", ][1, ], arm = "both")))), "arm 'both' at lit1 is refused (both only at r1 and for the true landscape)")
ok(grepl("arm rule", err_msg(ke4_assert_arms(data.frame(rate_id = "r1", method = "karst", variant = "R_fit", arm = "mixed", row_id = "x")))), "a rate item at r1 is refused")
kn_run2_write_tsv(fc, file.path(tdir, "tasks_run2_forecast_baseline.tsv"))
r <- child("kn_e4_make_score_table.R", c("--out", tdir, "--name", "tasks_e4_score_baseline", "--no-change", file.path(tdir, "tasks_run2_forecast_baseline.tsv")))
ok(r$status == 0L, sprintf("score table builder: exit 0 (%s)", utils::tail(r$out, 1)))
sc <- kn_split_guard_start(file.path(tdir, "tasks_e4_score_baseline.tsv")); sc$fit_ids[is.na(sc$fit_ids)] <- ""
ok(nrow(sc) == nrow(fc) + nrow(ds) && max(sc$chunk) == nrow(ds) && sum(sc$method == "no_change") == nrow(ds) && all(table(sc$chunk) == table(sc$chunk)[1]),
   sprintf("one score row per run (%d) plus one 'no change' per data set (%d); one chunk per data set", nrow(fc), nrow(ds)))
mf <- utils::read.delim(file.path(tdir, "tasks_e4_score_baseline.manifest.tsv"), stringsAsFactors = FALSE)
ok(any(mf$role == "output" & basename(mf$file) == "tasks_e4_score_baseline.tsv"), "the manifest names the table")

cat("== 2. score step: one score per run, skip, missing run, failed run, defect, code hash, sealed row ==\n")
targets <- list()
for (i in seq_len(nrow(ds))) {
  row <- ds[i, ]; tg <- make_target(row, i); targets[[row$dataset_id]] <- tg
  tf <- ke4_target_file(run2_root, row); kn_run2_atomic_rds(tg, tf)
}
fcr <- fc
for (i in seq_len(nrow(fcr))) {
  row <- fcr[i, ]; tg <- targets[[row$dataset_id]]
  write_rec(make_run(row, tg, quality_of(row$method)), ke4_fc_file(run2_root, row$method, row$rate_id, row$row_id),
            extra_outputs = if (row$method == "ref_true_landscape") ref_extra(row) else "")
}
code_hash <- { r <- child("kn_e4_score.R", "--code-hash"); r$out[1] }
ok(grepl("^[0-9a-f]{64}$", code_hash), "--code-hash prints one sha256")
st_tab <- file.path(tdir, "tasks_e4_score_baseline.tsv")
# chunk 1: make one run "failed" (an outcome) and one run missing; chunk 2: a run with mass outside U (defect)
c1 <- sc[sc$chunk == 1L, ]
f_fail <- ke4_fc_file(run2_root, "alfak-main", c1$rate_id[1], c1$fc_id[c1$method == "alfak-main" & c1$arm == "default"])
rr <- readRDS(f_fail); rr$status[] <- "fit failed: test"; rr["q"] <- list(NULL); rr["replicates"] <- list(NULL); rr$run_status <- "error"; write_rec(rr, f_fail)
f_miss <- ke4_fc_file(run2_root, "ref_neutral", c1$rate_id[1], c1$fc_id[c1$method == "ref_neutral" & c1$arm == "default"])
file.rename(f_miss, paste0(f_miss, ".away")); file.rename(paste0(f_miss, ".run.tsv"), paste0(f_miss, ".run.tsv.away"))
r <- child("kn_e4_score.R", c(st_tab, 1), env = paste0("KN_CODE_HASH=", code_hash))
ok(r$status == 0L && any(grepl("1 run record\\(s\\) missing", r$out)), "chunk 1 scored; the missing run is not scored and is reported")
s_fail <- readRDS(ke4_score_file(run2_root, c1[c1$method == "alfak-main" & c1$arm == "default", ]))
ok(all(s_fail$units$status == "fit failed: test") && all(is.na(s_fail$units$log_score)), "a failed run: its outcome per horizon, no measures")
s_nc <- readRDS(ke4_score_file(run2_root, c1[c1$method == "no_change", ]))
row_k <- c1[c1$method == "karst" & c1$arm == "default", ]; s_k <- readRDS(ke4_score_file(run2_root, row_k))
tg1 <- targets[[c1$dataset_id[1]]]
m_ref <- fm_unit_measures(tg1$parent, tg1$horizons[["26"]]$draw, make_run(row_k, tg1, 0.1)$q[["26"]], tg1$horizons[["26"]]$truth_on_U, 0, length(U))
ok(isTRUE(all.equal(s_k$units$log_score[2], m_ref$log_score)) && isTRUE(all.equal(s_k$units$pred0[2], m_ref$pred0)) && s_nc$units$pred0[1] == 0,
   "the measures are E1's fm_unit_measures (log score, pred0); 'no change' has pred0 0")
ok(length(list.files(dirname(ke4_score_file(run2_root, row_k)), pattern = "__score.rds$")) >= 1 && startsWith(basename(ke4_score_file(run2_root, row_k)), row_k$fc_id),
   "score files are named by the run id (<forecast id>__score.rds)")
r <- child("kn_e4_score.R", c(st_tab, 1), env = paste0("KN_CODE_HASH=", code_hash))
ok(r$status == 0L && any(grepl("scored, [0-9]+ existed", r$out)) && any(grepl(" 0 scored", r$out)), "a second run skips every verified score")
c2 <- sc[sc$chunk == 2L, ]
f_def <- ke4_fc_file(run2_root, "karst", c2$rate_id[1], c2$fc_id[c2$method == "karst" & c2$arm == "default"])
rd <- readRDS(f_def); rd$q[["11"]] <- c(rd$q[["11"]] * 0.9, `9.9.9.9` = 0.1); write_rec(rd, f_def)
r <- child("kn_e4_score.R", c(st_tab, 2), env = paste0("KN_CODE_HASH=", code_hash))
ok(r$status == 1L && any(grepl("DEFECT", r$out)), "a run with mass outside U: a defect record, the task exits 1 (E1 1.1)")
r <- child("kn_e4_score.R", c(st_tab, 2), env = paste0("KN_CODE_HASH=", code_hash))
ok(r$status == 1L && any(grepl("DEFECT \\(existing score record\\)", r$out)) && any(grepl("1 defect\\(s\\)", r$out)),
   "F1: a second run of the defect chunk counts the existing defect record again and exits 1 (no silent exit 0)")
r <- child("kn_e4_tables.R", c("--step", "check", "--table", st_tab, "--label", "check_f1"))
dl <- utils::read.delim(file.path(run2_root, "e4_tables", "check_f1", "baseline__defects.tsv"), stringsAsFactors = FALSE)
ok(r$status == 0L && nrow(dl) == 1L && dl$chunk == 2L && grepl("^defect", dl$defect) && any(grepl("1 score record\\(s\\) with a defect", r$out)),
   "F1: the check step lists every defect record (baseline__defects.tsv)")
r <- child("kn_e4_missing.R", c(st_tab, "--no-sacct", "--no-sacct", "--tasks", "1-3", "--label", "f3a"))
fr <- utils::read.delim(file.path(run2_root, "failed", "tasks_e4_score_baseline__f3a__rows.tsv"), stringsAsFactors = FALSE)
fs <- utils::read.delim(file.path(run2_root, "failed", "tasks_e4_score_baseline__f3a__summary.tsv"), stringsAsFactors = FALSE)
ok(r$status == 0L && identical(sort(fr$task), c(2L, 3L)) && fr$class[fr$task == 2L] == "defect" && isTRUE(fr$final[fr$task == 2L]) &&
   fr$class[fr$task == 3L] == "not_submitted" && all(grepl("^score\\|", fs$group[-1])) && any(grepl("DEFECT in 1 chunk", r$out)),
   "F3: kn_e4_missing.R on a score table classifies chunks (1 ok, 2 defect = final, 3 never submitted); groups score|<group>|<level>")
sf_st <- file.path(tmp_out, "f3_sacct.txt"); jf_st <- file.path(tmp_out, "f3_jobs.tsv")
writeLines(c("7001_3|OUT_OF_MEMORY|8G|0:125", "7001_1|COMPLETED|8G|0:0"), sf_st); writeLines("7001\t0\t1", jf_st)
r <- child("kn_e4_missing.R", c(st_tab, sf_st, jf_st, "--tasks", "1-3", "--label", "f3b"))
rr3 <- utils::read.delim(file.path(run2_root, "failed", "tasks_e4_score_baseline__f3b__reruns.tsv"), stringsAsFactors = FALSE, colClasses = "character")
ok(r$status == 0L && nrow(rr3) == 1L && rr3$reason == "oom" && rr3$tier == "16G" && rr3$tasks == "3" && any(grepl("rerun oom at 16G: 1 task\\(s\\): 3", r$out)),
   "F3: a score chunk killed for memory at 8G is listed alone for a rerun at 16G (chunk numbers)")
write_rec(make_run(c2[c2$method == "karst" & c2$arm == "default", ], targets[[c2$dataset_id[1]]], 0.1), f_def)
r <- child("kn_e4_score.R", c(st_tab, 2), env = c(paste0("KN_CODE_HASH=", code_hash), "KN_SUPERSEDE=1"))
ok(r$status == 0L, "... rescored once the run is right (KN_SUPERSEDE=1)")
r <- child("kn_e4_score.R", c(st_tab, 3), env = "KN_CODE_HASH=0000")
ok(r$status == 1L && any(grepl("code hash", r$out)), "a task whose code hash differs from the array's stops")
lk <- .ksg_lookup(); sealed_id <- lk$sealed_ids[1L]
bad <- sc[sc$chunk == 1L, ][1L, ]; bad$dataset_id <- sealed_id; bad$fc_id <- paste0(sealed_id, "__fc__karst__default__none"); bad$row_id <- paste0(bad$fc_id, "__score")
bad$chunk <- max(sc$chunk) + 1L; bad$task <- max(sc$task) + 1L
kn_run2_write_tsv(rbind(sc, bad), file.path(tmp_out, "bad_dev.tsv"))
r <- child("kn_e4_score.R", c(file.path(tmp_out, "bad_dev.tsv"), bad$chunk), env = paste0("KN_CODE_HASH=", code_hash))
ok(r$status == 1L && any(grepl("contradicts the design tables", r$out)), "a score table whose 'development' row names a sealed id is refused at the start")
bad$split <- "sealed"; kn_run2_write_tsv(rbind(sc, bad), file.path(tmp_out, "bad_sealed.tsv"))
r <- child("kn_e4_score.R", c(file.path(tmp_out, "bad_sealed.tsv"), bad$chunk), env = paste0("KN_CODE_HASH=", code_hash))
ok(r$status == 1L && any(grepl("no development row", r$out)), "a row labelled sealed is never a row of the score step")
# F9: the target record and its true-landscape run (chunk 3)
c3 <- sc[sc$chunk == 3L, ]; ref3 <- ke4_true_ref_file(run2_root, c3[1, ]); tf3 <- ke4_target_file(run2_root, c3[1, ])
rec3 <- utils::read.delim(paste0(ref3, ".run.tsv"), stringsAsFactors = FALSE, colClasses = "character"); bak3 <- rec3
rec3$value[rec3$item == "extra_outputs"] <- paste0(basename(tf3), "=", strrep("0", 64)); kn_run2_write_tsv(rec3, paste0(ref3, ".run.tsv"))
r <- child("kn_e4_score.R", c(st_tab, 3), env = paste0("KN_CODE_HASH=", code_hash))
ok(r$status == 1L && any(grepl("extra_outputs", r$out)), "F9: a target record whose sha256 is not the one in its reference run's extra_outputs stops (exit 1)")
kn_run2_write_tsv(bak3, paste0(ref3, ".run.tsv")); file.rename(tf3, paste0(tf3, ".away"))
r <- child("kn_e4_score.R", c(st_tab, 3), env = paste0("KN_CODE_HASH=", code_hash))
ok(r$status == 1L && any(grepl("completed ok but its target record is missing", r$out)), "F9: a reference run of status ok without its target record stops (exit 1), no 'no target record' outcomes")
file.rename(paste0(tf3, ".away"), tf3)
ok(!file.exists(ke4_score_file(run2_root, c3[c3$method == "karst", ][1, ])), "F9: ... and no score record was written for that chunk")
# put the missing run back and score every chunk
file.rename(paste0(f_miss, ".away"), f_miss); file.rename(paste0(f_miss, ".run.tsv.away"), paste0(f_miss, ".run.tsv"))
st <- vapply(sort(unique(sc$chunk)), function(k) child("kn_e4_score.R", c(st_tab, k), env = paste0("KN_CODE_HASH=", code_hash))$status, 0L)
ok(all(st == 0L), sprintf("every chunk scored (%d chunks)", length(st)))

cat("== 3. pure rules on constructed tables: deficit pass/fail, cross-fitting, cause rule, lit4 out ==\n")
mk_units <- function(n_base = 8, n_ds = 3, d_karst = -0.3, seed = 1) {
  set.seed(seed)
  do.call(rbind, lapply(seq_len(n_base), function(b) do.call(rbind, lapply(seq_len(n_ds), function(d) do.call(rbind, lapply(KE4$horizons, function(h) {
    base <- stats::runif(1, 0.5, 2) * h / 26
    ls_a <- -2 + stats::rnorm(1, 0, 0.05)
    data.frame(unit_id = sprintf("b%d-d%d|%d", b, d, h), base_id = as.character(b), horizon = h, rate_level = "lit1", n_tp = 2L,
               method = c("karst", "alfak-dev", "alfak-main"), arm = "default", status = "ok", truth_valid = TRUE,
               log_score = c(ls_a + d_karst, ls_a, ls_a - 0.1), base = base,
               pred0 = c(1, base * 0.9, base * 0.8) + stats::rnorm(3, 0, 0.01), stringsAsFactors = FALSE)
  }))))))
}
uu <- mk_units()
pb <- as.character(1:8)
d1 <- fm_deficit(uu, "patchy|lit12", "default", pb, "log_score")
ok(isTRUE(d1$deficit) && d1$ci_high < 0, "a constructed deficit (KARST 0.3 nat worse) is found on the log score")
d2 <- fm_deficit(mk_units(d_karst = 0.05), "patchy|lit12", "default", pb, "log_score")
ok(identical(d2$deficit, FALSE), "no deficit when KARST is better")
d3 <- fm_deficit(uu, "patchy|lit12", "default", pb, "fig2d")
ok(isTRUE(d3$deficit), "KARST's constant predicted distance gives rho 0: a Fig. 2d deficit against builds that rank")
ch <- fm_choose_comparator(uu, "g", pb, "log_score"); folds <- attr(ch, "folds")
f1 <- names(folds)[folds == 1L]
uu2 <- uu; sel <- uu2$base_id %in% f1 & uu2$method == "alfak-main"; uu2$log_score[sel] <- uu2$log_score[sel] + 5
ch2 <- fm_choose_comparator(uu2, "g", pb, "log_score")
ok(identical(ch[f1], ch2[f1]) && all(ch2[names(folds)[folds == 2L]] == "alfak-main"),
   "cross-fitting: changing fold 1's scores leaves fold 1's comparator unchanged and changes fold 2's (no score used twice)")
item_good <- uu[uu$method == "karst", ]; item_good$method <- "L_in"; item_good$log_score <- uu$log_score[uu$method == "alfak-dev"]
item_bad <- uu[uu$method == "karst", ]; item_bad$method <- "S"; item_bad$log_score <- item_bad$log_score + 0.02
cg <- fm_cause(rbind(uu, item_good), "L_in", ch, "patchy|lit12", "default", "log_score")
cb <- fm_cause(rbind(uu, item_bad), "S", ch, "patchy|lit12", "default", "log_score")
ok(isTRUE(cg$goes_on) && cg$psi >= 0.5 && !isTRUE(cb$goes_on) && cb$psi < 0.5, "cause rule: an item that removes the deficit goes on; one that removes 7% does not")
ub <- data.frame(unit_id = "x|11", base_id = "1", horizon = 11, method = "karst", arm = "oracle", variant = "none", stringsAsFactors = FALSE)
ok(nrow(ke4_item_rows(ub, ub[0, ], "R_both")) == 1L && ke4_item_rows(ub, ub[0, ], "R_both")$method == "R_both", "R-both rows are the oracle KARST rows with their own method label")
ok(identical(fm_decides(c("lit3", "lit4", "r1")), c(TRUE, FALSE, TRUE)), "lit4 never decides (lit34 = lit3)")
sm <- data.frame(method = "karst", horizon = 11, base_id = c("1", "1", "1", "2"), status = "ok", truth_valid = TRUE, ratio = c(1, 2, 3, 10),
                 win_overlap = c(1, 0, 1, 1), win_cosine = c(0, 0, 0, 1), win_euclidean = 1, win_wasserstein = c(1, NA, 1, 1), w1_failed = c(FALSE, TRUE, FALSE, FALSE))
ms <- ke4_method_summary(sm, "g", "default", "verdict")
ok(nrow(ms) == 1L && ms$ratio_median_of_base_medians == 6 && ms$share_beats_parent_overlap == 0.75 && ms$share_beats_parent_cosine == 0.25 &&
   ms$share_beats_parent_wasserstein == 1 && ms$n_w1_failed == 1L, "F10: per method: share beating the parent (E1 2.3) and the ratio as median per base landscape, then median (E1 2.6: 6, not the mean)")
ok(KE4$bound_fc == 2L * 10164L + 4L * 14344L + 11736L && KE4$bound_fc == 89440L && KE4$bound_h_extra == 14344L, "F5: the forecast bound is 89,440 (+ at most 14,344 H runs)")
tk <- data.frame(set = "M-G patchy", rate_id = rep(c("lit1", "lit2"), each = 20), method = "karst", variant = "none", arm = "default")
mt <- ke4_missing_table(tk, c(rep("", 19), KE4$missing_reason, rep("", 18), rep(KE4$missing_reason, 2)))
ok(nrow(mt) == 2L && identical(mt$n_missing, c(1L, 2L)) && identical(mt$over, c(FALSE, TRUE)), "F4: missing runs by cell; 1 of 20 is not above 5%, 2 of 20 is")
ok(ke4_table_kind(data.frame(variant = c("none", "none"))) == "baseline" && ke4_table_kind(data.frame(variant = c("L_in", "H"))) == "attribution" &&
   grepl("neither", err_msg(ke4_table_kind(data.frame(variant = c("none", "L_in"))))), "F8: a score table is baseline or attribution, never both")

cat("== 4. item H, L_in, S in the plug-in (engine replaced by a stub) ==\n")
Sys.setenv(KN_E4_NO_SIM = "1")
source(file.path(study, "R", "kn_e4_plugins.R"))
kn_e2_engine <- function(map, parent, beta, horizons, seeds, seed_keys, extra = list()) list(map = map, extra = extra, beta = beta)
pl <- kn_run2_plugin("forecast", "karst")
kmap <- data.frame(k = c("2.2.2.2", "3.2.2.2", "2.3.2.2", "3.3.2.2", "3.3.3.2"), mean = c(0.5, 0.6, 0.4, 0.7, 0.3), in_domain = c(TRUE, TRUE, TRUE, FALSE, FALSE))
amap <- data.frame(k = c("2.2.2.2", "3.2.2.2", "3.3.2.2", "1.1.1.1"), mean = c(0.45, 0.55, 0.9, 0.2), fq = c(TRUE, TRUE, FALSE, FALSE), nn = c(FALSE, FALSE, TRUE, TRUE),
                   source = "table")
dsid <- "e4test-H__T2-i1-d1"
fk <- list(method = "karst", arm = "default", variant = "default", status = "ok", map = kmap, beta_given = 5e-5)
fa <- list(method = "alfak-dev", arm = "default", variant = "default", status = "ok", map = amap)
rowH <- data.frame(row_id = paste(dsid, "fc", "karst", "default", "H.alfak-dev", sep = "__"), dataset_id = dsid, variant = "H", arm = "default",
                   beta_own = 0.00011, beta_forecast = 5e-5, generator = "abm_karst", stringsAsFactors = FALSE)
inp <- list(row = rowH, parent = c(`2.2.2.2` = 30, `3.2.2.2` = 10), beta_forecast = 5e-5, horizons = KE4$horizons, replicate_seeds = 1:5,
            replicate_seed_keys = letters[1:5], fits = list(a = fk, b = fa))
h <- pl$run(inp, list())
# c_A = start-weighted mean of f_K - f_A over the domain karyotypes with a table value: (30 x 0.05 + 10 x 0.05) / 40 = 0.05
ok(isTRUE(all.equal(h$extra$c_A, 0.05)) && isTRUE(all.equal(h$map$mean, c(0.5, 0.6, 0.4, 0.95, 0.3))) && identical(h$map$k, kmap$k) &&
   h$extra$n_from_alfak == 1L && h$extra$n_karst_kept_outside == 1L && h$extra$n_alfak_only_not_added == 1L && h$extra$h_build == "alfak-dev",
   "item H: KARST inside, the build's table value + c_A outside (3.3.2.2 = 0.9 + 0.05), KARST kept where the table has no row, no alfak-only karyotype added")
amap2 <- amap; amap2$source[3] <- "kriging"; inp2 <- inp; inp2$fits$b$map <- amap2
ok(isTRUE(all.equal(pl$run(inp2, list())$map$mean[4], 0.7)), "a value that is not a table row never enters H (kept at KARST's)")
inp4 <- inp; inp4$fits$b$map <- amap[, names(amap) != "source"]
ok(grepl("source column", err_msg(pl$run(inp4, list()))), "F16: H refuses a build's map without a source column (RECORD_SPEC 4)")
inp3 <- inp; inp3$row$row_id <- sub("H.alfak-dev", "H.alfak-main", inp$row$row_id)
ok(grepl("tag names the build", err_msg(pl$run(inp3, list()))), "an H row whose tag names another build than its fit is a defect")
ke4p_truth_on <- function(ks, ctx, row) data.frame(karyotype = ks, fitness = c(0.3, 0.5, 0.2, 0.8, NA)[match(ks, kmap$k)], viable = c(TRUE, TRUE, TRUE, TRUE, FALSE)[match(ks, kmap$k)])
inpL <- inp; inpL$row$variant <- "L_in"; inpL$fits <- list(a = fk)
li <- pl$run(inpL, list())
# c_T = start-weighted mean of f_K - f_true on the domain: 0.75 x 0.2 + 0.25 x 0.1 = 0.175
ok(isTRUE(all.equal(li$extra$c_T, 0.175)) && isTRUE(all.equal(li$map$mean, c(0.475, 0.675, 0.375, 0.7, 0.3))), "item L_in: truth + c_T on the domain (c_T = 0.175, start-weighted), KARST outside")
inpS <- inpL; inpS$row$variant <- "S"
sv <- pl$run(inpS, list())
ok(sv$extra$outcome == "ok" && is.finite(sv$extra$b) && sv$extra$b >= 0, "item S: rescaled to the true slope (b >= 0)")
inpR <- inpL; inpR$row$variant <- "R_fit"
ok(grepl("R_fit", err_msg(pl$run(inpR, list()))), "R_fit refuses a default-arm fit (it needs the oracle-arm fit)")
rm(kn_e2_engine, ke4p_truth_on); Sys.unsetenv("KN_E4_NO_SIM")

cat("== 5. the map step, the attribution tables, the cause step (child processes, end to end) ==\n")
cells <- unique(data.frame(condition_id = ds$condition_id, design_id = ds$design_id, generator = ds$generator, rate_set = "main", label = "", stringsAsFactors = FALSE))
cells <- do.call(rbind, lapply(KE4$cell_measure, function(m) cbind(cells, measure = m)))
cf <- file.path(tmp_out, "cells.tsv"); kn_run2_write_tsv(cells, cf)
kn_run2_write_tsv(cells[cells$measure != "forecast_h3", ], file.path(tmp_out, "cells_short.tsv"))
r <- child("kn_e4_tables.R", c("--step", "map", "--table", st_tab, "--cells", file.path(tmp_out, "cells_short.tsv"), "--label", "m0"))
ok(r$status == 1L && any(grepl("no consequence-4 cell", r$out)), "a unit without its consequence-4 cell stops the map")
r <- child("kn_e4_tables.R", c("--step", "map", "--table", st_tab, "--cells", cf, "--label", "m1"))
ok(r$status == 0L, sprintf("map step: exit 0 (%s)", utils::tail(r$out, 1)))
mf1 <- utils::read.delim(file.path(run2_root, "e4_tables", "m1", "e4_tables_manifest.tsv"), stringsAsFactors = FALSE)
ms1 <- utils::read.delim(file.path(run2_root, "e4_tables", "m1", "method_summary.tsv"), stringsAsFactors = FALSE)
ok(all(c("input", "code", "output", "flag") %in% mf1$role) && "deficit_groups.tsv" %in% mf1$name && all(nchar(mf1$sha256[mf1$role != "flag"]) == 64L),
   "F7: the map folder holds a manifest of its inputs, code and outputs")
ok(all(c("karst", "alfak-dev", "no_change") %in% ms1$method) && all(ms1$share_beats_parent_overlap >= 0 & ms1$share_beats_parent_overlap <= 1) &&
   all(ms1$ratio_median_of_base_medians[ms1$method == "no_change"] == 0), "F10: method_summary.tsv per group, arm, method and horizon")
md <- file.path(run2_root, "e4_tables", "m1")
mp <- utils::read.delim(file.path(md, "map.tsv"), stringsAsFactors = FALSE)
gr <- utils::read.delim(file.path(md, "deficit_groups.tsv"), stringsAsFactors = FALSE)
ok(isTRUE(mp$deficit[mp$group == "patchy|lit12" & mp$arm == "default" & mp$measure == "log_score"]) && "patchy|lit12" %in% gr$group,
   "the constructed deficit (KARST near the parent, alfak near the truth) is in the map and in the deficit groups file")
ok(mp$status[mp$group == "patchy|lit34" & mp$arm == "default"][1] == "no planned base landscape" && !("patchy|lit34" %in% gr$group),
   "lit4 out: patchy|lit34 has lit4 data sets only, so no verdict and no deficit group (lit4 is in map_lit4_beside.tsv)")
ok(file.exists(file.path(md, "map_lit4_beside.tsv")) && file.exists(file.path(md, "beside.tsv")) && file.exists(file.path(md, "comparator_choice.tsv")),
   "beside tables, lit4 beside and the comparator choices are written")
r <- child("kn_e4_tables.R", c("--step", "map", "--table", st_tab, "--cells", cf, "--label", "m1"))
ok(r$status == 1L && any(grepl("never overwritten", r$out)), "an existing label is refused")
mt0 <- file.info(file.path(md, "baseline__missing.tsv"))$mtime
r <- child("kn_e4_tables.R", c("--step", "check", "--table", st_tab, "--label", "m1"))
ok(r$status == 1L && any(grepl("does not begin with check_", r$out)) && identical(file.info(file.path(md, "baseline__missing.tsv"))$mtime, mt0),
   "F14: check refuses an existing map folder (its label does not begin with check_)")
# F4: one baseline run of a cell of 12 runs missing (8% > 5%): the map stops; with --missing-final it goes on and says so
row_m <- sc[sc$method == "karst" & sc$arm == "default" & sc$rate_id == "lit1", ][1, ]
f_m <- ke4_fc_file(run2_root, "karst", row_m$rate_id, row_m$fc_id); s_m <- ke4_score_file(run2_root, row_m)
for (f in c(f_m, s_m)) for (x in c("", ".run.tsv")) file.rename(paste0(f, x), paste0(f, x, ".away"))
r <- child("kn_e4_tables.R", c("--step", "map", "--table", st_tab, "--cells", cf, "--label", "m_miss"))
mbc <- utils::read.delim(file.path(run2_root, "e4_tables", "m_miss", "baseline__missing_by_cell.tsv"), stringsAsFactors = FALSE)
ok(r$status == 1L && any(grepl("more than 5% of their runs missing", r$out)) && sum(mbc$over) == 1L && mbc$n_runs[mbc$over] == 12L &&
   !file.exists(file.path(run2_root, "e4_tables", "m_miss", "deficit_groups.tsv")),
   "F4: a cell (group x method x variant x arm x level) with 1 of 12 runs missing stops the map before the deficit groups file")
r <- child("kn_e4_tables.R", c("--step", "map", "--table", st_tab, "--cells", cf, "--label", "m_final", "--missing-final", "test-final-failures"))
fl <- utils::read.delim(file.path(run2_root, "e4_tables", "m_final", "flags.tsv"), stringsAsFactors = FALSE)
mff <- utils::read.delim(file.path(run2_root, "e4_tables", "m_final", "e4_tables_manifest.tsv"), stringsAsFactors = FALSE)
ok(r$status == 0L && grepl("test-final-failures", fl$value[1]) && any(mff$role == "flag" & grepl("missing-final", mff$name)),
   "F4: with --missing-final the map goes on; the flag and its reason are in flags.tsv and the manifest")
for (f in c(f_m, s_m)) for (x in c("", ".run.tsv")) file.rename(paste0(f, x, ".away"), paste0(f, x))
r <- child("kn_e4_tables.R", c("--step", "map", "--table", file.path(tdir, "tasks_run2_forecast_baseline.tsv"), "--cells", cf, "--label", "m_bad"))
ok(r$status == 1L, "a forecast table is not a score table (refused)")
d4 <- kn_run2_table_fit_d4(ds, km_group_of); kn_run2_write_tsv(d4, file.path(tdir, "tasks_run2_fit_d4.tsv"))
r <- child("kn_e4_make_att_tables.R", c("--map", md, "--out", tdir, file.path(tdir, "tasks_run2_forecast_baseline.tsv"), file.path(tdir, "tasks_run2_fit_d4.tsv")))
ok(r$status == 0L, sprintf("attribution tables: exit 0 (%s)", utils::tail(r$out, 1)))
af <- kn_split_guard_start(file.path(tdir, "tasks_e4_att_forecast.tsv")); afit <- kn_dev_rows(utils::read.delim(file.path(tdir, "tasks_e4_att_fit.tsv"), stringsAsFactors = FALSE))
nd <- sum(ds$rate_id != "lit4")
ok(!any(af$rate_id == "lit4") && !any(afit$rate_id == "lit4") && nrow(afit) == nd && all(afit$variant == "B7b" & afit$arm == "default" & afit$beta_fit == 5e-5),
   sprintf("B7b fits: %d (main two-time-point data sets of the deficit group, default arm, never lit4)", nrow(afit)))
ok(all(table(af$variant)[c("R_fit", "R_forecast", "B7b", "L_in", "L_out", "S")] == nd) && sum(af$variant == "H") >= nd &&
   all(af$arm[af$variant %in% c("R_fit", "R_forecast")] == "mixed") && all(af$beta_forecast[af$variant == "R_forecast"] == af$beta_own[af$variant == "R_forecast"]),
   "forecast rows: R_fit, R_forecast (mixed), B7b, L_in, L_out, S once per data set; H once per build used")
hrow <- af[af$variant == "H", ][1, ]
ok(grepl(";", hrow$fit_ids) && grepl("__fit__karst__default__default;", hrow$fit_ids) && grepl("__fit__alfak-(dev|main)__default__default$", hrow$fit_ids),
   "an H row names KARST's fit and the comparator build's fit")
# attribution runs: L_in near the truth (removes the deficit), every other item KARST-like
for (i in seq_len(nrow(af))) {
  row <- af[i, ]; tg <- targets[[row$dataset_id]]
  ex <- if (row$variant == "H") list(h_build = sub(".*H[.]", "", row$row_id)) else list()
  write_rec(make_run(row, tg, quality_of("karst", row$variant), extra = ex), ke4_fc_file(run2_root, "karst", row$rate_id, row$row_id))
}
r <- child("kn_e4_make_score_table.R", c("--out", tdir, "--name", "tasks_e4_score_att", file.path(tdir, "tasks_e4_att_forecast.tsv")))
ok(r$status == 0L, "attribution score table: exit 0")
sa_tab <- file.path(tdir, "tasks_e4_score_att.tsv")
sa <- kn_dev_rows(utils::read.delim(sa_tab, stringsAsFactors = FALSE))
st <- vapply(sort(unique(sa$chunk)), function(k) child("kn_e4_score.R", c(sa_tab, k), env = paste0("KN_CODE_HASH=", code_hash))$status, 0L)
ok(all(st == 0L) && !any(sa$method == "no_change"), "every attribution chunk scored (no 'no change' rows there)")
r <- child("kn_e4_tables.R", c("--step", "map", "--table", sa_tab, "--cells", cf, "--label", "m_att"))
ok(r$status == 1L && any(grepl("must be the baseline score table", r$out)), "F8: the map refuses an attribution table as --table")
md2 <- file.path(run2_root, "e4_tables", "m_other"); dir.create(md2)
file.copy(file.path(md, c("deficit_groups.tsv", "comparator_choice.tsv")), md2)
cc <- utils::read.delim(file.path(md2, "comparator_choice.tsv"), stringsAsFactors = FALSE, colClasses = "character"); cc$base_id[1] <- paste0(cc$base_id[1], "0")
kn_run2_write_tsv(cc, file.path(md2, "comparator_choice.tsv"))
r <- child("kn_e4_tables.R", c("--step", "cause", "--table", st_tab, "--att-table", sa_tab, "--cells", cf, "--map", "m_other", "--label", "c_other"))
ok(r$status == 1L && any(grepl("were not made from the map label m_other", r$out)), "F7: the cause step refuses a map label the attribution tables were not made from")
r <- child("kn_e4_tables.R", c("--step", "cause", "--table", st_tab, "--att-table", sa_tab, "--cells", cf, "--map", "m1", "--label", "c1"))
ok(r$status == 0L, sprintf("cause step: exit 0 (%s)", utils::tail(r$out, 1)))
cz <- utils::read.delim(file.path(run2_root, "e4_tables", "c1", "cause.tsv"), stringsAsFactors = FALSE)
czl <- cz[cz$measure == "log_score", ]
ok(isTRUE(czl$goes_on[czl$item == "L_in"]) && !any(czl$goes_on[czl$item %in% c("S", "L_out", "H", "R_fit", "R_forecast", "B7b")]),
   "cause rule end to end: L_in goes on (it removes the deficit), the KARST-like items do not")
ok(all(KE4$items %in% czl$item), "every item of E1 9 is judged (R_both from the oracle-arm baseline rows)")
r <- child("kn_e4_tables.R", c("--step", "check", "--table", st_tab))
ok(r$status == 0L && any(grepl("0 completed without a current score", r$out)), "check step: every completed run has its score")
r <- child("kn_e4_tables.R", c("--step", "check", "--table", sa_tab, "--label", "check_att"))
ok(r$status == 0L && any(grepl("^attribution: ", r$out)), "F8: check takes the attribution score table too (named as such)")
# F15: a forecast record replaced after its score: the check lists the chunk for a rescore with --supersede
rw <- sc[sc$method == "alfak-dev" & sc$arm == "default", ][1, ]; fw <- ke4_fc_file(run2_root, "alfak-dev", rw$rate_id, rw$fc_id)
write_rec(make_run(rw, targets[[rw$dataset_id]], 0.5), fw)
r <- child("kn_e4_tables.R", c("--step", "check", "--table", st_tab, "--label", "check_f15"))
m15 <- utils::read.delim(file.path(run2_root, "e4_tables", "check_f15", "baseline__missing.tsv"), stringsAsFactors = FALSE)
ok(r$status == 0L && nrow(m15) == 1L && m15$fc_id == rw$fc_id && grepl("supersede", m15$reason), "F15: a score of a superseded forecast record is listed for a rescore")

cat(sprintf("%d passed, %d failed\n", n_ok, fails))
quit(status = if (fails) 1L else 0L)
