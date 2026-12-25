# test_kn_l2d_a4o_static.R -- the static checks of the new files of line L2d, amendment 4, step 1.2 part a: every marked copy against its original, unresolved global names, loading each script alone,
# scripts/kn_static_check.sh, the split-guard check and `bash -n`. It reads code only.
#   Rscript R/tests/test_kn_l2d_a4o_static.R
suppressPackageStartupMessages(library(digest))
args_ <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args_[grep("^--file=", args_)])))
study <- normalizePath(file.path(here, "..", ".."))
rscript <- file.path(R.home("bin"), "Rscript")
n_ok <- 0L; fails <- 0L
ok <- function(cond, msg) { if (isTRUE(cond)) { n_ok <<- n_ok + 1L; cat("PASS", msg, "\n") } else { fails <<- fails + 1L; cat("FAIL", msg, "\n") }; flush(stdout()) }
rl <- function(f) readLines(if (startsWith(f, "/")) f else file.path(study, f), warn = FALSE)

MARK <- "L2D-A4o change"
pairs <- rbind(
  c("R/kn_l2d_a4o_plugins.R", "R/kn_l2d_s6_plugins_Ver2.R"), c("R/kn_l2d_a4o_checks.R", "R/kn_l2d_s6_checks_Ver2.R"), c("R/kn_l2d_a4o_tasks.R", "R/kn_l2d_s6_tasks_Ver3.R"),
  c("R/kn_l2d_a4o_fc_lib.R", "R/kn_l2d_s6_fc_lib.R"), c("R/kn_l2d_a4o_fc_plugins.R", "R/kn_l2d_s6_fc_plugins.R"), c("R/kn_l2d_a4o_fc_task.R", "R/kn_l2d_s6_fc_task.R"),
  c("R/kn_l2d_a4o_fc_make_tasks.R", "R/kn_l2d_s6_fc_make_tasks_Ver2.R"), c("R/kn_l2d_a4o_fc_checks.R", "R/kn_l2d_s6_fc_score_Ver4.R"),
  c("hpc/l2d_a4o_submit.sh", "hpc/l2d_s6_submit_Ver4.sh"), c("hpc/l2d_a4o_array_task.sh", "hpc/l2d_s6_array_task_Ver4.sh"), c("hpc/l2d_a4o_job.sh", "hpc/l2d_s6_job_Ver4.sh"),
  c("hpc/l2d_a4o_job_submit.sh", "hpc/l2d_s6_job_submit_Ver4.sh"), c("hpc/l2d_a4o_fc_submit.sh", "hpc/l2d_s6_fc_submit_Ver5.sh"), c("hpc/l2d_a4o_fc_array_task.sh", "hpc/l2d_s6_fc_array_task_Ver5.sh"),
  c("hpc/l2d_a4o_fc_prep.sh", "hpc/l2d_s6_fc_prep_Ver4.sh"), c("hpc/l2d_a4o_fc_job.sh", "hpc/l2d_s6_fc_job_Ver5.sh"), c("hpc/l2d_a4o_fc_job_submit.sh", "hpc/l2d_s6_fc_job_submit_Ver5.sh"))

