# test_kn_l2d_cpl_entry_Ver4.R: Ver4 of R/tests/test_kn_l2d_cpl_entry_Ver3.R (unchanged), the fix of step L2D_C.13_fix: the scorer is R/kn_l2d_cpl_score_Ver3.R and the two job scripts are the Ver4 files; new: kind cpl gives the same tables under Ver2 and Ver3 (section 2), the job scripts' names (section 4), the real-shape test is R/tests/test_kn_l2d_cpl_xw_r1.R (changed lines carry `L2D_C.13_fix`).
# test_kn_l2d_cpl_entry_Ver3.R: Ver3 of R/tests/test_kn_l2d_cpl_entry_Ver2.R (unchanged), the fix of step L2D_C.12d: the task-table script and the four shell scripts are the Ver3 files; a stored default record with convergence 1 is kept and counted (l2d_cpl_xw_convergence.tsv), also end to end through stage 1, the scorer and the cross-check's tables; the other defects still leave a data set out. Changed lines carry `L2D_C.12d_fix`.   # L2D_C.12d_fix
# test_kn_l2d_cpl_entry_Ver2.R: Ver2 of R/tests/test_kn_l2d_cpl_entry.R (unchanged), fix round L2D_C.6bfix of audit L2D_C.6b (log/L2D_C.6b.md): every script is the Ver2 file; new in sections 1 to 4: the cross-check's table maker reads the stored records and leaves out and counts what fails (findings 4, 10), the --left-out route end to end, a stage-C U2 record with a wrong build (finding 5), the mode check's two stops (finding 2), the gate of 11.8 as a stop (finding 9), the pre-fit step's --qual and the refused --gate-after (findings 8, 9), --kind refused in ARGS (remark 15). Changed lines carry `L2D_C.6bfix`.   # L2D_C.6bfix
# test_kn_l2d_cpl_entry.R -- step C.5 (code C) of line L2d, stage C: the real call path of every R script and every mode of the stage-C code set in a fresh R process, as its job script calls it, past its first input, on a SYNTHETIC mirror of the study.
#
#   Rscript R/tests/test_kn_l2d_cpl_entry_Ver4.R      (KN_L2D_CPLENTRY_SCRATCH names the scratch folder, else tempdir())   # L2D_C.6bfix   # L2D_C.12d_fix   # L2D_C.13_fix
#
# Why (the lessons of stage 6, step 6.12): two defects of stage 6 showed on RED only, because every earlier test called functions with the environment already loaded. Here every script is run as `Rscript <file> <mode> ...`, one fresh process per call,
# on a mirror of the study (a copy of R/, made-up design tables with made-up ids, a stub package called karst under a folder lib_l2d_form3, made-up truth objects and made-up fit records of the five forms). Kinds of checks:
#   1  the tables of the fit tasks: frame, tasks (first, modes, main), link, xw; the counts; the refused starts; what a gate stops;
#   2  the unit step of stage 1 (the marked profile, modes check, group, assemble) and the scorer (units, summary, modes) on made-up records, end to end: the tables the curve is read from;
#   3  every mode of every script resolves (codetools::findGlobals on the files each script block loads: no unresolved name that a function of the script can reach);
#   4  the gate checks of the four shell scripts (the gate-only mode; the same text in the four), `bash -n`, and the refusals of the submit scripts;
#   5  the static checks (scripts/kn_static_check.sh and R/kn_split_guard_check.R) on every file of the set.
# The tests read no data set, population, fit or forecast of the study: every fixture is made here, in the scratch folder. One R process at a time (the line's lock).
args_ <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args_[grep("^--file=", args_)])))
study <- normalizePath(file.path(here, "..", ".."))
scratch <- Sys.getenv("KN_L2D_CPLENTRY_SCRATCH", file.path(tempdir(), "cplentry_scratch")); unlink(scratch, recursive = TRUE); dir.create(scratch, recursive = TRUE)
scratch <- normalizePath(scratch)
rscript <- file.path(R.home("bin"), "Rscript"); rbin <- file.path(R.home("bin"), "R")
n_ok <- 0L; fails <- 0L
ok <- function(cond, msg) { if (isTRUE(cond)) { n_ok <<- n_ok + 1L; cat("PASS", msg, "\n") } else { fails <<- fails + 1L; cat("FAIL", msg, "\n") } }
`%||%` <- function(a, b) if (is.null(a)) b else a
rd_tsv <- function(f) { hd <- strsplit(readLines(f, n = 1L), "\t", fixed = TRUE)[[1L]]; cc <- rep(NA_character_, length(hd)); names(cc) <- hd; cc[intersect(c("dataset_id", "base_id", "level_id"), hd)] <- "character"; utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = cc) }
resolution <- "could not find function|object '[^']+' not found|unused argument|attempt to apply non-function|argument \".*\" is missing, with no default"

cat("== 0. the mirror ==\n")
ms <- file.path(scratch, "mstudy"); dir.create(file.path(ms, "R"), recursive = TRUE)
invisible(file.copy(list.files(file.path(study, "R"), pattern = "\\.(R|patch)$", full.names = TRUE), file.path(ms, "R")))
dir.create(file.path(ms, "isolation")); invisible(file.copy(file.path(study, "isolation", "SEALED.tsv"), file.path(ms, "isolation")))
dir.create(file.path(ms, "design", "tables"), recursive = TRUE); dir.create(file.path(ms, "log"))
lab <- "l2d_cpl_syn"; L <- file.path(ms, "results_hpc", "l2d", lab); T <- file.path(L, "tables"); dir.create(T, recursive = TRUE)
# the design tables of the guard: made-up ids; the stage-C ids and the stage-2 ids of the cross-check are development, one sealed id is added to each to show that the guard knows them
n_chr <- 12L; lab_of <- function(M) apply(M, 1L, paste, collapse = ".")
nb <- 6L; per <- 6L; levels_all <- c("str", "m0p50", "m0p25", "p0p00", "p0p25")
mk_truth_obj <- function(seed, event = FALSE, wob = 1) {
  set.seed(seed); fnd <- rep(2L, n_chr); at <- function(ch, d) { x <- fnd; x[ch] <- x[ch] + d; x }
  maj <- rbind(fnd, at(1L, 1L), at(2L, 1L)); mn <- rbind(at(3L, 1L), at(4L, 1L), at(5L, -1L), at(6L, -1L), at(7L, 1L), at(7L, -1L))
  cnt <- data.frame(k = c(lab_of(maj), lab_of(mn)), c0 = c(700, 150, 120, 0, 0, 0, 0, 0, 0), c1 = c(450, 300, 200, 2, 2, 2, 2, 1, 1), stringsAsFactors = FALSE)
  nbr <- unique(do.call(rbind, lapply(seq_len(n_chr), function(c) do.call(rbind, lapply(c(-1L, 1L), function(d) { X <- maj; X[, c] <- X[, c] + d; X[X[, c] >= 1L & X[, c] <= 4L, , drop = FALSE] })))))
  all_k <- unique(c(cnt$k, lab_of(nbr))); K <- matrix(as.integer(do.call(rbind, strsplit(all_k, ".", fixed = TRUE))), ncol = n_chr)
  g <- matrix(rnorm(n_chr * 4L, 0, 0.05 * wob), n_chr, 4L)
  rate <- apply(K, 1L, function(r) sum(g[cbind(seq_len(n_chr), r)])) + 0.2
  nodes <- data.frame(karyotype = all_k, count_t0 = 0, count_t1 = 0, rate = rate, multiplier = 1, in_benchmark = TRUE, stringsAsFactors = FALSE)
  m <- match(cnt$k, nodes$karyotype); nodes$count_t0[m] <- cnt$c0; nodes$count_t1[m] <- cnt$c1
  if (event) nodes$multiplier[nodes$karyotype == paste(at(3L, 1L), collapse = ".")] <- 2
  list(nodes = nodes, summary = list(theta = 0.05), truth_valid = TRUE)
}
rows <- list(); k <- 0L
specs <- rbind(expand.grid(lv = c(levels_all, "hng"), ev = FALSE, stringsAsFactors = FALSE), data.frame(lv = "m0p25", ev = TRUE))
for (s in seq_len(nrow(specs))) for (b in seq_len(nb)) for (j in seq_len(if (specs$ev[s]) 2L else per)) {
  k <- k + 1L; lv <- specs$lv[s]; ev <- specs$ev[s]
  cond <- if (lv == "hng") "CPL-J3P4g-hng" else paste0("CPL-J3P4g-", lv, if (ev) "-chr-x2" else ""); id <- sprintf("syn%s%s_%02d_%d", lv, if (ev) "c" else "", b, j); gen <- if (j %% 2L) "abm_karst" else "abm_alfak"
  rows[[k]] <- data.frame(dataset_id = id, population_id = paste0("pop_", id), base_seed = 169000L + b, condition_id = cond, set = "L2d-cpl", rate_id = "lit2", generator = gen, design_id = "T2-i2-d2", split = "development", cutoff_day = 126L, n_tp = 2L, t0 = 100L,
                          stage = if (b == 1L) "timing" else "main", group = if (lv == "hng") "cpl-hng" else if (ev) "cpl-chr" else "cpl", cpl_level_id = lv, landscape_id = paste0("ls_", lv, if (ev) "c" else "", "_", b), beta = 0.00049, stringsAsFactors = FALSE)
}
dsT <- do.call(rbind, rows)
wtab <- function(x, f) writeLines(c(paste(names(x), collapse = "\t"), apply(x, 1L, function(r) paste(trimws(r), collapse = "\t"))), f)
wtab(dsT, file.path(T, "l2d_cpl_datasets.tsv"))
popT <- data.frame(population_id = dsT$population_id, split = "development", beta = 0.00049, stringsAsFactors = FALSE); popT <- popT[!duplicated(popT$population_id), ]; wtab(popT, file.path(T, "l2d_cpl_populations.tsv"))
mk_design <- function(f, idcol, dev, sealed) writeLines(c(paste0(idcol, "\tsplit"), paste0(dev, "\tdevelopment"), paste0(sealed, "\tsealed")), file.path(ms, "design", "tables", f))
mk_design("populations.tsv", "population_id", "syn_pop_dev", "syn_pop_sealed"); mk_design("datasets.tsv", "dataset_id", "syn_ds_dev", "syn_ds_sealed"); mk_design("datasets_bias.tsv", "bias_dataset_id", "syn_bias_dev", "syn_bias_sealed"); mk_design("landscapes.tsv", "landscape_id", "syn_ls_dev", "syn_ls_sealed")
# a stub library called karst under lib_l2d_form3 with the four files the build hash is taken from
lib_files <- c("DESCRIPTION", "R/karst.rdb", "R/karst.rdx", "libs/karst.so")
for (f in lib_files) { p <- file.path(ms, "lib_l2d_form3", "karst", f); dir.create(dirname(p), recursive = TRUE, showWarnings = FALSE); writeBin(charToRaw(paste("stub", f, "\n")), p) }
stub_hash <- local({ rel <- sort(lib_files, method = "radix"); l <- paste0(vapply(file.path(ms, "lib_l2d_form3", "karst", rel), function(p) digest::digest(file = p, algo = "sha256"), ""), "  ", rel, "\n"); digest::digest(enc2utf8(paste(l, collapse = "")), algo = "sha256", serialize = FALSE) })
ok(nrow(dsT) == length(unique(dsT$dataset_id)) && sum(dsT$stage == "timing") > 0L, sprintf("the mirror: %d made-up data sets (%d timing, %d main), 5 levels + the twin + one event condition, made-up design tables, a stub library", nrow(dsT), sum(dsT$stage == "timing"), sum(dsT$stage == "main")))
fresh <- function(script, args = character(), env = character(), where = ms) {
  o <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(file.path(where, "R", script)), vapply(args, shQuote, "")), stdout = TRUE, stderr = TRUE, env = c("KN_STUDY=", env)))
  list(out = paste(o, collapse = "\n"), status = as.integer(attr(o, "status") %||% 0L))
}
chk <- function(label, script, args, pattern, status = 1L, env = character()) {
  r <- fresh(script, args, env); good <- r$status == status && grepl(pattern, r$out) && !grepl(resolution, r$out)
  ok(good, sprintf("%s %s: exit %d, %s", script, label, r$status, if (good) "stops at its own first input (no error of resolution)" else substr(gsub("\n", " | ", r$out), max(1L, nchar(r$out) - 200L), nchar(r$out)))); invisible(r)
}

