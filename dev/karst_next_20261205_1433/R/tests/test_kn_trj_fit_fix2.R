# Tests of fix round 2 of step 2.2 after the audit 2.6 (findings 11 and 18). Short: no KARST fit, no data, no plug-in registry, no child process.
#   Rscript R/tests/test_kn_trj_fit_fix2.R
# Finding 11: the runner's defect "the forecast status names are not the row's horizons" (R/kn_trj_task.R, TRJ change 8 and 11) is parsed out of the
#   runner and decided on cases, as R/tests/test_kn_trj_fit_fix1.R does for the plug-in file; a mutant runner without the statement must be caught.
# Finding 18: the forecast plug-ins of the alfak methods no longer list TRJ-B-pairwise and TRJ-B-state_space (karst keeps them, N 4.4); the statement
#   is parsed out of R/kn_trj_plugins.R and evaluated for every method; the unchanged copy R/kn_trj_plugins_r0.R must be caught.
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
fails <- 0L; n_ok <- 0L; n_mut <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
mut <- function(cond, msg) { n_mut <<- n_mut + 1L; ok(cond, paste0("MUTATION caught: ", msg)) }
runner <- file.path(study, "R", "kn_trj_task.R")
dtxt <- function(e) paste(deparse(e), collapse = " ")
kids <- function(e) Filter(Negate(is.null), lapply(seq_along(e), function(i) tryCatch(if (is.call(e[[i]])) e[[i]] else NULL, error = function(err) NULL)))   # sub-calls; an empty argument (x[, 1]) is skipped

cat("== finding 11: the status names must be the row's horizons ==\n")
# the statements of a runner file (top-level calls of the file, and the inside of every `{` block below it) that are an `if` with this defect
find_stmts <- function(exprs, pred) {
  hits <- list()
  walk <- function(e) {
    if (is.call(e)) {
      if (identical(e[[1L]], as.name("if")) && isTRUE(pred(e))) hits[[length(hits) + 1L]] <<- e
      for (a in kids(e)) walk(a)
    }
  }
  for (e in exprs) walk(e)
  hits
}
is_names_check <- function(e) grepl("names\\(res\\$status\\)", dtxt(e[[2L]])) && grepl("hz", dtxt(e[[2L]])) && grepl("fail\\(", dtxt(e[[3L]])) && grepl("not the row's horizons", dtxt(e[[3L]]), fixed = TRUE)
# decision(exprs): function(status, hz) -> the exit code the statement stops with, or NA when it lets the row pass; NULL when the statement is not in the file once
decision <- function(exprs) {
  hit <- find_stmts(exprs, is_names_check)
  if (length(hit) != 1L) return(NULL)
  function(status, hz) {
    env <- new.env(parent = globalenv())
    env$row <- list(row_id = "r1"); env$res <- list(status = status); env$hz <- hz
    env$fail <- function(msg, code, class = NULL) stop(structure(class = c("kn_run2_fail", "error", "condition"), list(message = msg, call = NULL, exit = code)))
    r <- tryCatch({ eval(hit[[1L]], env); NA_integer_ }, kn_run2_fail = function(e) e$exit)
    r
  }
}
st <- function(nm, v = "ok") stats::setNames(rep(v, length(nm)), nm)
battery <- function(d) {                # TRUE when every case is decided as the note requires (exit 1 on a mismatch, none on the right names)
  !is.null(d) &&
    is.na(d(st(c("26", "52", "78", "104")), c("26", "52", "78", "104"))) &&                       # case B horizons
    is.na(d(st(c("26", "52", "78", "104", "130", "156"), "engine error"), as.character(26 * (1:6)))) &&   # case A, a failed row with the right names
    identical(d(st(c("26", "52", "78")), c("26", "52", "78", "104")), 1L) &&                       # a name missing
    identical(d(st(c("26", "52", "78", "104", "130")), c("26", "52", "78", "104")), 1L) &&         # a name too many
    identical(d(st(c("52", "26", "78", "104")), c("26", "52", "78", "104")), 1L) &&                # order differs
    identical(d(st(c("26", "52", "78", "105")), c("26", "52", "78", "104")), 1L) &&                # a wrong name
    identical(d(st(c("11", "26", "70")), c("26", "52", "78", "104")), 1L) &&                       # the repro horizons on a case B row
    identical(d(stats::setNames(rep("ok", 4L), NULL), c("26", "52", "78", "104")), 1L)             # no names at all
}
d_run <- decision(parse(runner))
ok(!is.null(d_run), "the statement is found exactly once in the runner R/kn_trj_task.R")
ok(battery(d_run), "the statement of the runner passes the right names and stops with exit 1 on a missing, extra, reordered, wrong or absent name (eight cases)")
src <- readLines(runner)
i_chk <- grep("identical(names(res$status), hz)", src, fixed = TRUE)
ok(length(i_chk) == 1L && grepl("not the row's horizons", src[i_chk], fixed = TRUE), "the check `identical(names(res$status), hz)` and its defect text are on one line of the runner")
mutant <- src[-i_chk]                    # mutation 1: the check is removed
mut(is.null(decision(parse(text = mutant))) && !battery(decision(parse(text = mutant))), "a runner without the statement is caught (the statement is not found, the battery fails)")
mutant2 <- sub("if (!identical(names(res$status), hz))", "if (FALSE)", src[i_chk], fixed = TRUE)   # mutation 2: the condition never holds
mut(length(i_chk) == 1L && !grepl("identical(names(res$status), hz)", mutant2, fixed = TRUE) && !battery(decision(parse(text = replace(src, i_chk, mutant2)))), "a runner whose condition never holds is caught")
mutant3 <- sub("identical(names(res$status), hz)", "length(names(res$status)) == length(hz)", src[i_chk], fixed = TRUE)   # mutation 3: only the number of names is compared
mut(!battery(decision(parse(text = replace(src, i_chk, mutant3)))), "a runner that compares only the number of status names is caught")
ok(any(grepl("hz <- as.character(hz_days)", src, fixed = TRUE)), "the horizons the status is compared with are the row's (hz <- as.character(hz_days))")

