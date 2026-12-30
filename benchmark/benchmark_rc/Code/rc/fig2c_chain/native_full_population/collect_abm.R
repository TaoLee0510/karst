# Step `nfp_collect`: check every ABM replicate of the task table and average
# the five seeds per window and policy. Ported from the old collect_abm.R
# (which expected 350 files); the expected files come from
# alfak_windows/tasks/nfp_abm.tsv. A missing replicate stops the step.
#
#   Rscript native_full_population/collect_abm.R -
#
# Writes native_full_population/abm_forecasts.rds.

chain_dir <- dirname(dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1]))))
source(file.path(chain_dir, "R", "common.R"))
step <- "nfp_collect"
inputs <- f2c_need(c(file.path(F2C$aw, "windows.tsv"), file.path(F2C$tasks, "nfp_abm.tsv"),
                     file.path(F2C$nfp, "native_forecasts.rds")))
outputs <- file.path(F2C$nfp, "abm_forecasts.rds")
f2c_skip_if_done(step)

windows <- f2c_read_tsv(inputs[1])
tasks <- f2c_read_tsv(inputs[2])
stopifnot(identical(tasks$id, seq_len(nrow(tasks))), setequal(tasks$window, windows$window))
collection <- lapply(seq_len(nrow(tasks)), function(i) {
  t <- tasks[i, ]
  x <- readRDS(f2c_need(F2C$nfp, "abm_reps", sprintf("rep_%03d.rds", t$id)))
  if (!(identical(x$window, t$window) && identical(x$policy, t$policy) && x$seed == t$seed &&
        all(x$freq > 0) && abs(sum(x$freq) - 1) < 1e-10))
    stop("replicate ", t$id, " does not match its task or is not a distribution", call. = FALSE)
  x
})
average <- function(reps) {
  seeds <- vapply(reps, function(r) as.integer(r$seed), integer(1))
  stopifnot(identical(sort(seeds), F2C_ABM$seeds))
  keys <- unique(unlist(lapply(reps, function(r) names(r$freq)), use.names = FALSE))
  p <- setNames(numeric(length(keys)), keys)
  for (r in reps[order(seeds)]) p[names(r$freq)] <- p[names(r$freq)] + r$freq / length(reps)
  stopifnot(abs(sum(p) - 1) < 1e-10)
  p
}
forecasts <- lapply(windows$window, function(w) {
  rows <- Filter(function(r) r$window == w, collection)
  out <- lapply(split(rows, vapply(rows, `[[`, character(1), "policy")), average)
  stopifnot(setequal(names(out), c("domain", "full")))
  out
})
names(forecasts) <- windows$window
f2c_save_rds(forecasts, outputs)
f2c_mark_done(step, inputs, outputs)
cat(length(collection), "validated replicate files;", length(forecasts), "paired windows\n")
