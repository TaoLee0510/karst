# Tests of fix round 1 of step 2.2 (R/kn_trj_task.R, TRJ change 2 (fix 1)): the runner accepts exactly <KN_STUDY>/R/kn_trj_plugins.R for kind fit and exactly
# <KN_STUDY>/R/kn_trj_fc_plugins.R for kind forecast, compared on the full normalized path. Short: no KARST fit, no data. The accepted cases use --code-hash with
# alfak-dev (the Mac's alfakR); the refused cases stop before anything is read. Work files only under trj_local/.
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
work <- file.path(study, "trj_local", "fix1_work"); unlink(work, recursive = TRUE); dir.create(file.path(work, "other", "R"), recursive = TRUE); dir.create(file.path(work, "out"))
fails <- 0L; n_ok <- 0L; n_mut <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
mut <- function(cond, msg) { n_mut <<- n_mut + 1L; ok(cond, paste0("MUTATION caught: ", msg)) }
runner <- file.path(study, "R", "kn_trj_task.R")
child <- function(kind, plugins, method = "alfak-dev", script = runner) {
  e <- c(paste0("KN_STUDY=", study), paste0("KN_OUT=", file.path(work, "out")))
  o <- suppressWarnings(system2("Rscript", c(script, "--code-hash", kind, method, plugins), stdout = TRUE, stderr = TRUE, env = e))
  list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), out = o)
}
refused <- function(r) r$status != 0L && any(grepl("by the full path, and nothing else", r$out))
accepted <- function(r) r$status == 0L && grepl("^[0-9a-f]{64}$", r$out[1L])
copy_other <- function(f) { to <- file.path(work, "other", "R", f); file.copy(file.path(study, "R", f), to, overwrite = TRUE); to }

cat("== the real runner, as a child process ==\n")
ok(accepted(child("fit", "R/kn_trj_plugins.R")), "kind fit accepts R/kn_trj_plugins.R (relative to the study)")
ok(accepted(child("fit", file.path(study, "R", "kn_trj_plugins.R"))), "kind fit accepts the same file by its absolute path")
ok(accepted(child("forecast", "R/kn_trj_fc_plugins.R")), "kind forecast accepts R/kn_trj_fc_plugins.R (the file of step 2.3)")
ok(accepted(child("forecast", file.path(study, "R", "kn_trj_fc_plugins.R"))), "kind forecast accepts the same file by its absolute path")
ok(refused(child("fit", "R/kn_trj_fc_plugins.R")), "kind fit refuses the forecast plug-in file")
ok(refused(child("forecast", "R/kn_trj_plugins.R")), "kind forecast refuses the fit plug-in file")
mut(refused(child("fit", copy_other("kn_trj_plugins.R"))), "a file of the right name (kn_trj_plugins.R) in another folder is refused for kind fit")
mut(refused(child("forecast", copy_other("kn_trj_fc_plugins.R"))), "a file of the right name (kn_trj_fc_plugins.R) in another folder is refused for kind forecast")
mut(refused(child("forecast", copy_other("kn_trj_plugins.R"))), "a file named kn_trj_plugins.R in another folder is refused for kind forecast (the old rule's stub)")
r_dd <- child("fit", "R/../R/kn_trj_plugins.R"); mut(r_dd$status != 0L && !accepted(r_dd), "a path with a .. component is refused")
mut(refused(child("fit", "R/kn_e2_plugins.R")) && refused(child("forecast", "R/kn_e2_plugins.R")), "package E's plug-in file is refused for both kinds")
bad_kind <- { e <- c(paste0("KN_STUDY=", study), paste0("KN_OUT=", file.path(work, "out"))); o <- suppressWarnings(system2("Rscript", c(runner, "--code-hash", "truth", "alfak-dev", "R/kn_trj_plugins.R"), stdout = TRUE, stderr = TRUE, env = e)); !is.null(attr(o, "status")) }
mut(bad_kind, "a kind other than fit and forecast is refused")

cat("== the decision itself, against the old rule (r0) ==\n")
decision <- function(file) {            # the statement of TRJ change 2 as written in a runner file: returns function(plugins_file, want_kind) -> TRUE when it stops
  ex <- parse(file); hit <- NULL
  for (e in ex) if (is.call(e) && identical(e[[1L]], as.name("if")) && grepl("stop\\(", paste(deparse(e), collapse = " ")) && grepl("plugins_file", paste(deparse(e[[2L]]), collapse = " "))) hit <- e
  stopifnot(!is.null(hit))
  function(plugins_file, want_kind) {
    env <- new.env(parent = globalenv()); env$ktrj_norm <- function(p) normalizePath(p, mustWork = FALSE); env$kn_run2_abs <- function(f, study) ifelse(grepl("^/", f), f, file.path(study, f))
    env$KN_STUDY <- study; env$plugins_file <- plugins_file; env$want_kind <- want_kind
    isTRUE(eval(hit[[2L]], env))
  }
}
battery <- function(stops) {            # TRUE when every case is decided as the fix requires
  s <- function(f, k) stops(f, k)
  !s("R/kn_trj_plugins.R", "fit") && !s("R/kn_trj_fc_plugins.R", "forecast") && s("R/kn_trj_fc_plugins.R", "fit") && s("R/kn_trj_plugins.R", "forecast") &&
    s(file.path(work, "other", "R", "kn_trj_plugins.R"), "fit") && s(file.path(work, "other", "R", "kn_trj_fc_plugins.R"), "forecast") && s("R/kn_trj_plugins.R", "truth")
}
d_new <- decision(runner); d_old <- decision(file.path(study, "R", "kn_trj_task_r0.R"))
ok(battery(d_new), "the decision statement of the new runner stops exactly on the wrong file, folder or kind (seven cases)")
mut(!battery(d_old), "the old runner's basename rule (R/kn_trj_task_r0.R) fails the same cases: it accepts a stub of the right name in another folder and refuses the forecast file")
mut(!battery(function(f, k) basename(f) != "kn_trj_plugins.R"), "a mutant that restores the basename check is caught")
ok(identical(digest::digest(file = file.path(study, "R", "kn_trj_task_r0.R"), algo = "sha256"), "b08d2e79097f15a5aebcf8457dfb8c340edd3d1a5f88cd603c0724b30e3adac5"), "R/kn_trj_task_r0.R is the unchanged copy of the runner of step 2.2 (sha256 b08d2e79...)")
unlink(work, recursive = TRUE)
cat(sprintf("\n%d passed, %d failed (%d of the passed are mutation tests: the mutant was caught)\n", n_ok, fails, n_mut))
if (fails > 0L) quit(status = 1L)
