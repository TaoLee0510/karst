# test_kn_l2d_s6_fc_shape.R -- step 6.13fix of line L2d (stage 6, code B): the forecast unit step for data sets planned in ONE arm only, and the whole scoring chain on a made-up mirror of the real shape.
#
#   Rscript R/tests/test_kn_l2d_s6_fc_shape.R      (KN_L2D_S6SHAPE_SECTIONS=1,2,... runs some sections only; KN_L2D_S6SHAPE_SCRATCH names the scratch folder, default <study>/results_local/l2d_s6_fix13)
#
# Why: RED, array 25605332: 376 of 476 unit tasks failed with "the units table names no default member (K0 or F-L2d-U0) for arm default". The pilot holds 576 planned (data set, arm) rows on 476 data sets; 100 data sets are
# planned in both arms and 376 in the oracle arm only. The units table leaves dm_<arm> empty for an arm the data set does not have, but the unit task of Ver3 took both arms of every data set of lit1 to lit3. No earlier test had a
# data set planned in one arm. Ver4 of the unit step (R/kn_l2d_s6_fc_units_Ver4.R) and of the score step (R/kn_l2d_s6_fc_score_Ver4.R) take the arms the units table plans.
# Sections (independent runs; 3, 4 and 5 share the mirror that section 3 builds; section 3 deletes and rebuilds it):
#   1  the files: earlier versions unchanged, every changed line marked `L2D_6.13fix`, shell scripts differ in names only, the v6 list, `bash -n`, parse
#   2  the planned arms in process: oracle-only, both arms, r1; made-to-fail cases (a planned arm missing, an unplanned arm with a record, no planned arm, a dm that is not allowed, a column missing); the plan checks of --tables and
#      --dscores-xb as functions
#   3  the mirror of the real shape and the chain up to the unit records, every step in a fresh `Rscript --vanilla` process as its job calls it: make-tasks fc, xb, units, repro; presence; item R; the unit task of EVERY data set;
#      classify fc and xb (the rows files of failed/); the earlier unit step (Ver3) on an oracle-only data set as the made-to-fail case
#   4  --tables on the mirror (row F printed for each new form), and --tables made to stop: a planned arm without a unit record, a record for an unplanned arm, a units table and an fc table that plan different arms
#   5  --dscores-xb on the mirror (the plan counts printed), and made to stop: a row of the dscores tables outside the plan
#   6  the static checks on the new files
# The MIRROR is a copy of R/ in which three constants are changed so that a small plan can run (mirror only; nothing of the real files changes): the counts of the plan (KL2F$expected: 576 planned rows and 476 data sets become the
# mirror's), the number of bootstrap draws (KL1F$n_boot 10000 -> 300). No other line of any file is changed; the rule of row F, the margins, the seeds and the measures are the real ones.
# SYNTHETIC fixtures only: made-up data sets, populations, fits, forecasts, targets and design tables in the scratch folder; nothing of the study is read except code. One R process at a time.
args_ <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args_[grep("^--file=", args_)])))
study <- normalizePath(file.path(here, "..", ".."))
Sys.setenv(KN_STUDY = study)
SCR <- Sys.getenv("KN_L2D_S6SHAPE_SCRATCH", file.path(study, "results_local", "l2d_s6_fix13"))
sections <- as.integer(strsplit(Sys.getenv("KN_L2D_S6SHAPE_SECTIONS", "1,2,3,4,5,6"), ",", fixed = TRUE)[[1L]])
rscript <- file.path(R.home("bin"), "Rscript")
n_ok <- 0L; fails <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L; invisible(p) }
err_msg <- function(expr) tryCatch({ expr; "" }, error = function(e) conditionMessage(e))
rl <- function(f) readLines(file.path(study, f), warn = FALSE)
sha_of <- function(f) digest::digest(file = if (startsWith(f, "/")) f else file.path(study, f), algo = "sha256")
`%||%` <- function(a, b) if (is.null(a)) b else a
MARK <- "L2D_6.13fix"

suppressPackageStartupMessages(library(digest))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_s6_fc_lib.R", "kn_l2d_s6_fc_units_Ver4.R", "kn_l2d_s6_fc_make_tasks_Ver2.R", "kn_l2d_s6_fc_score_Ver4.R")) source(file.path(study, "R", f))
.ksg_build <- function(...) stop("the tests must not read the design tables (the split guard's lookup)", call. = FALSE); .ksg_lookup <- function(...) stop("the tests must not read the design tables (the split guard's lookup)", call. = FALSE)
kn_dev_rows <- function(t) t[t$split == "development", , drop = FALSE]
kn_run2_assert_guard <- function() invisible(TRUE); kn_assert_dev_path <- function(path) invisible(path)

# the files of step 6.13fix and the ones they replace (v5 -> v6)
NEW_R <- c("R/kn_l2d_s6_fc_units_Ver4.R", "R/kn_l2d_s6_fc_score_Ver4.R")
NEW_SH <- file.path("hpc", c("l2d_s6_fc_submit_Ver5.sh", "l2d_s6_fc_array_task_Ver5.sh", "l2d_s6_fc_job_Ver5.sh", "l2d_s6_fc_job_submit_Ver5.sh", "l2d_s6_fc_prep_Ver4.sh"))
OLD_OF <- c(`R/kn_l2d_s6_fc_units_Ver4.R` = "R/kn_l2d_s6_fc_units_Ver3.R", `R/kn_l2d_s6_fc_score_Ver4.R` = "R/kn_l2d_s6_fc_score_Ver3.R", `hpc/l2d_s6_fc_submit_Ver5.sh` = "hpc/l2d_s6_fc_submit_Ver4.sh",
            `hpc/l2d_s6_fc_array_task_Ver5.sh` = "hpc/l2d_s6_fc_array_task_Ver4.sh", `hpc/l2d_s6_fc_job_Ver5.sh` = "hpc/l2d_s6_fc_job_Ver4.sh", `hpc/l2d_s6_fc_job_submit_Ver5.sh` = "hpc/l2d_s6_fc_job_submit_Ver4.sh",
            `hpc/l2d_s6_fc_prep_Ver4.sh` = "hpc/l2d_s6_fc_prep_Ver3.sh")

diff_marked <- function(orig_file, new_file, marker = MARK) {
  a <- readLines(file.path(study, orig_file), warn = FALSE); b <- readLines(if (startsWith(new_file, "/")) new_file else file.path(study, new_file), warn = FALSE)
  has <- grepl(marker, b); isbeg <- grepl(paste0(marker, " \\(begin"), b); isend <- grepl(paste0(marker, " \\(end\\)"), b)
  depth <- cumsum(isbeg) - cumsum(isend) + isend; marked <- has | depth > 0L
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
  list(unmarked_new = unmarked_new, bad_del = bad_del, balanced = sum(isbeg) == sum(isend), n_new = sum(!matched_b), kept = sum(matched_a), n_old = n)
}

# ============================================================ 1 =====================================================================================================
if (1L %in% sections) {
cat("== 1. the new files: earlier versions unchanged, every changed line marked, shell scripts differ in names only, the v6 list ==\n")
v5 <- strsplit(readLines(file.path(study, "results_local", "l2d_s6_dev", "code_set_s6_v5.txt")), "  ", fixed = TRUE)
v5h <- stats::setNames(vapply(v5, `[`, "", 1L), vapply(v5, `[`, "", 2L))
ok(all(OLD_OF %in% names(v5h)) && all(vapply(names(v5h), function(f) identical(sha_of(f), unname(v5h[[f]])), NA)), "every file of the list code_set_s6_v5.txt (the 7 replaced here included) still has its sha256: no earlier version was edited")
for (f in c(NEW_R, NEW_SH)) {
  r <- diff_marked(OLD_OF[[f]], f)
  ok(length(r$unmarked_new) == 0L && length(r$bad_del) == 0L && r$balanced && r$kept > 0.5 * r$n_old, sprintf("%s: every line that is not %s's is marked `%s` (%d new, %d kept, %d unmarked new, %d unmarked deletions)", f, basename(OLD_OF[[f]]), MARK, r$n_new, r$kept, length(r$unmarked_new), length(r$bad_del)))
}
tmp <- file.path(SCR, "mut_units.R"); dir.create(SCR, recursive = TRUE, showWarnings = FALSE)
x <- rl("R/kn_l2d_s6_fc_units_Ver4.R"); k <- grep("^kl2f_units_main <- ", x); x[k] <- paste(x[k], " # unmarked edit"); writeLines(x, tmp)
ok(length(diff_marked("R/kn_l2d_s6_fc_units_Ver3.R", tmp)$unmarked_new) >= 1L, "made to fail: an unmarked edit of the new unit step is found")
name_map <- function(x) {
  x <- gsub("(?<![A-Za-z0-9_])kn_l2d_s6_fc_score_Ver3", "kn_l2d_s6_fc_score_Ver4", x, perl = TRUE)
  x <- gsub("(?<![A-Za-z0-9_])kn_l2d_s6_fc_units_Ver3", "kn_l2d_s6_fc_units_Ver4", x, perl = TRUE)
  x <- gsub("(?<![A-Za-z0-9_])(l2d_s6_fc_(?:submit|array_task|job_submit|job))_Ver4\\.sh", "\\1_Ver5.sh", x, perl = TRUE)
  gsub("(?<![A-Za-z0-9_])l2d_s6_fc_prep_Ver3\\.sh", "l2d_s6_fc_prep_Ver4.sh", x, perl = TRUE)
}
names_only <- function(f) {                       # the new text, without its marks and its new header line, is the earlier text with the names mapped (lines 1 to 3 as they were: shebang, the earlier header, its history line)
  a <- rl(OLD_OF[[f]]); b <- sub(paste0("   # ", MARK, "$"), "", rl(f))
  h <- grep("step 6.13fix \\(L2D_6.13fix", b); if (length(h) != 1L) return(FALSE)
  identical(b[-h], c(a[1:3], name_map(a[-(1:3)])))
}
for (f in NEW_SH) ok(names_only(f), sprintf("%s is %s with the names of the files changed and nothing else (the build constant, the gates and every command are the earlier text)", f, basename(OLD_OF[[f]])))
x <- rl("hpc/l2d_s6_fc_job_Ver5.sh"); k <- grep("^set -", x)[1L]; x[k] <- paste(x[k], "# extra"); writeLines(x, tmp)
ok({ b <- readLines(tmp); b <- sub(paste0("   # ", MARK, "$"), "", b); b <- b[-grep("step 6.13fix \\(L2D_6.13fix", b)]; !identical(b, c(rl("hpc/l2d_s6_fc_job_Ver4.sh")[1:3], name_map(rl("hpc/l2d_s6_fc_job_Ver4.sh")[-(1:3)]))) }, "made to fail: an extra edit of a new shell script is found by the names-only comparison")
old_names <- "kn_l2d_s6_fc_score_Ver3|kn_l2d_s6_fc_units_Ver3|(?<![A-Za-z0-9_])l2d_s6_fc_(?:submit|array_task|job_submit|job)_Ver4\\.sh|l2d_s6_fc_prep_Ver3\\.sh"
has_old <- function(f) { x <- rl(f); x <- x[!grepl("step 6.12fix \\(L2D_6.4|step 6.13fix \\(L2D_6.13fix", x)]; any(grepl(old_names, x, perl = TRUE)) }
ok(!any(vapply(NEW_SH, has_old, NA)) && !any(vapply(NEW_R, function(f) { x <- rl(f); x <- x[!grepl("step 6.12fix \\(L2D_6.4|step 6.13fix \\(L2D_6.13fix|^# kn_l2d_s6_fc_(units|score)_Ver3", x)]; any(grepl("kn_l2d_s6_fc_(units|score)_Ver3\\.R", x)) }, NA)), "no new file names a replaced file by its earlier name (the header lines that say what a file is the version of excepted)")
ok(has_old("hpc/l2d_s6_fc_job_Ver4.sh") && has_old("hpc/l2d_s6_fc_submit_Ver4.sh"), "made to fail: the earlier scripts do name the earlier files")
ok(all(vapply(NEW_SH, function(f) identical(as.integer(system2("bash", c("-n", shQuote(file.path(study, f))))), 0L), NA)) && all(vapply(NEW_R, function(f) !inherits(try(parse(file.path(study, f)), silent = TRUE), "try-error"), NA)), "the 5 new shell scripts pass `bash -n` and the 2 R files parse")
const_line <- function(f) grep("^l2d_s6_build_const=", rl(f), value = TRUE)
shc <- NEW_SH[vapply(NEW_SH, function(f) length(const_line(OLD_OF[[f]])) > 0L, NA)]
ok(length(shc) == 3L && all(vapply(shc, function(f) identical(sub(paste0("   # ", MARK, "$"), "", const_line(f)), const_line(OLD_OF[[f]])), NA)), "the build constant of step 6.6b is the same line in each of the new scripts that hold it")
v6f <- file.path(study, "results_local", "l2d_s6_dev", "code_set_s6_v6.txt")
if (file.exists(v6f)) {
  v6 <- strsplit(readLines(v6f), "  ", fixed = TRUE); v6h <- stats::setNames(vapply(v6, `[`, "", 1L), vapply(v6, `[`, "", 2L))
  expect <- names(v5h); for (nw in names(OLD_OF)) expect[expect == OLD_OF[[nw]]] <- nw
  ok(identical(names(v6h), expect) && all(vapply(names(v6h), function(f) identical(sha_of(f), unname(v6h[[f]])), NA)) && length(setdiff(names(v6h), names(v5h))) == 7L, "the v6 list is the v5 list with the 7 replaced files swapped (same order), and every file has the sha256 the list gives")
} else cat("SKIP the v6 list is not written yet\n")
}