cat("== 1. the marked copies\n")
# as in R/tests/test_kn_l2d_s6_entry_Ver2.R: the longest common subsequence; every line of the new file that is not the original's is marked, and every deletion has a mark at its place
diff_marked <- function(orig_file, new_file, marker = MARK) {
  a <- rl(orig_file); b <- rl(new_file)
  has <- grepl(marker, b); isbeg <- grepl(paste0(marker, " \\(begin"), b); isend <- grepl(paste0(marker, " \\(end\\)"), b)
  depth <- cumsum(isbeg) - cumsum(isend) + isend; marked <- has | depth > 0L
  n <- length(a); m <- length(b); L <- matrix(0, n + 1L, m + 1L); wj <- 1 + 1e-3 * !marked
  for (i in n:1) for (j in m:1) L[i, j] <- max(if (a[i] == b[j]) L[i + 1L, j + 1L] + wj[j] else 0, L[i + 1L, j], L[i, j + 1L])
  i <- 1L; j <- 1L; matched_b <- logical(m); matched_a <- logical(n)
  while (i <= n && j <= m) { if (a[i] == b[j] && abs(L[i, j] - (L[i + 1L, j + 1L] + wj[j])) < 1e-9) { matched_a[i] <- TRUE; matched_b[j] <- TRUE; i <- i + 1L; j <- j + 1L } else if (L[i + 1L, j] >= L[i, j + 1L]) i <- i + 1L else j <- j + 1L }
  unmarked_new <- which(!matched_b & !marked)
  pos_b <- integer(n); pos_b[matched_a] <- which(matched_b)
  prev <- 0L; bad_del <- integer(0); i <- 1L
  while (i <= n) {
    if (matched_a[i]) { prev <- pos_b[i]; i <- i + 1L; next }
    k <- i; while (k <= n && !matched_a[k]) k <- k + 1L
    nxt <- if (k <= n) pos_b[k] else m + 1L
    # a mark strictly between, or both neighbours inside one and the same block (the block says which lines of the original it replaces)
    block <- ifelse(depth > 0L, cumsum(isbeg), 0L)
    inside <- prev > 0L && nxt <= m && block[prev] > 0L && block[prev] == block[nxt]
    if (!inside && !any(marked[seq_len(m) > prev & seq_len(m) < nxt])) bad_del <- c(bad_del, i)
    i <- k
  }
  list(unmarked_new = unmarked_new, bad_del = bad_del, balanced = sum(isbeg) == sum(isend), n_new = sum(!matched_b), kept = sum(matched_a), n_old = n)
}
for (k in seq_len(nrow(pairs))) {
  f <- pairs[k, 1L]; o <- pairs[k, 2L]; r <- diff_marked(o, f)
  h <- digest::digest(file = file.path(study, o), algo = "sha256")
  ok(length(r$unmarked_new) == 0L && length(r$bad_del) == 0L && r$balanced && any(grepl(h, rl(f), fixed = TRUE)),
     sprintf("%s: a marked copy of %s whose sha256 %s is in it (%d new, %d of %d kept, unmarked new %s, unmarked deletions %s)", f, basename(o), substr(h, 1L, 8L), r$n_new, r$kept, r$n_old,
             paste(utils::head(r$unmarked_new, 5L), collapse = ","), paste(utils::head(r$bad_del, 5L), collapse = ",")))
}
tmp <- tempfile(); x <- rl("R/kn_l2d_a4o_fc_plugins.R"); x[grep("^kn_l2d_a4o_fc_forecast_plugin", x) - 2L] <- "# an edit"; x <- c(x, "y <- 1"); writeLines(x, tmp)
ok(length(diff_marked("R/kn_l2d_s6_fc_plugins.R", tmp)$unmarked_new) >= 1L, "made to fail: an unmarked line is found")

cat("== 2. unresolved global names\n")
child <- c(
  'a <- commandArgs(TRUE); study <- a[1]; file <- a[2]; Sys.setenv(KN_STUDY = study); setwd(study)',
  'suppressPackageStartupMessages(library(digest))',
  'txt <- readLines(file.path(study, "R", file), warn = FALSE)',
  'st <- grep("^local\\\\(\\\\{", txt); blk <- if (length(st)) txt[st[length(st)]:length(txt)] else grep("^source\\\\(", txt, value = TRUE)',
  'src <- gsub(\'"\', "", unique(unlist(regmatches(blk, gregexpr(\'"[A-Za-z0-9_]+\\\\.R"\', blk))))); src <- setdiff(src, c(file, "kn_boot_guard.R"))',
  '# a library or plug-in file has no script block: the files its callers source before it',
  'if (!length(st) && !grepl("fc_task", file)) src <- unique(c("kn_run2_lib.R", "kn_split_guard.R", "kn_e2_lib.R", src))',
  'for (f in c("kn_guard.R", src)) if (file.exists(file.path(study, "R", f))) try(source(file.path(study, "R", f)), silent = TRUE)',
  'is_def <- function(e) is.call(e) && identical(e[[1L]], as.name("<-")) && is.name(e[[2L]]) && is.call(e[[3L]]) && identical(e[[3L]][[1L]], as.name("function"))',
  'ex <- parse(file.path(study, "R", file)); own <- vapply(Filter(is_def, as.list(ex)), function(e) as.character(e[[2L]]), "")',
  '# the forecast task runs on source: only its function definitions are taken',
  'if (grepl("fc_task", file)) { KN_STUDY <- study; for (e in Filter(is_def, as.list(ex))) eval(e, globalenv()) } else { r <- try(source(file.path(study, "R", file)), silent = TRUE); if (inherits(r, "try-error")) cat("SRC_ERROR", gsub("\\n", " ", conditionMessage(attr(r, "condition"))), "\\n") }',
  'allf <- Filter(function(n) is.function(get(n, globalenv())) && !is.primitive(get(n, globalenv())), ls(globalenv(), all.names = TRUE))',
  'calls <- lapply(setNames(allf, allf), function(n) intersect(codetools::findGlobals(get(n, globalenv()), merge = TRUE), allf))',
  'reach <- intersect(own, allf); repeat { nxt <- union(reach, unlist(calls[reach])); if (length(nxt) == length(reach)) break; reach <- nxt }',
  'for (n in reach) { g <- codetools::findGlobals(get(n, globalenv()), merge = FALSE); for (nm in unique(c(g$functions, g$variables))) if (!exists(nm, envir = globalenv(), inherits = TRUE)) cat("UNRES", nm, n, "\\n") }',
  'cat("DONE", length(allf), length(own), "\\n")')
