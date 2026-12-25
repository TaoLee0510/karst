# test_kn_l2d_cpl_xw_r1.R -- step L2D_C.13_fix: the cross-check's unit step and summary (R/kn_l2d_cpl_score_Ver3.R, --kind xw) on data of the REAL SHAPE, in the job's call form, in fresh processes.
#   Rscript R/tests/test_kn_l2d_cpl_xw_r1.R      (KN_L2D_XWR1_SCRATCH names the scratch folder, else tempdir())
# The mirror holds four groups (the four controls) with lit1 to lit3 data sets, the 0.8 control also with r1 data sets that have ONE stored record of the arm `both` (as stage 1 plans them), a data set the table maker leaves out (another seed key),
# a data set that stage 1 drops although its records are fine (an invalid truth), a failed new fit, and a stored default record without a map. The run goes through the table maker, stage 1's unit step (four groups) and the scorer;
# Ver2 of the scorer is run on the same state and must stop with the line seen on RED (made to fail). The relative paths and `env -i` are the job's (cwd = the study folder). Every fixture is made here; no data set of the study is read.

# The tests read no data set, population, fit or forecast of the study: every fixture is made here, in the scratch folder. One R process at a time (the line's lock).
args_ <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args_[grep("^--file=", args_)])))
study <- normalizePath(file.path(here, "..", ".."))
scratch <- Sys.getenv("KN_L2D_XWR1_SCRATCH", file.path(tempdir(), "xwr1_scratch")); unlink(scratch, recursive = TRUE); dir.create(scratch, recursive = TRUE)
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
lab <- "l2d_cpl_synr1"; L2 <- file.path(ms, "results_hpc", "l2d", lab); X2 <- file.path(L2, "xw"); T2 <- file.path(X2, "tables"); dir.create(T2, recursive = TRUE)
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
wtab <- function(x, f) writeLines(c(paste(names(x), collapse = "\t"), apply(x, 1L, function(r) paste(trimws(r), collapse = "\t"))), f)
mk_design <- function(f, idcol, dev, sealed) writeLines(c(paste0(idcol, "\tsplit"), paste0(dev, "\tdevelopment"), paste0(sealed, "\tsealed")), file.path(ms, "design", "tables", f))
mk_design("populations.tsv", "population_id", "syn_pop_dev", "syn_pop_sealed"); mk_design("datasets.tsv", "dataset_id", "syn_ds_dev", "syn_ds_sealed"); mk_design("datasets_bias.tsv", "bias_dataset_id", "syn_bias_dev", "syn_bias_sealed"); mk_design("landscapes.tsv", "landscape_id", "syn_ls_dev", "syn_ls_sealed")
lib_files <- c("DESCRIPTION", "R/karst.rdb", "R/karst.rdx", "libs/karst.so")
for (f in lib_files) { p <- file.path(ms, "lib_l2d_form3", "karst", f); dir.create(dirname(p), recursive = TRUE, showWarnings = FALSE); writeBin(charToRaw(paste("stub", f, "\n")), p) }
stub_hash <- local({ rel <- sort(lib_files, method = "radix"); l <- paste0(vapply(file.path(ms, "lib_l2d_form3", "karst", rel), function(p) digest::digest(file = p, algo = "sha256"), ""), "  ", rel, "\n"); digest::digest(enc2utf8(paste(l, collapse = "")), algo = "sha256", serialize = FALSE) })
fresh <- function(script, args = character(), env = character(), where = ms) {
  o <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(file.path(where, "R", script)), vapply(args, shQuote, "")), stdout = TRUE, stderr = TRUE, env = c("KN_STUDY=", env)))
  list(out = paste(o, collapse = "\n"), status = as.integer(attr(o, "status") %||% 0L))
}
chk <- function(label, script, args, pattern, status = 1L, env = character()) {
  r <- fresh(script, args, env); good <- r$status == status && grepl(pattern, r$out) && !grepl(resolution, r$out)
  ok(good, sprintf("%s %s: exit %d, %s", script, label, r$status, if (good) "stops at its own first input (no error of resolution)" else substr(gsub("\n", " | ", r$out), max(1L, nchar(r$out) - 200L), nchar(r$out)))); invisible(r)
}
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

