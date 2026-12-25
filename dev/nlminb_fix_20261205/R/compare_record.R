# Bit-identity of the record-only patch, locally (PLAN.md; the Mac does not
# reproduce the HPC failure, so a failure is also forced): own datasets fitted
# as the round fits them, with lib_base (karst 50e5889) or lib_record, plain and
# with the gradient made NaN at the 5th call of each scale optimisation.
# Rscript R/compare_record.R LIB OUT.rds ; then Rscript R/compare_record.R compare
args <- commandArgs(TRUE)
datasets <- data.frame(
  id = c("heldout_L62_P01_shift_500_700_360d", "heldout_L76_P01_shift_3000_100_360d", "heldout_L43_P01_long_500_700_1080d",
         "heldout_L71_P01_shift_500_700_360d", "heldout_L24_P01_shift_500_700_360d", "heldout_L75_P01_unbalanced_3000_100_360d"),
  state = rep(c("free", "balance"), each = 3), stringsAsFactors = FALSE)
if (args[[1L]] != "compare") {
  .libPaths(c(args[[1L]], .libPaths()))
  suppressPackageStartupMessages(library(karst))
  ns <- asNamespace("karst")
  out <- list()
  for (forced in c(FALSE, TRUE)) {
    if (forced) {
      suppressMessages(trace("sparse_joint_optimise_scales", where = ns, print = FALSE,
        tracer = quote({ .n <- 0L; .g <- objective$gr
                         objective$gr <- function(p) { .n <<- .n + 1L; if (.n == 5L) rep(NaN, length(p)) else .g(p) } })))
    }
    for (i in seq_len(nrow(datasets))) {
      if (forced && !datasets$id[i] %in% datasets$id[c(1, 4)]) next
      d <- readRDS(file.path("data_cache/datasets", paste0(datasets$id[i], ".rds")))
      counts <- d$counts
      storage.mode(counts) <- "integer"
      nodes <- readRDS(file.path("data_cache/nodes", paste0(datasets$id[i], ".rds")))
      fit <- suppressWarnings(karst::fit_sparse_joint(counts, dt = d$interval, beta = d$beta, birth_rate = 1,
                                                      min_cn = 1L, max_cn = 8L, initial_state = datasets$state[i]))
      p <- stats::predict(fit, nodes$karyotype)
      out[[paste(datasets$id[i], datasets$state[i], if (forced) "forced" else "plain")]] <- list(
        prediction = p, diagnostics = fit$diagnostics[c("convergence", "objective", "posterior_objective", "history",
                                                         "history_profile", "optimisation")])
      cat(datasets$id[i], datasets$state[i], forced, "\n")
    }
  }
  saveRDS(out, args[[2L]])
} else {
  a <- readRDS("report/compare_base.rds")
  b <- readRDS("report/compare_record.rds")
  stopifnot(identical(names(a), names(b)))
  for (k in names(a)) {
    pa <- a[[k]]$prediction; pb <- b[[k]]$prediction
    da <- a[[k]]$diagnostics; db <- b[[k]]$diagnostics
    oa <- da$optimisation; ob <- db$optimisation
    extra_opt <- setdiff(names(ob), names(oa))
    extra_prof <- setdiff(names(db$history_profile), names(da$history_profile))
    ob <- ob[names(oa)]
    hb <- if (is.null(db$history_profile)) NULL else db$history_profile[names(da$history_profile)]
    same <- identical(pa, pb) && identical(da[c("convergence", "objective", "posterior_objective", "history")],
                                           db[c("convergence", "objective", "posterior_objective", "history")]) &&
      identical(oa, ob) && identical(da$history_profile, hb)
    cat(sprintf("%-55s identical: %-5s  added: %s %s\n", k, same,
                if (length(extra_opt)) paste0(extra_opt, " = \"", db$optimisation$nlminb_error, "\"") else "none",
                if (length(extra_prof)) paste0("history_profile$", extra_prof, " = ",
                                               paste(db$history_profile[[extra_prof]], collapse = ",")) else ""))
  }
}