# ---------------------------------------------------------------- fixtures: records of one (data set, arm) --------------------------------------------------------------
GROUPS <- c("iso", "chr", "ctx", "bg-G", "bg-MG")
lab <- "l2d_s6_20261220"; lab4 <- "l2d_s4_20261219"
UK <- c("2.2.2.2", "3.2.2.2", "2.3.2.2", "1.2.2.2", "2.1.2.2", "2.2.3.2", "2.2.1.2", "3.3.2.2")
IN_DOMAIN <- c(TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, FALSE, FALSE)
LEV <- matrix(c(2L, 2L, 2L, 2L, 3L, 3L, 3L, 2L), ncol = 2L)
PARENT <- c(`2.2.2.2` = 900, `3.2.2.2` = 60, `2.3.2.2` = 40)
beta_of <- c(lit1 = 0.00011, lit2 = 0.00049, lit3 = 0.0022, r1 = 5e-5)
seed_of <- function(...) strtoi(substr(digest::digest(paste(..., collapse = "|"), algo = "md5"), 1L, 6L), 16L)
mk_target <- function(d) {
  set.seed(seed_of("target", d))
  th <- function(day) { p <- stats::runif(length(UK)); p <- p / sum(p); dr <- as.numeric(stats::rmultinom(1L, 640L, p)); names(dr) <- UK
                        tr <- as.numeric(stats::rmultinom(1L, 5000L, p)); names(tr) <- UK
                        list(target_day = 20 + day, scored_forecast = TRUE, draw = dr[dr > 0], truth_on_U = tr, truth_out_cells = 0, truth_out_karyotypes = 0, S_size = 30, truth_cells = sum(tr)) }
  list(dataset_id = d, parent = PARENT, U = UK, ref_set = data.frame(karyotype = UK, fitness = 0.3, viable = TRUE, stringsAsFactors = FALSE), f0 = 0.3,
       horizons = list(`11` = th(11), `26` = th(26), `70` = th(70)), unscored_horizons = character(0))
}
mk_map6 <- function(d, kind) {
  set.seed(seed_of("map", d)); base <- 0.3 + stats::rnorm(length(UK), 0, 0.05)
  set.seed(seed_of("map", d, kind)); noise <- stats::rnorm(length(UK), 0, 0.03)
  mean <- switch(kind, default = base, U3 = base + noise, U4a = base + noise, U4b = base + noise, U2 = base + noise, neutral = rep(0.3, length(UK)), true = base + 2 * noise, stop("kind"))
  data.frame(k = UK, mean = mean, in_domain = IN_DOMAIN, stringsAsFactors = FALSE)
}
xbmap <- function(m) { m$mean[7L] <- m$mean[7L] + 0.05; m }
mk_run6 <- function(d, rate, method, variant, arm_key, map, beta, fit_id = "", fit_sha = "", seed_tag = "", fit_info = NULL) {
  set.seed(seed_of("reps", d, paste(map$mean, collapse = ","), seed_tag))
  hz <- c("11", "26", "70")
  reps <- lapply(1:5, function(i) { r <- lapply(hz, function(h) { v <- stats::runif(nrow(map)) * pmax(map$mean, 0.01); v <- v / sum(v); stats::setNames(v, map$k) }); stats::setNames(r, hz) })
  q <- stats::setNames(lapply(hz, function(h) fm_replicate_mean(lapply(reps, function(r) r[[h]]))), hz)
  x0 <- kn_e2_on(PARENT, map$k); x0 <- x0 / sum(x0)
  want <- as.integer(kn_run2_seed(kn_run2_fc_seed_keys(d)) %% 2147483646L + 1L)
  rec <- list(dataset_id = d, method = method, arm = arm_key, variant = variant, beta_fit = if (nzchar(fit_id)) beta else NA_real_, beta_forecast = beta,
       fit_ids = data.frame(fit_id = fit_id, sha256 = fit_sha, stringsAsFactors = FALSE)[nzchar(fit_id), , drop = FALSE], map = map, x0 = x0, start_share = 1,
       engine = list(name = "alfakR::predict_evo ABM", beta = beta, settings = KE2$abm, replicates = 5L, abm_seeds = want, replicate_seeds = NULL, replicate_seed_keys = NULL, test_override = FALSE,
                     build = list(package = "alfakR", version = "x", remote_sha = "y", build_id = "BUILD1")),
       replicates = reps, q = q, status = stats::setNames(rep("ok", 3L), hz), run_status = "ok", message = "", extra = list())
  if (!is.null(fit_info)) rec$fit_info <- fit_info
  rec
}
# a forecast record the engine did not run (what the task writes when the fit has no map, or when no start cell is on the map): no engine, no replicates, every horizon carries the outcome text
mk_run_empty <- function(d, method, variant, arm_key, beta, fit_id, fit_sha, text, map = NULL, start_share = NA_real_, fit_info = NULL) {
  hz <- c("11", "26", "70")
  rec <- list(dataset_id = d, method = method, arm = arm_key, variant = variant, beta_fit = beta, beta_forecast = beta, fit_ids = data.frame(fit_id = fit_id, sha256 = fit_sha, stringsAsFactors = FALSE),
              map = map, x0 = NULL, start_share = start_share, engine = NULL, replicates = NULL, q = NULL, status = stats::setNames(rep(text, 3L), hz), run_status = "error", message = text, extra = list())
  if (!is.null(fit_info)) rec$fit_info <- fit_info
  rec
}
mk_info <- function(rec, id, parent = NULL) list(rec = rec, status = rec$run_status, result_sha = "R", sha_now = "R", parent_sha = parent %||% paste0("PAR_", rec$dataset_id), node = "nodeA", forecast_id = id, run = NULL, file = "f")
# `sp`: the special cases of the real shape: nomap_default (K0's fit has no map), nomap_forms (forms whose fit, and its export record, have no map), nostart_ds (the parent has no cell on the maps of the data set: every member with a map is "no start cell on the map"), no_xb_forms (no export record, no -xb forecast)
mk_pieces <- function(d, rate, arm, with_u0 = FALSE, sp = list()) {
  ak <- kl2f_arm_key(arm, rate); beta <- kl2f_beta_row(arm, beta_of[[rate]])
  fid <- function(v) kl2f_fit_id(d, arm, rate, v); sha <- function(v) paste0("S_", v)
  md <- mk_map6(d, "default")
  ns <- isTRUE(sp$nostart_ds)
  recs <- list(K0 = mk_info(if (isTRUE(sp$nomap_default)) mk_run_empty(d, "karst", "none", ak, beta, fid("default"), sha("default"), "fit has no map: the fit holds no map")
                            else if (ns) mk_run_empty(d, "karst", "none", ak, beta, fid("default"), sha("default"), "no start cell on the map", map = md, start_share = 0)
                            else mk_run6(d, rate, "karst", "none", ak, md, beta, fid("default"), sha("default")), kl2f_e_fc_id(d, arm, rate, "K0")))
  nomap_fit <- character(0)
  for (f in KL2F$forms) {
    m <- mk_map6(d, f); v <- paste0("F-L2d-", f); fv <- paste0("L2d-", f)
    fi <- list(levels = LEV, reference = "2.2.2.2", form = sub("[ab]$", "", f), outside_rule = "continue")
    if (f %in% sp$nomap_forms) { nomap_fit <- c(nomap_fit, fv, paste0(fv, "-xb"))
      recs[[v]] <- mk_info(mk_run_empty(d, "karst", v, ak, beta, fid(fv), sha(fv), "fit has no map: the fit holds no map"), kl2f_fc_id(d, arm, rate, v)) }
    else if (ns) recs[[v]] <- mk_info(mk_run_empty(d, "karst", v, ak, beta, fid(fv), sha(fv), "no start cell on the map", map = m, start_share = 0, fit_info = fi), kl2f_fc_id(d, arm, rate, v))
    else recs[[v]] <- mk_info(mk_run6(d, rate, "karst", v, ak, m, beta, fid(fv), sha(fv), fit_info = fi), kl2f_fc_id(d, arm, rate, v))
    vx <- paste0(v, "-xb"); fix <- fi; fix$outside_rule <- "flat"
    if (f %in% sp$no_xb_forms) next
    if (f %in% sp$nomap_forms) recs[[vx]] <- mk_info(mk_run_empty(d, "karst", vx, ak, beta, fid(paste0(fv, "-xb")), sha(paste0(fv, "-xb")), "fit has no map: the fit holds no map"), kl2f_fc_id(d, arm, rate, vx))
    else if (ns) recs[[vx]] <- mk_info(mk_run_empty(d, "karst", vx, ak, beta, fid(paste0(fv, "-xb")), sha(paste0(fv, "-xb")), "no start cell on the map", map = xbmap(m), start_share = 0, fit_info = fix), kl2f_fc_id(d, arm, rate, vx))
    else recs[[vx]] <- mk_info(mk_run6(d, rate, "karst", vx, ak, xbmap(m), beta, fid(paste0(fv, "-xb")), sha(paste0(fv, "-xb")), fit_info = fix), kl2f_fc_id(d, arm, rate, vx))
  }
  recs[["F-L2d-U2"]] <- mk_info(if (ns) mk_run_empty(d, "karst", "F-L2d-U2", ak, beta, fid("L2d-U2"), sha("L2d-U2"), "no start cell on the map", map = mk_map6(d, "U2"), start_share = 0)
                                else mk_run6(d, rate, "karst", "F-L2d-U2", ak, mk_map6(d, "U2"), beta, fid("L2d-U2"), sha("L2d-U2")), kl2f_fc_id(d, arm, rate, "F-L2d-U2"))
  recs$N <- mk_info(mk_run6(d, rate, "ref_neutral", "none", kl2f_arm_key(arm, rate, "ref_neutral"), mk_map6(d, "neutral"), beta), kl2f_e_fc_id(d, arm, rate, "N"))
  recs$T <- mk_info(mk_run6(d, rate, "ref_true_landscape", "none", "both", mk_map6(d, "true"), beta_of[[rate]]), kl2f_e_fc_id(d, arm, rate, "T"))
  if (with_u0) recs[["F-L2d-U0"]] <- mk_info(if (isTRUE(sp$nomap_default)) mk_run_empty(d, "karst", "F-L2d-U0", ak, beta, fid("default"), sha("default"), "fit has no map: the fit holds no map") else mk_run6(d, rate, "karst", "F-L2d-U0", ak, md, beta, fid("default"), sha("default")), kl2f_fc_id(d, arm, rate, "F-L2d-U0"))
  fv_all <- c("default", paste0("L2d-", KL2F$forms), paste0("L2d-", KL2F$forms, "-xb"), "L2d-U2")
  fits <- stats::setNames(lapply(fv_all, function(v) list(id = fid(v), sha_now = sha(v), result_sha = sha(v))), fv_all)
  target <- mk_target(d)
  stored <- list(); for (m in c("K0", "N", "T")) stored[m] <- list(kl2f_units_of(recs[[m]]$rec, target, ke4_target_horizons(target)$scored))
  list(recs = recs, fits = fits, target = target, stored = stored, nomap_fit = nomap_fit, nomap_default = isTRUE(sp$nomap_default))
}
mk_cells <- function() { x <- expand.grid(condition_id = "C1", design_id = "D1", generator = c("abm_karst", "abm_alfak"), measure = c("forecast_h1", "forecast_h2", "forecast_h3"), rate_set = c("main", "r1 control"), stringsAsFactors = FALSE); x$label <- ""; x }
wtab <- function(x, f) { dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); utils::write.table(x, f, sep = "\t", quote = FALSE, row.names = FALSE) }