cat("== 1. the data of the real shape ==\n")
ft <- "kn_l2d_cpl_fit_tasks_Ver3.R"; pf <- "kn_l2d_cpl_profile.R"; sc3 <- "kn_l2d_cpl_score_Ver3.R"; sc2 <- "kn_l2d_cpl_score_Ver2.R"
R2r <- file.path(ms, "results", "run2r")
conds4 <- c("G-w0p2", "G-w0p4", "G-w0p8", "G-w1p6")
dl <- do.call(rbind, lapply(conds4, function(cn) data.frame(dataset_id = sprintf("xrl_%s_%d", sub("G-", "", cn), 1:18), condition_id = cn, rate_id = rep(c("lit1", "lit2", "lit3"), 6L), j = 1:18, stringsAsFactors = FALSE)))
d1 <- data.frame(dataset_id = sprintf("xr1_w0p8_%d", 1:5), condition_id = "G-w0p8", rate_id = "r1", j = 1:5, stringsAsFactors = FALSE)
dr <- rbind(dl, d1)
dr$population_id <- paste0("xrp_", dr$dataset_id); dr$base_seed <- 300L + (dr$j %% 3L); dr$set <- "main"; dr$generator <- "abm_karst"; dr$design_id <- "T2-i2-d2"; dr$split <- "development"; dr$n_tp <- 2L; dr$cutoff_day <- 126L; dr$t0 <- 100L
dr$beta_own <- unname(c(lit1 = 0.00011, lit2 = 0.00049, lit3 = 0.0022, r1 = 5e-5)[dr$rate_id]); dr$j <- NULL
sp_left <- "xrl_w0p2_1"; sp_truth <- "xrl_w0p4_2"; sp_fail <- "xrl_w0p8_3"; sp_nomap <- "xrl_w1p6_4"
ids_r1 <- d1$dataset_id
for (i in seq_len(nrow(dr))) {
  d <- dr[i, ]; tr <- mk_truth_obj(9500L + i); if (d$dataset_id == sp_truth) tr$truth_valid <- FALSE
  dd <- file.path(R2r, "truths", "truth", d$rate_id); dir.create(dd, recursive = TRUE, showWarnings = FALSE)
  f <- file.path(dd, paste0(d$dataset_id, "__truth.rds")); saveRDS(list(dataset_id = d$dataset_id, status = "ok", truth = tr), f); writeLines(c("item\tvalue", "status\tok"), paste0(f, ".run.tsv"))
  dom <- dom_of(tr); cnt <- stats::setNames(tr$nodes$count_t0 + tr$nodes$count_t1, tr$nodes$karyotype); cd <- unname(cnt[dom]); cd[is.na(cd)] <- 0; ref <- dom[which(cd == max(cd))[1L]]
  for (a in if (d$rate_id == "r1") "both" else c("oracle", "default")) {          # the stored default records: r1 has ONE record, the arm `both`
    r0 <- mk_rec(d$dataset_id, tr, dom, if (a == "both") "default" else a, "L2d-U0", ref); fid <- kn_run2_fit_id(d$dataset_id, "karst", a, "default")
    r0$fit_id <- fid; r0$row_id <- fid; r0$variant <- "default"; r0$arm <- a
    if (d$dataset_id != sp_nomap) r0$map <- data.frame(k = dom, mean = rep(0.4, length(dom)), stringsAsFactors = FALSE)   # a fit without a map: sp_nomap
    if (d$dataset_id == sp_left && a == "default") r0$seed_key <- "fit|other|karst|default"                           # the table maker leaves it out
    write_rec(r0, R2r, d$rate_id, fid)
  }
  if (d$rate_id == "r1" || d$dataset_id == sp_left) next                           # the cross-check plans no fit for r1 or for a left-out data set
  for (v in c("L2d-U2", "L2d-U3", "L2d-U4a", "L2d-U4b")) {
    rr <- mk_rec(d$dataset_id, tr, dom, "oracle", v, ref); rr$extra$l2d$stored_fit_id <- kn_run2_fit_id(d$dataset_id, "karst", "oracle", "default")
    if (d$dataset_id == sp_fail && v == "L2d-U3") rr$status <- "error"             # a failed fit
    write_rec(rr, X2, d$rate_id, rr$fit_id)
  }
}
mkrows <- function(ds, arms) lapply(arms, function(a) kn_run2_rows(ds, "fit", "E2", "karst", a, "default"))
bx2 <- kn_run2_finish(c(mkrows(dr[dr$rate_id != "r1", ], c("default", "oracle")), mkrows(dr[dr$rate_id == "r1", ], "default")))
bx2f <- file.path(T2, "baseline_syn_r1.tsv"); ds2f <- file.path(T2, "datasets_syn_r1.tsv"); wtab(bx2, bx2f); wtab(dr, ds2f)
ok(sum(bx2$arm == "both") == length(ids_r1) && all(bx2$rate_id[bx2$arm == "both"] == "r1") && !any(bx2$arm == "both" & bx2$rate_id != "r1") && sum(dr$rate_id == "r1") == 5L && length(unique(dr$condition_id)) == 4L,
   sprintf("the mirror: %d data sets of four groups; the 0.8 control also holds %d r1 data sets, planned once each in the arm `both`; %d stored records of `both` and %d of oracle/default", nrow(dr), length(ids_r1), length(list.files(file.path(R2r, "fits", "karst", "r1"), pattern = "\\.rds$")), length(list.files(file.path(R2r, "fits", "karst", "lit1"), pattern = "\\.rds$"))))

