# test_kn_l2d_a4c_static_Ver1.R -- static tests of the code of stage 2 of amendment 4 (line L2d): every name a function uses exists (codetools), the marked copies differ from their originals only in
# L2D-A4c fix1 (begin)
# Second version (fix round L2D_A4_2.1a_fix): the files of the second version, their marked differences from the first, the code list v2.
# L2D-A4c fix1 (end)
# marked lines, the study's two static checks pass on the new files, bash -n, and the code list holds every study file that a listed file names in its code. No folder is listed: every file is named.
#   Rscript --vanilla R/tests/test_kn_l2d_a4c_static_Ver2.R   # L2D-A4c fix1
a_ <- commandArgs(FALSE); study <- normalizePath(file.path(dirname(sub("^--file=", "", a_[grep("^--file=", a_)])), "..", ".."))
n_ok <- 0L; fails <- 0L
ok <- function(cond, msg) { if (isTRUE(cond)) { n_ok <<- n_ok + 1L; cat("PASS", msg, "\n") } else { fails <<- fails + 1L; cat("FAIL", msg, "\n") } }
p <- function(...) file.path(study, ...)
# L2D-A4c fix1 (begin)
NEW_R <- c("R/kn_l2d_a4c_settings.R", "R/kn_l2d_a4c_settings_Ver2.R", "R/kn_l2d_a4c_tasks.R", "R/kn_l2d_a4c_checks_Ver2.R", "R/kn_l2d_a4c_fc_lib.R", "R/kn_l2d_a4c_fc_plugins.R", "R/kn_l2d_a4c_fc_task.R",
           "R/kn_l2d_a4c_fc_make_tasks.R", "R/kn_l2d_a4c_fc_checks_Ver2.R")
NEW_SH <- c("hpc/l2d_a4c_settings.sh", "hpc/l2d_a4c_settings_Ver2.sh", "hpc/l2d_a4c_gate_Ver2.sh", "hpc/l2d_a4c_submit_Ver2.sh", "hpc/l2d_a4c_array_task_Ver2.sh", "hpc/l2d_a4c_job_Ver2.sh", "hpc/l2d_a4c_job_submit_Ver2.sh",
            "hpc/l2d_a4c_fc_submit_Ver2.sh", "hpc/l2d_a4c_fc_prep.sh", "hpc/l2d_a4c_fc_array_task_Ver2.sh")
# L2D-A4c fix1 (end)
ok(all(file.exists(p(c(NEW_R, NEW_SH)))), "the nine R files and ten shell files are there")   # L2D-A4c fix1

# ---- 1. every name exists -------------------------------------------------------------------------------------------------------------------------
Sys.setenv(KN_STUDY = study, KN_RUN2_KIND = "", KN_RUN2_METHOD = "", KN_E2_LOAD_SIM = "")
env <- new.env(parent = globalenv())
# L2D-A4c fix1 (begin)
libs <- c("R/kn_guard.R", "R/kn_split_guard.R", "R/kn_run2_lib.R", "R/kn_measures.R", "R/kn_run2_truth_lib.R", "R/kn_e2_lib.R", "R/kn_e2_forecast.R", "R/kn_l2d_a4c_settings.R", "R/kn_l2d_a4c_settings_Ver2.R",
          "R/kn_l2d_a4c_fc_lib.R", "R/kn_l2d_a4c_tasks.R", "R/kn_l2d_a4o_checks_Ver2.R", "R/kn_l2d_a4o_fc_checks_Ver2.R", "R/kn_l2d_a4c_checks_Ver2.R", "R/kn_l2d_a4c_fc_make_tasks.R", "R/kn_l2d_a4c_fc_checks_Ver2.R")
