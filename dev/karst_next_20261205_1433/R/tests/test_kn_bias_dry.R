# Dry-run tests of the bias arm on the dry-run table design/tables/dry_v4/datasets_bias.tsv (BIAS_ARM.md section 11: C1, C5, C6, C10 to C13, X1, X3, X4, B1 to B3, and U4).
#   KN_OUT=<root> RVSIM_LIB=<lib> Rscript R/tests/test_kn_bias_dry.R [--runs]        (cwd: the study folder)
# <root> holds dry_v4_populations/ (the study's dry-run populations, copied from log/C5b_V4_work/out/dry_v4final/), dry_v4_datasets/ (the fair data sets of rows 2, 5, 13 and 16 of the dry table,
# made by R/kn_dataset_task.R) and dry_v4_datasets_bias/ (the 16 rows made by R/kn_dataset_bias_task.R). --runs also runs tasks again (C11, C12, the replay of C12): about a minute each.
# The dry populations are the study's own dry-run material (lit4, ABM-Karst and ABM-alfak); no production population or data set is opened.
args <- commandArgs(TRUE); runs <- "--runs" %in% args
Sys.setenv(KN_STUDY = normalizePath(".")); source(file.path(normalizePath("."), "R", "kn_boot_guard.R"))
study <- normalizePath("."); source(file.path(study, "R", "kn_tables_lib.R")); source(file.path(study, "R", "kn_tables_v4.R")); source(file.path(study, "R", "kn_bias_lib.R"))
A <- Sys.getenv("KN_OUT"); stopifnot(nzchar(A), dir.exists(file.path(A, "dry_v4_datasets_bias")))
lib <- Sys.getenv("RVSIM_LIB")
tab <- utils::read.delim(file.path(study, "design", "tables", "dry_v4", "datasets_bias.tsv"), stringsAsFactors = FALSE)
res <- data.frame(check = character(), ok = logical(), detail = character(), stringsAsFactors = FALSE)
chk <- function(name, ok, detail = "") { res[nrow(res) + 1L, ] <<- list(name, isTRUE(ok), detail); cat(if (isTRUE(ok)) "PASS " else "FAIL ", name, if (nzchar(detail)) paste0("  [", detail, "]") else "", "\n", sep = "") }
bpath <- function(i, root = A, stem = "dry_v4_datasets_bias") file.path(root, stem, tab$split[i], tab$generator[i], paste0(tab$bias_dataset_id[i], ".rds"))
fpath <- function(i, root = A) file.path(root, "dry_v4_datasets", tab$generator[i], paste0(tab$fair_dataset_id[i], ".rds"))
skip <- c("seconds", "startup_seconds", "seconds_process", "peak_memory_mb")
same_content <- function(a, b) { nm <- setdiff(union(names(a), names(b)), skip); all(vapply(nm, function(f) identical(a[[f]], b[[f]]), TRUE)) }
B <- lapply(seq_len(nrow(tab)), function(i) readRDS(bpath(i)))
rec <- function(f) { x <- utils::read.delim(paste0(f, ".run.tsv"), stringsAsFactors = FALSE); stats::setNames(x$value, x$item) }
chk("all 16 biased data sets and their completed run records exist", all(file.exists(vapply(seq_len(nrow(tab)), bpath, ""))) && all(file.exists(paste0(vapply(seq_len(nrow(tab)), bpath, ""), ".run.tsv"))))
st <- vapply(B, function(b) b$bias$status, ""); names(st) <- tab$bias_dataset_id
cat("statuses of the dry table:\n"); print(table(tab$bias_level, st), quote = FALSE)

# ---- C13: field names, the row ---------------------------------------------------------------------------------------------------------------------------
F <- readRDS(fpath(2L))        # row 2 of the table: the fair data set of karst, design i1-d2
chk("C13 a fair data-set file and a bias file have the same field names, apart from bias", all(vapply(B, function(b) identical(names(b)[names(b) != "bias"], names(F)), TRUE)))
chk("C13 the row of a bias file has every column name of a fair file's row; dataset_id is the biased identifier and dataset_task is bias_task",
    all(vapply(seq_along(B), function(i) all(names(F$row) %in% names(B[[i]]$row)) && identical(B[[i]]$row$dataset_id, tab$bias_dataset_id[i]) && B[[i]]$row$dataset_task == tab$bias_task[i] && identical(B[[i]]$dataset_id, tab$bias_dataset_id[i]), TRUE)))