# ---------------------------------------------------------------- fixtures: the frame, the fit tables and the world on disk of the real shape ----------------------------------------
# The data sets: groups iso, chr, ctx, bg-G, bg-MG at lit1; iso also at lit2, lit3 and r1. Every fourth data set (and every r1 data set) is in the check set and planned in both arms (r1: arm both); the others in the oracle arm only.
mk_frame <- function(n_base = 6L, groups = GROUPS, extra_iso = TRUE) {
  rows <- list(); add <- function(g, r) for (b in seq_len(n_base)) rows[[length(rows) + 1L]] <<- data.frame(dataset_id = sprintf("d%02d_%s_%s", b, gsub("-", "", g), r), base_id = sprintf("%d", 100L + b), group = g, rate_id = r, stringsAsFactors = FALSE)
  for (g in groups) add(g, "lit1")
  if (extra_iso && "iso" %in% groups) { add("iso", "lit2"); add("iso", "lit3"); add("iso", "r1") }
  do.call(rbind, rows)
}
mk_ds <- function(frame) {
  gen <- ifelse(seq_len(nrow(frame)) %% 2L == 0L, "abm_alfak", "abm_karst")
  data.frame(dataset_id = frame$dataset_id, population_id = paste0("p", frame$dataset_id), base_seed = frame$base_id, condition_id = "C1", set = "main", rate_id = frame$rate_id, generator = gen,
             design_id = "D1", split = "development", cutoff_day = 20, n_tp = 2L, beta_own = unname(beta_of[frame$rate_id]), stringsAsFactors = FALSE)
}
mk_fit_tables <- function(frame) {
  ds <- mk_ds(frame)
  chk <- ds$dataset_id[seq(1L, nrow(ds), by = 4L)]
  one <- function(d, arm, variant, purpose) if (nrow(d)) { x <- kn_run2_rows(d, "fit", purpose, "karst", arm, variant); x$seed_key <- sprintf("fit|%s|karst|default", x$dataset_id); x } else NULL
  mk <- function(sel, variants, purpose) {
    d_o <- ds[ds$rate_id != "r1" & ds$dataset_id %in% sel, ]                                            # the oracle arm: every data set of lit1 to lit3
    d_d <- ds[(ds$dataset_id %in% chk | ds$rate_id == "r1") & ds$dataset_id %in% sel, ]                  # the default arm: the check set, and every r1 data set (arm both)
    do.call(rbind, c(lapply(variants, function(v) one(d_o, "oracle", v, purpose)), lapply(variants, function(v) one(d_d, "default", v, purpose))))
  }
  check <- mk(chk, c("default", "L2d-U2", "L2d-U3", "L2d-U4a", "L2d-U4b"), "L2d-s6-check")
  pilot <- mk(setdiff(ds$dataset_id, chk), c("L2d-U3", "L2d-U4a", "L2d-U4b"), "L2d-s6-pilot")
  list(check = kn_run2_finish(list(check)), pilot = kn_run2_finish(list(pilot)), ds = ds, check_ids = chk)
}
# the special cases by position among the oracle-only data sets of lit1..lit3 (a data set not in the check set)
special_of <- function(ds, chk) {
  oo <- ds$dataset_id[!(ds$dataset_id %in% chk) & ds$rate_id != "r1"]
  sp <- list()
  sp[[oo[1L]]] <- list(nomap_default = TRUE)                          # K0's fit has no map
  sp[[oo[2L]]] <- list(nomap_forms = "U3")                            # the U3 fit and its export record have no map
  sp[[oo[3L]]] <- list(nostart_ds = TRUE)                              # the parent has no cell on the maps of this data set: no start cell on the map, in every member
  sp[[oo[4L]]] <- list(no_xb_forms = KL2F$forms)                      # parents that have a map and no export record: exit 3, input_missing
  sp[[oo[5L]]] <- list(no_xb_forms = "U4b", nomap_forms = "U4a")
  sp[[oo[6L]]] <- list(nomap_forms = KL2F$forms, nomap_default = TRUE)    # nothing has a map (default and the new forms alike)
  sp
}
write_world <- function(dir, frame, with_specials = TRUE) {
  ft <- mk_fit_tables(frame); ds <- ft$ds
  run2 <- file.path(dir, "run2"); root <- file.path(dir, "results_hpc", "l2d", lab); root4 <- file.path(dir, "results_hpc", "l2d", lab4)
  runrec <- function(f, status, parent = "PARENT0", node = "nodeA", message = "") kn_run2_write_tsv(data.frame(item = c("status", "result_sha256", "cmp:input_sha256:dataset", "node", "message"), value = c(status, digest::digest(file = f, algo = "sha256"), parent, node, message), stringsAsFactors = FALSE), paste0(f, ".run.tsv"))
  wfit <- function(rootdir, rate, fid, map, extra = NULL) { f <- kn_run2_out_file(rootdir, list(kind = "fit", method = "karst", rate_id = rate, row_id = fid)); kn_run2_atomic_rds(c(list(status = "ok", map = map, state = NULL), extra), f); runrec(f, "ok"); digest::digest(file = f, algo = "sha256") }
  wrec <- function(rootdir, rec, rate, id) { f <- kn_run2_out_file(rootdir, list(kind = "forecast", method = rec$method, rate_id = rate, row_id = id)); kn_run2_atomic_rds(rec, f); runrec(f, rec$run_status, parent = paste0("PAR_", rec$dataset_id), message = rec$message); invisible(f) }
  planned_of <- function(d, rate) { a <- kl2f_arms_of(rate); if (rate == "r1" || d %in% ft$check_ids) a else "oracle" }
  sp_all <- if (with_specials) special_of(ds, ft$check_ids) else list()
  for (i in seq_len(nrow(ds))) {
    d <- ds$dataset_id[i]; rate <- ds$rate_id[i]; tg <- mk_target(d); sp <- sp_all[[d]] %||% list()
    kn_run2_atomic_rds(tg, kl2f_target_file(run2, rate, d))
    for (a in kl2f_arms_of(rate)) {
      planned <- a %in% planned_of(d, rate)
      p <- mk_pieces(d, rate, a, with_u0 = planned && d %in% ft$check_ids, sp = if (planned) sp else list(nomap_default = isTRUE(sp$nomap_default)))
      R <- p$recs
      # package E's records (K0, N, T and the stored scores) exist for BOTH arms of every data set; the stage-6 records only for the planned arms
      sd <- wfit(run2, rate, p$fits$default$id, if (p$nomap_default) NULL else R$K0$rec$map); R$K0$rec$fit_ids$sha256 <- sd
      wrec(run2, R$K0$rec, rate, R$K0$forecast_id); wrec(run2, R$N$rec, rate, R$N$forecast_id)
      tf <- kn_run2_out_file(run2, list(kind = "forecast", method = "ref_true_landscape", rate_id = rate, row_id = R$T$forecast_id)); if (!file.exists(tf)) wrec(run2, R$T$rec, rate, R$T$forecast_id)
      for (m in c("K0", "N", "T")) kn_run2_atomic_rds(list(units = p$stored[[m]]), kl2f_score_file(run2, m, rate, R[[m]]$forecast_id))
      if (!planned) next
      for (m in c(KL2F$fit_members, KL2F$xb_members)) {
        if (is.null(R[[m]])) next                                                                                   # no export record, no -xb forecast
        fv <- KL2F$fit_variant_of[[m]]; isx <- endsWith(m, "-xb")
        sx <- wfit(root, rate, p$fits[[fv]]$id, if (fv %in% p$nomap_fit) NULL else R[[m]]$rec$map, list(variant = fv, export_of = if (isx) sub("-xb$", "", p$fits[[fv]]$id) else NULL, extra = list(l2d = list(levels = LEV, outside_rule = if (isx) "flat" else "continue"))))
        R[[m]]$rec$fit_ids$sha256 <- sx; wrec(root, R[[m]]$rec, rate, R[[m]]$forecast_id)
      }
      su <- wfit(root4, rate, p$fits[["L2d-U2"]]$id, R[["F-L2d-U2"]]$rec$map); R[["F-L2d-U2"]]$rec$fit_ids$sha256 <- su; wrec(root4, R[["F-L2d-U2"]]$rec, rate, R[["F-L2d-U2"]]$forecast_id)
      if (!is.null(R[["F-L2d-U0"]])) { R[["F-L2d-U0"]]$rec$fit_ids$sha256 <- sd; wrec(root, R[["F-L2d-U0"]]$rec, rate, R[["F-L2d-U0"]]$forecast_id) }
    }
  }
  list(frame = frame, ft = ft, ds = ds, run2 = run2, root = root, root4 = root4, planned_of = planned_of, special = sp_all)
}
# the design inputs of the mirror's make-tasks: stage 1's data-set tables, stage 3's selection table, code A's two fit tables, the truth cells
write_inputs <- function(dir, w) {
  frame <- w$frame; s1 <- file.path(dir, "results_hpc", "l2d", "l2d_20261217b"); s3 <- file.path(dir, "results_hpc", "l2d", "l2d_s3_20261218", "tables"); tabs <- file.path(w$root, "tables")
  for (g in unique(frame$group)) { x <- frame[frame$group == g, ]; wtab(data.frame(dataset_id = x$dataset_id, split = "development", base_id = x$base_id, group = g, rate_id = x$rate_id, kept = "TRUE", fit_mse = 0.1), file.path(s1, g, "l2d_datasets.tsv")) }
  ds <- w$ds; chk <- w$ft$check_ids; idx <- seq_len(nrow(ds))
  strat <- ifelse(idx %% 7L == 0L, "evt", ifelse(idx %% 5L == 0L, "bkg", ifelse(idx %% 3L == 0L, "avg_ext", "avg_core")))
  sel <- rbind(data.frame(dataset_id = ds$dataset_id, stratum = strat, rate_id = ds$rate_id, arms = ifelse(ds$dataset_id %in% chk, "oracle,default", "oracle"), stringsAsFactors = FALSE),
               data.frame(dataset_id = chk, stratum = "check", rate_id = ds$rate_id[match(chk, ds$dataset_id)], arms = "oracle,default", stringsAsFactors = FALSE))
  wtab(sel, file.path(s3, "l2d_s3_select.tsv"))
  kn_run2_write_tsv(w$ft$check, file.path(tabs, "tasks_l2d_s6_check.tsv")); kn_run2_write_tsv(w$ft$pilot, file.path(tabs, "tasks_l2d_s6_pilot.tsv"))
  dir.create(file.path(w$run2, "truth_counts", "t1"), recursive = TRUE, showWarnings = FALSE)
  wtab(mk_cells(), file.path(w$run2, "truth_counts", "t1", "truth_cells.tsv"))
  invisible(list(s1 = s1, s3 = s3, tabs = tabs))
}
# the mirror study: a copy of R/, SEALED.tsv, made-up design tables (every id of the mirror is development; one made-up id of each table is sealed); three constants of the copy are the mirror's
make_mstudy <- function(dir, plan_rows, n_ds) {
  ms <- dir; dir.create(file.path(ms, "R"), recursive = TRUE, showWarnings = FALSE)
  invisible(file.copy(list.files(file.path(study, "R"), pattern = "\\.(R|patch)$", full.names = TRUE), file.path(ms, "R"), overwrite = TRUE))
  dir.create(file.path(ms, "isolation"), showWarnings = FALSE); invisible(file.copy(file.path(study, "isolation", "SEALED.tsv"), file.path(ms, "isolation"), overwrite = TRUE))
  dir.create(file.path(ms, "design", "tables"), recursive = TRUE, showWarnings = FALSE)
  mk_design <- function(f, idcol, dev, sealed) writeLines(c(paste0(idcol, "\tsplit"), paste0(dev, "\tdevelopment"), paste0(sealed, "\tsealed")), file.path(ms, "design", "tables", f))
  mk_design("populations.tsv", "population_id", "syn_pop_dev", "syn_pop_sealed"); mk_design("datasets.tsv", "dataset_id", "syn_ds_dev", "syn_ds_sealed")
  mk_design("datasets_bias.tsv", "bias_dataset_id", "syn_bias_dev", "syn_bias_sealed"); mk_design("landscapes.tsv", "landscape_id", "syn_ls_dev", "syn_ls_sealed")
  lib <- file.path(ms, "R", "kn_l2d_s6_fc_lib.R"); x <- readLines(lib)
  k <- grep("^  expected = c\\(planned = 576L", x); stopifnot(length(k) == 1L)
  x[k] <- sprintf("  expected = c(planned = %dL, repro = 30L, probe_form = 30L, units = %dL, main_datasets = %dL, main_units = %dL),   # MIRROR: the counts of the made-up plan", plan_rows, n_ds, n_ds, 3L * n_ds)
  writeLines(x, lib)
  fl <- file.path(ms, "R", "kn_l1e_fc_lib.R"); y <- readLines(fl); k <- grep("n_boot = 10000L", y); stopifnot(length(k) == 1L)
  y[k] <- sub("n_boot = 10000L", "n_boot = 300L", y[k], fixed = TRUE); writeLines(y, fl)
  ms
}
# a fresh `Rscript --vanilla` process as the job runs it (no KN_STUDY in the environment: the script finds its study from its own path); returns list(out, status)
fresh <- function(ms, script, args = character(), env = character()) {
  o <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(file.path(ms, "R", script)), vapply(args, shQuote, "")), stdout = TRUE, stderr = TRUE, env = c("KN_STUDY=", paste0("KN_RUN2_OUT=", file.path(ms, "run2")), env)))
  list(out = paste(o, collapse = "\n"), status = as.integer(attr(o, "status") %||% 0L))
}
sha_lines <- function(ms, rel) paste0(vapply(file.path(ms, rel), function(z) digest::digest(file = z, algo = "sha256"), ""), "  ", rel)
planned_pairs <- function(w) { x <- do.call(rbind, lapply(seq_len(nrow(w$ds)), function(i) data.frame(dataset_id = w$ds$dataset_id[i], arm = w$planned_of(w$ds$dataset_id[i], w$ds$rate_id[i]), stringsAsFactors = FALSE))); x }