# L2D-A4c fix1 (end)
suppressPackageStartupMessages(library(digest))
for (f in libs) sys.source(p(f), envir = globalenv())
# the plug-in file and the task runner do their work when sourced: only their top-level function definitions are taken
for (f in c("R/kn_l2d_a4c_fc_plugins.R", "R/kn_l2d_a4c_fc_task.R")) for (e in parse(p(f))) if (is.call(e) && identical(e[[1L]], as.name("<-")) && is.call(e[[3L]]) && identical(e[[3L]][[1L]], as.name("function"))) eval(e, globalenv())
top_names <- function(f) unlist(lapply(parse(p(f)), function(e) if (is.call(e) && identical(e[[1L]], as.name("<-")) && is.name(e[[2L]])) as.character(e[[2L]]) else NULL))
own <- unique(unlist(lapply(NEW_R, top_names)))
funs <- own[vapply(own, function(n) exists(n, envir = globalenv()) && is.function(get(n, envir = globalenv())), NA)]
ok(length(funs) > 40L, sprintf("%d functions of the new files are examined", length(funs)))
script_names <- unique(unlist(lapply(NEW_R, function(f) { pd <- utils::getParseData(parse(p(f), keep.source = TRUE)); pd$text[pd$token %in% c("SYMBOL", "SYMBOL_FUNCTION_CALL") & pd$parent > 0L] })))
missing_fun <- character(0); missing_var <- character(0)
for (n in funs) {
  g <- codetools::findGlobals(get(n, envir = globalenv()), merge = FALSE)
  for (x in g$functions) if (!exists(x, envir = globalenv())) missing_fun <- c(missing_fun, paste0(n, ": ", x))
  for (x in g$variables) if (!exists(x, envir = globalenv())) missing_var <- c(missing_var, paste0(n, ": ", x))
}
# names that the runner script or the boot guard define at run time, each set at the top level of a file above
runtime <- c("KN_STUDY", "KN_ALLOWED", "KN_OUT", "tab", "out_root", "fc_root", "stagec_root", "fc_base", "ds_root_std", "pop_root_std", "node_root", "hashes", "plugin", "plugins_file", "task_no", "table_file",
             "want_kind", "want_method", "fail", "code_hash_mode")
left <- function(v) v[!(sub("^.*: ", "", v) %in% runtime)]
ok(!length(left(missing_fun)), paste("every function a function calls exists:", paste(left(missing_fun), collapse = "; ")))
ok(!length(left(missing_var)), paste("every variable a function reads exists:", paste(left(missing_var), collapse = "; ")))

# ---- 2. the marked copies ---------------------------------------------------------------------------------------------------------------------------
strip_marked <- function(x) {
  keep <- rep(TRUE, length(x)); inside <- FALSE
  for (i in seq_along(x)) {
    if (grepl("^\\s*# L2D-A4c change \\(begin", x[i])) inside <- TRUE
    if (inside || grepl("# L2D-A4c change", x[i], fixed = TRUE)) keep[i] <- FALSE
    if (grepl("^\\s*# L2D-A4c change \\(end\\)", x[i])) inside <- FALSE
  }
  stopifnot(!inside)
  x[keep]
}
subsequence_misses <- function(a, b) { j <- 0L; miss <- character(0); for (line in a) { k <- which(b == line); k <- k[k > j]; if (length(k)) j <- k[1L] else miss <- c(miss, line) }; miss }
for (pair in list(c("R/kn_l2d_a4c_fc_plugins.R", "R/kn_l2d_cpl_fc_plugins_Ver3.R"), c("R/kn_l2d_a4c_fc_task.R", "R/kn_l2d_cpl_fc_task_Ver3.R"))) {
  new <- readLines(p(pair[1L])); orig <- readLines(p(pair[2L])); rest <- strip_marked(new); miss <- subsequence_misses(rest, orig)
  ok(length(rest) > 30L && !length(miss), sprintf("%s: the %d unmarked lines are lines of %s in the same order (%d are not%s)", pair[1L], length(rest), pair[2L], length(miss), if (length(miss)) paste0(": ", substr(miss[1L], 1L, 160L)) else ""))
}

# L2D-A4c fix1 (begin)
# fix round L2D_A4_2.1a_fix: every second version differs from the first only in lines marked `L2D-A4c fix1`, and every first version is unchanged (its sha256 in the first code list)
strip_fix <- function(x) {
  keep <- rep(TRUE, length(x)); inside <- FALSE
  for (i in seq_along(x)) {
    if (grepl("^\\s*# L2D-A4c fix1 \\(begin", x[i])) { stopifnot(!inside); inside <- TRUE }
    if (inside || grepl("# L2D-A4c fix1", x[i], fixed = TRUE)) keep[i] <- FALSE
    if (grepl("^\\s*# L2D-A4c fix1 \\(end\\)", x[i])) { stopifnot(inside); inside <- FALSE }
  }
  stopifnot(!inside)
  x[keep]
}
v1 <- readLines(p("results_local/l2d_a4_dev/code_set_a4c_run_v1.txt")); v1_paths <- sub("^[0-9a-f]{64}  ", "", v1)
ok(identical(unname(vapply(p(v1_paths), function(f) digest::digest(file = f, algo = "sha256"), "")), substr(v1, 1L, 64L)), sprintf("the %d files of the first code list are unchanged", length(v1)))
second <- c(sprintf("R/kn_l2d_a4c_%s_Ver2.R", c("checks", "fc_checks")), sprintf("hpc/l2d_a4c_%s_Ver2.sh", c("gate", "submit", "array_task", "job", "job_submit", "fc_submit", "fc_array_task")),
            "R/tests/kn_l2d_a4c_test_mirror_Ver2.R", "R/tests/test_kn_l2d_a4c_chain_Ver2.R", "R/tests/test_kn_l2d_a4c_static_Ver2.R", "R/tests/l2d_a4c_fake_sbatch_Ver2.sh")