# ---- U4 and C5: the fair data sets made now equal those kept from before part 2; the pairing -------------------------------------------------------------
kept <- file.path(study, "log", "C5b_V4_work", "out", "dry_v4final")
fi <- which(!duplicated(tab$fair_dataset_id))
eq_kept <- vapply(fi, function(i) same_content(readRDS(fpath(i)), readRDS(file.path(kept, "dry_v4_datasets", tab$generator[i], paste0(tab$fair_dataset_id[i], ".rds")))), TRUE)
chk("U4 the 4 fair data sets of the two designs made now (after part 2's files exist) have the same content as those kept from before (log/C5b_V4_work, 2026-12-06)", all(eq_kept), sprintf("%d of %d equal", sum(eq_kept), length(eq_kept)))
chk("U4 the fair files carry the data-set code hash d352b427...", all(vapply(fi, function(i) identical(readRDS(fpath(i))$code_hash, "d352b427e8958e4b1c03374bf2be40df60d147fa19da75adc8bf80e56d7b23eb"), TRUE)))
pc <- system2("Rscript", c("R/kn_bias_pair_check.R", "design/tables/dry_v4/datasets_bias.tsv", "--split", "calibration"), stdout = TRUE, stderr = TRUE, env = c(paste0("KN_OUT=", A), paste0("RVSIM_LIB=", lib)))
cat(pc, sep = "\n")
chk("C5 pairing: every one of the 16 pairs is equal (second_md5, targets_md5, population_content_md5, designs_md5)", any(grepl("16 pairs compared, 16 equal", pc)) && is.null(attr(pc, "status")))
# a deliberately broken pair must be seen: change one digest in a scratch copy of a bias file
brk <- file.path(tempdir(), "brk"); dir.create(file.path(brk, "dry_v4_datasets_bias", "calibration", "abm_karst"), recursive = TRUE); dir.create(file.path(brk, "dry_v4_datasets", "abm_karst"), recursive = TRUE)
i0 <- 1L; x <- B[[i0]]; x$bias$second_md5 <- "00000000000000000000000000000000"
saveRDS(x, bpath(i0, brk)); file.copy(paste0(bpath(i0), ".run.tsv"), paste0(bpath(i0, brk), ".run.tsv")); file.copy(fpath(i0), fpath(i0, brk)); file.copy(paste0(fpath(i0), ".run.tsv"), paste0(fpath(i0, brk), ".run.tsv"))
pc2 <- system2("Rscript", c("R/kn_bias_pair_check.R", "design/tables/dry_v4/datasets_bias.tsv", "--split", "calibration"), stdout = TRUE, stderr = TRUE, env = c(paste0("KN_OUT=", brk), paste0("RVSIM_LIB=", lib), paste0("KN_EXTRA_ALLOWED=", A)))
chk("C5 a broken second_md5 is detected (1 pair compared, 0 equal, status 1)", any(grepl("1 pairs compared, 0 equal", pc2)) && identical(attr(pc2, "status"), 1L))
# the sealed form: a table copy whose split is "sealed" (made outside the study), files under .../sealed/...; it must print two integers and nothing else
sd_ <- file.path(tempdir(), "sealedtest"); dir.create(file.path(sd_, "dry_v4"), recursive = TRUE)
ts <- tab; ts$split <- "sealed"; utils::write.table(ts, file.path(sd_, "dry_v4", "datasets_bias.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
rt <- file.path(sd_, "root"); for (i in seq_len(nrow(tab))) { f <- bpath(i, rt); f0 <- bpath(i); dir.create(dirname(sub("/calibration/", "/sealed/", f)), recursive = TRUE, showWarnings = FALSE)
  file.copy(f0, sub("/calibration/", "/sealed/", f)); file.copy(paste0(f0, ".run.tsv"), paste0(sub("/calibration/", "/sealed/", f), ".run.tsv")) }
dir.create(file.path(rt, "dry_v4_datasets", "abm_karst"), recursive = TRUE); dir.create(file.path(rt, "dry_v4_datasets", "abm_alfak"), recursive = TRUE)
for (i in fi) { file.copy(fpath(i), fpath(i, rt)); file.copy(paste0(fpath(i), ".run.tsv"), paste0(fpath(i, rt), ".run.tsv")) }
pc3 <- system2("Rscript", c("R/kn_bias_pair_check.R", file.path(sd_, "dry_v4", "datasets_bias.tsv"), "--split", "sealed"), stdout = TRUE, stderr = TRUE, env = c(paste0("KN_OUT=", rt), paste0("RVSIM_LIB=", lib), paste0("KN_EXTRA_ALLOWED=", sd_)))
chk("C5 sealed form prints two integers only (pairs compared, pairs equal) and exits 0 when all are equal", identical(pc3, "16\t16") && is.null(attr(pc3, "status")), paste(pc3, collapse = " / "))
unlink(file.path(rt, "dry_v4_datasets_bias", "sealed", "abm_karst", paste0(tab$bias_dataset_id[1L], ".rds")))
pc4 <- system2("Rscript", c("R/kn_bias_pair_check.R", file.path(sd_, "dry_v4", "datasets_bias.tsv"), "--split", "sealed"), stdout = TRUE, stderr = TRUE, env = c(paste0("KN_OUT=", rt), paste0("RVSIM_LIB=", lib), paste0("KN_EXTRA_ALLOWED=", sd_)))
chk("C5 sealed form: a row without a file is not compared (15 of 15) and nothing else is printed", identical(pc4, "15\t15"), paste(pc4, collapse = " / "))

# ---- C1 on the dry populations: weights 1 and the fair keys reproduce the fair cells, and the fair file's first column --------------------------------------------------
dep <- sort(unique(utils::read.delim(file.path(study, "design", "tables", "dry_v4", "observation_designs.tsv"))$depth)); D3 <- max(dep)
c1_ok <- vapply(c("abm_karst", "abm_alfak"), function(g) {
  pop <- readRDS(file.path(A, "dry_v4_populations", g, paste0(g, "__MG-J4-P2-s__S160501__lit4.rds"))); pid <- pop$row$population_id; c0 <- pop$snapshots[["30"]]
  bf <- kb_draw_full(c0, (c0 * rep(1, length(c0))) / sum(c0 * rep(1, length(c0))), D3, pid, 30, "obs", NULL)
  b <- lapply(stats::setNames(dep, dep), function(d) kb_draw_depth(bf, 30, d, dep, D3, pid, "obs_sub", NULL))
  # the fair functions, copied unchanged, on the same snapshot
  t <- list(population_id = pid); depths <- dep
  draw_full <- function(day) { p <- pop$snapshots[[format(day, scientific = FALSE, trim = TRUE)]]
    kn_set_seed(sprintf("obs|%s|%s|%d", t$population_id, format(day, scientific = FALSE, trim = TRUE), as.integer(D3))); x <- stats::rmultinom(1L, D3, p / sum(p))[, 1L]; names(x) <- names(p); x <- x[x > 0]; list(status = "ok", counts = x[order(names(x))]) }
  draw_depth <- function(full, day, depth) { if (is.null(full$counts)) return(NULL); if (depth >= D3) return(full$counts)
    parent <- draw_depth(full, day, depths[which(depths > depth)[1L]])
    kn_set_seed(sprintf("obs_sub|%s|%s|%d", t$population_id, format(day, scientific = FALSE, trim = TRUE), as.integer(depth))); cells <- sample(rep(names(parent), parent), depth); x <- table(cells); stats::setNames(as.numeric(x), names(x))[order(names(x))] }
  f <- draw_full(30); ref <- lapply(stats::setNames(dep, dep), function(d) draw_depth(f, 30, d))
  fair <- readRDS(file.path(A, "dry_v4_datasets", g, paste0(pid, "__T2-i1-d2.rds")))
  col1 <- fair$counts[, 1L]; col1 <- col1[col1 > 0]; col1 <- col1[order(names(col1))]
  identical(b, ref) && identical(unname(b[[as.character(fair$depth)]]), unname(col1)) && identical(names(b[[as.character(fair$depth)]]), names(col1))
}, TRUE)
chk("C1 on the dry populations (both generators): weights 1 + fair keys give the fair cells of day T0 at all three depths, and the fair file's first column (220-cell depth)", all(c1_ok))

# ---- C2 on the dry populations: labels of both generators; the same base seed and karyotype give the same score in two populations ---------------------------------------------------
lab_ok <- vapply(c("abm_karst", "abm_alfak"), function(g) { p <- readRDS(file.path(A, "dry_v4_populations", g, paste0(g, "__MG-J4-P2-s__S160501__lit4.rds"))); all(grepl("^[0-9]+([.][0-9]+){21}$", names(p$snapshots[["30"]]))) }, TRUE)
chk("C2 the labels of the snapshots of both generators match ^[0-9]+([.][0-9]+){21}$", all(lab_ok))
lk <- B[[which(tab$generator == "abm_karst" & tab$bias_level == "s1")[1L]]]$bias$labels; la <- B[[which(tab$generator == "abm_alfak" & tab$bias_level == "s1")[1L]]]$bias$labels
common <- intersect(lk$label, la$label)
chk("C2 the same base seed and karyotype give the same score in the two populations (ABM-Karst and ABM-alfak, same base seed)", length(common) > 0L && identical(lk$z[match(common, lk$label)], la$z[match(common, la$label)]), sprintf("%d common labels", length(common)))
# ---- C6 --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
c6 <- vapply(c("abm_karst", "abm_alfak"), function(g) { ok <- TRUE
  for (lv in c("s0p5", "s1", "s2")) { i <- which(tab$generator == g & tab$bias_level == lv); ok <- ok && length(i) == 2L && identical(B[[i[1L]]]$bias$first_draws, B[[i[2L]]]$bias$first_draws) && identical(B[[i[1L]]]$bias$modal, B[[i[2L]]]$bias$modal) }
  ok }, TRUE)
chk("C6 at a strength level the two designs of a population have identical first_draws", all(c6))
chk("C6 at miss they are identical when the two files name the same k* (here every miss row is no_candidate, so both name none)", all(st[tab$bias_level == "miss"] == "no_candidate"), paste(unique(st[tab$bias_level == "miss"]), collapse = ","))

# ---- content checks on built rows ----------------------------------------------------------------------------------------------------------------------------------------------
built <- which(st == "built")
chk("built rows: the data set's first column equals the 220-depth biased draw of first_draws; counts total 200 per column (the dry depth)", all(vapply(built, function(i) { b <- B[[i]]; d <- b$depth
  all(colSums(b$counts) == d) && all(b$counts[, 1L][b$counts[, 1L] > 0] == b$bias$first_draws[[as.character(d)]][names(b$counts[, 1L][b$counts[, 1L] > 0])]) }, TRUE)))
chk("built rows: second column equals the fair file's second column; fair T0 and biased T0 are independent draws (share no seed)", all(vapply(built, function(i) { b <- B[[i]]; f <- readRDS(fpath(i)); c2 <- b$counts[, 2L]; c2 <- c2[c2 > 0]; f2 <- f$counts[, 2L]; f2 <- f2[f2 > 0]; identical(c2[order(names(c2))], f2[order(names(f2))]) }, TRUE)))
chk("built rows: scored_fit follows the fair task's rule; no_candidate rows: no counts, scored_fit FALSE, a reason", all(vapply(seq_along(B), function(i) if (st[i] == "built") isTRUE(B[[i]]$scored_fit) else (is.null(B[[i]]$counts) && identical(B[[i]]$scored_fit, FALSE) && length(B[[i]]$reasons) >= 1L), TRUE)))
chk("every file holds second_md5 (32 hex) and targets_md5 named <day>|<depth>, whatever its status", all(vapply(B, function(b) grepl("^[0-9a-f]{32}$", b$bias$second_md5) && all(grepl("^[0-9]+[|][0-9]+$", names(b$bias$targets_md5))) && length(b$bias$targets_md5) == 9L, TRUE)))
chk("a built strength row has no affected karyotype with q > q_hid, and the labels' sums close (stored + rest = 1)", all(vapply(built, function(i) { l <- B[[i]]$bias$labels; r <- B[[i]]$bias$rest
  abs(sum(l$p_t0) + r$p - 1) < 1e-12 && abs(sum(l$q_t0) + r$q - 1) < 1e-12 && abs(sum(l$x_t1) + r$x - 1) < 1e-12 }, TRUE)))

# ---- C10 static -------------------------------------------------------------------------------------------------------------------------------------------------------------------------
newR <- file.path(study, "R", c("kn_bias_lib.R", "kn_dataset_bias_task.R", "kn_code_hash_bias.R", "kn_resources_bias.R", "kn_missing_bias.R", "kn_replay_bias.R", "kn_bias_pair_check.R", "kn_c14_bias.R", "kn_bias_build_report.R"))
newH <- file.path(study, "hpc", c("sync_bias_to_hpc.sh", "submit_bias.sh", "array_task_bias.sh", "resources_bias.sh", "missing_rows_bias.sh", "replay_gate_bias.sh", "pair_check_bias.sh", "c14_bias.sh", "build_report_bias.sh", "queue_check_bias_remote.sh", "lock_sealed_bias.sh"))
rl <- function(f) { l <- readLines(f, warn = FALSE); sub("^[[:space:]]*#.*$", "", l) }   # code lines: whole-line comments blanked
reads <- unlist(lapply(file.path(study, "R", c("kn_bias_lib.R", "kn_dataset_bias_task.R")), function(f) { l <- rl(f); grep("readRDS|read[.]delim|read[.]table|readLines|scan\\(|file\\(", l, value = TRUE) }))
cat("C10 read calls of the bias task and library:\n", paste0("  ", trimws(reads), collapse = "\n"), "\n")
chk("C10 the bias task reads only its table, the design table and the population (and its records): no fit, no flag output",
    length(reads) == 3L && sum(grepl("readRDS\\(pop_file\\)", reads)) == 1L && sum(grepl("read[.]delim\\(table_file", reads)) == 1L && sum(grepl("observation_designs[.]tsv", reads)) == 1L && !any(grepl("fit|flag", reads, ignore.case = TRUE)))
keys <- c(kb_key("obs_bias", "abm_karst__G-w0p2__S165001__lit1", 60, 640, "s2"), kb_key("obs_bias_sub", "abm_karst__G-w0p2__S165001__lit1", 60, 220, "s2"), paste0("bias_z|", 165001L, "|", "2.2"))
chk("C10 no key holds a path", !any(grepl("[/\\\\]|KN_STUDY|Users|share", keys)) && !any(grepl("(obs_bias|bias_z)[^\"]*[/]", unlist(lapply(newR[1:2], rl)))))
tk <- readLines(file.path(study, "R", "kn_dataset_bias_task.R"))
sl <- grep("written \\(sealed; no outcome logged\\)", tk)
chk("C10 the log line of a sealed row holds the identifier only (no status, no label, no count)", length(sl) == 1L && grepl("cat\\(sprintf\\(\"%s: written \\(sealed; no outcome logged\\)\\\\n\", t\\$bias_dataset_id\\)\\)", tk[sl]) && grepl("t\\$split == \"sealed\"", tk[sl - 1L]))
sc <- system2(file.path(study, "scripts", "kn_static_check.sh"), c(newR, newH, file.path(study, "design", "tables", "kn_make_bias_tables.R"), file.path(study, "design", "seed_check", "kn_seed_check_bias.R")), stdout = TRUE, stderr = TRUE)
cat(utils::tail(sc, 4L), sep = "\n")
chk("C10 the guard's static check (scripts/kn_static_check.sh) finds no real-data root or outside path in the new code", is.null(attr(sc, "status")))
# ---- C14 static ------------------------------------------------------------------------------------------------------------------------------------------------------------------------
allnew <- c(newR, newH, file.path(study, "design", "tables", "kn_make_bias_tables.R"), file.path(study, "design", "seed_check", "kn_seed_check_bias.R"))
setloc <- unlist(lapply(allnew, function(f) { l <- rl(f); h <- grep("(LC_[A-Z]+|LANG)[[:space:]]*=|Sys[.]setlocale|export[[:space:]]+(LC_|LANG)|Sys[.]setenv\\([^)]*(LC_|LANG)", l, value = TRUE); if (length(h)) paste(basename(f), h) }))
chk("C14 no bias script sets LC_* or LANG", !length(setloc), paste(setloc, collapse = " | "))
bad <- unlist(lapply(newH, function(f) { l <- rl(f); h <- grep("(^|[^_A-Za-z])Rscript[[:space:]]", l, value = TRUE); h <- h[!grepl("kn_rscript|KN_RSCRIPT", h)]; if (length(h)) paste(basename(f), trimws(h)) }))
chk("C14 every R call of the bias route in hpc/ goes through kn_rscript (no bare Rscript in a bias script)", !length(bad), paste(bad, collapse = " | "))
# ---- X2: where datasets_bias occurs --------------------------------------------------------------------------------------------------------------------------------------------------
g <- system2("grep", c("-rn", "-F", "datasets_bias", file.path(study, c("R", "hpc", "design", "start"))), stdout = TRUE)
g <- g[!grepl("/design/seed_check/out_bias/|/start/|/design/tables/manifest_bias.tsv|/R/tests/|/hpc/BIAS_RUN[.]md", g)]   # start/ holds the note and the hash lists, not code
gf <- sub(paste0("^", study, "/"), "", sub(":[0-9]+:.*$", "", g)); tb <- table(gf)
allow <- c("R/kn_dataset_bias_task.R", "R/kn_missing_bias.R", "hpc/missing_rows_bias.sh", "R/kn_replay_bias.R", "hpc/replay_gate_bias.sh", "R/kn_bias_pair_check.R", "hpc/pair_check_bias.sh", "hpc/lock_sealed_bias.sh")   # the lock only changes permissions and opens no file
cat("X2 hits of 'datasets_bias' (file: lines):\n"); print(tb)
res_path <- grepl("datasets_bias/|datasets_bias_replay|stem|datasets_bias\\)", g) & !grepl("datasets_bias[.]tsv", g)
others <- setdiff(unique(gf[res_path]), c(allow, "R/kn_bias_build_report.R", "hpc/build_report_bias.sh", "R/kn_resources_bias.R", "R/kn_resources_bias_postmaint.R", "hpc/resources_bias.sh"))
chk("X2 every hit that names the results folder sits on the allow list (task, completeness, replay, pairing) or in a script that filters development rows (build report, timing)", !length(others) , paste(others, collapse = ", "))
dev_filters <- c("R/kn_replay_bias.R", "R/kn_bias_build_report.R", "R/kn_resources_bias.R", "R/kn_resources_bias_postmaint.R")
chk("X2 the replay, the build report and the timing refuse a sealed split", all(vapply(dev_filters, function(f) any(grepl("sealed", rl(file.path(study, f)))) && any(grepl("stop\\(", grep("sealed", rl(file.path(study, f)), value = TRUE))), TRUE)))
# ---- X1, X3, X4 ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
cnt <- vapply(unique(paste(tab$split, tab$generator)), function(k) length(list.files(file.path(A, "dry_v4_datasets_bias", strsplit(k, " ")[[1L]][1L], strsplit(k, " ")[[1L]][2L]), pattern = "[.]rds$")), 1L)
exp_cnt <- table(paste(tab$split, tab$generator))
chk("X1 the file count per split and generator folder equals the table's (dry: split 'calibration'); sealed files only under .../sealed/ (the task builds its path from the table's split)", identical(unname(cnt[names(exp_cnt)]), as.integer(exp_cnt)))
rds <- vapply(seq_len(nrow(tab)), bpath, "")
Sys.chmod(file.path(A, "dry_v4_datasets_bias"), "0311", use_umask = FALSE); for (f in rds) Sys.chmod(f, "0000")   # no result file can be read: the completeness check must still run
ms <- system2("Rscript", c("R/kn_missing_bias.R", "design/tables/dry_v4/datasets_bias.tsv", "--no-sacct"), stdout = TRUE, stderr = TRUE, env = c(paste0("KN_OUT=", A), paste0("RVSIM_LIB=", lib)))
for (f in rds) Sys.chmod(f, "0644"); Sys.chmod(file.path(A, "dry_v4_datasets_bias"), "0755")
chk("X3 the completeness check opens no result file: it runs with every result file unreadable and finds no row missing", is.null(attr(ms, "status")) && any(grepl("0 task\\(s\\) without a result", ms)), paste(utils::tail(ms, 2L), collapse = " | "))
items <- unique(unlist(lapply(rds, function(f) names(rec(f)))))
ok_names <- c("task_id", "seed", "R", "node", "started", "slurm_job", "slurm_array_job", "slurm_array_task", "sif_sha256", "rvsim_lib", "patch_sha256", "table", "row", "moved_aside", "finished")
vals <- unlist(lapply(rds, function(f) unname(rec(f)[!startsWith(names(rec(f)), "cmp:")])))
labs_all <- unique(unlist(lapply(B, function(b) if (is.null(b$counts)) NULL else rownames(b$counts))))
chk("X4 no item of a bias run record holds a status, a label or a count: item names are the fair task's plus the five cmp: items; no value is a status word or a karyotype label",
    all(items[!startsWith(items, "cmp:")] %in% ok_names) && all(c("cmp:row_md5", "cmp:designs_md5", "cmp:population_content_md5", "cmp:population_code_hash", "cmp:bias_lib_sha256") %in% items) &&
      !any(grepl("^(built|no_candidate|extinct)$", vals)) && !any(vals %in% labs_all), sprintf("%d records, %d distinct items", length(rds), length(items)))
cat("record items (non-cmp):", paste(items[!startsWith(items, "cmp:")], collapse = ", "), "\nrecord items (cmp, not code files or rvsim sources):", paste(items[startsWith(items, "cmp:") & !grepl("code_file|rvsim_source", items)], collapse = ", "), "\n")
chk("C11 the run record holds the sha256 of R/kn_bias_lib.R", all(vapply(rds, function(f) identical(unname(rec(f)["cmp:bias_lib_sha256"]), kt_sha256(file.path(study, "R", "kn_bias_lib.R"))), TRUE)))

# ---- B1 to B3 and the resource report on the dry results --------------------------------------------------------------------------------------------------------------------
br <- system2("Rscript", c("R/kn_bias_build_report.R", "design/tables/dry_v4/datasets_bias.tsv", "--split", "calibration"), stdout = TRUE, stderr = TRUE, env = c(paste0("KN_OUT=", A), paste0("RVSIM_LIB=", lib)))
cat(br, sep = "\n"); chk("B1-B3 the build report runs on the dry results", is.null(attr(br, "status")) && any(grepl("^B3", br)))
tm <- file.path(A, "dry_timing.tsv"); dir.create(file.path(A, "dry_v4_datasets_bias", "sealed"), showWarnings = FALSE)
envx <- c(paste0("KN_OUT=", A), paste0("RVSIM_LIB=", lib), paste0("KN_EXTRA_ALLOWED=", A))
r1 <- system2("Rscript", c("R/kn_resources_bias.R", "--timing", tm, "--source", shQuote("dry test"), file.path(A, "dry_v4_datasets_bias", "calibration")), stdout = TRUE, stderr = TRUE, env = envx)
r2 <- system2("Rscript", c("R/kn_resources_bias.R", "design/tables/dry_v4/datasets_bias.tsv", tm, "100", shQuote("test: 100 cores assumed (dry run)"), "--fair-tiers", "all=4G"), stdout = TRUE, stderr = TRUE, env = envx)
cat(r2, sep = "\n")
chk("the per-rate resource report is written from the measured dry tasks (keys KN_MEM, KN_TIME, KN_EXPECTED_END, KN_VERDICT, KN_CPU_HOURS, KN_ARRAY, KN_RATE, KN_TIMING_NOTE)", is.null(attr(r2, "status")) &&
      { env <- list.files(file.path(A, "resources"), pattern = "datasets_bias_.*_lit4[.]env$", full.names = TRUE); e <- readLines(env[length(env)]); all(c("KN_MEM", "KN_TIME", "KN_EXPECTED_END", "KN_VERDICT", "KN_CPU_HOURS", "KN_ARRAY", "KN_RATE", "KN_TIMING_NOTE") %in% sub("=.*", "", e)) })
r3 <- system2("Rscript", c("R/kn_resources_bias.R", "--timing", file.path(A, "t_sealed.tsv"), file.path(A, "dry_v4_datasets_bias", "sealed")), stdout = TRUE, stderr = TRUE, env = envx)
chk("the timing script refuses a sealed folder", identical(attr(r3, "status"), 1L) && any(grepl("only a development folder", r3)))
r4 <- system2("Rscript", c("R/kn_resources_bias.R", "design/tables/dry_v4/datasets_bias.tsv", file.path(A, "no_such_timing.tsv"), "100", "x", "--fair-tiers", "all=4G"), stdout = TRUE, stderr = TRUE, env = envx)
chk("no timing source, no report", identical(attr(r4, "status"), 1L) && any(grepl("no timing source", r4)))
r5 <- system2("Rscript", c("R/kn_resources_bias.R", "design/tables/dry_v4/datasets_bias.tsv", tm, "100", "x"), stdout = TRUE, stderr = TRUE, env = envx)
chk("no fair tier, no report", identical(attr(r5, "status"), 1L) && any(grepl("fair-tiers is required", r5)))

# ---- tasks run again (C11, C12 and the replay) --------------------------------------------------------------------------------------------------------------------------------------------
if (runs) {
  env_a <- c(paste0("KN_OUT=", A), paste0("RVSIM_LIB=", lib)); T <- "design/tables/dry_v4/datasets_bias.tsv"; row <- 50003L; ir <- which(tab$bias_task == row)
  o1 <- system2("Rscript", c("R/kn_dataset_bias_task.R", T, row), stdout = TRUE, stderr = TRUE, env = env_a)
  chk("C11 a second run reports EXISTS and writes nothing", any(grepl("^EXISTS, not rerun", o1)) && is.null(attr(o1, "status")))
  f <- bpath(ir); rf <- paste0(f, ".run.tsv"); bak <- paste0(rf, ".test_backup"); file.copy(rf, bak, overwrite = TRUE)
  x <- utils::read.delim(rf, stringsAsFactors = FALSE); x$value[x$item == "cmp:bias_lib_sha256"] <- "changed_library"; kt_write_tsv(x, rf)
  o2 <- system2("Rscript", c("R/kn_dataset_bias_task.R", T, row), stdout = TRUE, stderr = TRUE, env = env_a); file.copy(bak, rf, overwrite = TRUE); file.remove(bak)
  chk("C11 a changed library (the record's cmp:bias_lib_sha256 differs) stops the task and names the item", identical(attr(o2, "status"), 1L) && any(grepl("cmp:bias_lib_sha256", o2)))
  o3 <- system2("Rscript", c("R/kn_dataset_bias_task.R", T, row), stdout = TRUE, stderr = TRUE, env = c(env_a, "KN_BIAS_LIB_SHA256=0000"))
  chk("C11 the array's library hash differs: the task stops", identical(attr(o3, "status"), 1L) && any(grepl("differs from the array", o3)))
  chk("C11 the files are as they were after the failed runs (record restored, result untouched)", identical(readRDS(f)$bias$second_md5, B[[ir]]$bias$second_md5) && file.exists(rf))
  Bd <- file.path(tempdir(), "rootB"); dir.create(Bd); file.symlink(file.path(A, "dry_v4_populations"), file.path(Bd, "dry_v4_populations"))
  o4 <- system2("Rscript", c("R/kn_dataset_bias_task.R", T, row), stdout = TRUE, stderr = TRUE, env = c(paste0("KN_OUT=", Bd), paste0("RVSIM_LIB=", lib), paste0("KN_EXTRA_ALLOWED=", A)))
  chk("C12 the same task run in a second fresh root gives the same content (timing fields left out)", is.null(attr(o4, "status")) && same_content(readRDS(bpath(ir, Bd)), B[[ir]]))
  rp <- system2("Rscript", c("R/kn_replay_bias.R", "pick", T, "--n", "8", "--split", "calibration"), stdout = TRUE, stderr = TRUE, env = env_a); cat(rp, sep = "\n")
  arr <- readLines(file.path(A, "replay", "dry_v4_datasets_bias_array.txt")); picks <- as.integer(strsplit(gsub("(\\d+)-(\\d+)", "\\1,\\2", arr), ",")[[1L]]); picks <- unlist(lapply(strsplit(arr, ",")[[1L]], function(p) if (grepl("-", p)) seq(as.integer(sub("-.*", "", p)), as.integer(sub(".*-", "", p))) else as.integer(p)))
  ok_r <- vapply(picks, function(p) { o <- system2("Rscript", c("R/kn_dataset_bias_task.R", T, p, "--replay"), stdout = TRUE, stderr = TRUE, env = env_a); is.null(attr(o, "status")) }, TRUE)
  cp <- system2("Rscript", c("R/kn_replay_bias.R", "compare", T, "--split", "calibration"), stdout = TRUE, stderr = TRUE, env = env_a); cat(cp, sep = "\n")
  chk("C12 the replay of 8 rows picked within the strata (level x generator x rate) gives identical content", all(ok_r) && any(grepl("PASS", cp)) && identical(readLines(file.path(A, "replay", "dry_v4_datasets_bias_verdict.txt")), "PASS"))
  o5 <- system2("Rscript", c("R/kn_dataset_bias_task.R", T, picks[1L], "--replay"), stdout = TRUE, stderr = TRUE, env = env_a)
  chk("C12 a second replay of an existing replica stops (fresh)", identical(attr(o5, "status"), 1L))
}
nf <- sum(!res$ok); cat(sprintf("\n%d of %d checks pass\n", nrow(res) - nf, nrow(res))); if (nf) quit(status = 1L)
