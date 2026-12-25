# W3.1 probe of K1d (EXPLORATORY, Mac; not a result). No scale search: two conditional posterior modes per data
# set, at the saved fit's scales and history, by karst:::sparse_joint_rebuild() with the prior of every major
# unseen at the first time point replaced by a pin N(zeta_pin, 0.01^2):
#   "bound": zeta_pin = log(-log(0.05))  (an expected 3.0 cells in the first sample: a zero count has probability 0.05)
#   "new"  : zeta_pin = -40              (no cell at the first time point: only influx during the interval)
#   Rscript step3/design/probes/code/probe_k1d.R <dataset_id> <path of a saved fit, relative to the study>
a <- commandArgs(TRUE); id <- a[[1L]]; path <- a[[2L]]
study <- normalizePath("."); probes <- file.path(study, "step3", "design", "probes")
drv <- normalizePath(file.path(study, "..", "driver_landscape_20261204_1610"))
.libPaths(c(file.path(probes, "lib"), .libPaths())); suppressPackageStartupMessages(library(karst)); k <- asNamespace("karst")
x <- readRDS(file.path(study, path)); fit <- if (!is.null(x$fit)) x$fit else x
ds <- readRDS(file.path(drv, "results/step1/datasets", paste0(id, ".rds")))
st <- fit$summary; n <- nrow(st)
U <- which(st$major & st$count_t0 == 0)
stopifnot(length(U) > 0)
pr <- k$sparse_joint_problem(fit$data, fit$settings)
total <- pr$total; self <- 2 * exp(pr$kernel$log_self) - 1
scenario <- function(pin) {
  m <- pr$tmb_data$zeta_prior_mean; s <- pr$tmb_data$zeta_prior_sd
  m[U] <- pin; s[U] <- 0.01
  f2 <- fit; f2$posterior$zeta[U] <- pin        # the inner search starts from the stored mode with the pinned states at the pin
  t0 <- proc.time()[["elapsed"]]
  rb <- tryCatch(k$sparse_joint_rebuild(f2, zeta_prior_mean = m, zeta_prior_sd = s), error = function(e) e)
  if (inherits(rb, "error")) return(list(error = conditionMessage(rb)))
  sol <- rb$solver; gi <- which(sol$names == "g")
  g <- sol$mode[gi]; gsd <- sqrt(sol$variance(gi))
  fitness <- self * exp(g)
  rel <- k$sparse_joint_relative(sol, gi, fitness, gsd, ifelse(st$major, total, 0))
  cal <- k$sparse_joint_calibrate(rel$sd, rel$mean, st$shell, fit$trend$birth_rate, fit$trend$calibration, observed = rowSums(pr$used) > 0)
  list(rel = rel$mean, sd_model = rel$sd, sd = cal, zeta = sol$mode[sol$names == "zeta"], expected_t1 = sol$expected_t1, value = sol$value,
       restart = !is.null(sol$restart), seconds = proc.time()[["elapsed"]] - t0)
}
B <- scenario(log(-log(0.05))); N <- scenario(-40)
if (!is.null(B$error) || !is.null(N$error)) { cat("bound:", B$error, "\nnew:", N$error, "\n"); quit(status = 0) }
w <- ifelse(st$major, total, 0); truth <- ds$nodes$truth_rate[match(st$karyotype, ds$nodes$karyotype)]
truth_rel <- truth - sum(w * truth) / sum(w)
f0 <- ds$truth$frequency_t0[st$karyotype]; f0[is.na(f0)] <- 0
out <- data.frame(dataset_id = id, karyotype_index = U, count_t1 = st$count_t1[U], true_expected_t0 = signif(f0[U] * sum(ds$counts[, 1L]), 3),
                  fitted_expected_t0 = signif(st$expected_t0[U], 3), truth = round(truth_rel[U], 4), fit = round(st$relative_fitness[U], 4), fit_sd = round(st$relative_sd[U], 4),
                  bound = round(B$rel[U], 4), bound_sd = round(B$sd[U], 4), new = round(N$rel[U], 4), new_sd = round(N$sd[U], 4),
                  expected_t1_bound = round(B$expected_t1[U], 1), expected_t1_new = round(N$expected_t1[U], 1))
out$in_bracket <- out$truth >= out$bound & out$truth <= out$new
out$in_bracket_sd <- out$truth >= out$bound - 1.96 * out$bound_sd & out$truth <= out$new + 1.96 * out$new_sd
cat(id, ": interval", ds$interval, "; history", fit$diagnostics$history, "; code", fit$diagnostics$convergence, "; seconds bound/new", round(B$seconds, 1), round(N$seconds, 1),
    "; inner restart", B$restart, N$restart, "\n")
op <- options(width = 250); print(out[-1], row.names = FALSE); options(op)
file <- file.path(probes, "out", "probe_k1d.tsv")
utils::write.table(out, file, sep = "\t", quote = FALSE, row.names = FALSE, col.names = !file.exists(file), append = file.exists(file))
