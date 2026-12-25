# Local test of the failure branch (PLAN.md; the HPC failure does not reproduce
# on the Mac): the patched sparse_joint_optimise_scales() from src_patch/ is put
# into the locally built karst (lib/), and the gradient is made NaN at its 5th
# call, so the first nlminb run stops with "NA/NaN gradient evaluation". Checks
# that every mode records the error (check$nlminb_error) and which stage it
# ends in. Rscript R/test_record.R
.libPaths(c("lib", .libPaths()))
suppressPackageStartupMessages(library(karst))
ns <- asNamespace("karst")
src <- new.env(parent = ns)
sys.source("src_patch/R/sparse-joint-convergence.R", envir = src)
unlockBinding("sparse_joint_optimise_scales", ns)
assign("sparse_joint_optimise_scales", src$sparse_joint_optimise_scales, envir = ns)
environment(ns$sparse_joint_optimise_scales) <- ns
lockBinding("sparse_joint_optimise_scales", ns)
dataset <- readRDS("data_cache/datasets/heldout_L62_P01_shift_500_700_360d.rds")
counts <- dataset$counts
storage.mode(counts) <- "integer"
calls <- new.env()
suppressMessages(trace("sparse_joint_optimise_scales", where = ns, print = FALSE,
  tracer = quote({ .n <- 0L; .g <- objective$gr
                   objective$gr <- function(p) { .n <<- .n + 1L; if (.n == 5L) rep(NaN, length(p)) else .g(p) } }),
  exit = quote(calls$last <- returnValue()$check)))
for (mode in c("fallback", "restart", "search")) {
  options(karst.nlminb_failure = mode)
  fit <- karst::fit_sparse_joint(counts, dt = dataset$interval, beta = dataset$beta, birth_rate = 1,
                                 min_cn = 1L, max_cn = 8L, initial_state = "free")
  ch <- calls$last
  cat(sprintf("%-8s stage %-20s error recorded: %-5s (%s)  mode %s  convergence %d\n", mode, ch$stage,
              !is.null(ch$nlminb_error), paste(ch$nlminb_error, collapse = "; "), ch$nlminb_failure,
              fit$diagnostics$convergence))
  stopifnot(!is.null(ch$nlminb_error), identical(ch$nlminb_failure, mode))
}
cat("all modes record the error\n")
