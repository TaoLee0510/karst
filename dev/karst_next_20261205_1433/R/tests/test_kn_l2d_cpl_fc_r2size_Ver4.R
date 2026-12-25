# test_kn_l2d_cpl_fc_r2size_Ver4.R -- the reading of check R2 by the SIZE of the difference (Tao's ruling of 2026-12-21, log/ruling_l2d_cpl_fc_R2.txt) and what goes with it (step L2D_C.F5r2 of line L2d). A NEW file.
#   Rscript R/tests/test_kn_l2d_cpl_fc_r2size_Ver4.R      (KN_L2D_R2S_SECTIONS=1,2,... runs some sections only; KN_L2D_R2S_SCRATCH names the scratch folder, default <study>/results_local/l2d_cpl_fc_dev/r2size)
# Sections:
#   1  the files: Ver3 files unchanged (sha256 of code_set_cpl_fc_v3.txt), every changed line of the four Ver4 files marked `L2D_C.F5r2` (made to fail once each way), parse, bash -n, codetools, the files that the runs' code hashes name are the Ver3 files
#   2  the comparison functions on made-up records: every case of the brief (equal, last digit, just above the bound at |f| < 1 and > 1, a karyotype swapped / missing / one more, the order, viable, NA against a number, f0 as text, another field, ...)
#   3  the reading end to end: fresh `Rscript --vanilla` processes of the score script on a made-up mirror (8 data sets; records of the real shape made by kn_e2_target_record() and the plug-in's own map lines; the protocol file made again by
#      hpc/l2d_cpl_fc_protocol_Ver4.sh): passes, stops, refusals (missing record, 7 of 8 data sets, the ruling file changed or missing, --node-kinds, the first protocol file), what is written and what is not
#   4  --tables: the state of the checks with and without the new table (kl2f_checks_state)
# SYNTHETIC fixtures only; no population, data set, fit or forecast of the study is read. One R process at a time (the line's Mac lock results_local/l2d_mac_r_lock is the caller's).
args_ <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args_[grep("^--file=", args_)])))
study <- normalizePath(file.path(here, "..", ".."))
Sys.setenv(KN_STUDY = study)
SCR <- Sys.getenv("KN_L2D_R2S_SCRATCH", file.path(study, "results_local", "l2d_cpl_fc_dev", "r2size"))
sections <- as.integer(strsplit(Sys.getenv("KN_L2D_R2S_SECTIONS", "1,2,3,4"), ",", fixed = TRUE)[[1L]])
rscript <- file.path(R.home("bin"), "Rscript")
n_ok <- 0L; fails <- 0L; t_start <- Sys.time()
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L; invisible(p) }
`%||%` <- function(a, b) if (is.null(a)) b else a
rl <- function(f) readLines(file.path(study, f), warn = FALSE)
sha_of <- function(f) digest::digest(file = if (startsWith(f, "/")) f else file.path(study, f), algo = "sha256")
suppressPackageStartupMessages(library(digest))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_e2_forecast.R", "kn_run2_truth_lib.R", "kn_l2d_cpl_prefit_Ver2.R", "kn_l2d_cpl_fc_lib_Ver3.R", "kn_l2d_cpl_fc_units_Ver3.R",
            "kn_l2d_cpl_fc_make_tasks_Ver3.R", "kn_l2d_cpl_fc_score_Ver4.R"))
  source(file.path(study, "R", f))
.ksg_build <- function(...) stop("the tests must not read the design tables (the split guard's lookup)", call. = FALSE); .ksg_lookup <- function(...) stop("the tests must not read the design tables (the split guard's lookup)", call. = FALSE)
kn_dev_rows <- function(t) t[t$split == "development", , drop = FALSE]
kn_run2_assert_guard <- function() invisible(TRUE); kn_assert_dev_path <- function(path) invisible(path)
dir.create(SCR, recursive = TRUE, showWarnings = FALSE)
MARK <- "L2D_C\\.F5r2"

# ---- the marked-difference check (the one of the main test, one mark)
diff_marked <- function(orig_file, new_file, marker = MARK) {
  a <- readLines(file.path(study, orig_file), warn = FALSE); b <- readLines(if (startsWith(new_file, "/")) new_file else file.path(study, new_file), warn = FALSE)
  has <- grepl(marker, b); isbeg <- grepl(paste0(marker, " \\(begin"), b); isend <- grepl(paste0(marker, " \\(end\\)"), b)
  depth <- cumsum(isbeg) - cumsum(isend) + isend; marked <- has | depth > 0L; balanced_all <- sum(isbeg) == sum(isend)
  n <- length(a); m <- length(b); L <- matrix(0, n + 1L, m + 1L); wj <- 1 + 1e-3 * !marked
  for (i in n:1) for (j in m:1) L[i, j] <- max(if (a[i] == b[j]) L[i + 1L, j + 1L] + wj[j] else 0, L[i + 1L, j], L[i, j + 1L])
  i <- 1L; j <- 1L; matched_b <- logical(m); matched_a <- logical(n)
  while (i <= n && j <= m) { if (a[i] == b[j] && abs(L[i, j] - (L[i + 1L, j + 1L] + wj[j])) < 1e-9) { matched_a[i] <- TRUE; matched_b[j] <- TRUE; i <- i + 1L; j <- j + 1L } else if (L[i + 1L, j] >= L[i, j + 1L]) i <- i + 1L else j <- j + 1L }
  unmarked_new <- which(!matched_b & !marked)
  idx_b <- which(matched_b); pos_b <- integer(n); pos_b[matched_a] <- idx_b
  prev <- 0L; bad_del <- integer(0); i <- 1L
  while (i <= n) {
    if (matched_a[i]) { prev <- pos_b[i]; i <- i + 1L; next }
    k <- i; while (k <= n && !matched_a[k]) k <- k + 1L
    nxt <- if (k <= n) pos_b[k] else m + 1L
    if (!any(marked[seq_len(m) > prev & seq_len(m) < nxt])) bad_del <- c(bad_del, i)
    i <- k
  }
  list(unmarked_new = unmarked_new, bad_del = bad_del, balanced = balanced_all, n_new = sum(!matched_b), kept = sum(matched_a), n_old = n)
}
dcols <- c("dataset_id", "task", "n_map_new", "n_map_old", "n_ref_new", "n_ref_old", "map_n_differ", "map_max_abs", "map_max_ratio", "ref_n_differ", "ref_max_abs", "ref_max_ratio", "f0_kind", "f0_n_differ", "f0_max_abs", "f0_max_ratio", "map_finite_pattern_differs", "ref_fitness_finite_pattern_differs", "other_fields", "bound", "ruling_sha256", "pass")
NEW_OF <- c(`R/kn_l2d_cpl_fc_score_Ver4.R` = "R/kn_l2d_cpl_fc_score_Ver3.R", `hpc/l2d_cpl_fc_job_Ver4.sh` = "hpc/l2d_cpl_fc_job_Ver3.sh", `hpc/l2d_cpl_fc_job_submit_Ver4.sh` = "hpc/l2d_cpl_fc_job_submit_Ver3.sh",
            `hpc/l2d_cpl_fc_protocol_list_Ver4.txt` = "hpc/l2d_cpl_fc_protocol_list_Ver3.txt")

