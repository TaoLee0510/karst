# W3.1 probe (exploratory; no scale search): the default model's objective (negative log Laplace marginal
# likelihood, normal coefficient priors) at the scales another fit found, on the same data set and history.
# Question: is the default fit of a data set at a local optimum of its own objective?
#   Rscript step3/design/probes/code/probe_objective_at.R <dataset_id> <label of the probe fit whose scales are tried>
a <- commandArgs(TRUE); id <- a[[1L]]; other_label <- a[[2L]]
study <- normalizePath("."); probes <- file.path(study, "step3", "design", "probes")
.libPaths(c(file.path(probes, "lib"), .libPaths())); suppressPackageStartupMessages(library(karst)); k <- asNamespace("karst")
a0 <- readRDS(file.path(study, "checks/w11/out/i1/bp_unset", paste0(id, ".rds"))); a0 <- if (!is.null(a0$fit)) a0$fit else a0
other <- readRDS(file.path(probes, "out/fits", other_label, paste0(id, ".rds")))$fit
value_at <- function(settings, scales, start = NULL) {
  pr <- k$sparse_joint_problem(a0$data, settings)
  obj <- TMB::MakeADFun(pr$tmb_data, pr$parameters, map = pr$map, random = pr$random, DLL = "karst", silent = TRUE, inner.control = settings$inner_control)
  par <- log(scales[c("dosage", "curvature", "residual")])
  v <- tryCatch(as.numeric(obj$fn(par)), error = function(e) NA_real_)
  c(value = v, min_eigen = k$sparse_joint_inner_min_eigen(obj$env))
}
for (h in unique(c(a0$diagnostics$history, other$diagnostics$history))) {
  s <- a0$settings; s$history <- h
  at_a0 <- value_at(s, a0$trend$scales); at_other <- value_at(s, other$trend$scales)
  cat(sprintf("%s history %g: default objective at the default fit's scales (%.3f, %.3f, %.3f): %.3f (inner min eigen %.4f); at the scales of %s (%.3f, %.3f, %.3f): %.3f (inner min eigen %.4f); difference %.3f\n",
              id, h, a0$trend$scales[["dosage"]], a0$trend$scales[["curvature"]], a0$trend$scales[["residual"]], at_a0[["value"]], at_a0[["min_eigen"]],
              other_label, other$trend$scales[["dosage"]], other$trend$scales[["curvature"]], other$trend$scales[["residual"]], at_other[["value"]], at_other[["min_eigen"]],
              at_other[["value"]] - at_a0[["value"]]))
}
cat("stored: default fit objective", a0$diagnostics$objective, "posterior objective", a0$diagnostics$posterior_objective, "history", a0$diagnostics$history, "\n")
print(a0$diagnostics$history_profile)