# ============================================================ 2 =====================================================================================================
if (2L %in% sections) {
cat("== 2. the planned arms in process: oracle-only, both arms, r1; the cases made to fail; the plan checks as functions ==\n")
dir2 <- file.path(SCR, "s2"); unlink(dir2, recursive = TRUE); dir.create(dir2, recursive = TRUE)
fr2 <- mk_frame(n_base = 2L, groups = c("iso", "chr"), extra_iso = TRUE)
w <- write_world(dir2, fr2, with_specials = FALSE); root <- w$root; run2 <- w$run2; root4 <- w$root4
pl <- kl2f_planned(w$ft$check, w$ft$pilot, fr2)
pres <- data.frame(dataset_id = pl$dataset_id, arm = pl$arm, k0_ok = TRUE, stringsAsFactors = FALSE)
sel <- data.frame(dataset_id = pl$dataset_id, stratum = "avg_core", arms = "oracle,default", stringsAsFactors = FALSE)
ut <- kl2f_make_units(pl, sel, pres, expected = NULL)
d_one <- w$ds$dataset_id[!(w$ds$dataset_id %in% w$ft$check_ids) & w$ds$rate_id == "lit1"][1L]; d_both <- w$ft$check_ids[w$ds$rate_id[match(w$ft$check_ids, w$ds$dataset_id)] == "lit1"][1L]; d_r1 <- w$ds$dataset_id[w$ds$rate_id == "r1"][1L]
r_one <- ut[ut$dataset_id == d_one, ]; r_both <- ut[ut$dataset_id == d_both, ]; r_r1 <- ut[ut$dataset_id == d_r1, ]
ok(nrow(pl) > nrow(ut) && !nzchar(r_one$dm_default) && identical(r_one$dm_oracle, "K0") && nzchar(r_both$dm_default) && identical(r_r1$dm_both, "K0") && !nzchar(r_r1$dm_oracle) && !nzchar(r_r1$dm_default),
   sprintf("the shape: %d planned (data set, arm) rows on %d data sets; an oracle-only row has an empty dm_default, a both-arm row has both, an r1 row has dm_both only", nrow(pl), nrow(ut)))
ok(identical(kl2f_planned_arms(r_one, root), "oracle") && identical(kl2f_planned_arms(r_both, root), c("oracle", "default")) && identical(kl2f_planned_arms(r_r1, root), "both"), "the planned arms: oracle only; oracle and default; both (r1)")
e3 <- new.env(parent = globalenv()); sys.source(file.path(study, "R", "kn_l2d_s6_fc_units_Ver3.R"), envir = e3)
ok(grepl("names no default member \\(K0 or F-L2d-U0\\) for arm default", err_msg(e3$kl2f_read_dataset(r_one, root, run2, root4))), "made to fail: the Ver3 unit step on an oracle-only data set stops with the defect of RED (no default member for arm default)")
rd1 <- kl2f_read_dataset(r_one, root, run2, root4)
ok(length(rd1$records) == 1L && identical(rd1$records[[1L]]$arm, "oracle") && !any(grepl(":default$", names(rd1$inputs))) && all(rd1$records[[1L]]$pair$id_a %in% TRUE) && nrow(rd1$records[[1L]]$pair) == 7L, "Ver4 reads an oracle-only data set: one record, arm oracle, no input of the default arm, the seven pairs hold identity (a)")
rdb <- kl2f_read_dataset(r_both, root, run2, root4); rdb3 <- e3$kl2f_read_dataset(r_both, root, run2, root4)
ok(length(rdb$records) == 2L && identical(rdb$records, rdb3$records) && identical(rdb$inputs, rdb3$inputs), "a both-arm data set: Ver4 returns the very records and inputs of Ver3 (nothing changes where both arms are planned)")
rdr <- kl2f_read_dataset(r_r1, root, run2, root4); rdr3 <- e3$kl2f_read_dataset(r_r1, root, run2, root4)
ok(length(rdr$records) == 1L && identical(rdr$records[[1L]]$arm, "both") && identical(rdr$records, rdr3$records), "an r1 data set: arm both, the record of Ver3")
# made to fail
tf <- function(r, ...) { for (nm in names(list(...))) r[[nm]] <- list(...)[[nm]]; r }
ok(grepl("plans no arm", err_msg(kl2f_planned_arms(tf(r_one, dm_oracle = ""), root))) && grepl("plans no arm", err_msg(kl2f_planned_arms(tf(r_both, dm_oracle = NA_character_, dm_default = " "), root))) && grepl("plans no arm", err_msg(kl2f_read_dataset(tf(r_one, dm_oracle = ""), root, run2, root4))),
   "made to fail: no planned arm (every dm empty, NA or blank) is a defect of the unit task")
ok(grepl("names no default member \\(K0 or F-L2d-U0\\) for arm oracle", err_msg(kl2f_planned_arms(tf(r_one, dm_oracle = "N"), root))) && grepl("for arm default", err_msg(kl2f_planned_arms(tf(r_both, dm_default = "k0"), root))), "made to fail: a dm that is not K0 or F-L2d-U0 is a defect")
ok(grepl("does not have", err_msg(kl2f_planned_arms(tf(r_one, dm_both = "K0"), root))) && grepl("does not have", err_msg(kl2f_planned_arms(tf(r_r1, dm_oracle = "K0"), root))), "made to fail: a dm for an arm the rate does not have (both at lit1, oracle at r1) is a defect")
ok(grepl("has no column dm_default", err_msg(kl2f_planned_arms(r_one[, setdiff(names(r_one), "dm_default")], root))), "made to fail: a units table without a dm column is a defect, not an unplanned arm")
ok(identical(kl2f_planned_arms(tf(r_one, dm_oracle = " K0 "), root), "oracle"), "a dm with blanks around it is read as its value")
# an unplanned arm with a record: copy the files of the default arm of a both-arm data set to an oracle-only data set's default arm, one file at a time
stray <- function(kind, name) {
  src <- if (kind == "fc") kn_run2_out_file(root, list(kind = "forecast", method = "karst", rate_id = "lit1", row_id = kl2f_fc_id(d_both, "default", "lit1", name))) else kn_run2_out_file(root, list(kind = "fit", method = "karst", rate_id = "lit1", row_id = kl2f_fit_id(d_both, "default", "lit1", name)))
  dst <- if (kind == "fc") kn_run2_out_file(root, list(kind = "forecast", method = "karst", rate_id = "lit1", row_id = kl2f_fc_id(d_one, "default", "lit1", name))) else kn_run2_out_file(root, list(kind = "fit", method = "karst", rate_id = "lit1", row_id = kl2f_fit_id(d_one, "default", "lit1", name)))
  file.copy(src, dst); dst
}
for (z in list(c("fc", "F-L2d-U3"), c("fc", "F-L2d-U4b-xb"), c("fc", "F-L2d-U0"), c("fit", "L2d-U4a"), c("fit", "L2d-U3-xb"))) {
  dst <- stray(z[1L], z[2L])
  ok(grepl("is not planned in the units table but a record of the new forms exists for it", err_msg(kl2f_read_dataset(r_one, root, run2, root4))) && grepl("is not planned in the units table", err_msg(kl2f_planned_arms(r_one, root))), sprintf("made to fail: an unplanned arm (default) that has a %s record of the new forms (%s) is a defect, whatever the record is", z[1L], z[2L]))
  unlink(dst)
}
ok(identical(kl2f_planned_arms(r_one, root), "oracle") && identical(kl2f_planned_arms(r_one, NULL), "oracle"), "with the strays removed the data set reads again (and without a root the file check is skipped)")
# a planned arm that is missing: its K0 is gone although the units table chose K0 for it
k0f <- kn_run2_out_file(run2, list(kind = "forecast", method = "karst", rate_id = "lit1", row_id = kl2f_e_fc_id(d_both, "default", "lit1", "K0"))); file.rename(k0f, paste0(k0f, ".gone")); file.rename(paste0(k0f, ".run.tsv"), paste0(k0f, ".run.tsv.gone"))
ok(grepl("stop S-6d: .*K0 was chosen as the default member at step 6.12 and has no completed record now", err_msg(kl2f_read_dataset(r_both, root, run2, root4))) && length(kl2f_read_dataset(r_one, root, run2, root4)$records) == 1L, "made to fail: a planned arm whose K0 is missing stops the task (S-6d); the data sets that do not plan it are not touched")
file.rename(paste0(k0f, ".gone"), k0f); file.rename(paste0(k0f, ".run.tsv.gone"), paste0(k0f, ".run.tsv"))
# the plan check of --tables
mk_rec <- function(d, a, rate = "lit1") list(id = data.frame(dataset_id = d, stringsAsFactors = FALSE), arm = a)
fcrows <- function(pp) data.frame(dataset_id = rep(pp$dataset_id, 3L), arm = rep(pp$arm, 3L), variant = rep(KL2F$fit_members, each = nrow(pp)), stringsAsFactors = FALSE)
pp <- planned_pairs(w); recs <- lapply(seq_len(nrow(pp)), function(i) mk_rec(pp$dataset_id[i], pp$arm[i]))
note <- kl2f_plan_check(ut, fcrows(pp), recs)
ok(grepl(sprintf("plan: %d planned \\(data set, arm\\) rows on %d data sets \\(%d in more than one arm\\)", nrow(pp), nrow(ut), length(unique(pp$dataset_id[duplicated(pp$dataset_id)]))), note) && grepl(sprintf("%d unit records", length(recs)), note), "the plan check passes on the plan, the units table and the records, and says the counts")
ok(grepl("stop S-6d: 1 planned \\(data set, arm\\) row\\(s\\) have no unit record", err_msg(kl2f_plan_check(ut, fcrows(pp), recs[-1L]))), "made to fail: a planned (data set, arm) without a unit record is a defect")
ok(grepl("stop S-6d: 1 unit record\\(s\\) lie outside the plan", err_msg(kl2f_plan_check(ut, fcrows(pp), c(recs, list(mk_rec(d_one, "default")))))), "made to fail: a unit record for an arm the plan does not have (an oracle-only data set's default arm) is a defect")
ok(grepl("appears twice", err_msg(kl2f_plan_check(ut, fcrows(pp), c(recs, recs[1L])))), "made to fail: a unit record that appears twice is a defect")
ok(grepl("stop S-6b: 1 \\(data set, arm\\) row\\(s\\) are planned by the fc table and empty in the units table", err_msg(kl2f_plan_check(tf2 <- within(ut, dm_default[ut$dataset_id == d_both] <- ""), fcrows(pp), recs))), "made to fail: an arm the fc table plans and the units table leaves empty is a defect")
ok(grepl("stop S-6b: 1 \\(data set, arm\\) row\\(s\\) are planned by the units table and are not in the fc table", err_msg(kl2f_plan_check(within(ut, dm_default[ut$dataset_id == d_one] <- "K0"), fcrows(pp), recs))), "made to fail: an arm the units table plans and the fc table does not is a defect")
ok(grepl("plans no \\(data set, arm\\) row", err_msg(kl2f_plan_check(within(ut, { dm_oracle <- ""; dm_default <- ""; dm_both <- "" }), fcrows(pp), recs))), "made to fail: a units table that plans nothing is a defect")
# the plan check of --dscores-xb
mkd <- function(pp, forms = KL2F$forms) do.call(rbind, lapply(forms, function(f) data.frame(dataset_id = pp$dataset_id, arm = pp$arm, form = f, stringsAsFactors = FALSE)))
fit_d <- mkd(pp); xb_d <- fit_d[!(fit_d$dataset_id == d_one), ]; xb_d <- xb_d[!(xb_d$form == "U4b" & xb_d$dataset_id == d_both), ]
pls <- kl2f_dscores_plan(fit_d, xb_d, fcrows(pp))
ok(setequal(pls$form, KL2F$forms) && all(pls$planned[pls$arm == "oracle"] == sum(pp$arm == "oracle")) && all(pls$planned[pls$arm == "default"] == sum(pp$arm == "default")) && !any(pls$arm == "both" & pls$planned == 0L) &&
     pls$no_xb[pls$form == "U3" & pls$arm == "oracle"] == 1L && pls$no_xb[pls$form == "U4b" & pls$arm == "oracle"] == 2L && all(pls$no_fit == 0L) && all(pls$with_both + pls$no_xb == pls$planned),
   "the dscores plan: the planned rows per form and arm (the default arm counted over the data sets that plan it only), the rows without an xb row counted, none without a fit row")
bad <- rbind(fit_d, data.frame(dataset_id = d_one, arm = "default", form = "U3"))
ok(grepl("stop S-6b: 1 \\(data set, arm\\) row\\(s\\) of form U3 in the dscores tables lie outside the plan", err_msg(kl2f_dscores_plan(bad, xb_d, fcrows(pp)))) && grepl("outside the plan", err_msg(kl2f_dscores_plan(fit_d, rbind(xb_d, data.frame(dataset_id = d_one, arm = "default", form = "U4a")), fcrows(pp)))),
   "made to fail: a fit row or an xb row for an arm the plan does not have (the default arm of an oracle-only data set) is a defect")
nf <- fit_d[!(fit_d$dataset_id == d_both & fit_d$arm == "default" & fit_d$form == "U3"), ]
ok(kl2f_dscores_plan(nf, xb_d, fcrows(pp))$no_fit[kl2f_dscores_plan(nf, xb_d, fcrows(pp))$form == "U3" & kl2f_dscores_plan(nf, xb_d, fcrows(pp))$arm == "default"] == 1L, "a planned row without a fit row is counted, not hidden")
}