cat("== finding 18: the alfak forecast plug-ins do not list the karst-only variants ==\n")
parse_variants_stmt <- function(file) {
  out <- list()
  walk <- function(e) { if (is.call(e)) { if (identical(e[[1L]], as.name("<-")) && grepl("^p\\$variants", dtxt(e[[2L]]))) out[[length(out) + 1L]] <<- e; for (a in kids(e)) walk(a) } }
  for (e in parse(file)) walk(e)
  out
}
fc_variants <- local({                    # KTRJ$fc_variants as written in R/kn_trj_lib.R (the argument `fc_variants` of the list that KTRJ is made from)
  v <- NULL
  w <- function(e) { if (is.call(e)) { if (identical(e[[1L]], as.name("<-")) && identical(dtxt(e[[2L]]), "KTRJ") && is.call(e[[3L]])) v <<- eval(as.list(e[[3L]])[["fc_variants"]]); for (a in kids(e)) w(a) } }
  for (e in parse(file.path(study, "R", "kn_trj_lib.R"))) w(e)
  v })
ok(is.character(fc_variants) && "TRJ-B-pairwise" %in% fc_variants && "TRJ-BC" %in% fc_variants, "KTRJ$fc_variants is read from R/kn_trj_lib.R (seven names)")
variants_of <- function(file, method) {
  s <- parse_variants_stmt(file); if (length(s) != 1L) return(NULL)
  env <- new.env(parent = globalenv()); env$KR2 <- list(references = c("ref_neutral", "ref_true_landscape")); env$KTRJ <- list(fc_variants = fc_variants); env$method <- method
  env$p <- list(); eval(s[[1L]], env); env$p$variants
}
f_new <- file.path(study, "R", "kn_trj_plugins.R"); f_old <- file.path(study, "R", "kn_trj_plugins_r0.R")
bad <- c("TRJ-B-pairwise", "TRJ-B-state_space")
ok(!is.null(variants_of(f_new, "karst")), "the statement `p$variants <- ...` is found exactly once in R/kn_trj_plugins.R")
ok(setequal(variants_of(f_new, "karst"), setdiff(fc_variants, "TRJ-BC")), "karst: all forecast variants but TRJ-BC (the two series variants stay)")
for (m in c("alfak-dev", "alfak-main")) {
  v <- variants_of(f_new, m)
  ok(setequal(v, c("TRJ-A", "TRJ-B", "TRJ-C", "TRJ-A-repro")) && !any(bad %in% v), paste0(m, ": TRJ-A, TRJ-B, TRJ-C, TRJ-A-repro; neither TRJ-B-pairwise nor TRJ-B-state_space"))
}
ok(identical(variants_of(f_new, "ref_neutral"), c("TRJ-A", "TRJ-BC", "TRJ-A-repro")) && identical(variants_of(f_new, "ref_true_landscape"), c("TRJ-A", "TRJ-BC", "TRJ-A-repro")), "the references keep TRJ-A, TRJ-BC, TRJ-A-repro")
mut(!is.null(variants_of(f_old, "alfak-dev")) && any(bad %in% variants_of(f_old, "alfak-dev")), "the unchanged copy R/kn_trj_plugins_r0.R lists the two karst-only variants for alfak-dev and is caught")
ok(identical(digest::digest(file = f_old, algo = "sha256"), "7cc0149bb48ca0f9667e087593e392b00a14cce850347e59100d01739e7ff8f0"), "R/kn_trj_plugins_r0.R is the unchanged copy of the plug-in file before this round (sha256 7cc0149b...)")

cat(sprintf("\n%d passed, %d failed (%d of the passed are mutation tests: the mutant was caught)\n", n_ok, fails, n_mut))
if (fails > 0L) quit(status = 1L)