cat("== 1. the fit task tables ==\n")
ft <- "kn_l2d_cpl_fit_tasks_Ver3.R"; ds_arg <- c("--datasets", file.path(T, "l2d_cpl_datasets.tsv"), "--populations", file.path(T, "l2d_cpl_populations.tsv"))   # L2D_C.6bfix   # L2D_C.12d_fix
r <- fresh(ft, c("frame", "--l2d-root", L, ds_arg)); fc <- if (file.exists(file.path(T, "l2d_cpl_frame_counts.tsv"))) rd_tsv(file.path(T, "l2d_cpl_frame_counts.tsv")) else NULL
ok(r$status == 0L && !is.null(fc) && all(fc$match) && fc$value[fc$item == "fits_first"] == sum(dsT$stage == "timing") * 10L, sprintf("frame: the counts of the table are derived from it and agree (first array %d fits)", if (is.null(fc)) NA else fc$value[fc$item == "fits_first"]))
r <- fresh(ft, c("frame", "--l2d-root", L, ds_arg, "--production")); ok(r$status == 1L && grepl("STOP S-C2", r$out) && !grepl(resolution, r$out), "frame --production on a mirror that is not the design's size: stop S-C2 (made to fail)")
r <- fresh(ft, c("tasks", "--l2d-root", L, ds_arg))
tf <- file.path(T, c("tasks_l2d_cpl_first.tsv", "tasks_l2d_cpl_modes.tsv", "tasks_l2d_cpl_main.tsv"))
ok(r$status == 0L && all(file.exists(tf)) && file.exists(file.path(T, "run2_tables_manifest.tsv")) && !grepl(resolution, r$out), sprintf("tasks: the three tables and the manifest are written without any gate file (the gates stand at the submission); %s", utils::tail(strsplit(r$out, "\n")[[1L]], 1L)))
tt <- lapply(tf, rd_tsv); names(tt) <- c("first", "modes", "main")
n_tim <- sum(dsT$stage == "timing"); n_mod <- sum(dsT$stage == "timing" & dsT$group == "cpl")
ok(nrow(tt$first) == n_tim * 10L && nrow(tt$main) == (nrow(dsT) - n_tim) * 10L && all(tt$first$purpose == "L2d-cpl-fit") && all(tt$main$purpose == "L2d-cpl-fit") && all(tt$modes$purpose == "L2d-cpl-modes"), sprintf("first %d rows (timing data sets x 5 forms x 2 arms), main %d rows, purposes L2d-cpl-fit and L2d-cpl-modes", nrow(tt$first), nrow(tt$main)))
ref <- if (file.exists(file.path(T, "l2d_cpl_modes_refused.tsv"))) rd_tsv(file.path(T, "l2d_cpl_modes_refused.tsv")) else data.frame(dataset_id = character(0))
ok(nrow(tt$modes) + nrow(ref) == n_mod * 8L && all(tt$modes$arm == "oracle") && all(tt$modes$dataset_id %in% dsT$dataset_id[dsT$stage == "timing" & dsT$group == "cpl"]) && !any(grepl("-chr-|hng", tt$modes$condition_id)), sprintf("the mode check: %d event-free data sets of the first base seed, 8 variants (4 starts of U4a and U4b), oracle arm; %d m4 starts refused (|u1 - u2| < 0.1) and listed, not redrawn", n_mod, nrow(ref)))
ok(!any(duplicated(c(tt$first$row_id, tt$modes$row_id, tt$main$row_id))) && all(tt$first$seed_key == sprintf("fit|%s|karst|default", tt$first$dataset_id)) && all(tt$modes$seed_key == sprintf("fit|%s|karst|default", tt$modes$dataset_id)) && all(grepl("__fit__karst__(oracle|default)__L2d-U", tt$main$row_id)), "every fit id is new; the seed key is fit|<dataset_id>|karst|default for every form and start (the same key for all)")
ok(all(tt$first$beta_fit[tt$first$arm == "default"] == 5e-5) && all(tt$first$beta_fit[tt$first$arm == "oracle"] == tt$first$beta_own[tt$first$arm == "oracle"]) && all(tt$first$beta_own == 0.00049) && setequal(tt$first$variant, c("L2d-U0", "L2d-U2", "L2d-U3", "L2d-U4a", "L2d-U4b")), "beta: 5e-5 in the default arm, the population's own 4.9e-4 in the oracle arm; the five variants")
ok(all(tt$first$task == seq_len(nrow(tt$first))) && any(tt$modes$variant == "L2d-U4a-m1") && !any(grepl("L2d-U3-m", tt$modes$variant)), "task numbers 1..n; the mode check has U4a and U4b only (no U3)")
man <- rd_tsv(file.path(T, "run2_tables_manifest.tsv")); ok(all(c("output", "input", "build", "gate") %in% man$role) && all(c("tasks_l2d_cpl_first.tsv", "tasks_l2d_cpl_modes.tsv", "tasks_l2d_cpl_main.tsv") %in% basename(man$file[man$role == "output"])), "the manifest lists the outputs, the inputs, the build and the gate")
ok(fresh(ft, c("tasks", "--l2d-root", file.path(ms, "results_hpc", "l2d", "l2d_s6_x"), ds_arg))$status != 0L && grepl("not a stage-C label", fresh(ft, c("tasks", "--l2d-root", file.path(ms, "results_hpc", "l2d", "l2d_s6_x"), ds_arg))$out), "a label that is not l2d_cpl_<date> is refused")
ok(grepl("not accepted|not an option", fresh(ft, c("tasks", "--supersede", "--l2d-root", L, ds_arg))$out) && grepl("KN_SUPERSEDE", fresh(ft, c("tasks", "--l2d-root", L, ds_arg), env = "KN_SUPERSEDE=1")$out), "--supersede and KN_SUPERSEDE are refused")
chk("bogus mode", ft, c("bogus", "--l2d-root", L), "usage")
chk("tasks without --datasets", ft, c("tasks", "--l2d-root", L), "--datasets is required")
chk("link without --datasets", ft, c("link", "--l2d-root", L), "--datasets is required")
chk("xw without --baseline", ft, c("xw", "--l2d-root", L), "--baseline, --run2-root and --ref-records are required")   # L2D_C.6bfix

cat("== 2. the truth objects, the arrangement, made-up fit records, the unit step of stage 1 and the scorer, end to end ==\n")
set.seed(31)
# truth objects in step C.4's layout: <label>/truths/<generator>/<id>__truth.rds (+ .run.tsv) and __nodes.tsv; the data-set records of step C.4 are not needed by anything after the truth task
kk <- 0L
for (i in seq_len(nrow(dsT))) {
  d <- dsT[i, ]; tr <- mk_truth_obj(7000L + i, event = grepl("-chr-", d$condition_id), wob = 1 + 0.3 * match(d$cpl_level_id, c(levels_all, "hng")))
  dd <- file.path(L, "truths", d$generator); dir.create(dd, recursive = TRUE, showWarnings = FALSE)
  f <- file.path(dd, paste0(d$dataset_id, "__truth.rds")); saveRDS(list(dataset_id = d$dataset_id, row_id = paste0(d$dataset_id, "__truth"), status = "ok", truth = tr), f); writeLines(c("item\tvalue", "status\tok"), paste0(f, ".run.tsv"))
  writeLines(c("karyotype", sort(tr$nodes$karyotype)), file.path(dd, paste0(d$dataset_id, "__nodes.tsv")))
}
r <- fresh(ft, c("link", "--l2d-root", L, "--datasets", file.path(T, "l2d_cpl_datasets.tsv")))
lk <- file.path(L, "truths", "truth", "lit2", paste0(dsT$dataset_id[1L], c("__truth.rds", "__truth.rds.run.tsv", "__nodes.tsv")))
ok(r$status == 0L && all(file.exists(lk)) && all(nzchar(Sys.readlink(lk))) && !grepl(resolution, r$out), sprintf("link: %s; the links point to the files of step C.4 (%s)", utils::tail(strsplit(r$out, "\n")[[1L]], 1L), Sys.readlink(lk[1L])))
r2 <- fresh(ft, c("link", "--l2d-root", L, "--datasets", file.path(T, "l2d_cpl_datasets.tsv"))); ok(r2$status == 0L && grepl("0 link\\(s\\) made", r2$out), "link: a second run is add-only (nothing made, everything kept)")
invisible(file.remove(file.path(L, "truths", "truth", "lit2", paste0(dsT$dataset_id[2L], "__nodes.tsv")))); unlink(file.path(L, "truths", dsT$generator[2L], paste0(dsT$dataset_id[2L], "__nodes.tsv")))
r3 <- fresh(ft, c("link", "--l2d-root", L, "--datasets", file.path(T, "l2d_cpl_datasets.tsv"))); ok(r3$status == 1L && grepl("1 data set\\(s\\) without their truth files", r3$out) && file.exists(file.path(T, "l2d_cpl_link_missing.tsv")), "link: a data set whose truth files are missing is listed and the exit is 1 (made to fail)")
writeLines(c("karyotype", "x"), file.path(L, "truths", dsT$generator[2L], paste0(dsT$dataset_id[2L], "__nodes.tsv"))); invisible(fresh(ft, c("link", "--l2d-root", L, "--datasets", file.path(T, "l2d_cpl_datasets.tsv"))))
# made-up fit records of the five forms in both arms (and the starts of the mode check): prediction on the nodes, the fields the scorer reads
read_nodes <- function(id, gen) readRDS(file.path(L, "truths", gen, paste0(id, "__truth.rds")))$truth
write_rec <- function(rec, root, rate, fid) { f <- file.path(root, "fits", "karst", rate, paste0(fid, ".rds")); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); saveRDS(rec, f); writeLines(c("item\tvalue", paste0("status\t", rec$status)), paste0(f, ".run.tsv")); invisible(f) }
dom_of <- function(tr) { cn <- cbind(tr$nodes$count_t0, tr$nodes$count_t1); rownames(cn) <- tr$nodes$karyotype; cn <- cn[rowSums(cn) > 0, , drop = FALSE]; mj <- rownames(cn)[pmax(cn[, 1] / sum(cn[, 1]), cn[, 2] / sum(cn[, 2])) >= 0.01 & rowSums(cn) >= 3]
  M <- matrix(as.integer(do.call(rbind, strsplit(mj, ".", fixed = TRUE))), ncol = n_chr); nbr <- unique(do.call(rbind, lapply(seq_len(n_chr), function(c) do.call(rbind, lapply(c(-1L, 1L), function(d) { X <- M; X[, c] <- X[, c] + d; X[X[, c] >= 1L & X[, c] <= max(cn_obs(cn)) + 1L, , drop = FALSE] }))))); union(mj, lab_of(nbr)) }