first <- sub("_Ver2([.][a-zA-Z]+)$", "\\1", second); first <- sub("(chain|static|fake_sbatch)([.][a-zA-Z]+)$", "\\1_Ver1\\2", first)
for (i in seq_along(second)) {
  new <- readLines(p(second[i])); orig <- readLines(p(first[i])); rest <- strip_fix(new); miss <- subsequence_misses(rest, orig)
  ok(first[i] %in% v1_paths && length(rest) > 5L && length(rest) < length(new) && !length(miss),
     sprintf("%s: the %d unmarked lines are lines of %s in the same order (%d are not%s)", second[i], length(rest), first[i], length(miss), if (length(miss)) paste0(": ", substr(miss[1L], 1L, 160L)) else ""))
}
# L2D-A4c fix1 (end)
# ---- 3. static checks and bash -n ---------------------------------------------------------------------------------------------------------------------
old <- setwd(study)
for (s in NEW_SH) ok(system2("bash", c("-n", s)) == 0L, paste("bash -n", s))
# L2D-A4c fix1 (begin)
tests <- c("R/tests/kn_l2d_a4c_test_mirror_Ver2.R", "R/tests/test_kn_l2d_a4c_chain_Ver2.R", "R/tests/test_kn_l2d_a4c_tables_Ver1.R", "R/tests/test_kn_l2d_a4c_static_Ver2.R", "R/tests/l2d_a4c_fake_sbatch_Ver2.sh")
# L2D-A4c fix1 (end)
o <- suppressWarnings(system2("bash", c("scripts/kn_static_check.sh", NEW_R, NEW_SH, tests), stdout = TRUE, stderr = TRUE))
ok(is.null(attr(o, "status")), paste("scripts/kn_static_check.sh exits 0 on the new files:", paste(utils::tail(o, 4L), collapse = " | ")))
o <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", "R/kn_split_guard_check.R", NEW_R), stdout = TRUE, stderr = TRUE))
scanned <- suppressWarnings(as.integer(sub(".*scanned ([0-9]+) R file.*", "\\1", grep("scanned [0-9]+ R file", o, value = TRUE)[1L])))
ok(is.null(attr(o, "status")) && !is.na(scanned) && scanned == length(NEW_R), paste("the split-guard check exits 0 and scanned the 9 new R files:", paste(utils::tail(o, 3L), collapse = " | ")))   # L2D-A4c fix1
setwd(old)

# ---- 4. the code list ----------------------------------------------------------------------------------------------------------------------------------
# L2D-A4c fix1 (begin)
x <- readLines(p("results_local/l2d_a4_dev/code_set_a4c_run_v2.txt")); paths <- sub("^[0-9a-f]{64}  ", "", x)
ok(all(c(second, "R/tests/test_kn_l2d_a4c_tables_Ver1.R") %in% paths) && !any(first %in% paths), "the new code list holds the second versions and none of the files they replace")
# L2D-A4c fix1 (end)
ok(length(x) > 40L && all(grepl("^[0-9a-f]{64}  [^ ]+$", x)) && !anyDuplicated(paths) && all(file.exists(p(paths))), sprintf("the code list holds %d existing files, each once", length(x)))
ok(identical(unname(vapply(p(paths), function(f) digest::digest(file = f, algo = "sha256"), "")), substr(x, 1L, 64L)), "every listed sha256 is the file's")
ok(all(c(NEW_R, NEW_SH) %in% paths), "every new R and shell file is in the list")
named_in <- function(f) {
  l <- readLines(p(f), warn = FALSE); l <- sub("^\\s*#.*$", "", l); l <- sub("\\s#\\s.*$", "", l)
  n <- unlist(regmatches(l, gregexpr("[A-Za-z0-9_./-]+\\.(R|sh|patch|cpp)\\b|qos_xlarge_v2/sbatch", l, perl = TRUE)))
  unique(basename(n))
}
dirs <- c("R", "hpc", "scripts", "landscape/code", "hpc/qos_xlarge_v2")
absent <- character(0)
for (f in paths[!startsWith(paths, "R/tests/")]) for (b in named_in(f)) for (d in dirs) if (file.exists(p(d, b)) && !(paste0(d, "/", b) %in% paths)) absent <- c(absent, paste0(f, " -> ", d, "/", b))
absent <- absent[!grepl("-> hpc/verify_sif[.]sh$", absent)]      # hpc/env.sh names it in a message only; it is not sourced by a job
ok(!length(absent), paste("no listed file names an unlisted study file in its code:", paste(utils::head(absent, 6L), collapse = "; ")))
cat(sprintf("\n%d passed, %d failed\n", n_ok, fails)); quit(status = if (fails > 0L) 1L else 0L)