# ============================================================ 1 =====================================================================================================
if (1L %in% sections) {
cat("== 1. the files ==\n")
c3 <- strsplit(readLines(file.path(study, "results_local", "l2d_cpl_dev", "code_set_cpl_fc_v3.txt")), "  ", fixed = TRUE); c3h <- stats::setNames(vapply(c3, `[`, "", 1L), vapply(c3, `[`, "", 2L))
ok(all(NEW_OF %in% names(c3h)) && all(vapply(NEW_OF, function(f) identical(sha_of(f), unname(c3h[[f]])), NA)), sprintf("the %d Ver3 files that have a Ver4 file are unchanged: their sha256 is the one of code_set_cpl_fc_v3.txt", length(NEW_OF)))
ok(all(vapply(names(c3h), function(f) !file.exists(file.path(study, f)) || identical(sha_of(f), unname(c3h[[f]])) || startsWith(f, "results_"), NA)), sprintf("every file of code_set_cpl_fc_v3.txt that exists here still has the sha256 listed (%d files)", length(c3h)))
for (f in names(NEW_OF)) {
  r <- diff_marked(NEW_OF[[f]], f)
  ok(length(r$unmarked_new) == 0L && length(r$bad_del) == 0L && r$balanced && r$kept > 0L, sprintf("%s: every line that is not Ver3's is marked `L2D_C.F5r2` (%d new, %d kept of %d, %d unmarked new, %d unmarked deletions)", f, r$n_new, r$kept, r$n_old, length(r$unmarked_new), length(r$bad_del)))
}
tmp <- file.path(SCR, "mut.R"); x <- rl("R/kn_l2d_cpl_fc_score_Ver4.R"); k <- grep("^kl2f_defect <- |^kl2f_sc_say <- ", x)[1L]; x[k] <- paste(x[k], "# unmarked edit"); writeLines(x, tmp)
ok(length(diff_marked("R/kn_l2d_cpl_fc_score_Ver3.R", tmp)$unmarked_new) >= 1L, "made to fail: an unmarked edit of the Ver4 score script is found")
x <- rl("R/kn_l2d_cpl_fc_score_Ver4.R"); x <- x[-grep("^kl2f_sc_say <- ", x)[1L]]; writeLines(x, tmp)
ok(length(diff_marked("R/kn_l2d_cpl_fc_score_Ver3.R", tmp)$bad_del) >= 1L, "made to fail: an unmarked deletion is found")
tmp2 <- file.path(SCR, "mut.sh"); x <- rl("hpc/l2d_cpl_fc_job_Ver4.sh"); k <- grep("^exit ", x)[1L]; x[k] <- "exit 0"; writeLines(x, tmp2)
ok(length(diff_marked("hpc/l2d_cpl_fc_job_Ver3.sh", tmp2)$unmarked_new) >= 1L, "made to fail: an unmarked edit of the Ver4 job script is found")
NEW_SH <- c("hpc/l2d_cpl_fc_job_Ver4.sh", "hpc/l2d_cpl_fc_job_submit_Ver4.sh", "hpc/l2d_cpl_fc_protocol_Ver4.sh")
ok(all(vapply(NEW_SH, function(f) identical(as.integer(system2("bash", c("-n", shQuote(file.path(study, f))))), 0L), NA)), "the 3 new shell scripts pass `bash -n`")
ok(!inherits(try(parse(file.path(study, "R", "kn_l2d_cpl_fc_score_Ver4.R")), silent = TRUE), "try-error"), "the Ver4 score script parses")
e <- globalenv(); defined <- ls(e, all.names = TRUE)
miss <- unique(unlist(lapply(grep("^kl2f_r2s|^kl2f_sc_r2size|^kl2f_checks_state|^kl2f_sc_main|^kl2f_sc_tables", defined, value = TRUE), function(n) { f <- get(n, e); if (!is.function(f)) return(NULL); g <- codetools::findGlobals(f, merge = FALSE)$functions; g[!vapply(g, exists, NA, envir = e)] })))
ok(all(miss %in% c("kn_guard_install", "kn_split_guard_start", "kn_split_guard_active", "rv_load_simulators")), sprintf("codetools::findGlobals on the new and the changed functions: no undefined function (found: %s)", paste(miss, collapse = ", ")))
# the files that a run's code hash names: unchanged names, so unchanged hashes (the task, the plug-ins, the library, the engine's plug-in files)
HASHED <- c("R/kn_l2d_cpl_fc_lib_Ver3.R", "R/kn_l2d_cpl_fc_plugins_Ver3.R", "R/kn_l2d_cpl_fc_task_Ver3.R", "R/kn_l1e_fc_lib.R", "R/kn_e2_forecast.R", "R/kn_e2_plugins.R", "R/kn_e2_lib.R", "R/kn_run2_truth_lib.R", "R/kn_run2_lib.R", "R/kn_run2_arrays.R")
ok(all(vapply(HASHED, function(f) identical(sha_of(f), unname(c3h[[f]])), NA)), "the task, the plug-ins, the library and the engine's files that name a run's code hash have their Ver3 sha256: the code hashes of stored runs are those of before")
ok(!any(grepl("score_Ver4|protocol_list_Ver4|job_Ver4|job_submit_Ver4|protocol_Ver4", unlist(lapply(c("R/kn_l2d_cpl_fc_task_Ver3.R", "R/kn_l2d_cpl_fc_plugins_Ver3.R", "R/kn_l2d_cpl_fc_lib_Ver3.R"), rl)))), "the task, the plug-ins and the library name no Ver4 file: nothing that a run's code hash is made of knows the new files")
st <- system2("bash", c(shQuote(file.path(study, "scripts", "kn_static_check.sh")), shQuote(file.path(study, c("R/kn_l2d_cpl_fc_score_Ver4.R", NEW_SH, "R/tests/test_kn_l2d_cpl_fc_r2size_Ver4.R", "R/tests/test_kn_l2d_cpl_fc_r2size_shell_Ver4.sh")))), stdout = TRUE, stderr = TRUE)
ok(is.null(attr(st, "status")) || identical(attr(st, "status"), 0L), sprintf("scripts/kn_static_check.sh on the Ver4 files and the two tests: exit %s (%s)", attr(st, "status") %||% 0L, paste(utils::tail(st, 2L), collapse = " | ")))
ck <- file.path(study, "R", "kn_split_guard_check.R"); ops <- system2(rscript, c("--vanilla", shQuote(ck), shQuote(file.path(study, c("R/kn_l2d_cpl_fc_score_Ver4.R", "R/kn_l2d_cpl_fc_units_Ver3.R", "R/kn_l2d_cpl_fc_make_tasks_Ver3.R", "R/kn_l2d_cpl_fc_lib_Ver3.R", "R/kn_l2d_cpl_fc_refcheck_Ver3.R")))), stdout = TRUE, stderr = TRUE)
ok(is.null(attr(ops, "status")) || identical(attr(ops, "status"), 0L), sprintf("R/kn_split_guard_check.R on the Ver4 score script and the four Ver3 files it sources: %s", paste(utils::tail(ops, 1L), collapse = " | ")))
}

# ====================================================== fixtures (sections 2 to 4) ==========================================================================================
KAR <- function(i) paste(c(rep(2L, 18L), (i %/% 27L) %% 3L + 1L, (i %/% 9L) %% 3L + 1L, (i %/% 3L) %% 3L + 1L, i %% 3L + 1L), collapse = ".")   # 22 digits; 81 different karyotypes for i = 0..80
DAYS <- c(11L, 26L, 70L); CUT <- 100L
# one data set's world of package E's reference: ref_set, map (the plug-in's own lines), f0, and the target record made by kn_e2_target_record()
mk_world <- function(d, seed) {
  set.seed(seed); n <- 45L; U <- vapply(seq_len(n) - 1L, KAR, "")
  fit <- c(stats::runif(20, -0.4, 0.9), stats::runif(25, 1.1, 4.5)); fit[c(1L, 2L, 5L, 8L, 9L, 12L, 15L)] <- c(0.8, 0.6, 0.7, 0.5, 0.9, 0.4, 0.2); fit[3L] <- 0.3; fit[30L] <- 5; fit[4L] <- -0.45
  via <- rep(TRUE, n); via[c(7L, 41L)] <- FALSE
  ref_set <- data.frame(karyotype = U, fitness = fit, viable = via, stringsAsFactors = FALSE)
  rs <- ref_set; okk <- is.finite(rs$fitness) & rs$viable %in% TRUE
  P <- stats::setNames(c(300, 200, 120, 80, 50, 30, 20, 10), U[c(1L, 2L, 3L, 5L, 8L, 9L, 12L, 15L)])
  x <- kn_e2_on(P, rs$karyotype[okk]); f0 <- sum(x * rs$fitness[okk]) / sum(x)
  map <- data.frame(k = rs$karyotype[okk], mean = rs$fitness[okk], stringsAsFactors = FALSE)          # the plug-in's map line
  row <- data.frame(dataset_id = d, population_id = paste0("pop_", d), base_seed = 1000L + seed, condition_id = "CPL-J3P4g-str", set = "main", rate_id = "lit2", generator = "abm_karst", design_id = "design01", split = "development", cutoff_day = CUT, stringsAsFactors = FALSE)
  keys <- as.character(CUT + DAYS)
  snaps <- stats::setNames(lapply(seq_along(keys), function(j) { v <- stats::setNames(round(1e4 * stats::runif(12, 0.05, 1)), U[c(1:10, 20L + j, 30L + j)]); v }), keys)
  tg <- stats::setNames(lapply(seq_along(keys), function(j) list(`160` = stats::setNames(c(100, 60), U[c(1L, 2L)]), `640` = stats::setNames(c(300, 200, 100, 40), U[c(1L, 2L, 3L, 21L + j)]))), keys)
  input <- list(row = row, horizons = DAYS, parent = P)
  ref <- list(full = list(cutoff_day = CUT, scored_forecast = stats::setNames(rep(TRUE, 3L), keys), targets = tg), pop = list(snapshots = snaps), U = U, ref_set = ref_set, shell_sizes = c(a = 1, b = 2), beta_own = 5e-5)
  tr <- kn_e2_target_record(input, ref, "written by the true-landscape reference row (made up)")
  tr$f0 <- if (is.finite(f0) && f0 > 0) f0 else "start mean fitness not positive"
  hz <- as.character(DAYS)
  rec <- list(dataset_id = d, row_id = kn_run2_fc_id(d, "ref_true_landscape", "both", "none"), status = stats::setNames(rep("ok", 3L), hz), fit_ids = data.frame(fit_id = character(0), sha256 = character(0), stringsAsFactors = FALSE),
              map = map, x0 = stats::setNames(P / sum(P), names(P)), start_share = 0.7123, beta_forecast = 5e-5,
              engine = list(name = "alfakR::predict_evo ABM", beta = 5e-5, settings = list(abm_pop_size = 2e5, abm_max_pop = 2e7, abm_delta_t = 0.1, abm_culling_survival = 0.01, abm_record_interval = 10), replicates = 5L,
                            abm_seeds = c(11L, 22L, 33L, 44L, 55L), replicate_seeds = c(1L, 2L, 3L, 4L, 5L), replicate_seed_keys = paste0("E1|forecast_abm|", d, "|", 1:5), test_override = FALSE, build = list(build_id = "build-made-up")),
              replicates = lapply(1:5, function(i) stats::setNames(lapply(hz, function(h) stats::setNames(c(0.6, 0.4), U[c(1L, 2L)])), hz)),
              q = stats::setNames(lapply(hz, function(h) stats::setNames(c(0.55, 0.45), U[c(1L, 2L)])), hz), extra = list(f0 = f0, n_reference_set = nrow(rs), n_map = nrow(map), beta_own = 5e-5))
  list(rec = rec, tr = tr, f0 = f0, d = d)
}
# a small change of one fitness value: `mean[i]` + delta at the stated rank
bump <- function(v, i, delta) { v[i] <- v[i] + delta; v }
DS <- sprintf("syn_ds_dev%02d", 1:8); WORLDS <- stats::setNames(lapply(seq_along(DS), function(i) mk_world(DS[i], 500L + i)), DS)