cn_obs <- function(cn) matrix(as.integer(do.call(rbind, strsplit(rownames(cn), ".", fixed = TRUE))), ncol = n_chr)
forms_v <- c("L2d-U0", "L2d-U2", "L2d-U3", "L2d-U4a", "L2d-U4b")
mk_rec <- function(id, tr, dom, arm, variant, ref, start_k = NA_integer_) {
  nodes <- tr$nodes; set.seed(sum(utf8ToInt(paste(id, arm, variant))) %% 100000L)
  f <- 0.4 + 0.05 * sin(seq_len(nrow(nodes))) + rnorm(nrow(nodes), 0, 0.01) * match(variant, c(forms_v, paste0("L2d-U4a-m", 1:4), paste0("L2d-U4b-m", 1:4)))
  u4 <- grepl("^L2d-U4", variant); st <- if (grepl("U4a", variant)) "U4a" else "U4b"
  sd_d <- if (!u4) NA_real_ else exp(log(0.03) + rnorm(1, 0, 0.3)); sd_s <- if (!u4) NA_real_ else exp(log(0.026) + rnorm(1, 0, 0.3))
  fid <- kn_run2_fit_id(id, "karst", arm, variant)
  list(status = "ok", fit_id = fid, dataset_id = id, row_id = fid, arm = arm, variant = variant, beta_given = if (arm == "oracle") 0.00049 else 5e-5, domain = dom, prediction_on = "nodes",
       prediction = data.frame(karyotype = nodes$karyotype, fitness = f, stringsAsFactors = FALSE), convergence = 0L, seed = kn_run2_seed(sprintf("fit|%s|karst|default", id)), runner_hash = "RUNNERH", code_hash = "CODEH", seed_key = sprintf("fit|%s|karst|default", id), seconds = 3, peak_memory = 120, memory_tier = "4G", node = "n1", library_hash = "lib", message = NA_character_, map = NULL,   # L2D_C.6bfix
       extra = list(as_alfak_seed = 777L, build_sha256 = stub_hash, patch_sha256 = "patch", n_domain = length(dom),
                    l2d = list(form = { fv <- sub("-m[1-4]$", "", variant); if (fv == "L2d-U0") "U0" else if (fv == "L2d-U2") "U2" else if (fv == "L2d-U3") "U3" else "U4" }, variant = variant, stored_fit_id = kn_run2_fit_id(id, "karst", arm, "L2d-U0"), reference = ref, centre = rep(2, n_chr), objective = 100 + rnorm(1, 0, 0.001) - 0.3 * (!is.na(start_k)),
                               structure_ok = TRUE, optimiser_message = "ok", scale_trend = 0.02, scale_dosage = sd_d, scale_step = sd_s, scale_residual = 0.05, scale_curvature = 0.01, setting = if (u4) st else NA_character_, share_preset = NA_real_, n_steps = 3L, n_trend = 3L, n_major = 3L,
                               one_major_is_r = FALSE, r_is_major = TRUE, outside_rule = "continue", seconds_fit = 2, seconds_post = 1, seconds_checks = 0, post_error = NA_character_)))
}
Sys.setenv(KN_STUDY = study); suppressPackageStartupMessages(library(digest)); for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_d4_score_lib.R", "kn_d4_table_lib.R", "kn_d4b_score_lib.R", "kn_l1e_lib_Ver3.R", "kn_l2d_s6_checks_Ver2.R")) source(file.path(study, "R", f))
kn_split_guard_start()      # the guard of the study's own design tables (no table of the study is read by this test); the fixtures are made up
kn_l2d_mode_refused_start_syn <- function(id, fm) kn_l2d_mode_refused_start(id, fm, "cpl")
t_rec <- Sys.time(); n_rec <- 0L
for (i in seq_len(nrow(dsT))) {
  d <- dsT[i, ]; tr <- read_nodes(d$dataset_id, d$generator); dom <- dom_of(tr); ref <- kl1e_ref_syn <- { cn <- stats::setNames(tr$nodes$count_t0 + tr$nodes$count_t1, tr$nodes$karyotype); cd <- unname(cn[dom]); cd[is.na(cd)] <- 0; dom[which(cd == max(cd))[1L]] }
  for (arm in c("oracle", "default")) for (v in forms_v) { write_rec(mk_rec(d$dataset_id, tr, dom, arm, v, ref), L, "lit2", kn_run2_fit_id(d$dataset_id, "karst", arm, v)); n_rec <- n_rec + 1L }
  if (d$stage == "timing" && d$group == "cpl") for (fm in c("U4a", "U4b")) for (k in 1:4) { if (k == 4L && kn_l2d_mode_refused_start_syn(d$dataset_id, fm)) next; write_rec(mk_rec(d$dataset_id, tr, dom, "oracle", sprintf("L2d-%s-m%d", fm, k), ref, k), L, "lit2", kn_run2_fit_id(d$dataset_id, "karst", "oracle", sprintf("L2d-%s-m%d", fm, k))); n_rec <- n_rec + 1L }
}
cat(sprintf("     %d made-up fit records written in %.0f s\n", n_rec, as.numeric(difftime(Sys.time(), t_rec, units = "secs"))))
ok(n_rec == nrow(dsT) * 10L + n_mod * 8L - 6L, sprintf("the made-up records: five forms x two arms for each of the %d data sets, and the starts of the mode check on the %d event-free data sets of the first base seed (the 6 refused m4 starts have no record)", nrow(dsT), n_mod))
base_tabs <- paste(file.path(T, c("tasks_l2d_cpl_first.tsv", "tasks_l2d_cpl_main.tsv")), collapse = ",")
env_run2 <- paste0("KN_RUN2_OUT=", L)
pr_args <- function(mode, ...) c("--mode", mode, "--baseline", base_tabs, "--datasets", file.path(T, "l2d_cpl_datasets.tsv"), "--label", "u0", "--out", file.path(L, "s1"), ...)
pf <- "kn_l2d_cpl_profile.R"
r <- fresh(pf, pr_args("check"), env_run2); ok(r$status == 0L && !grepl(resolution, r$out) && file.exists(file.path(L, "s1", "u0", "check", "l2d_checkonly.tsv")), sprintf("profile --mode check: exit %d; %s", r$status, utils::tail(strsplit(r$out, "\n")[[1L]], 1L)))
for (g in c("cpl", "cpl-chr", "cpl-hng")) {
  r <- fresh(pf, pr_args("group", "--group", g), env_run2)
  ok(r$status == 0L && !grepl(resolution, r$out) && file.exists(file.path(L, "s1", "u0", g, "l2d_datasets.tsv")) && file.exists(file.path(L, "s1", "u0", g, "l2d_units.tsv.gz")), sprintf("profile --mode group --group %s: exit %d; %s", g, r$status, utils::tail(strsplit(r$out, "\n")[[1L]], 1L)))
  if (r$status != 0L) cat(substr(r$out, max(1L, nchar(r$out) - 800L), nchar(r$out)), "\n")
}
r <- fresh(pf, c("--mode", "assemble", "--label", "u0", "--out", file.path(L, "s1")), env_run2); ok(r$status == 0L && !grepl(resolution, r$out) && file.exists(file.path(L, "s1", "u0", "summary", "l2d_cell.tsv")), sprintf("profile --mode assemble: exit %d; %s", r$status, utils::tail(strsplit(r$out, "\n")[[1L]], 1L)))
if (r$status != 0L) cat(substr(r$out, max(1L, nchar(r$out) - 800L), nchar(r$out)), "\n")
chk("bogus mode", pf, c("--mode", "bogus", "--label", "x"), "--mode check\\|group\\|assemble\\|join is required")
ds1 <- rd_tsv(file.path(L, "s1", "u0", "cpl", "l2d_datasets.tsv"))
ok(all(ds1$kept) && all(ds1$group == "cpl") && nrow(ds1) == sum(dsT$group == "cpl") && !any(grepl("^(chr|ctx|iso|bg-)", ds1$group)), sprintf("the unit step of stage 1 (the marked copy) keeps all %d data sets of the group cpl, with the label cpl and the U0 records of the variant L2d-U0", nrow(ds1)))
cellS <- rd_tsv(file.path(L, "s1", "u0", "summary", "l2d_cell.tsv")); ok(all(grepl("^d1\\|table\\|l2d_cpl\\|s1cell\\|", cellS$key)) && any(cellS$group_set == "cpl" & cellS$measure == "m3_split"), "the assembled cells of stage 1 are keyed d1|table|l2d_cpl|s1cell|<group set>|..., with the group sets of stage C")
# the landscape table (the axis values), the pre-fit step, the protocol hash file
axis0 <- c(str = -0.82, m0p50 = -0.5, m0p25 = -0.25, p0p00 = 0, p0p25 = 0.25)
lsT <- do.call(rbind, lapply(levels_all, function(lv) do.call(rbind, lapply(seq_len(nb), function(b) data.frame(landscape_id = paste0("ls_", lv, "_", b), base_seed = 169000L + b, cpl_level_id = lv, condition_id = paste0("CPL-J3P4g-", lv), cpl_event = "none", cpl_axis = axis0[[lv]] + if (lv == "str") 0.01 * b else 0, split = "development", stringsAsFactors = FALSE)))))
wtab(lsT, file.path(T, "l2d_cpl_landscapes.tsv"))
pre <- "kn_l2d_cpl_prefit_Ver2.R"; out_pre <- file.path(L, "prefit")   # L2D_C.6bfix
for (p in 1:2) { r <- fresh(pre, c("units", "--datasets", file.path(T, "l2d_cpl_datasets.tsv"), "--truth-root", file.path(L, "truths"), "--part", p, "--of", "2", "--out", out_pre)); ok(r$status == 0L && !grepl(resolution, r$out), sprintf("prefit units part %d: exit %d", p, r$status)) }
r <- fresh(pre, c("summary", "--out", out_pre, "--of", "2", "--landscapes", file.path(T, "l2d_cpl_landscapes.tsv"))); ok(!grepl(resolution, r$out) && file.exists(file.path(out_pre, "prefit_axis.tsv")) && file.exists(file.path(out_pre, "prefit_cell.tsv")), sprintf("prefit summary: exit %d (a MISS of the gate is an exit 1: the data are made up); %s", r$status, utils::tail(strsplit(r$out, "\n")[[1L]], 1L)))
# the xw kind of the pre-fit step on the same made-up data sets (their group is not a wavelength: nothing is planned, and the step says so)
KSC_files <- c("R/kn_boot_guard.R", "R/kn_guard.R", "R/kn_split_guard.R", "R/kn_run2_lib.R", "R/kn_measures.R", "R/kn_d4_score_lib.R", "R/kn_d4_table_lib.R", "R/kn_d4b_score_lib.R", "R/kn_l1e_lib_Ver3.R", "R/kn_l2d_cpl_lib.R", "R/kn_l2d_s6_checks_Ver2.R", "R/kn_l2d_cpl_prefit_Ver2.R", "R/kn_l2d_cpl_score_Ver3.R")   # L2D_C.6bfix   # L2D_C.13_fix
writeLines(c("# protocol hash file of the mirror", paste0(vapply(c(KSC_files, "R/kn_l2d_cpl_score_Ver2.R"), function(f) digest::digest(file = file.path(ms, f), algo = "sha256"), ""), "  ", c(KSC_files, "R/kn_l2d_cpl_score_Ver2.R"))), file.path(L, "protocol_sha256.txt"))   # L2D_C.13_fix
sc <- "kn_l2d_cpl_score_Ver3.R"; sc_common <- c("--s1-dir", file.path(L, "s1", "u0"), "--run2-root", L, "--l2d-root", L, "--datasets", file.path(T, "l2d_cpl_datasets.tsv"))   # L2D_C.6bfix   # L2D_C.13_fix
for (p in 1:2) { r <- fresh(sc, c("units", sc_common, "--part", p, "--of", "2")); ok(r$status == 0L && !grepl(resolution, r$out) && file.exists(file.path(L, "tables", "parts", sprintf("units_%03d.tsv.gz", p))), sprintf("scorer units part %d: exit %d; %s", p, r$status, utils::tail(strsplit(r$out, "\n")[[1L]], 1L)))
  if (r$status != 0L) cat(substr(r$out, max(1L, nchar(r$out) - 1200L), nchar(r$out)), "\n") }
