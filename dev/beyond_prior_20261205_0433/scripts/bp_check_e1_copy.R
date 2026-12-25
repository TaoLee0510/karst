# Compare the runner's copy of bp_parse(), bp_z(), bp_e1_r1() (R/bp_e1_runner.R) with W1.3's R/bp_measures.R (read only).
#   Rscript scripts/bp_check_e1_copy.R      prints "identical" or the functions that differ (then W1.3 changed the rule: the runner's copy
#   must be updated BEFORE the arrays, because the E1 prediction is made in the runner).
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
a <- new.env(); b <- new.env()
sys.source(file.path(study, "R", "bp_e1_runner.R"), envir = a)
src <- parse(file.path(study, "R", "bp_measures.R"))
for (e in src) { if (is.call(e) && identical(as.character(e[[1L]]), "<-") && as.character(e[[2L]])[1L] %in% c("bp_parse", "bp_z", "bp_e1_r1")) eval(e, b) }
same <- vapply(c("bp_parse", "bp_z", "bp_e1_r1"), function(n) identical(deparse(get(n, a)), deparse(get(n, b))), TRUE)
print(same); cat(if (all(same)) "identical" else "DIFFERENT: update R/bp_e1_runner.R", "\n")