# ============================================================ 2 =====================================================================================================
if (2L %in% sections) {
cat("\n== 2. the comparison on made-up records ==\n")
w <- WORLDS[[1L]]
chk_all <- function(f_new, tr_new, w0 = w) {   # what the reading does with one data set's two records, in memory
  f <- f_new; k <- w0$rec; mp <- kl2f_r2s_map(f$map, k$map); f$map <- NULL; k$map <- NULL; f$fit_ids <- NULL; k$fit_ids <- NULL
  fields <- kl1f_item_r(f, k)$differ; tr <- kl2f_r2s_target(tr_new, w0$tr)
  list(pass = isTRUE(mp$ok) && !length(fields) && isTRUE(tr$ok), map = mp, fields = fields, tr = tr)
}
r <- chk_all(w$rec, w$tr)
ok(r$pass && r$map$n_differ == 0L && r$map$max_abs == 0 && r$tr$ref$n_differ == 0L && r$tr$f0$n_differ == 0L && r$tr$f0_kind == "number" && !length(r$tr$other), "equal records pass; no value differs")
ok(identical(KR2S$bound, 1e-12) && KR2S$ruling == "log/ruling_l2d_cpl_fc_R2.txt" && identical(sha_of("log/ruling_l2d_cpl_fc_R2.txt"), KR2S$ruling_sha256), "the bound is one constant, 1e-12, with the ruling's file name and the sha256 of the file beside it")
# the last digit of some values changed (relative 2.2e-16 .. 4e-16): passes, with the right counts and sizes
f2 <- w$rec; tr2 <- w$tr; n_map <- nrow(f2$map)
old_m <- f2$map$mean; f2$map$mean[c(2L, 9L, 40L)] <- old_m[c(2L, 9L, 40L)] * (1 + 3 * .Machine$double.eps)
old_f <- tr2$ref_set$fitness; tr2$ref_set$fitness[c(5L, 6L)] <- old_f[c(5L, 6L)] + c(2e-16, -5e-16); tr2$f0 <- w$tr$f0 * (1 - 2 * .Machine$double.eps)
r <- chk_all(f2, tr2)
exp_abs_m <- max(abs(f2$map$mean - old_m)); exp_ratio_m <- max(abs(f2$map$mean - old_m) / pmax(1, abs(old_m))); exp_abs_r <- max(abs(tr2$ref_set$fitness - old_f))
ok(r$pass && r$map$n_differ == 3L && r$tr$ref$n_differ == 2L && r$tr$f0$n_differ == 1L && isTRUE(all.equal(r$map$max_abs, exp_abs_m, tolerance = 0)) && isTRUE(all.equal(r$map$max_ratio, exp_ratio_m, tolerance = 0)) && isTRUE(all.equal(r$tr$ref$max_abs, exp_abs_r, tolerance = 0)) &&
   r$map$max_ratio < 1e-12 && !isTRUE(r$map$finite_differs) && !isTRUE(r$tr$ref$finite_differs), sprintf("the last digit of 3 map values, 2 reference-set values and f0 changed: pass, 3 / 2 / 1 values differ, largest absolute %.2e, ratio %.2e (map)", r$map$max_abs, r$map$max_ratio))
# just above / just below the bound: |f| < 1 (bound 1e-12), |f| > 1 (bound |f| * 1e-12), and negative f
iL <- which(w$rec$map$mean < 1 & w$rec$map$mean > 0)[1L]; iG <- which(w$rec$map$mean > 1)[1L]; iN <- which(w$rec$map$mean < 0)[1L]
stopifnot(!is.na(iL), !is.na(iG), !is.na(iN)); fL <- w$rec$map$mean[iL]; fG <- w$rec$map$mean[iG]; fN <- w$rec$map$mean[iN]
for (cs in list(list("|f| < 1", iL, fL), list("|f| > 1", iG, fG), list("f < 0", iN, fN))) {
  den <- max(1, abs(cs[[3L]])); ff <- w$rec; ff$map$mean[cs[[2L]]] <- cs[[3L]] + 1.05 * 1e-12 * den; ok(!chk_all(ff, w$tr)$pass && chk_all(ff, w$tr)$map$max_ratio > 1e-12, sprintf("map, %s: a difference just above the bound (1.05 x) is not a pass", cs[[1L]]))
  ff <- w$rec; ff$map$mean[cs[[2L]]] <- cs[[3L]] + 0.95 * 1e-12 * den; ok(chk_all(ff, w$tr)$pass && chk_all(ff, w$tr)$map$max_ratio <= 1e-12, sprintf("map, %s: a difference just below the bound (0.95 x) passes", cs[[1L]]))
}
jL <- which(w$tr$ref_set$fitness < 1 & w$tr$ref_set$fitness > 0)[1L]; jG <- which(w$tr$ref_set$fitness > 1)[1L]
for (cs in list(list("|f| < 1", jL), list("|f| > 1", jG))) {
  v <- w$tr$ref_set$fitness[cs[[2L]]]; den <- max(1, abs(v)); tt <- w$tr; tt$ref_set$fitness[cs[[2L]]] <- v + 1.05e-12 * den; ok(!chk_all(w$rec, tt)$pass && "target:ref_set$fitness" %in% c(if (!chk_all(w$rec, tt)$tr$ref$ok) "target:ref_set$fitness"), sprintf("reference set, %s: just above the bound is not a pass", cs[[1L]]))
  tt <- w$tr; tt$ref_set$fitness[cs[[2L]]] <- v + 0.95e-12 * den; ok(chk_all(w$rec, tt)$pass, sprintf("reference set, %s: just below the bound passes", cs[[1L]]))
}
v0 <- w$tr$f0; den <- max(1, abs(v0)); tt <- w$tr; tt$f0 <- v0 + 1.05e-12 * den; ok(!chk_all(w$rec, tt)$pass && !chk_all(w$rec, tt)$tr$f0$ok, "f0 just above the bound is not a pass"); tt$f0 <- v0 + 0.95e-12 * den; ok(chk_all(w$rec, tt)$pass, "f0 just below the bound passes")
# karyotypes: swapped, missing, one more, the order changed
ff <- w$rec; ff$map$k[5L] <- KAR(70L); rr <- chk_all(ff, w$tr); ok(!rr$pass && !rr$map$ok && is.na(rr$map$max_abs), "map: a karyotype swapped for another is not a pass (no sizes are claimed)")
ff <- w$rec; ff$map <- ff$map[-5L, ]; rr <- chk_all(ff, w$tr); ok(!rr$pass && rr$map$n_new == n_map - 1L && rr$map$n_old == n_map, "map: a karyotype missing is not a pass; the numbers of karyotypes are n - 1 and n")
ff <- w$rec; ff$map <- rbind(ff$map, data.frame(k = KAR(75L), mean = 1.5, stringsAsFactors = FALSE)); rr <- chk_all(ff, w$tr); ok(!rr$pass && rr$map$n_new == n_map + 1L, "map: one karyotype more is not a pass")
ff <- w$rec; ff$map <- ff$map[rev(seq_len(n_map)), ]; rownames(ff$map) <- NULL; rr <- chk_all(ff, w$tr); ok(!rr$pass && !rr$map$ok && rr$map$why == "other karyotypes or another order", "map: the order changed (the same karyotypes) is not a pass")
tt <- w$tr; tt$ref_set$karyotype[3L] <- KAR(77L); rr <- chk_all(w$rec, tt); ok(!rr$pass && "target:ref_set$karyotype" %in% rr$tr$other, "reference set: a karyotype swapped is named `target:ref_set$karyotype`")
tt <- w$tr; tt$ref_set <- tt$ref_set[-4L, ]; rr <- chk_all(w$rec, tt); ok(!rr$pass && "target:ref_set$karyotype" %in% rr$tr$other && rr$tr$ref$n_new == nrow(w$tr$ref_set) - 1L, "reference set: a karyotype missing: not a pass, n - 1")
tt <- w$tr; tt$ref_set <- tt$ref_set[rev(seq_len(nrow(tt$ref_set))), ]; rownames(tt$ref_set) <- NULL; rr <- chk_all(w$rec, tt); ok(!rr$pass && "target:ref_set$karyotype" %in% rr$tr$other, "reference set: the order changed: not a pass")
tt <- w$tr; tt$ref_set$viable[2L] <- !tt$ref_set$viable[2L]; rr <- chk_all(w$rec, tt); ok(!rr$pass && identical(rr$tr$other, "target:ref_set$viable"), "reference set: `viable` changed: not a pass, named `target:ref_set$viable`")
# NA against a number; f0 as text against a number; text against the same text
tt <- w$tr; tt$ref_set$fitness[6L] <- NA_real_; rr <- chk_all(w$rec, tt); ok(!rr$pass && isTRUE(rr$tr$ref$finite_differs), "reference set: NA against a number: the finite pattern differs: not a pass")
ff <- w$rec; ff$map$mean[3L] <- NA_real_; rr <- chk_all(ff, w$tr); ok(!rr$pass && isTRUE(rr$map$finite_differs), "map: NA against a number: the finite pattern differs: not a pass")
ff <- w$rec; ff$map$mean[3L] <- Inf; rr <- chk_all(ff, w$tr); ok(!rr$pass && isTRUE(rr$map$finite_differs), "map: Inf against a number: the finite pattern differs: not a pass")
tt <- w$tr; tt$f0 <- "start mean fitness not positive"; rr <- chk_all(w$rec, tt); ok(!rr$pass && rr$tr$f0_kind == "text against number" && !rr$tr$f0$ok, "f0 as text against a number: not a pass")
tt <- w$tr; tt$f0 <- NA_real_; rr <- chk_all(w$rec, tt); ok(!rr$pass && isTRUE(rr$tr$f0$finite_differs), "f0 NA against a number: not a pass")
wt <- w; wt$tr$f0 <- "start mean fitness not positive"; tt <- wt$tr; rr <- chk_all(w$rec, tt, wt); ok(rr$pass && rr$tr$f0_kind == "text", "f0 the same text on both sides: identical(), a pass")
tt <- wt$tr; tt$f0 <- "no start cell on the reference set"; rr <- chk_all(w$rec, tt, wt); ok(!rr$pass && rr$tr$f0_kind == "text", "f0 another text: not a pass")
# another field: a draw, a day, a seed, q, a status; the names of the fields
tt <- w$tr; k1 <- names(tt$horizons)[1L]; tt$horizons[[k1]]$draw[1L] <- tt$horizons[[k1]]$draw[1L] + 1; rr <- chk_all(w$rec, tt); ok(!rr$pass && identical(rr$tr$other, "target:horizons"), "a draw of the target record changed: not a pass, the field is named `target:horizons`")
tt <- w$tr; tt$horizons[[k1]]$target_day <- tt$horizons[[k1]]$target_day + 1; rr <- chk_all(w$rec, tt); ok(!rr$pass && identical(rr$tr$other, "target:horizons"), "a day of the target record changed: not a pass")
tt <- w$tr; tt$support_seed_key <- paste0(tt$support_seed_key, "x"); rr <- chk_all(w$rec, tt); ok(!rr$pass && identical(rr$tr$other, "target:support_seed_key"), "a seed key of the target record changed: not a pass, named")
tt <- w$tr; tt$parent[1L] <- tt$parent[1L] + 1; rr <- chk_all(w$rec, tt); ok(!rr$pass && identical(rr$tr$other, "target:parent"), "the parent of the target record changed: not a pass")
tt <- w$tr; names(tt)[2L] <- "parent_x"; rr <- chk_all(w$rec, tt); ok(!rr$pass && identical(rr$tr$other, "target:names"), "the names of the target record changed: not a pass")
ff <- w$rec; ff$engine$abm_seeds[2L] <- 99L; rr <- chk_all(ff, w$tr); ok(!rr$pass && identical(rr$fields, "abm_seeds"), "a seed of the engine changed: not a pass, the field is named `abm_seeds`")
ff <- w$rec; ff$q[[1L]][1L] <- 0.5500001; rr <- chk_all(ff, w$tr); ok(!rr$pass && identical(rr$fields, "q"), "q changed in the 7th digit: not a pass, named `q`")
ff <- w$rec; ff$status[2L] <- "no positive population at 26 (every replicate extinct)"; rr <- chk_all(ff, w$tr); ok(!rr$pass && identical(rr$fields, "status"), "a status changed: not a pass, named")
ff <- w$rec; ff$start_share <- ff$start_share + 1e-15; rr <- chk_all(ff, w$tr); ok(!rr$pass && identical(rr$fields, "start_share"), "start_share is held to identical(), not to the bound: 1e-15 more is not a pass")
ff <- w$rec; ff$engine$build$build_id <- "other"; ff$x0[1L] <- ff$x0[1L] * (1 + 1e-15); rr <- chk_all(ff, w$tr); ok(!rr$pass && setequal(rr$fields, c("build_id", "x0")), "two forecast fields changed: both are named")
# types of the map: integer against double; another column name
ff <- w$rec; ff$map$mean <- as.integer(round(ff$map$mean)); rr <- chk_all(ff, w$tr); ok(!rr$pass && grepl("other column names or types", rr$map$why), "map: `mean` stored as integer against double: not a pass (the same types)")
ff <- w$rec; names(ff$map)[2L] <- "fit"; rr <- chk_all(ff, w$tr); ok(!rr$pass, "map: another column name: not a pass")
ff <- w$rec; ff$map$k <- factor(ff$map$k); rr <- chk_all(ff, w$tr); ok(!rr$pass, "map: `k` as a factor against text: not a pass")
tt <- w$tr; tt$ref_set$fitness <- as.integer(round(tt$ref_set$fitness)); rr <- chk_all(w$rec, tt); ok(!rr$pass && !rr$tr$ref$ok, "reference set: `fitness` stored as integer against double: not a pass")
ff <- w$rec; ff$map <- NULL; rr <- chk_all(ff, w$tr); ok(!rr$pass, "a map on one side only: not a pass"); wn <- w; wn$rec$map <- NULL; ok(chk_all(wn$rec, w$tr, wn)$pass, "no map on either side: the map is identical (NULL), a pass")
tt <- w$tr; tt$ref_set$extra <- 1; rr <- chk_all(w$rec, tt); ok(!rr$pass && "target:ref_set$names" %in% rr$tr$other, "reference set: another column: not a pass")
tt <- w$tr; rownames(tt$ref_set) <- paste0("r", seq_len(nrow(tt$ref_set))); rr <- chk_all(w$rec, tt); ok(!rr$pass && "target:ref_set (structure)" %in% rr$tr$other, "reference set: other row names (an attribute): not a pass, named `target:ref_set (structure)`")
# L2D_C.F5r2_fix (S1): the whole maps: names, order and types are compared before the cut; the audited file passed these
OLD <- new.env(parent = globalenv()); sys.source(file.path(study, "results_local", "l2d_cpl_dev", "ver4_before_audit", "kn_l2d_cpl_fc_score_Ver4.R"), OLD)
for (cs in list(list("an extra column", function(m) { m$extra <- 1; m }), list("the columns in another order", function(m) m[, c("mean", "k")]), list("a further column of another type", function(m) { m$in_domain <- TRUE; m })))
  { ff <- w$rec; ff$map <- cs[[2L]](ff$map); rr <- chk_all(ff, w$tr); ok(!rr$pass && grepl("whole maps", rr$map$why), sprintf("S1, map with %s: refused now (`other column names or types (the whole maps)`)", cs[[1L]]))
    ok(isTRUE(OLD$kl2f_r2s_map(ff$map, w$rec$map)$ok), "S1, the same map on the AUDITED file: passes (the finding)") }
ff <- w$rec; ff$map$in_domain <- TRUE; wo <- w; wo$rec$map$in_domain <- TRUE; ok(chk_all(ff, w$tr, wo)$pass, "S1, the same extra column on both sides: passes")
# no value is written: the detail columns hold counts, differences and names only
ok(length(dcols) == 22L && !any(grepl("^(map|ref|f0)(_mean|_fitness|_value)?$", dcols)), "the detail table has the 22 columns of counts, differences, flags, names, the bound and the ruling's sha256 (no column named for a fitness or forecast value)")
}