cat("== 2. the table maker and stage 1's unit step (four groups) ==\n")
ref2 <- file.path(T2, "ref_syn_r1.tsv"); wtab(data.frame(dataset_id = dl$dataset_id[1:3], arm = "oracle", runner_hash = "RUNNERH", code_hash = "CODEH", stringsAsFactors = FALSE), ref2)
r <- fresh(ft, c("xw", "--l2d-root", L2, "--baseline", bx2f, "--run2-root", R2r, "--ref-records", ref2))
tk_f <- file.path(T2, "tasks_l2d_cpl_xw.tsv"); lo2f <- file.path(T2, "l2d_cpl_xw_left_out.tsv")
ok(r$status == 0L && file.exists(tk_f) && !grepl(resolution, r$out), sprintf("xw_tasks: exit %d; %s", r$status, utils::tail(strsplit(r$out, "\n")[[1L]], 2L)[1L]))
tk <- rd_tsv(tk_f); lo2 <- rd_tsv(lo2f)
ok(!any(tk$rate_id == "r1") && !any(tk$dataset_id %in% ids_r1) && setequal(lo2$dataset_id, sp_left) && length(unique(tk$dataset_id)) == sum(dl$rate_id %in% c("lit1", "lit2", "lit3")) - 1L,
   sprintf("the table maker plans %d data sets: lit1 to lit3 only (no r1), the left-out data set is listed (%s)", length(unique(tk$dataset_id)), paste(lo2$dataset_id, collapse = ",")))