r <- fresh(sc, c("summary", "--l2d-root", L, "--s1-dir", file.path(L, "s1", "u0"), "--axis", file.path(out_pre, "prefit_axis.tsv"), "--prefit-dir", out_pre, "--of", "2"))
ok(r$status %in% c(0L, 1L) && !grepl(resolution, r$out) && file.exists(file.path(L, "tables", "l2d_cpl_rows.tsv")) && file.exists(file.path(L, "tables", "l2d_cpl_checks.txt")), sprintf("scorer summary: exit %d; %s", r$status, utils::tail(strsplit(r$out, "\n")[[1L]], 1L)))   # L2D_C.6bfix
r_sum <- r   # L2D_C.6bfix
if (r$status != 0L) cat(substr(r$out, max(1L, nchar(r$out) - 1500L), nchar(r$out)), "\n")
tabs_out <- file.path(L, "tables")
# L2D_C.13_fix (begin; kind cpl behaves as in Ver2: the same units and summary tables on the same fixtures)
sc_v2 <- "kn_l2d_cpl_score_Ver2.R"; out_v2 <- file.path(L, "tables_v2")
for (p in 1:2) invisible(fresh(sc_v2, c("units", sc_common, "--part", p, "--of", "2", "--out", out_v2)))
r_v2 <- fresh(sc_v2, c("summary", "--l2d-root", L, "--s1-dir", file.path(L, "s1", "u0"), "--axis", file.path(out_pre, "prefit_axis.tsv"), "--prefit-dir", out_pre, "--of", "2", "--out", out_v2))
rd_lines <- function(f) { con <- if (grepl("\\.gz$", f)) gzfile(f, "rt") else file(f, "rt"); on.exit(close(con)); readLines(con, warn = FALSE) }
f_cmp <- c(list.files(out_v2, pattern = "^l2d_cpl_"), file.path("parts", list.files(file.path(out_v2, "parts"))))   # the files Ver2 wrote (the folder of Ver3 also holds the mirror's own input tables)
same_cmp <- vapply(f_cmp, function(f) file.exists(file.path(tabs_out, f)) && identical(rd_lines(file.path(tabs_out, f)), rd_lines(file.path(out_v2, f))), NA)
ok(length(f_cmp) > 25L && all(same_cmp) && r_v2$status == r_sum$status && sum(grepl("^parts/", f_cmp)) >= 8L,
   sprintf("kind cpl: the scorer of Ver3 and of Ver2 on the same fixtures give identical tables (%d files compared, parts included, same exit %d)%s", length(f_cmp), r_sum$status, if (all(same_cmp)) "" else paste0("; DIFFERENT: ", paste(f_cmp[!same_cmp], collapse = ", "))))
# L2D_C.13_fix (end)
fitsT <- rd_tsv(file.path(tabs_out, "l2d_cpl_fits.tsv")); unitsT <- utils::read.delim(file.path(tabs_out, "l2d_cpl_units.tsv.gz"), stringsAsFactors = FALSE)
ok(!anyNA(fitsT$cond_group) && all(fitsT$cond_group %in% c("cpl", "cpl-chr", "cpl-hng")) && !anyNA(unitsT$group) && all(unitsT$group %in% c("cpl", "cpl-chr", "cpl-hng")) && !any(c("chr", "ctx", "iso", "bg-G", "bg-MG", "ctrl", "patchy") %in% c(fitsT$group, unitsT$group)), "test 6 of note 15.6 at the scorer: no table written by the scorer holds a group that is NA or one of the study's")
ok(all(c("in_str", "in_m0p25_chr", "in_hng", "level_id", "stage") %in% names(fitsT)) && all(fitsT$table %in% c("first", "main")) && all(fitsT$purpose == "L2d-cpl-fit") && setequal(fitsT$form_key, c("U2", "U3", "U4a", "U4b")), "the fits table: the set flags, the level, the table (first or main), the purpose L2d-cpl-fit and the four new forms")
cw <- utils::read.delim(file.path(tabs_out, "l2d_cpl_curve_words.tsv")); rowsT <- utils::read.delim(file.path(tabs_out, "l2d_cpl_rows.tsv"))
ok(all(c("str", "m0p50", "m0p25", "p0p00", "p0p25") %in% cw$level_id) && all(c("main@str", "default_arm@m0p25", "event@m0p25", "hinge_twin") %in% rowsT$reading) && all(c("level_id") %in% names(rowsT)) && any(rowsT$main), "the curve's words cover the five levels; the rows table has the readings main@<level>, default_arm@<level>, event@<level> and hinge_twin")
ok(file.exists(file.path(tabs_out, "l2d_cpl_gate_after.txt")) && grepl("realised coupling after the fits", readLines(file.path(tabs_out, "l2d_cpl_checks.txt"))[5L]) && any(grepl("^U4[ab]:", readLines(file.path(tabs_out, "l2d_cpl_checks.txt")))), "stage 1's M3 after the fits with the gate of 11.8, and the sentences of reading 5, are written into the checks file")
# L2D_C.6bfix (begin; finding 9: a miss of the gate of 11.8, or a gate that could not be made, is a stop with exit 1; the tables are written either way)
chk_txt <- readLines(file.path(tabs_out, "l2d_cpl_checks.txt")); gate_stop_line <- grepl("^STOP S-C2: the gate of 11.8", chk_txt)
ok(identical(r_sum$status == 1L, any(gate_stop_line)), sprintf("the exit of the summary (%d) agrees with the STOP line of the gate of 11.8 in l2d_cpl_checks.txt (%s)", r_sum$status, if (any(gate_stop_line)) substr(chk_txt[gate_stop_line][1L], 1L, 70L) else "no stop"))
s1x <- file.path(L, "s1_nounits"); dir.create(s1x); invisible(file.copy(file.path(L, "s1", "u0", c("cpl", "cpl-chr", "cpl-hng")), s1x, recursive = TRUE)); unlink(file.path(s1x, "cpl", "l2d_units.tsv.gz"))
dir.create(file.path(L, "tables_gate")); invisible(file.copy(file.path(tabs_out, "parts"), file.path(L, "tables_gate"), recursive = TRUE))
r <- fresh(sc, c("summary", "--l2d-root", L, "--s1-dir", s1x, "--axis", file.path(out_pre, "prefit_axis.tsv"), "--prefit-dir", out_pre, "--of", "2", "--out", file.path(L, "tables_gate")))
ok(r$status == 1L && grepl("STOP S-C2: the gate of 11.8 .* could not be made", r$out) && !grepl(resolution, r$out), "a summary without the stage-1 unit list of the group cpl: the gate of 11.8 cannot be made, the STOP line is printed and the exit is 1 (made to fail)")
# findings 8 and 9 in the pre-fit step: --qual joins pi_add, --gate-after is refused
b0 <- if (file.exists(file.path(tabs_out, "l2d_cpl_curve_u4_beside.tsv"))) rd_tsv(file.path(tabs_out, "l2d_cpl_curve_u4_beside.tsv")) else NULL
ok(!is.null(b0) && !any(b0$x == "pi_add"), "without --qual the axis table has no pi_add and the scorer makes no slope against it (made to fail)")
qual_f <- file.path(T, "qual_syn.tsv"); qv <- round(0.1 * match(lsT$cpl_level_id, levels_all) + 0.01 * (lsT$base_seed %% 7L), 4); wtab(data.frame(landscape_id = lsT$landscape_id, pi_add_near = qv, stringsAsFactors = FALSE), qual_f)
r <- fresh(pre, c("summary", "--out", out_pre, "--of", "2", "--landscapes", file.path(T, "l2d_cpl_landscapes.tsv"), "--qual", qual_f)); ax2 <- rd_tsv(file.path(out_pre, "prefit_axis.tsv"))
ok(!grepl(resolution, r$out) && "pi_add" %in% names(ax2) && nrow(ax2) == nrow(lsT) && max(abs(ax2$pi_add[match(paste(lsT$base_seed, lsT$cpl_level_id), paste(ax2$base_id, ax2$level_id))] - qv)) < 1e-12, "prefit summary --qual: the axis table carries pi_add = the qualification's pi_add_near of each landscape")
wtab(data.frame(landscape_id = lsT$landscape_id[-1L], pi_add_near = qv[-1L], stringsAsFactors = FALSE), file.path(T, "qual_short.tsv"))
r <- fresh(pre, c("summary", "--out", out_pre, "--of", "2", "--landscapes", file.path(T, "l2d_cpl_landscapes.tsv"), "--qual", file.path(T, "qual_short.tsv"))); ok(r$status == 1L && grepl("no row in the qualification table", r$out), "a qualification table that lacks a landscape of the axis table is a stop (made to fail)")
r <- fresh(pre, c("summary", "--out", out_pre, "--of", "2", "--landscapes", file.path(T, "l2d_cpl_landscapes.tsv"), "--gate-after")); ok(r$status == 1L && grepl("--gate-after is not an option", r$out), "prefit summary --gate-after is refused (a gate after the fits cannot be computed on the pre-fit units)")
dir.create(file.path(L, "tables_pi")); invisible(file.copy(file.path(tabs_out, "parts"), file.path(L, "tables_pi"), recursive = TRUE))
r <- fresh(sc, c("summary", "--l2d-root", L, "--s1-dir", file.path(L, "s1", "u0"), "--axis", file.path(out_pre, "prefit_axis.tsv"), "--prefit-dir", out_pre, "--of", "2", "--out", file.path(L, "tables_pi")))
b1 <- if (file.exists(file.path(L, "tables_pi", "l2d_cpl_curve_u4_beside.tsv"))) rd_tsv(file.path(L, "tables_pi", "l2d_cpl_curve_u4_beside.tsv")) else NULL
ok(!is.null(b1) && any(b1$x == "pi_add") && !grepl(resolution, r$out), "with pi_add in the axis table the beside rows of the slopes against pi_add appear in l2d_cpl_curve_u4_beside.tsv")
# L2D_C.6bfix (end)
r <- fresh(sc, c("modes", "--l2d-root", L, "--datasets", file.path(T, "l2d_cpl_datasets.tsv"), "--out", file.path(L, "tables_modes")))
ok(!grepl(resolution, r$out) && file.exists(file.path(L, "tables_modes", "l2d_cpl_modes_counts.tsv")) && file.exists(file.path(L, "tables_modes", "l2d_cpl_modes_verdict.txt")), sprintf("scorer modes: exit %d (a stop is exit 1); the verdict reads: %s", r$status, readLines(file.path(L, "tables_modes", "l2d_cpl_modes_verdict.txt"))[1L]))
mc <- rd_tsv(file.path(L, "tables_modes", "l2d_cpl_modes_counts.tsv")); ok(nrow(mc) == 10L && all(mc$n_datasets == 6L) && all(mc$n_reading == 6L) && all(mc$n_refused_starts >= 0L), "the mode check reads each of the five levels and the two settings (6 made-up event-free data sets of the first base seed per level)")
# L2D_C.6bfix (begin; finding 2: stage 6's two stops in the mode check of stage C)
ds_m <- dsT[dsT$stage == "timing" & dsT$group == "cpl", ]; id_m <- ds_m$dataset_id[1L]; tr_m <- read_nodes(id_m, ds_m$generator[1L]); dom_m <- dom_of(tr_m); ref_m <- dom_m[1L]
vm <- "L2d-U4a-m2"; fm_id <- kn_run2_fit_id(id_m, "karst", "oracle", vm); f_m <- kn_run2_out_file(L, list(kind = "fit", method = "karst", rate_id = "lit2", row_id = fm_id))
rec_m <- readRDS(f_m); bad_m <- rec_m; bad_m$extra$l2d$structure_ok <- FALSE; write_rec(bad_m, L, "lit2", fm_id)
r <- fresh(sc, c("modes", "--l2d-root", L, "--datasets", file.path(T, "l2d_cpl_datasets.tsv"), "--out", file.path(L, "tables_modes2")))
ok(r$status == 1L && grepl("STOP S-C2: 1 fit\\(s\\) failed the structure check", r$out) && grepl(id_m, r$out, fixed = TRUE) && grepl("failed the structure check", paste(readLines(file.path(L, "tables_modes2", "l2d_cpl_modes_verdict.txt")), collapse = " ")), "a mode fit that is ok with structure_ok FALSE: the mode check exits 1 with the case listed (made to fail)")
write_rec(rec_m, L, "lit2", fm_id)
ref_rows <- do.call(rbind, lapply(ds_m$dataset_id, function(i) do.call(rbind, lapply(c("U4a", "U4b"), function(fm) if (kn_l2d_mode_refused_start_syn(i, fm)) data.frame(id = i, fm = fm, stringsAsFactors = FALSE)))))
tr_r <- read_nodes(ref_rows$id[1L], dsT$generator[match(ref_rows$id[1L], dsT$dataset_id)]); dom_r <- dom_of(tr_r)
vr <- sprintf("L2d-%s-m4", ref_rows$fm[1L]); rec_r <- mk_rec(ref_rows$id[1L], tr_r, dom_r, "oracle", vr, dom_r[1L], 4L); write_rec(rec_r, L, "lit2", rec_r$fit_id)
r <- fresh(sc, c("modes", "--l2d-root", L, "--datasets", file.path(T, "l2d_cpl_datasets.tsv"), "--out", file.path(L, "tables_modes3")))
ok(r$status == 1L && grepl("refused start\\(s\\) have a record", r$out) && grepl(ref_rows$id[1L], r$out, fixed = TRUE), "a refused m4 start that has a record: the mode check exits 1 with the case listed (made to fail)")
f_r <- kn_run2_out_file(L, list(kind = "fit", method = "karst", rate_id = "lit2", row_id = rec_r$fit_id)); unlink(c(f_r, paste0(f_r, ".run.tsv")))
r <- fresh(sc, c("modes", "--l2d-root", L, "--datasets", file.path(T, "l2d_cpl_datasets.tsv"), "--out", file.path(L, "tables_modes4")))
ok(!grepl("failed the structure check|refused start\\(s\\) have a record", r$out) && !grepl(resolution, r$out) && file.exists(file.path(L, "tables_modes4", "l2d_cpl_modes_stops.tsv")), "with both records put back the two stops are gone (the table of the stops is written)")
mc4 <- rd_tsv(file.path(L, "tables_modes4", "l2d_cpl_modes_counts.tsv")); ok("c_branch_changed" %in% names(mc4) && all(is.finite(mc4$c_branch_changed)), "finding 6: the counts table of the mode check holds the count of the data sets in which the best start ends on another branch than the standard start")
# L2D_C.6bfix (end)
# the scorer's refusals and first inputs, in fresh processes
chk("units without --s1-dir", sc, c("units", "--l2d-root", L), "--s1-dir and --run2-root are required")
chk("summary with parts missing", sc, c("summary", "--l2d-root", L, "--out", file.path(L, "tables_none"), "--of", "3"), "needs all 3 parts")
chk("modes without --datasets", sc, c("modes", "--l2d-root", L), "--datasets .* is required")
chk("bogus mode", sc, c("bogus", "--l2d-root", L), "usage")
chk("a root that is not a stage-C label", sc, c("units", "--l2d-root", file.path(ms, "results_hpc", "l2d", "l2d_s6_x"), "--s1-dir", L, "--run2-root", L), "not a stage-C label")
chk("--supersede", sc, c("units", "--supersede", "--l2d-root", L), "not accepted")
chk("--kind xw with a root that is not <label>/xw", sc, c("units", "--kind", "xw", "--l2d-root", L, "--s1-dir", L, "--run2-root", L), "the cross-check's root is <label>/xw")
chk("--kind xw, no stage-1 table", sc, c("units", "--kind", "xw", "--l2d-root", file.path(L, "xw"), "--s1-dir", L, "--run2-root", L), "protocol hash file .* does not exist", env = character())
dir.create(file.path(L, "xw"), showWarnings = FALSE); file.copy(file.path(L, "protocol_sha256.txt"), file.path(L, "xw", "protocol_sha256.txt"))
chk("--kind xw, the protocol file is read", sc, c("units", "--kind", "xw", "--l2d-root", file.path(L, "xw"), "--s1-dir", file.path(L, "xw", "s1"), "--run2-root", L), "no stage-1 data-set table found")
# a protocol file that names no longer true hash: the standing stop
x <- readLines(file.path(L, "protocol_sha256.txt")); x[2L] <- sub("^[0-9a-f]{64}", strrep("0", 64L), x[2L]); writeLines(x, file.path(L, "xw", "protocol_sha256.txt"))
chk("a hash that differs", sc, c("units", "--kind", "xw", "--l2d-root", file.path(L, "xw"), "--s1-dir", L, "--run2-root", L), "a hash that differs")