cf <- tempfile(fileext = ".R"); writeLines(child, cf)
# Names defined by files that a chain does not load: helpers of other steps (truth, simulator, neighbour code of package E's true-landscape reference), and the variables of fc_task's top level
explained <- c("km_check_truth", "km_component_class", "km_edge_truth", "km_group_of", "km_seed", "rv_grf_style", "rv_landscape_parts", "rv_landscape_parts_cpp", "rv_load_simulators", "kl1e_ol1c_group",
               "kn_run2_stt_format_karyotypes", "kn_run2_stt_one_step_neighbours", "kn_run2_stt_parse_karyotypes", "kn_run2_stt_scoring_nodes")
boot_vars <- c("KN_OUT", "KN_STUDY", "KN_ALLOWED")          # assigned by R/kn_boot_guard.R, which every script sources first
task_vars <- c("tab", "task_no", "table_file", "plugins_file", "plugin", "want_kind", "want_method", "fc_root", "out_root", "ds_root", "pop_root", "node_root", "hashes")
for (f in pairs[grepl("\\.R$", pairs[, 1L]), 1L]) {
  o <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(cf), shQuote(study), shQuote(basename(f))), stdout = TRUE, stderr = TRUE, env = "KN_STUDY="))
  u <- strsplit(grep("^UNRES ", o, value = TRUE), " "); nm <- vapply(u, `[`, "", 2L); by <- vapply(u, `[`, "", 3L)
  bad <- !(nm %in% c(explained, boot_vars, if (grepl("fc_task", f)) task_vars))
  done <- any(grepl("^DONE", o)) && !any(grepl("^SRC_ERROR", o))
  ok(done && !any(bad), sprintf("%s: no unresolved global that its functions can reach%s%s", f, if (length(nm)) sprintf(" (%d explained)", length(unique(nm[!bad]))) else "",
                                if (!done) paste(" -- not loaded:", paste(c(grep("^SRC_ERROR", o, value = TRUE), utils::tail(o, 3L)), collapse = " | ")) else if (any(bad)) paste0(" -- UNRESOLVED ", paste(unique(paste(nm[bad], by[bad], sep = " in ")), collapse = ", ")) else ""))
}

cat("== 3. each script loads alone in a fresh process\n")
for (f in c("R/kn_l2d_a4o_checks.R", "R/kn_l2d_a4o_tasks.R", "R/kn_l2d_a4o_fc_make_tasks.R", "R/kn_l2d_a4o_fc_checks.R")) {
  o <- suppressWarnings(system2(rscript, c("--vanilla", "-e", shQuote(sprintf("source('%s'); cat('LOADED OK\\n')", file.path(study, f)))), stdout = TRUE, stderr = TRUE, env = "KN_STUDY="))
  ok(any(o == "LOADED OK") && is.null(attr(o, "status")), sprintf("%s (%s)", f, paste(utils::tail(o, 2L), collapse = " | ")))
}

cat("== 4. the static check, the split-guard check, bash -n\n")
sh <- c(pairs[grepl("\\.sh$", pairs[, 1L]), 1L], "hpc/l2d_a4o_gate.sh")
rs <- c(pairs[grepl("\\.R$", pairs[, 1L]), 1L])
tests <- c("R/tests/kn_l2d_a4o_test_mirror.R", "R/tests/test_kn_l2d_a4o_fits.R", "R/tests/test_kn_l2d_a4o_fc.R", "R/tests/test_kn_l2d_a4o_static.R")
o <- suppressWarnings(system2("bash", c(file.path(study, "scripts", "kn_static_check.sh"), file.path(study, c(rs, sh))), stdout = TRUE, stderr = TRUE))
ok(is.null(attr(o, "status")) && any(grepl("clean", o)), sprintf("kn_static_check.sh on the %d R files and %d shell scripts: %s", length(rs), length(sh), paste(utils::tail(o, 3L), collapse = " | ")))
o <- suppressWarnings(system2(rscript, c("--vanilla", file.path(study, "R", "kn_split_guard_check.R"), file.path(study, rs)), stdout = TRUE, stderr = TRUE))
ok(is.null(attr(o, "status")) && any(grepl("0 do not", o)), sprintf("kn_split_guard_check.R on the %d R files: %s", length(rs), paste(utils::tail(o, 3L), collapse = " | ")))
ok(all(vapply(c(sh, "R/tests/l2d_a4o_fake_sbatch.sh"), function(f) identical(as.integer(system2("bash", c("-n", shQuote(file.path(study, f))))), 0L), NA)), "bash -n on every new shell script")
ok(all(vapply(c(rs, tests), function(f) !inherits(try(parse(file.path(study, f)), silent = TRUE), "try-error"), NA)), "every new R file parses")
ok(file.access(file.path(study, "hpc", "qos_xlarge_v2", "sbatch"), 1L) == 0L, "the sbatch wrapper is executable")
cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
quit(status = if (fails > 0L) 1L else 0L)