env_r1 <- paste0("KN_RUN2_OUT=", R2r)
for (g in c("xw-0p2", "xw-0p4", "bg-G", "xw-1p6")) {
  r <- fresh(pf, c("--mode", "group", "--group", g, "--baseline", bx2f, "--datasets", ds2f, "--label", "u0", "--out", file.path(X2, "s1")), env_r1)
  ok(r$status %in% c(0L, 1L) && !grepl(resolution, r$out) && file.exists(file.path(X2, "s1", "u0", g, "l2d_datasets.tsv")), sprintf("profile --mode group --group %s: exit %d (1 = a check of stage 1 on made-up predictions)", g, r$status))
}
s1d <- do.call(rbind, lapply(c("xw-0p2", "xw-0p4", "bg-G", "xw-1p6"), function(g) rd_tsv(file.path(X2, "s1", "u0", g, "l2d_datasets.tsv"))))
kept_s1 <- s1d$dataset_id[s1d$kept %in% c(TRUE, "TRUE")]
ok(all(ids_r1 %in% kept_s1) && !(sp_truth %in% kept_s1) && s1d$drop_reason[s1d$dataset_id == sp_truth] == "truth_invalid" && sp_left %in% kept_s1 && sp_fail %in% kept_s1 && sp_nomap %in% kept_s1,
   sprintf("stage 1 keeps the %d r1 data sets of the 0.8 control (so the unit step meets them), the left-out data set, the failed-fit data set and the one without a map; it drops the invalid truth (%d kept of %d)", length(ids_r1), length(kept_s1), nrow(s1d)))
KSC_files <- c("R/kn_boot_guard.R", "R/kn_guard.R", "R/kn_split_guard.R", "R/kn_run2_lib.R", "R/kn_measures.R", "R/kn_d4_score_lib.R", "R/kn_d4_table_lib.R", "R/kn_d4b_score_lib.R", "R/kn_l1e_lib_Ver3.R", "R/kn_l2d_cpl_lib.R", "R/kn_l2d_s6_checks_Ver2.R", "R/kn_l2d_cpl_prefit_Ver2.R", "R/kn_l2d_cpl_score_Ver2.R", "R/kn_l2d_cpl_score_Ver3.R")
writeLines(c("# protocol hash file of the mirror (Ver2 and Ver3 of the scorer)", paste0(vapply(KSC_files, function(f) digest::digest(file = file.path(ms, f), algo = "sha256"), ""), "  ", KSC_files)), file.path(X2, "protocol_sha256.txt"))