cat("== 2b. the cross-check's task table ==\n")
suppressPackageStartupMessages(library(digest))
bs <- expand.grid(cond = c("G-w0p2", "G-w0p4", "G-w0p8", "G-w1p6", "MG-J3-P4-g"), rate = c("lit1", "lit2", "lit3", "lit4"), gen = c("abm_karst", "abm_alfak"), des = c("d1", "d2", "d3"), bseed = c(101L, 102L, 103L), stringsAsFactors = FALSE)
bs <- bs[!(bs$gen == "abm_alfak" & bs$bseed == 103L), ]
dsb <- data.frame(dataset_id = sprintf("xws_%s_%s_%s_%s_%d", sub("G-", "", bs$cond), bs$rate, bs$gen, bs$des, bs$bseed), population_id = paste0("xpop_", bs$cond, bs$rate, bs$gen, bs$bseed), base_seed = bs$bseed, condition_id = bs$cond, set = "main", rate_id = bs$rate, generator = bs$gen, design_id = bs$des, split = "development", cutoff_day = 126L, n_tp = 2L, stringsAsFactors = FALSE)
dsb$beta_own <- c(lit1 = 0.00011, lit2 = 0.00049, lit3 = 0.0022, lit4 = 0.01)[dsb$rate_id]
brows <- lapply(c("default", "oracle"), function(a) kn_run2_rows(dsb, "fit", "E2", "karst", a, "default")); baseT <- kn_run2_finish(brows)
wtab(baseT, file.path(T, "baseline_syn.tsv"))
xw_ds <- dsb[dsb$condition_id %in% c("G-w0p2", "G-w0p4", "G-w0p8", "G-w1p6") & dsb$rate_id %in% c("lit1", "lit2", "lit3"), ]
# L2D_C.6bfix (begin; findings 4 and 10: the table maker READS the stored default records of both arms and judges each by the per-record items of stage 6's source check; what fails is left out, listed and counted; no L2d-U0 is planned)
R2b <- file.path(ms, "results", "run2b"); tr0 <- mk_truth_obj(3L); dom0 <- dom_of(tr0); ref0 <- dom0[1L]
for (i in seq_len(nrow(xw_ds))) for (arm in c("oracle", "default")) {
  id <- xw_ds$dataset_id[i]; rec <- mk_rec(id, tr0, dom0, arm, "L2d-U0", ref0); fid <- kn_run2_fit_id(id, "karst", arm, "default"); rec$fit_id <- fid; rec$row_id <- fid; rec$variant <- "default"
  if (i == 1L && arm == "oracle") next                                          # no record
  if (i == 2L && arm == "oracle") rec$status <- "error"                         # status not ok
  if (i == 3L && arm == "default") rec$seed_key <- "fit|other|karst|default"     # another seed key
  if (i == 4L && arm == "oracle") rec$convergence <- 1L                         # convergence 1
  if (i == 5L && arm == "oracle") rec$runner_hash <- "OTHER"                    # another runner hash
  write_rec(rec, R2b, xw_ds$rate_id[i], fid)
}
wtab(data.frame(dataset_id = xw_ds$dataset_id[6:8], arm = "oracle", runner_hash = "RUNNERH", code_hash = "CODEH", stringsAsFactors = FALSE), file.path(T, "ref_syn.tsv"))
writeLines(c("dataset_id", xw_ds$dataset_id[5:8]), file.path(T, "u2_have_syn.tsv"))
xt <- file.path(L, "xw", "tables", "tasks_l2d_cpl_xw.tsv")
xw_args <- c("xw", "--l2d-root", L, "--baseline", file.path(T, "baseline_syn.tsv"), "--run2-root", R2b, "--ref-records", file.path(T, "ref_syn.tsv"), "--u2-have", file.path(T, "u2_have_syn.tsv"))
r <- fresh(ft, xw_args)
ok(r$status == 0L && file.exists(xt) && !grepl(resolution, r$out) && grepl("LEFT OUT", r$out), sprintf("xw: exit %d; %s", r$status, utils::tail(strsplit(r$out, "\n")[[1L]], 2L)[1L]))
xx <- rd_tsv(xt); lo <- rd_tsv(file.path(L, "xw", "tables", "l2d_cpl_xw_left_out.tsv")); n_use <- nrow(xw_ds) - 4L   # L2D_C.12d_fix
ok(all(xx$purpose == "L2d-cpl-xw") && all(xx$arm == "oracle") && all(xx$rate_id %in% c("lit1", "lit2", "lit3")) && all(xx$condition_id %in% c("G-w0p2", "G-w0p4", "G-w0p8", "G-w1p6")) && !any(xx$condition_id == "MG-J3-P4-g") && !any(xx$rate_id == "lit4"), "the four controls only, rates lit1 to lit3 only, oracle arm, purpose L2d-cpl-xw")
ok(setequal(lo$dataset_id, xw_ds$dataset_id[c(1:3, 5L)]) && grepl("no record", lo$why_oracle[lo$dataset_id == xw_ds$dataset_id[1L]]) && grepl("status not ok", lo$why_oracle[lo$dataset_id == xw_ds$dataset_id[2L]]) && grepl("seed key or seed", lo$why_default[lo$dataset_id == xw_ds$dataset_id[3L]]) &&   # L2D_C.12d_fix
   !(xw_ds$dataset_id[4L] %in% lo$dataset_id) && grepl("runner_hash differs", lo$why_oracle[lo$dataset_id == xw_ds$dataset_id[5L]]), "finding 10: a missing record, a status that is not ok, another seed key (default arm) and another runner hash each leave the data set out, and the failed item is listed; a record with convergence 1 does not (L2D_C.12d)")   # L2D_C.12d_fix
ok(!any(xx$variant == "L2d-U0") && !any(xx$dataset_id %in% lo$dataset_id) && length(unique(xx$dataset_id)) == n_use && sum(xx$variant == "L2d-U3") == n_use && sum(xx$variant == "L2d-U4a") == n_use && sum(xx$variant == "L2d-U4b") == n_use && sum(xx$variant == "L2d-U2") == n_use - 3L,
   "finding 4: no L2d-U0 is planned; U3, U4a and U4b are fitted on every data set with a usable stored record, U2 where stage 4's record is missing; no fit on a left-out data set")