# ============================================================ 3 =====================================================================================================
if (3L %in% sections) {
cat("\n== 3. the reading end to end (fresh processes, a made-up mirror) ==\n")
ms <- file.path(SCR, "ms"); unlink(ms, recursive = TRUE); dir.create(ms, recursive = TRUE); L <- "l2d_cpl_20261221"
for (d in c("R", "hpc", "hpc/qos_xlarge_v2", "scripts", "isolation", "design/tables", "log", "landscape/code", file.path("results_hpc/l2d", L, "tables"), "lib_l2d_cpl_code/sim/landscape", "lib_l2d_cpl_rvsim/rvsim", "lib_alfak_dev_f93b2d2/alfakR/R", "run2")) dir.create(file.path(ms, d), recursive = TRUE, showWarnings = FALSE)
invisible(file.copy(list.files(file.path(study, "R"), pattern = "\\.(R|patch|cpp)$", full.names = TRUE), file.path(ms, "R")))
invisible(file.copy(list.files(file.path(study, "hpc"), pattern = "\\.(sh|txt)$", full.names = TRUE), file.path(ms, "hpc"))); invisible(file.copy(file.path(study, "hpc", "qos_xlarge_v2", "sbatch"), file.path(ms, "hpc", "qos_xlarge_v2")))
invisible(file.copy(list.files(file.path(study, "scripts"), full.names = TRUE), file.path(ms, "scripts"))); invisible(file.copy(file.path(study, "isolation", "SEALED.tsv"), file.path(ms, "isolation")))
mk_design <- function(f, idcol, dev, sealed) writeLines(c(paste0(idcol, "\tsplit"), paste0(dev, "\tdevelopment"), paste0(sealed, "\tsealed")), file.path(ms, "design", "tables", f))
mk_design("populations.tsv", "population_id", "syn_pop_dev", "syn_pop_sealed"); writeLines(c("dataset_id\tsplit", paste0(DS, "\tdevelopment"), "syn_ds_sealed\tsealed"), file.path(ms, "design", "tables", "datasets.tsv"))
mk_design("datasets_bias.tsv", "bias_dataset_id", "syn_bias_dev", "syn_bias_sealed"); mk_design("landscapes.tsv", "landscape_id", "syn_ls_dev", "syn_ls_sealed")
invisible(file.copy(file.path(study, "design", "tables", "observation_designs.tsv"), file.path(ms, "design", "tables"))); invisible(file.copy(file.path(study, "design", "D2d_COUPLING_FC_r4.md"), file.path(ms, "design")))
invisible(file.copy(file.path(study, "log", "ruling_l2d_cpl_fc_R2.txt"), file.path(ms, "log")))
for (f in c("BUILD.tsv", "sim/sim_api.R", "sim/landscape/kn_landscape.R", "sim/landscape/landscape.R")) writeLines(paste("dummy", f), file.path(ms, "lib_l2d_cpl_code", f)); writeLines("dummy", file.path(ms, "lib_l2d_cpl_rvsim", "rvsim", "sources.tsv"))
writeLines("d", file.path(ms, "lib_alfak_dev_f93b2d2", "alfakR", "DESCRIPTION")); writeLines("r", file.path(ms, "lib_alfak_dev_f93b2d2", "alfakR", "R", "alfakR.rdb"))
root <- file.path(ms, "results_hpc", "l2d", L); tabs <- file.path(root, "tables"); run2 <- file.path(ms, "run2")
for (k in c("landscapes", "populations", "datasets", "manifest")) writeLines(c("a\tb", "1\t2"), file.path(tabs, paste0("l2d_cpl_", k, ".tsv")))
for (k in c("ref_first", "ref_main", "fc_first", "fc_main", "fc_first_u4", "fc_main_u4", "probe", "units")) writeLines(c("task\tx\tsplit", "1\ta\tdevelopment"), file.path(tabs, paste0("tasks_l2d_cpl_fc_", k, ".tsv")))
# the check table: 16 rows of the 8 data sets (T rows and K0 rows); the reading takes the T rows
ck <- rbind(data.frame(task = 1:8, method = "ref_true_landscape", rate_id = "lit2", dataset_id = DS, arm = "oracle", split = "development", stringsAsFactors = FALSE),
            data.frame(task = 9:16, method = "karst", rate_id = "lit2", dataset_id = DS, arm = "default", split = "development", stringsAsFactors = FALSE))
ck_f <- file.path(tabs, "tasks_l2d_cpl_fc_check.tsv"); utils::write.table(ck, ck_f, sep = "\t", quote = FALSE, row.names = FALSE)
OUTD <- file.path(ms, "outs"); dir.create(OUTD, showWarnings = FALSE); ck7_f <- file.path(OUTD, "tasks_l2d_cpl_fc_check7.tsv"); utils::write.table(ck[ck$task != 8L, ], ck7_f, sep = "\t", quote = FALSE, row.names = FALSE)
# the first protocol file: from the Ver3 list, as the `protocol` job of step C.F4_fix2 made it; the Ver4 list is applied by hpc/l2d_cpl_fc_protocol_Ver4.sh
proto_from_list <- function(listfile, out_file) {
  x <- readLines(file.path(ms, "hpc", listfile), warn = FALSE); x <- trimws(sub("\\s*#.*$", "", x)); x <- x[nzchar(x)]; opt <- startsWith(x, "?"); p <- gsub("@LABEL@", L, sub("^\\?", "", x), fixed = TRUE)
  p <- p[!opt | file.exists(file.path(ms, p))]; writeLines(sprintf("%s  %s", vapply(file.path(ms, p), function(z) digest::digest(file = z, algo = "sha256"), ""), p), out_file); length(p)
}
pf <- file.path(root, "protocol_fc_sha256.txt"); n_first <- proto_from_list("l2d_cpl_fc_protocol_list_Ver3.txt", pf); first_sha <- digest::digest(file = pf, algo = "sha256"); file.copy(pf, file.path(SCR, "protocol_first_copy.txt"))
bash <- if (file.exists("/opt/homebrew/bin/bash")) "/opt/homebrew/bin/bash" else "bash"
run_sh <- function(args, env = character()) { o <- suppressWarnings(system2(bash, args, stdout = TRUE, stderr = TRUE, env = env)); list(out = paste(o, collapse = "\n"), status = as.integer(attr(o, "status") %||% 0L)) }
base_env <- c(paste0("KN_RUN2_OUT=", run2), paste0("KN_EXTRA_ALLOWED=", file.path(ms, "lib_alfak_dev_f93b2d2")))
fresh <- function(args, env = character(), script = "kn_l2d_cpl_fc_score_Ver4.R") { o <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(file.path(ms, "R", script)), vapply(args, shQuote, "")), stdout = TRUE, stderr = TRUE, env = c(base_env, env))); list(out = paste(o, collapse = "\n"), status = as.integer(attr(o, "status") %||% 0L)) }
rd <- function(f) utils::read.delim(f, stringsAsFactors = FALSE, colClasses = "character")
# ---- the writers of the two sides
write_side <- function(rootdir, wd, rec, tr, node, skip_rec = FALSE, skip_tr = FALSE) {
  tid <- kn_run2_fc_id(wd$d, "ref_true_landscape", "both", "none")
  f <- kn_run2_out_file(rootdir, list(kind = "forecast", method = "ref_true_landscape", rate_id = "lit2", row_id = tid))
  if (!skip_rec) { dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); kn_run2_atomic_rds(rec, f)
    kn_run2_write_tsv(data.frame(item = c("status", "result_sha256", "node", "cmp:input_sha256:dataset"), value = c("ok", digest::digest(file = f, algo = "sha256"), node, "PARENT"), stringsAsFactors = FALSE), paste0(f, ".run.tsv")) }
  tf <- kl2f_target_file(rootdir, "lit2", wd$d); if (!skip_tr) { dir.create(dirname(tf), recursive = TRUE, showWarnings = FALSE); kn_run2_atomic_rds(tr, tf) }
  invisible(f)
}
# mods: named list data set -> function(rec, tr) returning list(rec, tr [, old_rec, old_tr, skip_rec, skip_tr]); the stored side is the world itself unless old_rec / old_tr are given
make_run <- function(mods, outname) {
  unlink(file.path(root, "fc_check"), recursive = TRUE); unlink(run2, recursive = TRUE); dir.create(run2)
  for (d in DS) { w <- WORLDS[[d]]; m <- if (!is.null(mods[[d]])) mods[[d]](w$rec, w$tr) else list(rec = w$rec, tr = w$tr)
    write_side(run2, w, m$old_rec %||% w$rec, m$old_tr %||% w$tr, "mirrorA"); write_side(file.path(root, "fc_check"), w, m$rec, m$tr, "nodeX", isTRUE(m$skip_rec), isTRUE(m$skip_tr)) }
  out <- file.path(OUTD, outname); unlink(out, recursive = TRUE); dir.create(out); out
}
reading <- function(out, extra = character(), tasks = ck_f) fresh(c("--checks", "--l2d-root", root, "--tasks", tasks, "--tag", "r2size", "--out", out, extra))
# ---- the protocol file made again, then refused a second time
ph <- run_sh(c(file.path(ms, "hpc", "l2d_cpl_fc_protocol_Ver4.sh"), "--l2d-root", file.path("results_hpc/l2d", L), "--list", "hpc/l2d_cpl_fc_protocol_list_Ver4.txt"), paste0("KN_L2D_PROTOCOL_TEST_FIRST_SHA=", first_sha))
n_new <- length(readLines(pf))
ok(ph$status == 0L && file.exists(file.path(root, "protocol_fc_sha256_first.txt")) && identical(digest::digest(file = file.path(root, "protocol_fc_sha256_first.txt"), algo = "sha256"), first_sha) && grepl("sha256 of the new protocol file: [0-9a-f]{64}", ph$out) && n_new == n_first + 6L,
   sprintf("the protocol file is made again by hpc/l2d_cpl_fc_protocol_Ver4.sh: the first version (%d lines) is kept byte for byte as protocol_fc_sha256_first.txt, the new file holds %d lines (%d more: the ruling file and the five new files)", n_first, n_new, n_new - n_first))