# ============================================================ 3 =====================================================================================================
MS <- file.path(SCR, "mirror"); L <- file.path(MS, "results_hpc", "l2d", lab); TB <- file.path(L, "tables")
unit_env <- function(tag = "u2") c(paste0("KN_L2D_S6_OUT=", L), paste0("KN_L2D_S4_ROOT=", file.path(MS, "results_hpc", "l2d", lab4)), paste0("KN_L2D_UNITS_TAG=", tag), "KN_MEM_TIER=local")
if (3L %in% sections) {
cat("== 3. the mirror of the real shape; the chain up to the unit records, every step in a fresh process ==\n")
unlink(MS, recursive = TRUE); dir.create(MS, recursive = TRUE, showWarnings = FALSE)
frame <- mk_frame(n_base = 6L); w <- write_world(MS, frame, with_specials = TRUE); pp <- planned_pairs(w); inp <- write_inputs(MS, w)
n_ds <- nrow(w$ds); n_plan <- nrow(pp); n_both <- sum(duplicated(pp$dataset_id))
make_mstudy(MS, n_plan, n_ds)
ok(n_ds == 48L && n_plan > n_ds && n_both >= 6L && setequal(frame$group, GROUPS) && setequal(w$ds$rate_id, c("lit1", "lit2", "lit3", "r1")),
   sprintf("the mirror: %d data sets of the five groups at lit1, lit2, lit3 and r1; %d planned (data set, arm) rows; %d data sets in both arms (r1 among them: arm both), the rest in one arm; strata, no u0 table", n_ds, n_plan, n_both))
mk_args <- function(mode, ...) c(mode, "--l2d-root", L, "--s1-dir", inp$s1, ...)
r <- fresh(MS, "kn_l2d_s6_fc_make_tasks_Ver2.R", mk_args("fc")); ok(r$status == 0L && grepl(sprintf("%d planned \\(data set, arm\\) rows on %d data sets", n_plan, n_ds), r$out), "make-tasks fc: the plan of the mirror, in a fresh process"); if (r$status != 0L) cat(r$out, "\n")
r <- fresh(MS, "kn_l2d_s6_fc_make_tasks_Ver2.R", mk_args("xb")); ok(r$status == 0L, "make-tasks xb"); if (r$status != 0L) cat(r$out, "\n")
fct <- utils::read.delim(file.path(TB, "tasks_l2d_s6_fc_fc.tsv"), colClasses = "character")
ok(nrow(fct) == 3L * n_plan && !any(fct$arm == "default" & fct$dataset_id %in% pp$dataset_id[pp$arm == "oracle" & !(pp$dataset_id %in% pp$dataset_id[duplicated(pp$dataset_id)])]), "the fc table holds three forms per planned row, and no default-arm row of an oracle-only data set")
r <- fresh(MS, "kn_l2d_s6_fc_score_Ver4.R", c("--presence", "--l2d-root", L, "--tasks", file.path(TB, "tasks_l2d_s6_fc_fc.tsv"), "--run2-root", file.path(MS, "run2")))
pr <- if (file.exists(file.path(TB, "l2d_s6_fc_presence.tsv"))) utils::read.delim(file.path(TB, "l2d_s6_fc_presence.tsv"), colClasses = "character") else NULL
ok(r$status == 0L && !is.null(pr) && nrow(pr) == n_plan && all(pr$k0_ok == "TRUE") && !any(duplicated(paste(pr$dataset_id, pr$arm))), "presence: one row per planned (data set, arm), K0 ok for all (the K0 whose fit has no map included)"); if (r$status != 0L) cat(r$out, "\n")
r <- fresh(MS, "kn_l2d_s6_fc_make_tasks_Ver2.R", mk_args("repro")); ok(r$status == 0L, "make-tasks repro"); if (r$status != 0L) cat(r$out, "\n")
Ar <- c("--repro", "--l2d-root", L, "--tasks", file.path(TB, "tasks_l2d_s6_fc_repro.tsv"), "--run2-root", file.path(MS, "run2"))
r <- fresh(MS, "kn_l2d_s6_fc_score_Ver4.R", Ar); ok(r$status == 0L && grepl("identical", r$out), "item R in a fresh process: F-L2d-U0 reproduces K0 on the check set"); if (r$status != 0L) cat(r$out, "\n")
r <- fresh(MS, "kn_l2d_s6_fc_make_tasks_Ver2.R", mk_args("u0")); ok(r$status == 0L && grepl("no u0 table is written", r$out) && !file.exists(file.path(TB, "tasks_l2d_s6_fc_u0.tsv")), "make-tasks u0: no row beyond item R, no table written (0 rows, no file)")
r <- fresh(MS, "kn_l2d_s6_fc_make_tasks_Ver2.R", mk_args("units", "--s3-dir", inp$s3)); ok(r$status == 0L, "make-tasks units"); if (r$status != 0L) cat(r$out, "\n")
ut <- utils::read.delim(file.path(TB, "tasks_l2d_s6_fc_units.tsv"), colClasses = "character", na.strings = "NA")
ok(nrow(ut) == n_ds && sum(nzchar(ut$dm_default)) == sum(pp$arm == "default") && all(ut$dm_oracle[ut$rate_id != "r1"] == "K0") && all(ut$dm_both[ut$rate_id == "r1"] == "K0") && sum(!nzchar(ut$dm_default) & ut$rate_id != "r1") >= 30L,
   "the units table as written and read back: one row per data set; dm_default is empty for the oracle-only data sets (the shape of RED), dm_both only at r1")
# the protocol files of the mirror: the files the unit step and the score job source, hashed in the mirror, and for the xb protocol file the other files it names
cf <- kl2f_code_files("units"); cs <- kl2f_code_files("score"); allf <- unique(c(cf, cs))
writeLines(sha_lines(MS, allf), file.path(L, "protocol_sha256_u2.txt"))
xb_other <- c(file.path("results_hpc", "l2d", lab, "tables", "tasks_l2d_s6_fc_xb.tsv"), "R/kn_l2d_s6_export_Ver3.R")
writeLines(sha_lines(MS, c(allf, xb_other)), file.path(L, "protocol_xb_sha256.txt"))
ok(length(cf) == 11L && length(cs) == 13L && length(allf) == 13L && all(c("R/kn_l2d_s6_fc_units_Ver4.R", "R/kn_l2d_s6_fc_score_Ver4.R") %in% allf) && !any(grepl("Ver3", allf[grepl("fc_(units|score)", allf)])), sprintf("the protocol files of the mirror list the %d files the two jobs source (Ver4 names)", length(allf)))
# the unit task of EVERY data set, one fresh process each, as hpc/l2d_s6_fc_array_task_Ver5.sh calls it
tt <- file.path(TB, "tasks_l2d_s6_fc_units.tsv"); res <- vector("list", n_ds); t0 <- Sys.time()
for (i in seq_len(n_ds)) res[[i]] <- fresh(MS, "kn_l2d_s6_fc_units_Ver4.R", c(tt, as.character(i)), unit_env())
cat(sprintf("   (%d unit tasks, %.0f s)\n", n_ds, as.numeric(difftime(Sys.time(), t0, units = "secs"))))
st <- vapply(res, function(z) z$status, 0L)
bad <- which(st != 0L); if (length(bad)) cat(paste0("   task ", bad, ": ", vapply(res[bad], function(z) substr(gsub("\n", " | ", z$out), 1, 300), ""), collapse = "\n"), "\n")
ok(all(st == 0L), sprintf("the unit task of every one of the %d data sets ends with exit 0 (%d oracle-only, %d in both arms or at r1)", n_ds, sum(!nzchar(ut$dm_default) & ut$rate_id != "r1"), sum(nzchar(ut$dm_default) | ut$rate_id == "r1")))
nrec <- vapply(seq_len(n_ds), function(i) { f <- kl2f_units_file_tag(L, ut$rate_id[i], ut$dataset_id[i], "u2"); if (file.exists(f)) length(readRDS(f)$records) else NA_integer_ }, 0L)
ok(sum(nrec, na.rm = TRUE) == n_plan && all(nrec == ifelse(nzchar(ut$dm_default), 2L, 1L)), sprintf("the unit records hold %d arm records, one for every planned (data set, arm), none for an unplanned arm", sum(nrec, na.rm = TRUE)))
ok(all(grepl("arm record\\(s\\)", vapply(res, function(z) z$out, ""))) && any(grepl("ok in .* \\(1 arm record\\(s\\)\\)", vapply(res, function(z) z$out, ""))) && any(grepl("ok in .* \\(2 arm record\\(s\\)\\)", vapply(res, function(z) z$out, ""))), "the task prints how many arm records it wrote (1 or 2)")
# made to fail: the unit task of Ver3 on an oracle-only data set (its protocol checks need protocol files that list the Ver3 files; the real xb protocol file is put back afterwards)
i1 <- which(!nzchar(ut$dm_default) & ut$rate_id == "lit1")[1L]
x3 <- sha_lines(MS, c("R/kn_l2d_s6_fc_units_Ver3.R", setdiff(cf, "R/kn_l2d_s6_fc_units_Ver4.R")))
xbp <- file.path(L, "protocol_xb_sha256.txt"); file.copy(xbp, paste0(xbp, ".keep"), overwrite = TRUE)
writeLines(x3, file.path(L, "protocol_sha256_u9.txt")); writeLines(c(x3, sha_lines(MS, xb_other)), xbp)
r3 <- fresh(MS, "kn_l2d_s6_fc_units_Ver3.R", c(tt, as.character(i1)), unit_env("u9"))
ok(r3$status == 1L && grepl("the units table names no default member \\(K0 or F-L2d-U0\\) for arm default", r3$out), "made to fail: the Ver3 unit task, in a fresh process on the mirror, dies on an oracle-only data set with the message of RED")
file.copy(paste0(xbp, ".keep"), xbp, overwrite = TRUE); unlink(c(paste0(xbp, ".keep"), file.path(L, "protocol_sha256_u9.txt")))
# classify the fc and xb tables: states and jobs in the form the submitter writes; the rows files go to <root>/failed/
mk_cls <- function(kind, jobid) {
  tabf <- file.path(TB, KL2F$tables[[kind]]); tab <- utils::read.delim(tabf, colClasses = "character"); files <- vapply(seq_len(nrow(tab)), function(i) kn_run2_out_file(L, tab[i, ]), "")
  have <- file.exists(files) & file.exists(paste0(files, ".run.tsv"))
  sf <- file.path(L, "usage", sprintf("%s__t1__states.txt", kind)); jf <- file.path(L, "usage", sprintf("%s__t1__jobs.txt", kind)); dir.create(dirname(sf), showWarnings = FALSE)
  writeLines(ifelse(have, sprintf("%s_%d|COMPLETED|4G|0:0", jobid, seq_len(nrow(tab))), sprintf("%s_%d|FAILED|4G|3:0", jobid, seq_len(nrow(tab)))), sf)
  writeLines(sprintf("%s\t0\t1", jobid), jf)
  r <- fresh(MS, "kn_l2d_s6_fc_score_Ver4.R", c("--classify", kind, "--l2d-root", L, "--tasks", tabf, "--states", sf, "--jobs", jf, "--presence-file", file.path(TB, "l2d_s6_fc_presence.tsv")))
  list(r = r, tab = tab, have = have)
}
cf1 <- mk_cls("fc", "99001"); cx1 <- mk_cls("xb", "99002")
ok(cf1$r$status == 0L && grepl(sprintf("classification of tasks_l2d_s6_fc_fc.tsv \\(%d rows\\): ", 3L * n_plan), cf1$r$out) && all(cf1$have), "classify fc in a fresh process: every one of the 3 x planned rows has its record (none is lost or counted for an unplanned arm)"); if (cf1$r$status != 0L) cat(cf1$r$out, "\n")
ok(cx1$r$status == 0L && grepl("input_missing", cx1$r$out) && any(!cx1$have) && !grepl("STOP S-6d", cx1$r$out), sprintf("classify xb: %d of %d xb rows have no export record (exit 3) and are input_missing; no stop S-6d trigger holds", sum(!cx1$have), length(cx1$have))); if (cx1$r$status != 0L) cat(cx1$r$out, "\n")
rf_x <- file.path(L, "failed", "tasks_l2d_s6_fc_xb__t1__fc_rows.tsv"); rf_f <- file.path(L, "failed", "tasks_l2d_s6_fc_fc__t1__fc_rows.tsv")
rx <- if (file.exists(rf_x)) utils::read.delim(rf_x, colClasses = "character") else NULL
ok(file.exists(rf_f) && !is.null(rx) && nrow(rx) == sum(!cx1$have) && all(rx$class == "input_missing") && all(grepl("-xb$", rx$variant)) && nrow(utils::read.delim(rf_f)) == 0L, "the rows files of failed/: the fc table's is empty, the xb table's holds exactly the rows without an export record, class input_missing")
}