xc <- rd_tsv(file.path(L, "xw", "tables", "l2d_cpl_xw_per_wavelength.tsv")); ok(nrow(xc) == 4L && sum(xc$n_datasets) == n_use && sum(xc$n_left_out) == 4L && sum(xc$n_conv_other) >= 1L && all(xc$n_fits > 0L), "the count of the data sets per wavelength, through the guard, with the number left out and the number with a stored record of convergence other than 0, is written for the sizing of the array")   # L2D_C.12d_fix
cv <- rd_tsv(file.path(L, "xw", "tables", "l2d_cpl_xw_convergence.tsv"))   # L2D_C.12d_fix (begin)
ok(nrow(cv) == 2L * nrow(xw_ds) && !("split" %in% names(cv)) && cv$convergence[cv$dataset_id == xw_ds$dataset_id[4L] & cv$arm == "oracle"] == 1L && isTRUE(as.logical(cv$planned[cv$dataset_id == xw_ds$dataset_id[4L]][1L])) && xw_ds$dataset_id[4L] %in% xx$dataset_id &&
   is.na(cv$convergence[cv$dataset_id == xw_ds$dataset_id[1L] & cv$arm == "oracle"]), "L2D_C.12d: the data set whose stored oracle record has convergence 1 is planned (its fits are in the table); its convergence is written per data set and arm (a missing record has NA), with no split column")
# L2D_C.12d_fix (end)
ok(all(xx$seed_key == sprintf("fit|%s|karst|default", xx$dataset_id)) && all(xx$beta_fit == xx$beta_own) && file.exists(file.path(L, "xw", "tables", "run2_tables_manifest.tsv")), "the seed key of the stored default fit, the population's own rate, a manifest beside the table")
ok(grepl("--stored is replaced", fresh(ft, c(xw_args, "--stored", file.path(T, "u2_have_syn.tsv")))$out), "the old --stored list is refused (the records are read, not listed by hand): made to fail")
wtab(data.frame(dataset_id = xw_ds$dataset_id[6:8], arm = "oracle", runner_hash = c("RUNNERH", "OTHER2", "RUNNERH"), code_hash = "CODEH", stringsAsFactors = FALSE), file.path(T, "ref_two.tsv"))
r2 <- fresh(ft, c(xw_args[1:6], "--run2-root", R2b, "--ref-records", file.path(T, "ref_two.tsv"))); ok(r2$status == 1L && grepl("more than one runner hash", r2$out), "the checked records of stage 6 with two runner hashes: stop S-C2 (made to fail)")
# L2D_C.6bfix (end)
cat("== 2c. the pre-fit step for the cross-check (kind xw, stage 2's layout of the truth objects) ==\n")
xwd <- do.call(rbind, lapply(c("G-w0p2", "G-w0p4", "G-w0p8", "G-w1p6"), function(cn) do.call(rbind, lapply(1:18, function(j) { id <- sprintf("xwp_%s_%d", sub("G-", "", cn), j); rate <- c("lit1", "lit2", "lit3")[(j %% 3L) + 1L]
  tr <- mk_truth_obj(9000L + j); d <- file.path(ms, "results", "run2", "truths", "truth", rate); dir.create(d, recursive = TRUE, showWarnings = FALSE)
  f <- file.path(d, paste0(id, "__truth.rds")); saveRDS(list(dataset_id = id, status = "ok", truth = tr), f); writeLines(c("item\tvalue", "status\tok"), paste0(f, ".run.tsv"))
  data.frame(dataset_id = id, base_seed = 100L + (j %% 3L), condition_id = cn, rate_id = rate, generator = "abm_karst", design_id = "T2-i2-d2", split = "development", n_tp = 2L, cutoff_day = 126L, t0 = 100L, stringsAsFactors = FALSE) }))))
wtab(xwd, file.path(T, "datasets_syn_xw.tsv"))
out_xw <- file.path(L, "xw", "prefit")
r <- fresh(pre, c("units", "--kind", "xw", "--datasets", file.path(T, "datasets_syn_xw.tsv"), "--truth-root", file.path(ms, "results", "run2"), "--truth-layout", "run2", "--part", "1", "--of", "1", "--out", out_xw))
ok(r$status == 0L && !grepl(resolution, r$out) && file.exists(file.path(out_xw, "parts", "prefit_units_001.tsv.gz")) && grepl("72 data sets read", r$out), sprintf("prefit units --kind xw: the 72 made-up data sets of the four controls are read from stage 2's layout (%s)", utils::tail(strsplit(r$out, "\n")[[1L]], 1L)))
r <- fresh(pre, c("summary", "--kind", "xw", "--out", out_xw, "--of", "1"))
wb <- if (file.exists(file.path(out_xw, "prefit_wavelength_bases.tsv"))) rd_tsv(file.path(out_xw, "prefit_wavelength_bases.tsv")) else NULL
ok(r$status == 0L && !is.null(wb) && setequal(wb$group, c("xw-0p2", "xw-0p4", "bg-G", "xw-1p6")) && grepl("cross-check", readLines(file.path(out_xw, "prefit_gate.txt"))[1L]), "prefit summary --kind xw: the bases with a Cu value per wavelength are written (the 0.8 control under stage 1's label bg-G); no gate is applied to the cross-check")

cat("== 2d. the cross-check end to end: the unit step of stage 1 on stored default records, the scorer with --kind xw ==\n")
R2 <- file.path(ms, "results", "run2"); xroot <- file.path(L, "xw")
xwd$population_id <- paste0("xp_", xwd$dataset_id); xwd$set <- "main"; xwd$beta_own <- c(lit1 = 0.00011, lit2 = 0.00049, lit3 = 0.0022)[xwd$rate_id]
specials <- c(xwd$dataset_id[xwd$condition_id == "G-w0p2"][1L], xwd$dataset_id[xwd$condition_id == "G-w0p4"][2L]); conv1 <- xwd$dataset_id[xwd$condition_id == "G-w0p8"][1L]   # L2D_C.6bfix   # L2D_C.12d_fix
for (i in seq_len(nrow(xwd))) {
  d <- xwd[i, ]; tr <- readRDS(file.path(R2, "truths", "truth", d$rate_id, paste0(d$dataset_id, "__truth.rds")))$truth; dom <- dom_of(tr); cnt <- stats::setNames(tr$nodes$count_t0 + tr$nodes$count_t1, tr$nodes$karyotype); cd <- unname(cnt[dom]); cd[is.na(cd)] <- 0; ref <- dom[which(cd == max(cd))[1L]]
  for (arm in c("oracle", "default")) { r0 <- mk_rec(d$dataset_id, tr, dom, arm, "L2d-U0", ref); fid <- kn_run2_fit_id(d$dataset_id, "karst", arm, "default"); r0$fit_id <- fid; r0$row_id <- fid; r0$variant <- "default"   # L2D_C.6bfix
    if (d$dataset_id == specials[1L] && arm == "oracle") r0$status <- "error"; if (d$dataset_id == specials[2L] && arm == "default") r0$seed_key <- "fit|other|karst|default"; if (d$dataset_id == conv1 && arm == "oracle") r0$convergence <- 1L   # L2D_C.6bfix (two data sets that stage 1 or the table maker must leave out)   # L2D_C.12d_fix (a stored record with convergence 1: kept)
    write_rec(r0, R2, d$rate_id, fid) }   # L2D_C.6bfix
  if (d$dataset_id %in% specials) next   # L2D_C.6bfix (no new fit is planned on a left-out data set)
  for (v in c("L2d-U2", "L2d-U3", "L2d-U4a", "L2d-U4b")) { rr <- mk_rec(d$dataset_id, tr, dom, "oracle", v, ref); rr$extra$l2d$stored_fit_id <- kn_run2_fit_id(d$dataset_id, "karst", "oracle", "default"); write_rec(rr, xroot, d$rate_id, rr$fit_id) }
}
bx <- kn_run2_finish(lapply(c("default", "oracle"), function(a) kn_run2_rows(xwd, "fit", "E2", "karst", a, "default"))); wtab(bx, file.path(T, "baseline_syn_xw.tsv"))
# L2D_C.6bfix (begin; finding 4 end to end: the table maker on these records leaves out the two special data sets; stage 1 drops the one with a status error itself; the scorer skips the other through --left-out)
ref_x <- file.path(T, "ref_syn_xw.tsv"); wtab(data.frame(dataset_id = xwd$dataset_id[1:3], arm = "oracle", runner_hash = "RUNNERH", code_hash = "CODEH", stringsAsFactors = FALSE), ref_x)
r <- fresh(ft, c("xw", "--l2d-root", L, "--baseline", file.path(T, "baseline_syn_xw.tsv"), "--run2-root", R2, "--ref-records", ref_x))
lo_file <- file.path(L, "xw", "tables", "l2d_cpl_xw_left_out.tsv"); lo2 <- if (file.exists(lo_file)) rd_tsv(lo_file) else data.frame(dataset_id = character(0)); xt2 <- rd_tsv(file.path(L, "xw", "tables", "tasks_l2d_cpl_xw.tsv"))
ok(r$status == 0L && setequal(lo2$dataset_id, specials) && !any(xt2$variant == "L2d-U0") && !any(xt2$dataset_id %in% specials) && length(unique(xt2$dataset_id)) == nrow(xwd) - 2L && conv1 %in% xt2$dataset_id, sprintf("the table maker on the end-to-end data: the data set with a stored record of status error and the one with another seed key are left out, no L2d-U0 is planned (%d data sets planned)", length(unique(xt2$dataset_id))))   # L2D_C.12d_fix
# L2D_C.6bfix (end)
env_xw <- paste0("KN_RUN2_OUT=", R2)
for (g in c("xw-0p2", "xw-0p4", "bg-G", "xw-1p6")) {
  r <- fresh(pf, c("--mode", "group", "--group", g, "--baseline", file.path(T, "baseline_syn_xw.tsv"), "--datasets", file.path(T, "datasets_syn_xw.tsv"), "--label", "u0", "--out", file.path(xroot, "s1")), env_xw)
  ok(r$status %in% c(0L, 1L) && !grepl(resolution, r$out) && file.exists(file.path(xroot, "s1", "u0", g, "l2d_units.tsv.gz")), sprintf("profile --mode group --group %s on stage 2's stored default records (exit 1 is a check of stage 1 on made-up predictions): exit %d; %s", g, r$status, utils::tail(strsplit(r$out, "\n")[[1L]], 1L)))
  if (r$status != 0L) cat(substr(r$out, max(1L, nchar(r$out) - 800L), nchar(r$out)), "\n")
}
writeLines(c("# protocol hash file of the mirror (cross-check)", paste0(vapply(KSC_files, function(f) digest::digest(file = file.path(ms, f), algo = "sha256"), ""), "  ", KSC_files)), file.path(xroot, "protocol_sha256.txt"))
sc_xw <- c("--kind", "xw", "--s1-dir", file.path(xroot, "s1", "u0"), "--run2-root", R2, "--l2d-root", xroot, "--datasets", file.path(T, "datasets_syn_xw.tsv"), "--left-out", lo_file)   # L2D_C.6bfix
r <- fresh(sc, c("units", sc_xw, "--part", "1", "--of", "1")); ok(r$status == 0L && !grepl(resolution, r$out) && file.exists(file.path(xroot, "tables", "parts", "units_001.tsv.gz")), sprintf("scorer units --kind xw: exit %d; %s", r$status, utils::tail(strsplit(r$out, "\n")[[1L]], 1L)))
if (r$status != 0L) cat(substr(r$out, max(1L, nchar(r$out) - 1200L), nchar(r$out)), "\n")
# L2D_C.6bfix (begin; finding 5: a U2 record fitted anew under <label>/xw gets the seed and build checks too)
kept_x <- sort(setdiff(xwd$dataset_id, specials), method = "radix"); idu <- xwd$dataset_id[3L]; of_u <- 24L; part_u <- ((match(idu, kept_x) - 1L) %% of_u) + 1L
f_u2 <- kn_run2_out_file(xroot, list(kind = "fit", method = "karst", rate_id = xwd$rate_id[3L], row_id = kn_run2_fit_id(idu, "karst", "oracle", "L2d-U2")))
rec_u2 <- readRDS(f_u2); bad_u2 <- rec_u2; bad_u2$extra$build_sha256 <- strrep("b", 64L); write_rec(bad_u2, xroot, xwd$rate_id[3L], bad_u2$fit_id)
r <- fresh(sc, c("units", sc_xw, "--part", part_u, "--of", of_u, "--out", file.path(xroot, "tables_u2")))
ok(r$status != 0L && grepl("another build_sha256", r$out), sprintf("the cross-check's units job on a stage-C U2 record with a wrong build: STOP (exit %d); before the fix U2 was exempt (made to fail)", r$status))
write_rec(rec_u2, xroot, xwd$rate_id[3L], rec_u2$fit_id)
r <- fresh(sc, c("units", sc_xw, "--part", part_u, "--of", of_u, "--out", file.path(xroot, "tables_u2"))); ok(r$status == 0L && !grepl("another build_sha256", r$out) && grepl("skipped", fresh(sc, c("units", sc_xw, "--part", "1", "--of", "1", "--out", file.path(xroot, "tables_u2b")))$out), "the same record put back: no stop; the left-out data set of the table maker is skipped and reported")
chk("--left-out for the curve (kind cpl)", sc, c("units", "--s1-dir", file.path(L, "s1", "u0"), "--run2-root", L, "--l2d-root", L, "--left-out", lo_file), "an option of the cross-check")
# L2D_C.6bfix (end)
r <- fresh(sc, c("summary", "--kind", "xw", "--l2d-root", xroot, "--s1-dir", file.path(xroot, "s1", "u0"), "--left-out", lo_file, "--of", "1")); ok(r$status == 0L && !grepl(resolution, r$out) && file.exists(file.path(xroot, "tables", "l2d_cpl_rows.tsv")) && file.exists(file.path(xroot, "tables", "l2d_cpl_xw_note.txt")), sprintf("scorer summary --kind xw: exit %d; %s", r$status, utils::tail(strsplit(r$out, "\n")[[1L]], 1L)))   # L2D_C.6bfix
if (r$status != 0L) cat(substr(r$out, max(1L, nchar(r$out) - 1200L), nchar(r$out)), "\n")
if (file.exists(file.path(xroot, "tables", "l2d_cpl_rows.tsv"))) { xr <- rd_tsv(file.path(xroot, "tables", "l2d_cpl_rows.tsv")); xf <- rd_tsv(file.path(xroot, "tables", "l2d_cpl_fits.tsv"))
  ok(setequal(xr$stratum_set, c("w0p2", "w0p4", "w0p8", "w1p6")) && all(xr$arm == "oracle") && !any(grepl("_chr|hng|^str", xr$stratum_set)) && setequal(xf$group, c("xw-0p2", "xw-0p4", "bg-G", "xw-1p6")), "the cross-check's rows are read by wavelength (w0p2, w0p4, w0p8, w1p6), oracle arm, never mixed with a level; the groups are the wavelengths' labels (0.8 under stage 1's bg-G)")
  ok(grepl("changes ruggedness and coupling together", paste(readLines(file.path(xroot, "tables", "l2d_cpl_xw_note.txt")), collapse = " ")), "every table of the cross-check carries the sentence: the wavelength changes ruggedness and coupling together (written beside)")   # L2D_C.6bfix
  ok(!any(specials %in% xf$dataset_id) && any(grepl("left out by the table maker", readLines(file.path(xroot, "tables", "l2d_cpl_checks.txt")))), "finding 4 end to end: the two data sets the table maker left out are in no table of the cross-check, and the checks file says so (stage 1 dropped one itself)") }   # L2D_C.6bfix