ok(all(readLines(file.path(root, "protocol_fc_sha256_first.txt")) %in% readLines(pf)) && all(c("log/ruling_l2d_cpl_fc_R2.txt", "R/kn_l2d_cpl_fc_score_Ver4.R", "hpc/l2d_cpl_fc_job_Ver4.sh", "hpc/l2d_cpl_fc_job_submit_Ver4.sh", "hpc/l2d_cpl_fc_protocol_Ver4.sh", "hpc/l2d_cpl_fc_protocol_list_Ver4.txt") %in% sub("^[0-9a-f]+  ", "", readLines(pf))),
   "every line of the first protocol file is in the new one unchanged, and the new one lists the ruling file, the score script, the two job scripts, the protocol script and the Ver4 list")
ph2 <- run_sh(c(file.path(ms, "hpc", "l2d_cpl_fc_protocol_Ver4.sh"), "--l2d-root", file.path("results_hpc/l2d", L), "--list", "hpc/l2d_cpl_fc_protocol_list_Ver4.txt"), paste0("KN_L2D_PROTOCOL_TEST_FIRST_SHA=", first_sha))
ok(ph2$status == 1L && grepl("the protocol file was made again already; nothing to do", ph2$out), "the protocol script run again is refused (the first version is already kept); nothing is overwritten")
# ---- the Ver3 scripts' own protocol check on the NEW protocol file: every mode of the Ver3 libraries still passes
for (md in c("score", "units", "refcheck", "make_tasks")) { n <- tryCatch(kl2f_protocol_check(root, ms, md), error = function(e) conditionMessage(e)); ok(is.numeric(n) && n > 0, sprintf("the Ver3 protocol check (mode %s) passes on the new protocol file: %s", md, if (is.numeric(n)) sprintf("%d files compared", n) else n)) }
ok(is.numeric(tryCatch(kl2f_r2s_protocol(root, ms), error = function(e) conditionMessage(e))), "the Ver4 list check passes on the new protocol file")
# the first protocol file lacks the Ver4 names: refused by the Ver4 check, accepted by the Ver3 check
ppf <- file.path(SCR, "protocol_new_copy.txt"); file.copy(pf, ppf, overwrite = TRUE); file.copy(file.path(root, "protocol_fc_sha256_first.txt"), pf, overwrite = TRUE)
ok(is.numeric(tryCatch(kl2f_protocol_check(root, ms, "score"), error = function(e) conditionMessage(e))) && grepl("lacks 6 name\\(s\\) of hpc/l2d_cpl_fc_protocol_list_Ver4.txt", tryCatch(kl2f_r2s_protocol(root, ms), error = function(e) conditionMessage(e))),
   "with the FIRST protocol file: the Ver3 check passes (a Ver3 job and the arrays still run), the Ver4 list check refuses it: it lacks 6 names")