cat("== 3. xw_units and xw_summary in the job's call form (cwd = the study folder, relative paths, env -i), to the printed end ==\n")
job_run <- function(script, args) {
  cmd <- sprintf("cd %s && env -i PATH=/usr/bin:/bin HOME=%s %s --vanilla R/%s %s 2>&1", shQuote(ms), shQuote(Sys.getenv("HOME")), shQuote(rscript), script, paste(vapply(args, shQuote, ""), collapse = " "))
  o <- suppressWarnings(system(cmd, intern = TRUE)); list(out = paste(o, collapse = "\n"), status = as.integer(attr(o, "status") %||% 0L))
}
rl <- function(p) substring(p, nchar(ms) + 2L)
xr <- rl(X2); s1r <- rl(file.path(X2, "s1", "u0")); lor <- rl(lo2f)
j_units <- function(script, part, of, out = file.path(xr, "tables"), extra = character()) job_run(script, c("units", "--s1-dir", s1r, "--run2-root", rl(R2r), "--datasets", rl(ds2f), "--left-out", lor, "--of", of, extra, "--l2d-root", xr, "--out", out, "--part", part, "--kind", "xw"))
j_summary <- function(script, of, out = file.path(xr, "tables"), extra = character()) job_run(script, c("summary", "--s1-dir", s1r, "--left-out", lor, "--of", of, extra, "--l2d-root", xr, "--out", out, "--kind", "xw"))
# the same call on Ver2: it must stop with the line seen on RED (made to fail against Ver2)
v2 <- j_units(sc2, 1L, 1L, file.path(xr, "tables_v2"))
ok(v2$status != 0L && grepl("a stored default record is missing or not ok \\(stage 1 kept this data set\\)", v2$out) && grepl("xr1_w0p8_[0-9]: a stored default record", v2$out), sprintf("MADE TO FAIL against Ver2: xw_units stops with the line of RED (%s)", sub("^.*(xr1_w0p8_[0-9]: a stored default record[^\n]*).*$", "\\1", gsub("\n", " ", v2$out))))
rj <- lapply(1:3, function(p) j_units(sc3, p, 3L))
ok(all(vapply(rj, function(z) z$status == 0L && !grepl(resolution, z$out), NA)) && all(vapply(seq_along(rj), function(p) grepl(sprintf("part %d written", p), rj[[p]]$out), NA)), sprintf("Ver3: xw_units, 3 parts in the job's form: all exit 0 and print to the end (%s)", paste(vapply(rj, function(z) utils::tail(strsplit(z$out, "\n")[[1L]], 1L), ""), collapse = " | ")))
ok(all(vapply(rj, function(z) grepl("5 kept data set\\(s\\) with another rate are NOT taken \\(by rate: r1 5\\)", gsub("\\(s\\)", "(s)", z$out)) || grepl("by rate: r1 5", z$out), NA)), "Ver3 prints, in every part, the kept data sets left out by the rate rule, per rate: r1 5")
parts_dir <- file.path(X2, "tables", "parts"); un <- do.call(rbind, lapply(list.files(parts_dir, pattern = "^fits_", full.names = TRUE), function(f) rd_tsv(f)))
exp_taken <- setdiff(dl$dataset_id, c(sp_left, sp_truth))
ok(setequal(un$dataset_id, exp_taken) && !any(un$dataset_id %in% ids_r1) && any(un$dataset_id == sp_fail & un$status != "ok") && sp_nomap %in% un$dataset_id, sprintf("the fits table holds exactly the %d data sets of lit1 to lit3 that stage 1 kept and the table maker planned: no r1, no left-out, no invalid truth; the failed fit and the record without a map are in", length(exp_taken)))
sm <- j_summary(sc3, 3L)
ok(sm$status == 0L && !grepl(resolution, sm$out) && grepl("share table \\(R, displacement\\)", sm$out) && file.exists(file.path(X2, "tables", "l2d_cpl_rows.tsv")) && file.exists(file.path(X2, "tables", "l2d_cpl_xw_frame.tsv")), sprintf("Ver3: xw_summary in the job's form: exit %d, printed to the end (%s)", sm$status, utils::tail(strsplit(sm$out, "\n")[[1L]], 1L)))
if (sm$status != 0L) cat(substr(sm$out, max(1L, nchar(sm$out) - 1500L), nchar(sm$out)), "\n")
fr <- if (file.exists(file.path(X2, "tables", "l2d_cpl_xw_frame.tsv"))) rd_tsv(file.path(X2, "tables", "l2d_cpl_xw_frame.tsv")) else NULL
gv <- function(item, key = "all") if (is.null(fr)) NA_integer_ else fr$n[fr$item == item & fr$key == key]
n_kept_exp <- length(kept_s1)
ok(!is.null(fr) && !("split" %in% names(fr)) && gv("kept_stage1") == n_kept_exp && gv("kept_not_taken_by_rate", "r1") == 5L && gv("left_out") == 1L && gv("taken") == length(exp_taken) && gv("planned") == length(unique(tk$dataset_id)), "the frame table: kept by stage 1, r1 5 not taken, 1 left out, taken = the fits table's data sets, planned = the task table's (no split column)")
ok(!is.null(fr) && gv("planned_not_kept") == 1L && gv("planned_not_kept_by_reason", "truth_invalid") == 1L && gv("planned_taken") == length(exp_taken), "planned data sets that stage 1 did not keep are counted with its reason (truth_invalid 1)")
ck <- readLines(file.path(X2, "tables", "l2d_cpl_checks.txt"))
ok(any(grepl("cross-check frame: .*NOT taken \\(by rate: r1 5\\)", ck)) && any(grepl("1 planned but not kept by stage 1 \\(by reason: truth_invalid 1\\)", ck)) && any(grepl("left out by the table maker", ck)), "the checks file carries the frame lines (per rate, per reason) and the left-out line")
v2s <- j_summary(sc2, 3L, file.path(xr, "tables"))
ok(v2s$status != 0L && grepl("kept data set\\(s\\) of stage 1 have no fit row in the parts \\(e.g. xr1_w0p8_", v2s$out), "MADE TO FAIL against Ver2: the summary of Ver2 on the same parts stops: kept data sets of stage 1 (the r1 ones) have no fit row")
# r1 never enters a number of the summary through --s1-dir: the tables hold no r1 data set or unit
uu <- utils::read.delim(file.path(X2, "tables", "l2d_cpl_units.tsv.gz"), stringsAsFactors = FALSE, colClasses = c(dataset_id = "character", rate_id = "character"))
ok(!any(uu$dataset_id %in% ids_r1) && !any(uu$rate_id == "r1") && setequal(unique(uu$dataset_id), exp_taken[exp_taken %in% unique(uu$dataset_id)]) && length(unique(uu$dataset_id)) > 15L, "no unit of an r1 data set is in the summary's unit table: --s1-dir only names the kept data sets for the completeness check")

