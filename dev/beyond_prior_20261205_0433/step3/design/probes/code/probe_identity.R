# W3.1 probe check (exploratory): the scratch library with no probe option against the saved Mac fit of lib_bp
# (checks/w11/out/i1/bp_unset, W1.1's local identity check), same data set, same arguments.
study <- normalizePath("."); id <- commandArgs(TRUE)[[1L]]
new <- readRDS(file.path(study, "step3/design/probes/out/fits/unset", paste0(id, ".rds")))$fit
old <- readRDS(file.path(study, "checks/w11/out/i1/bp_unset", paste0(id, ".rds")))
old <- if (!is.null(old$fit)) old$fit else old
strip <- function(f) { f$diagnostics$seconds <- NULL; f }
cat("identical (whole fit without seconds):", identical(strip(new), strip(old)), "\n")
cat("identical summary:", identical(new$summary, old$summary), " posterior:", identical(new$posterior, old$posterior),
    " trend:", identical(new$trend, old$trend), "\n")
cat("max |difference| relative fitness:", max(abs(new$summary$relative_fitness - old$summary$relative_fitness)),
    " objective:", new$diagnostics$objective - old$diagnostics$objective, " history:", new$diagnostics$history, old$diagnostics$history,
    " convergence:", new$diagnostics$convergence, old$diagnostics$convergence, "\n")