o0 <- make_run(list(), "out_first_protocol"); r <- reading(o0)
ok(r$status == 1L && grepl("lacks 6 name", r$out) && !file.exists(file.path(o0, "l2d_cpl_fc_checks_r2size.tsv")), "the Ver4 reading with the FIRST protocol file: refused, exit 1, nothing written")
file.copy(ppf, pf, overwrite = TRUE)

# ======= run A: eight data sets, every one a pass ==========================================================================================================================
iL <- function(rec) which(rec$map$mean < 1 & rec$map$mean > 0)[1L]; iG <- function(rec) which(rec$map$mean > 1)[1L]; jG <- function(tr) which(tr$ref_set$fitness > 1)[1L]; iN <- function(rec) which(rec$map$mean < 0)[1L]
eps <- .Machine$double.eps
modsA <- list(
  syn_ds_dev02 = function(rec, tr) { rec$map$mean[c(2L, 9L, 40L)] <- rec$map$mean[c(2L, 9L, 40L)] * (1 + 3 * eps); tr$ref_set$fitness[c(5L, 6L)] <- tr$ref_set$fitness[c(5L, 6L)] + c(2e-16, -5e-16); tr$f0 <- tr$f0 * (1 - 2 * eps); list(rec = rec, tr = tr) },
  syn_ds_dev03 = function(rec, tr) { i <- iL(rec); rec$map$mean[i] <- rec$map$mean[i] + 0.95e-12; list(rec = rec, tr = tr) },
  syn_ds_dev04 = function(rec, tr) { j <- jG(tr); tr$ref_set$fitness[j] <- tr$ref_set$fitness[j] + 0.95e-12 * abs(tr$ref_set$fitness[j]); list(rec = rec, tr = tr) },
  syn_ds_dev05 = function(rec, tr) { i <- iN(rec); rec$map$mean[i] <- rec$map$mean[i] - 0.9e-12; tr$f0 <- tr$f0 + 0.9e-12 * max(1, abs(tr$f0)); list(rec = rec, tr = tr) },
  syn_ds_dev06 = function(rec, tr) { tr$f0 <- "start mean fitness not positive"; list(rec = rec, tr = tr, old_tr = tr) },
  syn_ds_dev07 = function(rec, tr) { rec$map <- NULL; rec$status[] <- "map empty or not finite"; list(rec = rec, tr = tr, old_rec = rec) })
oA <- make_run(modsA, "out_A"); rA <- reading(oA)
tA <- rd(file.path(oA, "l2d_cpl_fc_checks_r2size.tsv")); dA <- rd(file.path(oA, "l2d_cpl_fc_checks_r2size_detail.tsv"))
ok(rA$status == 0L && nrow(tA) == 8L && all(tA$pass == "TRUE") && all(tA$item == "R2") && setequal(tA$dataset_id, DS) && identical(names(tA), c("item", "dataset_id", "arm", "pass", "verdict", "differ", "node_new", "node_old", "kind_new", "kind_old", "task")),
   "run A (8 data sets, all within the bound): exit 0; the table holds 8 R2 rows, all passed, in the columns of the other readings")
ok(identical(names(dA), dcols) && nrow(dA) == 8L && all(dA$pass == "TRUE"), "run A: the detail table has the 22 columns and 8 rows")
ok(length(grep("^R2 by size syn_ds_dev0[1-8]: PASS", strsplit(rA$out, "\n")[[1L]])) == 8L && grepl("R2 by size: 8 data set\\(s\\), 8 pass \\(bound 1e-12", rA$out), "run A: one line per data set is printed (8 PASS lines) and the summary line with the bound")
num <- function(x) suppressWarnings(as.numeric(x)); g <- function(d) dA[dA$dataset_id == d, ]
w2 <- WORLDS[["syn_ds_dev02"]]; om <- w2$rec$map$mean[c(2L, 9L, 40L)]; nm_ <- om * (1 + 3 * eps); orf <- w2$tr$ref_set$fitness[c(5L, 6L)]; nrf <- orf + c(2e-16, -5e-16)
ok(g("syn_ds_dev01")$map_n_differ == "0" && g("syn_ds_dev01")$ref_n_differ == "0" && g("syn_ds_dev01")$f0_n_differ == "0" && num(g("syn_ds_dev01")$map_max_abs) == 0, "run A, identical records: no value differs, the largest difference is 0")
ok(g("syn_ds_dev02")$map_n_differ == "3" && g("syn_ds_dev02")$ref_n_differ == "2" && g("syn_ds_dev02")$f0_n_differ == "1" && isTRUE(all.equal(num(g("syn_ds_dev02")$map_max_abs), max(abs(nm_ - om)), tolerance = 1e-6)) &&
   isTRUE(all.equal(num(g("syn_ds_dev02")$ref_max_abs), max(abs(nrf - orf)), tolerance = 1e-6)) && num(g("syn_ds_dev02")$map_max_ratio) < 1e-12 && g("syn_ds_dev02")$map_finite_pattern_differs == "FALSE" && g("syn_ds_dev02")$other_fields == "",
   "run A, the last digit of 3 map values, 2 reference-set values and f0 changed: pass; 3 / 2 / 1 differ; the largest absolute and ratio are the right ones; no other field differs")
ok(num(g("syn_ds_dev03")$map_max_ratio) > 0.9e-12 && num(g("syn_ds_dev03")$map_max_ratio) <= 1e-12 && num(g("syn_ds_dev04")$ref_max_ratio) > 0.9e-12 && num(g("syn_ds_dev04")$ref_max_ratio) <= 1e-12 && num(g("syn_ds_dev05")$f0_max_ratio) > 0.8e-12 && num(g("syn_ds_dev05")$f0_max_ratio) <= 1e-12,
   "run A, just below the bound at |f| < 1 (map), at |f| > 1 (reference set), f0 and a negative map value: pass, ratios between 0.8e-12 and 1e-12")
ok(g("syn_ds_dev06")$f0_kind == "text" && g("syn_ds_dev06")$pass == "TRUE" && g("syn_ds_dev07")$n_map_new == "0" && g("syn_ds_dev07")$n_map_old == "0" && g("syn_ds_dev07")$pass == "TRUE", "run A, f0 the same text on both sides and no map on either side: pass (identical())")
ok(all(c("map_max_abs", "ref_max_abs", "f0_max_ratio") %in% names(dA)) && !any(grepl("mean|fitness_value", names(dA))), "run A: the detail table holds sizes of differences, not values")
# no fitness value and no forecast value in any output: every value of the made-up worlds (7 significant digits) is searched for in the tables and in the printed text
vals <- unlist(lapply(WORLDS, function(w) c(w$rec$map$mean, w$tr$ref_set$fitness, w$tr$f0, w$rec$start_share, unlist(w$rec$q), w$rec$x0))); vals <- vals[is.finite(vals) & abs(vals) > 1e-3 & !(round(vals, 3) == vals)]
toks <- unique(c(sprintf("%.7g", vals), format(vals, digits = 7)))
txt <- c(rA$out, readLines(file.path(oA, "l2d_cpl_fc_checks_r2size.tsv")), readLines(file.path(oA, "l2d_cpl_fc_checks_r2size_detail.tsv")), readLines(file.path(oA, "l2d_cpl_fc_checks_r2size_summary.tsv")))
alltok <- unlist(strsplit(txt, "[ \t,;|()=:]+"))
ok(length(toks) > 200L && !any(toks %in% alltok), sprintf("run A: none of %d values (7 digits) of the made-up fitness, f0, map, q and x0 appears in the printed lines or in the three tables", length(toks)))
# a second reading in the same folder is refused
r <- reading(oA); ok(r$status == 1L && grepl("exists \\(a reading is never overwritten\\)", r$out), "run A again in the same folder: refused, a reading is never overwritten")

# ======= run B: eight different stops ======================================================================================================================================
modsB <- list(
  syn_ds_dev01 = function(rec, tr) { i <- iL(rec); rec$map$mean[i] <- rec$map$mean[i] + 1.05e-12; list(rec = rec, tr = tr) },
  syn_ds_dev02 = function(rec, tr) { j <- jG(tr); tr$ref_set$fitness[j] <- tr$ref_set$fitness[j] + 1.05e-12 * abs(tr$ref_set$fitness[j]); list(rec = rec, tr = tr) },
  syn_ds_dev03 = function(rec, tr) { tr$f0 <- tr$f0 + 1.05e-12 * max(1, abs(tr$f0)); list(rec = rec, tr = tr) },
  syn_ds_dev04 = function(rec, tr) { rec$map$k[5L] <- KAR(70L); list(rec = rec, tr = tr) },
  syn_ds_dev05 = function(rec, tr) { tr$ref_set$viable[2L] <- !tr$ref_set$viable[2L]; list(rec = rec, tr = tr) },
  syn_ds_dev06 = function(rec, tr) { tr$ref_set$fitness[6L] <- NA_real_; list(rec = rec, tr = tr) },
  syn_ds_dev07 = function(rec, tr) { tr$f0 <- "start mean fitness not positive"; list(rec = rec, tr = tr) },
  syn_ds_dev08 = function(rec, tr) { rec$map <- rec$map[rev(seq_len(nrow(rec$map))), ]; rownames(rec$map) <- NULL; list(rec = rec, tr = tr) })