# ============================================================ 4 =====================================================================================================
tables_args <- function(label, extra = character()) c("--tables", "--l2d-root", L, "--units-table", file.path(TB, "tasks_l2d_s6_fc_units.tsv"), "--truth-cells", file.path(MS, "run2", "truth_counts", "t1", "truth_cells.tsv"), "--score-label", label, "--units-tag", "u2",
  "--repro-file", file.path(TB, "l2d_s6_fc_repro.tsv"), "--classes-file", file.path(TB, "l2d_s6_fc_classes.tsv"), "--rows-file-fc", file.path(L, "failed", "tasks_l2d_s6_fc_fc__t1__fc_rows.tsv"), "--rows-file-xb", file.path(L, "failed", "tasks_l2d_s6_fc_xb__t1__fc_rows.tsv"),
  "--failed-share-file", file.path(TB, "l2d_s6_fc_failed_share.tsv"), "--run2-root", file.path(MS, "run2"), extra)
if (4L %in% sections) {
cat("== 4. --tables on the mirror, and made to stop ==\n")
stopifnot(dir.exists(file.path(L, "fc_units_u2")))
ut <- utils::read.delim(file.path(TB, "tasks_l2d_s6_fc_units.tsv"), colClasses = "character", na.strings = "NA"); fct <- utils::read.delim(file.path(TB, "tasks_l2d_s6_fc_fc.tsv"), colClasses = "character")
nplan <- nrow(fct[!duplicated(paste(fct$dataset_id, fct$arm)), ]); ndsn <- length(unique(fct$dataset_id))
unlink(file.path(L, "fc_score"), recursive = TRUE)
r <- fresh(MS, "kn_l2d_s6_fc_score_Ver4.R", tables_args("S1")); if (r$status != 0L) cat(r$out, "\n")
sd1 <- file.path(L, "fc_score", "S1")
ok(r$status == 0L && file.exists(file.path(sd1, "l2d_s6_fc_cells.tsv")) && file.exists(file.path(sd1, "manifest.tsv")) && file.exists(file.path(sd1, "checks.txt")), "--tables in a fresh process on the mirror: exit 0, the tables written")
ck <- if (file.exists(file.path(sd1, "checks.txt"))) readLines(file.path(sd1, "checks.txt")) else character(0)
ok(any(grepl(sprintf("^plan: %d planned \\(data set, arm\\) rows on %d data sets \\(%d in more than one arm\\); the units table plans the same rows; %d unit records, one per planned row, none outside the plan", nplan, ndsn, sum(table(fct$dataset_id[!duplicated(paste(fct$dataset_id, fct$arm))]) > 1L), nplan), ck)) &&
     any(grepl(sprintf("^planned \\(data set, arm\\) rows %d, unit records %d, units", nplan, nplan), ck)) && any(grepl("^item D", ck)) && any(grepl("^item S", ck)) && any(grepl("^identity \\(a\\)", ck)), "checks.txt: the plan (planned rows, data sets, both-arm data sets, unit records), items D and S, identity (a) to (c) counted on the planned rows")
rf <- if (file.exists(file.path(sd1, "l2d_s6_fc_rowF.tsv"))) utils::read.delim(file.path(sd1, "l2d_s6_fc_rowF.tsv"), stringsAsFactors = FALSE) else NULL
ok(!is.null(rf) && all(c(KL2F$fit_members, KL2F$xb_members) %in% rf$member) && nrow(rf) == 7L * 15L && all(nzchar(rf$sentence[rf$main & rf$member %in% KL2F$fit_members]) | rf$row[rf$main & rf$member %in% KL2F$fit_members] %in% c("not_readable", "fail")) && !any(rf$row == "not_readable"),
   sprintf("row F is printed for each of the three new forms and the -xb members (%d rows; the main reading of U3, U4a, U4b: %s)", nrow(rf %||% data.frame()), paste(rf$row[rf$main & rf$member %in% KL2F$fit_members], collapse = ", ")))
cn <- if (file.exists(file.path(sd1, "l2d_s6_fc_counts.tsv"))) utils::read.delim(file.path(sd1, "l2d_s6_fc_counts.tsv"), stringsAsFactors = FALSE) else NULL
cnp <- cn[cn$member == "(data sets)" & cn$status_class == "planned", ]; cnu <- cn[cn$member == "(data sets)" & cn$status_class == "with a unit record", ]
pd <- fct[!duplicated(paste(fct$dataset_id, fct$arm)), ]
ok(!is.null(cn) && sum(cnp$n) == nplan && sum(cnu$n) == nplan && all(cnp$n == cnu$n[match(paste(cnp$group, cnp$arm, cnp$rate_id), paste(cnu$group, cnu$arm, cnu$rate_id))]) && sum(cnp$n[cnp$arm == "default"]) == sum(pd$arm == "default") && sum(cnp$n[cnp$arm == "oracle"]) == sum(pd$arm == "oracle") &&
     sum(cn$n[cn$member == "pair:F-L2d-U3" & cn$status_class == "n_pair"]) == nplan, sprintf("the completeness counts: %d planned (data set, arm) rows (oracle %d, default %d, both %d), %d with a unit record, equal in every (group, rate, arm) cell; the unplanned default arms are neither planned nor missing", sum(cnp$n), sum(cnp$n[cnp$arm == "oracle"]), sum(cnp$n[cnp$arm == "default"]), sum(cnp$n[cnp$arm == "both"]), sum(cnu$n)))
ok(any(grepl("xb class table present", ck)) && !any(grepl("MISSING", ck)), "the class tables of the fc and xb rows files are read (no `MISSING`), so the readings are not `not_readable`")
# made to stop: edit a unit record (and its run record) the way a defect would
edit_unit <- function(i, f) { fl <- kl2f_units_file_tag(L, ut$rate_id[i], ut$dataset_id[i], "u2"); bak <- paste0(fl, c("", ".run.tsv"), ".bak"); file.copy(fl, bak[1L], overwrite = TRUE); file.copy(paste0(fl, ".run.tsv"), bak[2L], overwrite = TRUE)
  r <- readRDS(fl); r <- f(r); kn_run2_atomic_rds(r, fl); x <- kn_run2_read_record(paste0(fl, ".run.tsv")); x$value[x$item == "result_sha256"] <- digest::digest(file = fl, algo = "sha256"); kn_run2_write_tsv(x[, c("item", "value")], paste0(fl, ".run.tsv")); fl }
restore_unit <- function(fl) { file.copy(paste0(fl, ".bak"), fl, overwrite = TRUE); file.copy(paste0(fl, ".run.tsv.bak"), paste0(fl, ".run.tsv"), overwrite = TRUE); unlink(paste0(fl, c(".bak", ".run.tsv.bak"))) }
i_both <- which(nzchar(ut$dm_default) & ut$rate_id == "lit1")[1L]; i_one <- which(!nzchar(ut$dm_default) & ut$rate_id == "lit1")[2L]
fl <- edit_unit(i_both, function(r) { r$records <- r$records[1L]; r })
r <- fresh(MS, "kn_l2d_s6_fc_score_Ver4.R", tables_args("S2")); ok(r$status == 1L && grepl("stop S-6d: 1 planned \\(data set, arm\\) row\\(s\\) have no unit record \\(first: .* / default\\)", r$out) && !file.exists(file.path(L, "fc_score", "S2", "l2d_s6_fc_cells.tsv")), "made to stop: a planned arm (default of a both-arm data set) without a unit record: S-6d, no table written"); restore_unit(fl)
fl <- edit_unit(i_one, function(r) { x <- r$records[[1L]]; x$arm <- "default"; x$pair$arm <- "default"; r$records <- c(r$records, list(x)); r })
r <- fresh(MS, "kn_l2d_s6_fc_score_Ver4.R", tables_args("S3")); ok(r$status == 1L && grepl("stop S-6d: 1 unit record\\(s\\) lie outside the plan: an arm the fc table does not plan", r$out) && !file.exists(file.path(L, "fc_score", "S3", "l2d_s6_fc_cells.tsv")), "made to stop: a unit record of an unplanned arm (default of an oracle-only data set): S-6d, no table written"); restore_unit(fl)
ut2 <- ut; ut2$dm_default[i_one] <- "K0"; utf <- file.path(TB, "tasks_l2d_s6_fc_units.tsv"); file.copy(utf, paste0(utf, ".bak"), overwrite = TRUE); kn_run2_write_tsv(ut2, utf)
r <- fresh(MS, "kn_l2d_s6_fc_score_Ver4.R", tables_args("S4")); ok(r$status == 1L && grepl("stop S-6b: 1 \\(data set, arm\\) row\\(s\\) are planned by the units table and are not in the fc table", r$out), "made to stop: a units table that plans an arm the fc table does not: S-6b")
ut2 <- ut; ut2$dm_default[i_both] <- ""; kn_run2_write_tsv(ut2, utf)
r <- fresh(MS, "kn_l2d_s6_fc_score_Ver4.R", tables_args("S5")); ok(r$status == 1L && grepl("stop S-6b: 1 \\(data set, arm\\) row\\(s\\) are planned by the fc table and empty in the units table", r$out), "made to stop: an arm the fc table plans and the units table leaves empty: S-6b")
file.copy(paste0(utf, ".bak"), utf, overwrite = TRUE); unlink(paste0(utf, ".bak"))
r <- fresh(MS, "kn_l2d_s6_fc_score_Ver4.R", tables_args("S6")); ok(r$status == 0L, "with everything restored --tables passes again (S6)"); unlink(file.path(L, "fc_score", c("S2", "S3", "S4", "S5"))
 , recursive = TRUE)
r <- fresh(MS, "kn_l2d_s6_fc_score_Ver4.R", c("--compare", file.path(L, "fc_score", "S1"), file.path(L, "fc_score", "S6"))); ok(r$status == 0L && grepl("agree", r$out), "--compare: the two runs of --tables (S1, S6) agree")
}