cat("== 3. unresolved global names of the files each script block loads, and whether a function of the script can reach them ==\n")
child_gl <- c(
 'a <- commandArgs(TRUE); study <- a[1]; file <- a[2]; Sys.setenv(KN_STUDY = study); setwd(study)',
 'txt <- readLines(file.path(study, "R", file), warn = FALSE); st <- grep("^local\\\\(\\\\{", txt); blk <- if (length(st)) txt[st[1]:length(txt)] else txt',
 'src <- gsub(\'"\', "", unique(unlist(regmatches(blk, gregexpr(\'"[A-Za-z0-9_]+\\\\.R"\', blk))))); src <- setdiff(src, file)',
 'suppressPackageStartupMessages(library(digest))',
 'for (f in src) if (file.exists(file.path(study, "R", f))) try(source(file.path(study, "R", f)), silent = TRUE)',
 'chain_fns <- ls(globalenv(), all.names = TRUE)',
 'r <- try(source(file.path(study, "R", file)), silent = TRUE); if (inherits(r, "try-error")) cat("SRC_ERROR", conditionMessage(attr(r, "condition")), "\\n")',
 'allf <- Filter(function(n) is.function(get(n, globalenv())) && !is.primitive(get(n, globalenv())), ls(globalenv(), all.names = TRUE))',
 'own <- setdiff(allf, chain_fns)',
 'calls <- lapply(setNames(allf, allf), function(n) intersect(codetools::findGlobals(get(n, globalenv()), merge = TRUE), allf))',
 'reach <- own; repeat { nxt <- union(reach, unlist(calls[reach])); if (length(nxt) == length(reach)) break; reach <- nxt }',
 'for (n in allf) { g <- codetools::findGlobals(get(n, globalenv()), merge = FALSE); for (nm in unique(c(g$functions, g$variables))) if (!exists(nm, envir = globalenv(), inherits = TRUE)) cat("UNRES", nm, if (n %in% reach) "REACHABLE" else "unreached", n, "\\n") }',
 'cat("DONE", length(allf), length(own), "\\n")')
cf <- file.path(scratch, "gl_child.R"); writeLines(child_gl, cf)
run_gl <- function(f) {
  o <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(cf), shQuote(ms), shQuote(basename(f))), stdout = TRUE, stderr = TRUE, env = c("KN_STUDY=")))
  u <- grep("^UNRES ", o, value = TRUE); p <- strsplit(u, " ")
  list(done = any(grepl("^DONE", o)), src_error = any(grepl("^SRC_ERROR", o)), names = vapply(p, `[`, "", 2L), reach = vapply(p, `[`, "", 3L), by = vapply(p, `[`, "", 4L), out = o)
}
# names defined by files that a script's chain does not load, which no function of the script reaches (the truth, simulator and neighbour helpers of other steps)
explained <- c("km_check_truth", "km_component_class", "km_edge_truth", "km_group_of", "km_seed", "rv_grf_style", "rv_landscape_parts", "rv_load_simulators", "kl1e_ol1c_group",
               "kn_run2_stt_format_karyotypes", "kn_run2_stt_one_step_neighbours", "kn_run2_stt_parse_karyotypes", "kn_run2_stt_scoring_nodes")
entry_r <- c("R/kn_l2d_cpl_fit_tasks_Ver3.R", "R/kn_l2d_cpl_score_Ver3.R", "R/kn_l2d_cpl_prefit_Ver2.R", "R/kn_l2d_cpl_check103.R")   # L2D_C.6bfix   # L2D_C.6bfix   # L2D_C.12d_fix   # L2D_C.13_fix
for (f in entry_r) {
  g <- run_gl(f)
  bad <- g$names[g$reach == "REACHABLE" | !(g$names %in% explained)]
  ok(g$done && !g$src_error && !any(g$reach == "REACHABLE") && all(g$names %in% explained), sprintf("%s: no unresolved global that a function of the script can reach; the %d unresolved names left are the explained ones of other steps' libraries%s", f, length(unique(g$names)), if (length(bad)) paste0(" (UNEXPLAINED: ", paste(unique(bad), collapse = ","), ")") else ""))
}