oB <- make_run(modsB, "out_B"); rB <- reading(oB); tB <- rd(file.path(oB, "l2d_cpl_fc_checks_r2size.tsv")); dB <- rd(file.path(oB, "l2d_cpl_fc_checks_r2size_detail.tsv"))
has <- function(tb, d, what) grepl(what, tb$differ[tb$dataset_id == d], fixed = TRUE)
ok(rB$status == 1L && nrow(tB) == 8L && all(tB$pass == "FALSE") && grepl("STOP S-CF: 8 data set\\(s\\) of R2 not passed \\(by size\\)", rB$out) && length(grep("^R2 by size syn_ds_dev0[1-8]: FAIL", strsplit(rB$out, "\n")[[1L]])) == 8L, "run B: exit 1 with the tables written; 8 FAIL lines, one per data set; the STOP line names the 8")
ok(has(tB, "syn_ds_dev01", "map") && has(tB, "syn_ds_dev02", "target:ref_set$fitness") && has(tB, "syn_ds_dev03", "target:f0") && has(tB, "syn_ds_dev04", "map") && has(tB, "syn_ds_dev05", "target:ref_set$viable") && has(tB, "syn_ds_dev06", "target:ref_set$fitness") && has(tB, "syn_ds_dev07", "target:f0") && has(tB, "syn_ds_dev08", "map"),
   "run B: each stop names its field: above the bound at |f| < 1 (map), above the bound at |f| > 1 (reference set), f0 above the bound, a karyotype swapped (map), viable changed, NA against a number, f0 as text against a number, the order changed (map)")
ok(dB$ref_fitness_finite_pattern_differs[dB$dataset_id == "syn_ds_dev06"] == "TRUE" && dB$f0_kind[dB$dataset_id == "syn_ds_dev07"] == "text against number" && dB$other_fields[dB$dataset_id == "syn_ds_dev05"] == "target:ref_set$viable" && num(dB$map_max_ratio[dB$dataset_id == "syn_ds_dev01"]) > 1e-12 && num(dB$ref_max_ratio[dB$dataset_id == "syn_ds_dev02"]) > 1e-12 && num(dB$f0_max_ratio[dB$dataset_id == "syn_ds_dev03"]) > 1e-12,
   "run B, detail: the finite pattern is flagged where NA stands against a number, f0 kind `text against number`, `other_fields` names viable, and the three ratios above the bound are above it")
ok(all(startsWith(tB$verdict, "STOP: R2 by size: ")), "run B: every verdict starts `STOP: R2 by size:`")

# ======= run C: more stops, and records that are missing =======================================================================================================================
modsC <- list(
  syn_ds_dev01 = function(rec, tr) { rec$map <- rec$map[-5L, ]; list(rec = rec, tr = tr) },
  syn_ds_dev02 = function(rec, tr) { rec$map <- rbind(rec$map, data.frame(k = KAR(75L), mean = 1.5, stringsAsFactors = FALSE)); list(rec = rec, tr = tr) },
  syn_ds_dev03 = function(rec, tr) { k1 <- names(tr$horizons)[1L]; tr$horizons[[k1]]$draw[1L] <- tr$horizons[[k1]]$draw[1L] + 1; list(rec = rec, tr = tr) },
  syn_ds_dev04 = function(rec, tr) { k1 <- names(tr$horizons)[1L]; tr$horizons[[k1]]$target_day <- tr$horizons[[k1]]$target_day + 1; list(rec = rec, tr = tr) },
  syn_ds_dev05 = function(rec, tr) { rec$engine$abm_seeds[2L] <- 99L; list(rec = rec, tr = tr) },
  syn_ds_dev06 = function(rec, tr) { rec$q[[1L]][1L] <- 0.5500001; list(rec = rec, tr = tr) },
  syn_ds_dev07 = function(rec, tr) list(rec = rec, tr = tr, skip_rec = TRUE),
  syn_ds_dev08 = function(rec, tr) list(rec = rec, tr = tr, skip_tr = TRUE))
oC <- make_run(modsC, "out_C"); rC <- reading(oC); tC <- rd(file.path(oC, "l2d_cpl_fc_checks_r2size.tsv")); dC <- rd(file.path(oC, "l2d_cpl_fc_checks_r2size_detail.tsv"))
ok(rC$status == 1L && all(tC$pass == "FALSE") && nrow(tC) == 8L, "run C: exit 1, 8 rows not passed")
ok(has(tC, "syn_ds_dev01", "map") && has(tC, "syn_ds_dev02", "map") && has(tC, "syn_ds_dev03", "target:horizons") && has(tC, "syn_ds_dev04", "target:horizons") && has(tC, "syn_ds_dev05", "abm_seeds") && has(tC, "syn_ds_dev06", "q"), "run C: a karyotype missing, one more, a draw, a day, a seed and q: each is a stop and is named")
ok(dC$n_map_new[dC$dataset_id == "syn_ds_dev01"] == as.character(nrow(WORLDS[[1L]]$rec$map) - 1L) && dC$n_map_old[dC$dataset_id == "syn_ds_dev01"] == as.character(nrow(WORLDS[[1L]]$rec$map)) && dC$n_map_new[dC$dataset_id == "syn_ds_dev02"] == as.character(nrow(WORLDS[[2L]]$rec$map) + 1L), "run C, detail: the numbers of karyotypes in the map (new, old) are n - 1 / n and n + 1 / n")
ok(has(tC, "syn_ds_dev07", "record") && has(tC, "syn_ds_dev08", "record") && grepl("a forecast record is missing or not completed", tC$verdict[tC$dataset_id == "syn_ds_dev07"]) && grepl("a target record is missing", tC$verdict[tC$dataset_id == "syn_ds_dev08"]) &&
   dC$other_fields[dC$dataset_id == "syn_ds_dev07"] == "record", "run C: a missing forecast record and a missing target record are stops and say which")

# ======= run E (L2D_C.F5r2_fix, S1): a stored map with another column set is refused end to end ===============================================================================
modsE <- list(syn_ds_dev03 = function(rec, tr) { rec$map$in_domain <- TRUE; list(rec = rec, tr = tr) }, syn_ds_dev05 = function(rec, tr) { rec$map <- rec$map[, c("mean", "k")]; list(rec = rec, tr = tr) })
oE <- make_run(modsE, "out_E"); rE <- reading(oE); tE <- rd(file.path(oE, "l2d_cpl_fc_checks_r2size.tsv"))
ok(rE$status == 1L && identical(tE$dataset_id[tE$pass == "FALSE"], c("syn_ds_dev03", "syn_ds_dev05")) && sum(tE$pass == "TRUE") == 6L && all(grepl("map", tE$differ[tE$pass == "FALSE"])), "run E: a map with an extra column, and a map with its columns in another order, are stops that name `map`; the other 6 data sets pass")

# ======= refusals: nothing is written ==========================================================================================================================================
oD <- make_run(modsA, "out_D1"); r <- reading(oD, tasks = ck7_f)
ok(r$status == 1L && grepl("holds 7 T row\\(s\\) of 7 data set\\(s\\); 8 data sets are asked", r$out) && length(list.files(oD)) == 0L, "7 of 8 data sets: refused (exit 1), nothing written")
oD <- file.path(OUTD, "out_D2"); dir.create(oD, showWarnings = FALSE); r <- reading(oD, c("--node-kinds", file.path(SCR, "none.tsv")))
ok(r$status == 1L && grepl("takes no --node-kinds", r$out) && length(list.files(oD)) == 0L, "--node-kinds given: refused, nothing written")
rul <- file.path(ms, "log", "ruling_l2d_cpl_fc_R2.txt"); rul0 <- readLines(rul); writeLines(c(rul0, "changed"), rul)
oD <- file.path(OUTD, "out_D3"); dir.create(oD, showWarnings = FALSE); r <- reading(oD)
ok(r$status == 1L && length(list.files(oD)) == 0L && grepl("ruling|differs from", r$out), "the ruling file changed (a line added): the reading is refused, exit 1, nothing written")
ok(grepl("has sha256 .*not 4feb5778294b3b7c275122c2f16ac450afc75f8b4880c2510921d454b77f4993", tryCatch(kl2f_r2s_ruling(ms), error = function(e) conditionMessage(e))), "kl2f_r2s_ruling names the file, its sha256 and the one it must have when the file is another")
file.remove(rul); r <- reading(oD)
ok(r$status == 1L && length(list.files(oD)) == 0L, "the ruling file missing: the reading is refused, exit 1, nothing written"); ok(grepl("ruling file .*is missing", tryCatch(kl2f_r2s_ruling(ms), error = function(e) conditionMessage(e))), "kl2f_r2s_ruling says that the file is missing")
writeLines(rul0, rul); stopifnot(identical(sha_of(rul), KR2S$ruling_sha256))
ok(is.numeric(tryCatch(kl2f_protocol_check(root, ms, "score"), error = function(e) conditionMessage(e))), "the ruling file restored: the protocol check passes again")
# what the first-reading code (--checks without a tag) still does: the tag refusal of kl2f_sc_checks is the old one
r <- fresh(c("--checks", "--l2d-root", root, "--tasks", ck_f, "--tag", "other", "--out", file.path(OUTD, "out_D4")))
ok(r$status == 1L && grepl("--tag is kinds or r2rerun", r$out), "another tag is refused by the old code path, as before")
cat(sprintf("\n(part 3 done in %.0f s)\n", as.numeric(difftime(Sys.time(), t_start, units = "secs"))))
}