# ============================================================ 5 =====================================================================================================
if (5L %in% sections) {
cat("== 5. --dscores-xb on the mirror ==\n")
fct <- utils::read.delim(file.path(TB, "tasks_l2d_s6_fc_fc.tsv"), colClasses = "character"); xbt <- utils::read.delim(file.path(TB, "tasks_l2d_s6_fc_xb.tsv"), colClasses = "character")
pairs_ <- fct[!duplicated(paste(fct$dataset_id, fct$arm)), c("dataset_id", "arm", "rate_id", "base_seed", "group"), drop = FALSE]
set.seed(7L)
mk_ds_tab <- function(shift, miss_xb = FALSE) {
  x <- do.call(rbind, lapply(KL2F$forms, function(f) data.frame(dataset_id = pairs_$dataset_id, base_id = pairs_$base_seed, arm = pairs_$arm, form = f, status = "ok", truth_valid = TRUE, rate_id = pairs_$rate_id,
                                                              rmse_d2 = 0.5 + stats::runif(nrow(pairs_), 0, 0.1) + shift, spearman_d2 = 0.3 + stats::runif(nrow(pairs_), 0, 0.1) - shift / 2, coverage95_d2 = 0.9 - shift + stats::runif(nrow(pairs_), 0, 0.01), stringsAsFactors = FALSE)))
  if (miss_xb) { have <- paste(xbt$dataset_id, xbt$arm, sub("^F-L2d-(U3|U4a|U4b)-xb$", "\\1", xbt$variant))[xbfiles]; x <- x[paste(x$dataset_id, x$arm, x$form) %in% have, , drop = FALSE] }
  x
}
xbfiles <- vapply(seq_len(nrow(xbt)), function(i) file.exists(kn_run2_out_file(L, xbt[i, ])), NA)
fit_ds <- mk_ds_tab(0); xb_ds <- mk_ds_tab(0.02, miss_xb = TRUE)
ok(nrow(xb_ds) == sum(xbfiles) && nrow(xb_ds) < nrow(fit_ds), sprintf("the xb dscores of the mirror lack the rows without an -xb forecast (%d of %d)", nrow(fit_ds) - nrow(xb_ds), nrow(fit_ds)))
fl <- unique(pairs_[, c("dataset_id", "arm", "rate_id")]); idx <- match(fl$dataset_id, unique(pairs_$dataset_id))
flags <- data.frame(dataset_id = fl$dataset_id, arm = fl$arm, rate_id = fl$rate_id, in_avg = TRUE, in_avg_core = idx %% 3L != 0L, in_evt = idx %% 7L == 0L, in_bkg = idx %% 5L == 0L, in_hng = FALSE, stringsAsFactors = FALSE)
wgz <- function(x, f) { dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); con <- gzfile(f, "w"); utils::write.table(x, con, sep = "\t", quote = FALSE, row.names = FALSE); close(con) }
FD <- file.path(L, "fit_run"); XD <- file.path(L, "xb_dscores")
wgz(fit_ds, file.path(FD, "l2d_s6_dscores.tsv.gz")); wtab(flags, file.path(FD, "l2d_s6_fits.tsv")); wgz(xb_ds, file.path(XD, "l2d_s6_dscores.tsv.gz"))
dargs <- function(label, fd = FD, xd = XD) c("--dscores-xb", "--l2d-root", L, "--fit-dir", fd, "--xb-dir", xd, "--score-label", label, "--units-tag", "u2", "--run2-root", file.path(MS, "run2"))
unlink(file.path(L, "fc_score", c("D1", "D2", "D3")), recursive = TRUE)
r <- fresh(MS, "kn_l2d_s6_fc_score_Ver4.R", dargs("D1")); if (r$status != 0L) cat(r$out, "\n")
of <- file.path(L, "fc_score", "D1", "l2d_s6_fc_dscores_xb.tsv"); dx <- if (file.exists(of)) utils::read.delim(of, stringsAsFactors = FALSE) else NULL
nexp <- length(KL2F$forms) * sum(KL2F$cells$split_by == "none") * length(c("rmse_d2", "spearman_d2", "coverage95_d2"))
ok(r$status == 0L && !is.null(dx) && setequal(dx$form, KL2F$forms) && nrow(dx) == nexp && setequal(dx$score, c("rmse_d2", "spearman_d2", "coverage95_d2")) && grepl(sprintf("package D at distance 2, -xb against the fit: %d cell rows written", nexp), r$out),
   sprintf("--dscores-xb in a fresh process: exit 0, the comparison written for the three forms and the three scores (%d cell rows, none empty)", nexp))