cat("== 4. the two-way check against the task table ==\n")
tkr <- utils::read.delim(tk_f, stringsAsFactors = FALSE, colClasses = "character", quote = "", comment.char = "")
mk_tasks <- function(rows, name) { f <- file.path(T2, name); wtab(rows, f); f }
miss_id <- exp_taken[3L]
f_less <- mk_tasks(tkr[tkr$dataset_id != miss_id, ], "tasks_less.tsv")
r <- j_units(sc3, 1L, 1L, file.path(xr, "tables_t1"), c("--tasks", rl(f_less)))
ok(r$status != 0L && grepl("not in the cross-check's task table", r$out) && grepl(miss_id, r$out, fixed = TRUE), sprintf("a taken data set that the task table does not plan is a stop with its name (%s) (made to fail)", miss_id))
r <- j_summary(sc3, 3L, file.path(xr, "tables"), c("--tasks", rl(f_less)))
ok(r$status != 0L && grepl("not in the cross-check's task table", r$out) && grepl(miss_id, r$out, fixed = TRUE), "the same stop in the summary")
extra_row <- tkr[tkr$dataset_id == exp_taken[1L], , drop = FALSE][1L, , drop = FALSE]; extra_row$dataset_id <- ids_r1[1L]
f_more <- mk_tasks(rbind(tkr, extra_row), "tasks_more.tsv")
r <- j_units(sc3, 1L, 1L, file.path(xr, "tables_t2"), c("--tasks", rl(f_more)))
ok(r$status != 0L && grepl("planned data set\\(s\\) that stage 1 kept are not taken", r$out) && grepl(ids_r1[1L], r$out, fixed = TRUE), "a planned data set that stage 1 kept and the step does not take (an r1 one in the table) is a stop with its name (made to fail)")
r <- j_units(sc3, 1L, 1L, file.path(xr, "tables_t3"), c("--tasks", rl(file.path(T2, "no_such_tasks.tsv"))))
ok(r$status != 0L && grepl("task table .* does not exist", r$out), "a task table that does not exist is a stop")
r <- j_units(sc3, 1L, 1L, file.path(xr, "tables_t4"), c("--tasks", rl(tk_f)))
ok(r$status == 0L, "--tasks FILE with the table of the label gives the same frame (exit 0)")
# the summary on parts of another frame: a fit row of a data set outside the frame
pdir <- file.path(X2, "tables_pf"); dir.create(file.path(pdir, "parts"), recursive = TRUE); invisible(file.copy(list.files(parts_dir, full.names = TRUE), file.path(pdir, "parts")))
ff <- list.files(file.path(pdir, "parts"), pattern = "^fits_001", full.names = TRUE); fx <- utils::read.delim(gzfile(ff), stringsAsFactors = FALSE, colClasses = "character", quote = "", comment.char = ""); fx$dataset_id[1L] <- ids_r1[2L]
con <- gzfile(ff, "w"); utils::write.table(fx, con, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA"); close(con)
r <- j_summary(sc3, 3L, file.path(xr, "tables_pf"))
ok(r$status != 0L && grepl("outside the cross-check's frame", r$out) && grepl(ids_r1[2L], r$out, fixed = TRUE), "a parts folder that holds a fit row of an r1 data set (another frame) is a stop of the summary (made to fail)")

cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
quit(status = if (fails > 0L) 1L else 0L)