cat("== 4. the shell scripts: the gate checks (gate-only mode), the same text in four, bash -n, the refusals ==\n")
sh <- c("l2d_cpl_fit_submit_Ver3.sh", "l2d_cpl_fit_array_task_Ver3.sh", "l2d_cpl_fit_job_Ver4.sh", "l2d_cpl_fit_job_submit_Ver4.sh")   # L2D_C.6bfix   # L2D_C.12d_fix   # L2D_C.13_fix
dir.create(file.path(ms, "hpc")); for (f in sh) invisible(file.copy(file.path(study, "hpc", f), file.path(ms, "hpc", f)))
ok(all(vapply(sh, function(f) identical(as.integer(system2("bash", c("-n", shQuote(file.path(study, "hpc", f))))), 0L), NA)), "the four shell scripts pass `bash -n`")
bash5 <- if (file.exists("/opt/homebrew/bin/bash")) "/opt/homebrew/bin/bash" else "bash"
# test copies of the scripts with the build constant of the stub library (the real constant is the build of stage 6: the originals must refuse the stub)
for (f in sh) { x <- readLines(file.path(study, "hpc", f)); i <- grep("^l2d_cpl_build_const=", x); x[i] <- sub("\"[0-9a-f]{64}\"", sprintf("\"%s\"", stub_hash), x[i]); writeLines(x, file.path(ms, "hpc", sub("\\.sh$", "_t.sh", f))) }
gate_run <- function(script, table, label, orig = FALSE, env = character()) {
  f <- if (orig) script else sub("\\.sh$", "_t.sh", script)
  args <- switch(script, `l2d_cpl_fit_submit_Ver3.sh` = c(table, "--label", label), `l2d_cpl_fit_job_submit_Ver4.sh` = c("--label", label, "--gate-table", table), c())   # L2D_C.6bfix   # L2D_C.12d_fix   # L2D_C.13_fix
  e <- c("KN_L2D_CPL_GATE_ONLY=1", paste0("KN_TABLE=", table), paste0("KN_L2D_LABEL=", label), env)
  o <- suppressWarnings(system2(bash5, c(shQuote(file.path(ms, "hpc", f)), vapply(args, shQuote, "")), stdout = TRUE, stderr = TRUE, env = e))
  list(status = as.integer(attr(o, "status") %||% 0L), out = paste(o, collapse = " | "))
}
chk_file <- file.path(ms, "log", "gate_l2d_s6_checks.txt"); fits_file <- file.path(ms, "log", "gate_l2d_cpl_fits.txt"); modes_file <- file.path(ms, "log", "gate_l2d_cpl_u4modes.txt")
write_gate <- function(f, build = stub_hash, label = "x", first = "PASS") writeLines(c(first, paste0("build_sha256=", build), paste0("label=", label)), f)
unlink(c(chk_file, fits_file, modes_file))
lab_c <- "l2d_cpl_20261230"
for (s in sh) {
  unlink(c(chk_file, fits_file, modes_file))
  g0 <- gate_run(s, "tasks_l2d_cpl_first.tsv", lab_c); ok(g0$status != 0L && grepl("gate_l2d_s6_checks.txt is missing", g0$out), sprintf("%s: no checks gate file of stage 6: refused", s))
  write_gate(chk_file, label = "l2d_s6_20261220")
  g1 <- gate_run(s, "tasks_l2d_cpl_first.tsv", lab_c); ok(g1$status == 0L, sprintf("%s: the checks gate of stage 6 (PASS, this build, label=l2d_s6_...) opens the first array", s))
  g1b <- gate_run(s, "tasks_l2d_cpl_xw.tsv", lab_c); g1c <- gate_run(s, "tasks_l2d_cpl_modes.tsv", lab_c); ok(g1b$status == 0L && g1c$status == 0L, sprintf("%s: the same gate opens the cross-check and the mode check (their data are stored or the first array's)", s))
  g1x <- gate_run(s, "tasks_l2d_cpl_xw.tsv", "l2d_cpl_20261220x"); ok(g1x$status == 0L, sprintf("%s: the label l2d_cpl_20261220x of the second cross-check run passes the same gate (the label is a pattern, not a date)", s))   # L2D_C.12d_fix
  g2 <- gate_run(s, "tasks_l2d_cpl_main.tsv", lab_c); ok(g2$status != 0L && grepl("gate_l2d_cpl_fits.txt is missing", g2$out), sprintf("%s: the main arrays need log/gate_l2d_cpl_fits.txt: refused without it", s))
  write_gate(fits_file, label = lab_c); g3 <- gate_run(s, "tasks_l2d_cpl_main.tsv", lab_c); ok(g3$status != 0L && grepl("gate_l2d_cpl_u4modes.txt is missing", g3$out), sprintf("%s: and log/gate_l2d_cpl_u4modes.txt (the mode check)", s))
  write_gate(modes_file, label = lab_c); g4 <- gate_run(s, "tasks_l2d_cpl_main.tsv", lab_c); ok(g4$status == 0L, sprintf("%s: both gate files of stage C and the checks file open the main arrays", s))
  write_gate(fits_file, label = "l2d_cpl_other"); g5 <- gate_run(s, "tasks_l2d_cpl_main.tsv", lab_c); ok(g5$status != 0L && grepl("is not label=l2d_cpl_20261230", g5$out), sprintf("%s: a fits gate that names another label is refused", s))
  write_gate(fits_file, label = lab_c); write_gate(modes_file, build = strrep("a", 64L), label = lab_c); g6 <- gate_run(s, "tasks_l2d_cpl_main.tsv", lab_c); ok(g6$status != 0L && grepl("does not name build", g6$out), sprintf("%s: a gate for another build is refused", s))
  write_gate(modes_file, label = lab_c, first = "FAIL"); g7 <- gate_run(s, "tasks_l2d_cpl_main.tsv", lab_c); ok(g7$status != 0L && grepl("not PASS", g7$out), sprintf("%s: a gate file that does not read PASS is refused", s))
  write_gate(chk_file, label = "l2d_cpl_x"); g8 <- gate_run(s, "tasks_l2d_cpl_first.tsv", lab_c); ok(g8$status != 0L && grepl("not label=l2d_s6", g8$out), sprintf("%s: stage 6's checks file must name stage 6's label (l2d_s6_<date>)", s))
  write_gate(chk_file, label = "l2d_s6_20261220"); write_gate(modes_file, label = lab_c)
  g9 <- gate_run(s, "tasks_l2d_cpl_pilot.tsv", lab_c); ok(g9$status != 0L && grepl("is not one of tasks_l2d_cpl_first.tsv", g9$out), sprintf("%s: a table that is none of the four is refused", s))
  g10 <- gate_run(s, "tasks_l2d_cpl_first.tsv", "l2d_s6_20261220"); ok(g10$status != 0L && grepl("not l2d_cpl_<date>", g10$out), sprintf("%s: a label of stage 6 is refused", s))
  g11 <- gate_run(s, "tasks_l2d_cpl_first.tsv", lab_c, orig = TRUE); ok(g11$status != 0L && grepl("is not the constant of G1", g11$out), sprintf("%s: the script as it is (the build constant of stage 6) refuses the stub library: the constant is checked against the files, never taken from the caller", s))
  g12 <- gate_run(s, "tasks_l2d_cpl_first.tsv", lab_c, env = "SLURM_JOB_ID=1"); ok(g12$status != 0L && grepl("under Slurm", g12$out), sprintf("%s: the gate-only test mode is refused under Slurm", s))
}
unlink(c(chk_file, fits_file, modes_file))
# the refusals of the scripts that need hpc/env.sh come after it; the gate and the option checks of the submit scripts that run before it are shown by the gate-only mode above
# no script of stage C names a file of stage 6's shell scripts, a stage-6 job name or log folder in code (comments aside)
code_lines <- function(f) { x <- readLines(file.path(study, "hpc", f)); x[!grepl("^\\s*#", x)] }
for (s in sh) ok(!any(grepl("l2d_s6_(submit|array_task|job|job_submit|fc_)|kn2_l2d_s6|L2d_s6/|gate_l2d_s6_xb|l2d_s6_[a-z_]*\\.sh", sub("   #.*$", "", code_lines(s)))), sprintf("%s: no code line names a script, job name or log folder of stage 6 (only the library, the plug-in and the checks gate file of stage 6, which stage C uses unchanged)", s))
ok(all(vapply(c("l2d_cpl_fit_submit_Ver3.sh", "l2d_cpl_fit_job_submit_Ver4.sh"), function(s) any(grepl("kn2_l2d_cpl_", code_lines(s))) && any(grepl("log/L2d_cpl", code_lines(s))), NA)), "the job names begin kn2_l2d_cpl_ and the logs go to log/L2d_cpl/ (the two submit scripts)")   # L2D_C.6bfix   # L2D_C.12d_fix   # L2D_C.13_fix
ok(all(grepl("^--", c("--label"))) && any(grepl("no % throttle|a % throttle in --array", code_lines("l2d_cpl_fit_submit_Ver3.sh"))) && any(grepl("--qos=xxlarge", code_lines("l2d_cpl_fit_submit_Ver3.sh"))) && any(grepl("--qos=small --time=3-00:00:00", code_lines("l2d_cpl_fit_submit_Ver3.sh"))), "the submit script keeps the line's form: qos xxlarge, no throttle, the add-hours monitor in qos small for 3 days")   # L2D_C.6bfix   # L2D_C.12d_fix
ok(all(vapply(sh, function(s) any(grepl("secs <= 43200|12:00:00", code_lines(s))) || s == "l2d_cpl_fit_array_task_Ver3.sh" || s == "l2d_cpl_fit_job_Ver4.sh", NA)) && any(grepl("1000G", code_lines("l2d_cpl_fit_submit_Ver3.sh"))), "the limits of the line: 12 h, the ladder 4G to 1000G")   # L2D_C.6bfix   # L2D_C.12d_fix   # L2D_C.13_fix

# L2D_C.6bfix (begin; remark 15: --kind in the arguments is refused; the new jobs of the comparator)
run_sh <- function(script, args = character(), env = character()) { o <- suppressWarnings(system2(bash5, c(shQuote(file.path(study, "hpc", script)), vapply(args, shQuote, "")), stdout = TRUE, stderr = TRUE, env = c(paste0("KN_DIR=", study), env))); list(status = as.integer(attr(o, "status") %||% 0L), out = paste(o, collapse = " | ")) }
r <- run_sh("l2d_cpl_fit_job_Ver4.sh", env = c("KN_L2D_JOB=units", "KN_L2D_LABEL=l2d_cpl_syn", "KN_L2D_ARGS='--kind xw'")); ok(r$status != 0L && grepl("--kind is set by the job name", r$out), "the job script refuses --kind in its arguments")   # L2D_C.12d_fix   # L2D_C.13_fix
r <- run_sh("l2d_cpl_fit_job_submit_Ver4.sh", c("--job", "units", "--label", "l2d_cpl_x", "--mem", "4G", "--array", "1", "--dry-run", "--", "--kind", "xw")); ok(r$status != 0L && grepl("--kind is fixed or refused", r$out), "the job submitter refuses --kind in ARGS")   # L2D_C.12d_fix   # L2D_C.13_fix
r <- run_sh("l2d_cpl_fit_job_submit_Ver4.sh", c("--job", "check103_units", "--label", "l2d_cpl_x", "--mem", "4G", "--dry-run", "--", "--of", "2")); ok(r$status != 0L && grepl("--array LIST is required for check103_units", r$out), "the job submitter knows check103_units and requires an array for it")   # L2D_C.12d_fix   # L2D_C.13_fix
r <- run_sh("l2d_cpl_fit_job_submit_Ver4.sh", c("--job", "check103_summary", "--label", "l2d_cpl_x", "--mem", "4G", "--array", "1-2", "--dry-run", "--", "--of", "2")); ok(r$status != 0L && grepl("--array is only for", r$out) && grepl("check103_units", r$out), "check103_summary is a single job (no array)")   # L2D_C.12d_fix   # L2D_C.13_fix
jl <- readLines(file.path(study, "hpc", "l2d_cpl_fit_job_Ver4.sh")); ok(any(grepl("^  check103_units\\) t=\"\\$\\{SLURM_ARRAY_TASK_ID:\\?an array task\\}\"", jl)) && any(grepl("^  check103_summary\\) script=R/kn_l2d_cpl_check103.R", jl)) && !any(grepl("check103", sub("   #.*$", "", grep("KN_RUN2_OUT", jl, value = TRUE)))), "the job script's check103_units takes its part from SLURM_ARRAY_TASK_ID (an array task) and check103_summary is one task; the comparator reads stage 2 through --run2-root, not through KN_RUN2_OUT")   # L2D_C.6bfix   # L2D_C.12d_fix   # L2D_C.13_fix
# L2D_C.13_fix (begin; the job scripts name the scorer of the fix)
ok(!any(grepl("kn_l2d_cpl_score_Ver2", code_lines("l2d_cpl_fit_job_Ver4.sh"))) && sum(grepl("script=R/kn_l2d_cpl_score_Ver3\\.R", code_lines("l2d_cpl_fit_job_Ver4.sh"))) == 2L && any(grepl("R/kn_l2d_cpl_score_Ver3\\.R", code_lines("l2d_cpl_fit_job_submit_Ver4.sh"))) &&
   !any(grepl("kn_l2d_cpl_score_Ver2|l2d_cpl_fit_job_Ver3|l2d_cpl_fit_job_submit_Ver3", code_lines("l2d_cpl_fit_job_submit_Ver4.sh"))) && any(grepl("fit_job_Ver4\\.sh\"", code_lines("l2d_cpl_fit_job_submit_Ver4.sh"))), "the job script runs R/kn_l2d_cpl_score_Ver3.R for units, summary and modes (xw_units and xw_summary included); the job submitter submits hpc/l2d_cpl_fit_job_Ver4.sh and its static-check list names the Ver3 scorer; no code line names Ver2 of the scorer or a Ver3 job script")
# L2D_C.13_fix (end)
# L2D_C.6bfix (end)

cat("== 5. the static checks on every file of the set ==\n")
set_r <- c("R/kn_l2d_cpl_fit_tasks_Ver3.R", "R/kn_l2d_cpl_score_Ver3.R", "R/kn_l2d_cpl_prefit_Ver2.R", "R/kn_l2d_cpl_check103.R", "R/kn_l2d_cpl_lib.R", "R/kn_l2d_cpl_profile.R")   # L2D_C.6bfix   # L2D_C.6bfix   # L2D_C.12d_fix   # L2D_C.13_fix
set_tests <- c("R/tests/test_kn_l2d_cpl_prefit_Ver3.R", "R/tests/test_kn_l2d_cpl_score_Ver4.R", "R/tests/test_kn_l2d_cpl_group_Ver2.R", "R/tests/test_kn_l2d_cpl_entry_Ver4.R", "R/tests/test_kn_l2d_cpl_fix6b_Ver3.R", "R/tests/test_kn_l2d_cpl_check103.R", "R/tests/test_kn_l2d_cpl_xw_r1.R")   # L2D_C.6bfix   # L2D_C.6bfix   # L2D_C.12d_fix   # L2D_C.13_fix   # L2D_C.13_fix
set_sh <- file.path("hpc", sh)
o <- suppressWarnings(system2("bash", c(file.path(study, "scripts", "kn_static_check.sh"), file.path(study, c(set_r, set_tests, set_sh))), stdout = TRUE, stderr = TRUE))
ok(is.null(attr(o, "status")) && any(grepl("clean", o)), sprintf("kn_static_check.sh on the %d R files, the %d test files and the %d shell scripts: %s", length(set_r), length(set_tests), length(set_sh), utils::tail(o, 1L)))
o <- suppressWarnings(system2(rscript, c("--vanilla", file.path(study, "R", "kn_split_guard_check.R"), file.path(study, c(set_r, set_tests))), stdout = TRUE, stderr = TRUE))
ok(is.null(attr(o, "status")) && any(grepl("0 do not", o)), sprintf("kn_split_guard_check.R on the R files and the tests: %s", utils::tail(o, 1L)))
cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
quit(status = if (fails > 0L) 1L else 0L)