# made to fail: the Ver3 score script in a fresh process, with protocol files that list the Ver3 names, writes an EMPTY comparison (KL2F$dscores was set on a local copy inside local())
cs3 <- sub("kn_l2d_s6_fc_units_Ver4", "kn_l2d_s6_fc_units_Ver3", sub("kn_l2d_s6_fc_score_Ver4", "kn_l2d_s6_fc_score_Ver3", kl2f_code_files("score")))
x3 <- sha_lines(MS, cs3); pu <- file.path(L, "protocol_sha256_u9.txt"); xbp <- file.path(L, "protocol_xb_sha256.txt"); file.copy(xbp, paste0(xbp, ".keep"), overwrite = TRUE)
writeLines(x3, pu); writeLines(c(x3, sha_lines(MS, c(file.path("results_hpc", "l2d", lab, "tables", "tasks_l2d_s6_fc_xb.tsv"), "R/kn_l2d_s6_export_Ver3.R"))), xbp)
r3 <- fresh(MS, "kn_l2d_s6_fc_score_Ver3.R", c("--dscores-xb", "--l2d-root", L, "--fit-dir", FD, "--xb-dir", XD, "--score-label", "D9", "--units-tag", "u9", "--run2-root", file.path(MS, "run2")))
f9 <- file.path(L, "fc_score", "D9", "l2d_s6_fc_dscores_xb.tsv")
ok(r3$status == 0L && file.exists(f9) && file.size(f9) <= 2L, "made to fail: the Ver3 score script on the same inputs exits 0 and writes an EMPTY comparison (the defect this search found: `KL2F$dscores <-` inside local() set a local copy)")
file.copy(paste0(xbp, ".keep"), xbp, overwrite = TRUE); unlink(c(paste0(xbp, ".keep"), pu, file.path(L, "fc_score", "D9")), recursive = TRUE)
pn <- length(unique(paste(pairs_$dataset_id, pairs_$arm)))
lines <- grep("^plan, form", strsplit(r$out, "\n")[[1L]], value = TRUE)
ok(length(lines) >= 6L && all(grepl("^plan, form (U3|U4a|U4b), arm (oracle|default|both): ", lines)) && sum(as.integer(sub(".*: ([0-9]+) planned.*", "\\1", lines))) == 3L * pn, sprintf("the plan is printed per form and arm: %d planned (data set, arm) rows per form (the oracle-only data sets' default arms are not counted)", pn))
nox <- sum(as.integer(sub(".*no xb row ([0-9]+)$", "\\1", lines))); ok(nox == 3L * pn - sum(table(xb_ds$form) > 0L) * 0L - nrow(xb_ds), "the planned rows without an xb row are counted as such (they are the rows without an export record, not a missing plan)")
ok(any(grepl("no fit row 0", lines)) && all(grepl("no fit row 0", lines)), "no planned row is without a fit row")
# made to stop: a fit row and an xb row of an unplanned arm
d_one <- ut_one <- utils::read.delim(file.path(TB, "tasks_l2d_s6_fc_units.tsv"), colClasses = "character"); ut_one <- ut_one[!nzchar(ut_one$dm_default) & ut_one$rate_id == "lit1", ][1L, ]
bad <- rbind(fit_ds, data.frame(dataset_id = ut_one$dataset_id, base_id = ut_one$base_seed, arm = "default", form = "U3", status = "ok", truth_valid = TRUE, rate_id = "lit1", rmse_d2 = 0.5, spearman_d2 = 0.3, coverage95_d2 = 0.9, stringsAsFactors = FALSE))
FD2 <- file.path(L, "fit_run_bad"); wgz(bad, file.path(FD2, "l2d_s6_dscores.tsv.gz")); wtab(flags, file.path(FD2, "l2d_s6_fits.tsv"))
r <- fresh(MS, "kn_l2d_s6_fc_score_Ver4.R", dargs("D2", fd = FD2)); ok(r$status == 1L && grepl("stop S-6b: 1 \\(data set, arm\\) row\\(s\\) of form U3 in the dscores tables lie outside the plan", r$out) && !file.exists(file.path(L, "fc_score", "D2", "l2d_s6_fc_dscores_xb.tsv")), "made to stop: a fit row for an unplanned arm (default of an oracle-only data set): S-6b, nothing written")
XD2 <- file.path(L, "xb_bad"); wgz(rbind(xb_ds, bad[nrow(bad), ]), file.path(XD2, "l2d_s6_dscores.tsv.gz"))
r <- fresh(MS, "kn_l2d_s6_fc_score_Ver4.R", dargs("D3", xd = XD2)); ok(r$status == 1L && grepl("outside the plan", r$out), "made to stop: an xb row for an unplanned arm: S-6b")
unlink(c(FD2, XD2), recursive = TRUE)
# the mirrored output is unchanged in form: no data set id in it
ok(!is.null(dx) && !any(c("dataset_id", "base_id", "split") %in% names(dx)), "the mirrored comparison table holds no data set id")
}

# ============================================================ 6 =====================================================================================================
if (6L %in% sections) {
cat("== 6. the static checks on the new files ==\n")
o <- suppressWarnings(system2("bash", c(file.path(study, "scripts", "kn_static_check.sh"), file.path(study, c(NEW_R, NEW_SH))), stdout = TRUE, stderr = TRUE))
ok(is.null(attr(o, "status")) && any(grepl("clean", o)), sprintf("kn_static_check.sh on the 2 R files and the 5 new shell scripts: %s", utils::tail(o, 1L)))
o <- suppressWarnings(system2(rscript, c("--vanilla", file.path(study, "R", "kn_split_guard_check.R"), file.path(study, NEW_R)), stdout = TRUE, stderr = TRUE))
ok(is.null(attr(o, "status")) && any(grepl("0 do not", o)), sprintf("kn_split_guard_check.R on the 2 R files: %s", utils::tail(o, 1L)))
}

cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
quit(status = if (fails > 0L) 1L else 0L)