# ============================================================ 4 =====================================================================================================
if (4L %in% sections) {
cat("\n== 4. --tables: the state of the checks, with and without the new table ==\n")
if (!exists("oA")) stop("section 4 needs the files of section 3 (run both)", call. = FALSE)
cd <- file.path(SCR, "state"); unlink(cd, recursive = TRUE); dir.create(cd)
first_rows <- rbind(data.frame(item = "R1", dataset_id = rep(DS, 2L), arm = c(rep("oracle", 8L), rep("default", 8L)), stringsAsFactors = FALSE), data.frame(item = "S", dataset_id = rep(DS, 3L), arm = "both", stringsAsFactors = FALSE),
                    data.frame(item = "R2", dataset_id = DS, arm = "both", stringsAsFactors = FALSE))
first_rows$pass <- first_rows$item != "R2"; first_rows$verdict <- ifelse(first_rows$pass, "identical", "STOP: the same kind of node and a difference"); first_rows$differ <- ""; first_rows$node_new <- "a"; first_rows$node_old <- "b"; first_rows$kind_new <- NA; first_rows$kind_old <- NA; first_rows$task <- NA_integer_
utils::write.table(first_rows, file.path(cd, "l2d_cpl_fc_checks.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
st <- function(study_dir = ms) kl2f_checks_state(cd, NULL, "B", NULL, cd, cd, study_dir)
has_miss <- function(s, pat) any(grepl(pat, s$missing))
s0 <- st()
ok(has_miss(s0, "R2 judged by size: .* is missing") && !has_miss(s0, "^R1") && !has_miss(s0, "^S:"), "without the new table: R2 is not complete, whatever the first reading says (its R2 rows are all STOP here and R1 and S pass); the line says the reading by size is missing")
file.copy(file.path(oA, "l2d_cpl_fc_checks_r2size.tsv"), cd); s1 <- st()
ok(has_miss(s1, "r2size_detail.tsv is missing|or l2d_cpl_fc_checks_r2size_detail.tsv"), "the r2size table without its detail file: not complete")
file.copy(file.path(oA, "l2d_cpl_fc_checks_r2size_detail.tsv"), cd); s2 <- st()
ok(!has_miss(s2, "^R2") && any(grepl("^R2 judged by size \\(ruling of 2026-12-21\\): 8 data set\\(s\\) asked 8, 8 passed", s2$lines)) && any(grepl("^R2 was judged by the size of the difference, not by identical\\(\\) \\(Tao, 2026-12-21; log/ruling_l2d_cpl_fc_R2.txt\\): largest .* map .*, reference set .*, f0 .* \\(bound 1e-12\\)", s2$lines)),
   "with the new table and its detail: R2 is complete (8 asked, 8 passed) although the first reading's R2 rows are STOP; the state says that R2 was judged by size and gives the largest differences")
x <- rd(file.path(cd, "l2d_cpl_fc_checks_r2size.tsv")); d7 <- rd(file.path(cd, "l2d_cpl_fc_checks_r2size_detail.tsv"))
utils::write.table(x[-8L, ], file.path(cd, "l2d_cpl_fc_checks_r2size.tsv"), sep = "\t", quote = FALSE, row.names = FALSE); utils::write.table(d7[-8L, ], file.path(cd, "l2d_cpl_fc_checks_r2size_detail.tsv"), sep = "\t", quote = FALSE, row.names = FALSE); s3 <- st()
ok(has_miss(s3, "^R2 judged by size .*: 7 data set\\(s\\) asked 8, 7 passed"), "an r2size table with 7 data sets is not enough: `7 data set(s) asked 8`")
x$pass[3L] <- "FALSE"; utils::write.table(x, file.path(cd, "l2d_cpl_fc_checks_r2size.tsv"), sep = "\t", quote = FALSE, row.names = FALSE); utils::write.table(d7, file.path(cd, "l2d_cpl_fc_checks_r2size_detail.tsv"), sep = "\t", quote = FALSE, row.names = FALSE); s4 <- st()
ok(has_miss(s4, "^R2 judged by size .*: 8 data set\\(s\\) asked 8, 7 passed"), "one data set not passed in the r2size table: R2 is not complete, `7 passed`")
x$pass[3L] <- "TRUE"; utils::write.table(x, file.path(cd, "l2d_cpl_fc_checks_r2size.tsv"), sep = "\t", quote = FALSE, row.names = FALSE); d7$pass[2L] <- "FALSE"; utils::write.table(d7, file.path(cd, "l2d_cpl_fc_checks_r2size_detail.tsv"), sep = "\t", quote = FALSE, row.names = FALSE); s5 <- st()
ok(!has_miss(s5, "^R2"), "the `pass` column of the detail is not taken: with every item of the row holding, a detail `pass` of FALSE does not matter (the pass is made again from the items)")
d7$pass[2L] <- "TRUE"; utils::write.table(d7, file.path(cd, "l2d_cpl_fc_checks_r2size_detail.tsv"), sep = "\t", quote = FALSE, row.names = FALSE); ok(!has_miss(st(), "^R2"), "restored: complete again")
# the first readings' R2 passing does not stand in for the reading by size
f2 <- first_rows; f2$pass <- TRUE; utils::write.table(f2, file.path(cd, "l2d_cpl_fc_checks.tsv"), sep = "\t", quote = FALSE, row.names = FALSE); unlink(file.path(cd, c("l2d_cpl_fc_checks_r2size.tsv", "l2d_cpl_fc_checks_r2size_detail.tsv")))
ok(has_miss(st(), "R2 judged by size: .* is missing"), "the first reading's R2 rows all passed, the r2size reading missing: R2 is not complete (the first readings and the rerun reading no longer count)")
file.copy(file.path(oA, c("l2d_cpl_fc_checks_r2size.tsv", "l2d_cpl_fc_checks_r2size_detail.tsv")), cd)
writeLines(c(rul0, "x"), rul); ok(has_miss(st(), "the ruling file is not usable"), "the ruling file changed: R2 is not complete, `the ruling file is not usable`"); writeLines(rul0, rul)
# L2D_C.F5r2_fix (M1): the audit's cases; each is accepted by the AUDITED state function and refused now
st_old <- function(study_dir = ms) OLD$kl2f_checks_state(cd, NULL, "B", NULL, cd, cd, study_dir)
x0 <- rd(file.path(cd, "l2d_cpl_fc_checks_r2size.tsv")); d0 <- rd(file.path(cd, "l2d_cpl_fc_checks_r2size_detail.tsv"))
put <- function(x, d) { utils::write.table(x, file.path(cd, "l2d_cpl_fc_checks_r2size.tsv"), sep = "\t", quote = FALSE, row.names = FALSE); utils::write.table(d, file.path(cd, "l2d_cpl_fc_checks_r2size_detail.tsv"), sep = "\t", quote = FALSE, row.names = FALSE) }
r2miss <- function(s) any(grepl("^R2 judged by size", s$missing))
case <- function(msg, x, d) { put(x, d); ok(!r2miss(st_old()) && r2miss(st()) && any(grepl("not accepted", st()$missing)), sprintf("M1, %s: accepted by the audited file, refused now", msg)) }
ok(!r2miss(st()), "M1, control: the genuine table and detail pass")
nid <- sprintf("syn_ds_dev%02d", 11:18); xf <- x0; xf$dataset_id <- nid; df <- d0; df$dataset_id <- nid; case("8 data sets that are not those of R1's rows", xf, df)
df <- d0; df$bound <- "1e-06"; case("a detail file whose bound is 1e-6", x0, df)
df <- d0; df$map_max_ratio[2L] <- "1e-09"; case("a detail row with a ratio of 1e-9 marked pass", x0, df)
xv <- x0; xv$verdict <- "identical"; case("a table whose verdicts are those of the first readings", xv, d0)
df <- d0; df$ruling_sha256[3L] <- strrep("0", 64); case("a detail row with another ruling sha256", x0, df)
df <- d0; df$ruling_sha256 <- NULL; case("a detail file without the ruling's sha256", x0, df)
df <- d0; df$other_fields[4L] <- "q"; case("a detail row with another field that differs, marked pass", x0, df)
df <- d0; df$f0_kind[5L] <- "text against number"; case("a detail row whose f0 is text against a number, marked pass", x0, df)
df <- d0; df$map_finite_pattern_differs[6L] <- "TRUE"; case("a detail row whose finite pattern differs, marked pass", x0, df)
df <- d0; df$n_ref_new[1L] <- "44"; case("a detail row whose numbers of karyotypes differ, marked pass", x0, df)
put(x0, d0); ok(!r2miss(st()), "M1, the genuine pair again: complete")
fr <- rd(file.path(cd, "l2d_cpl_fc_checks.tsv")); fr2 <- fr[!(fr$item == "R1" & fr$dataset_id == DS[1L]), ]; utils::write.table(fr2, file.path(cd, "l2d_cpl_fc_checks.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
ok(r2miss(st()), "M1, R1's rows name 7 data sets of the check table, the r2size table 8: not the same: refused"); utils::write.table(fr, file.path(cd, "l2d_cpl_fc_checks.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
ok(has_miss(st(NULL), "no study folder given"), "no study folder given: the ruling file cannot be checked, R2 is not complete")
}
cat(sprintf("\nr2size: %d passed, %d failed, %.0f s\n", n_ok, fails, as.numeric(difftime(Sys.time(), t_start, units = "secs"))))
quit(status = if (fails) 1L else 0L)
