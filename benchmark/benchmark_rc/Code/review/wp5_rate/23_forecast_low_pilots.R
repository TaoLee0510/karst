# Select timing rows separately by true-rate group, low rate and design.
# For Salehi, rank eligible windows by the size of their frozen fit record.
# Each row carries its stratum size for the cost estimate.
home <- Sys.getenv("ROUND_HOME")
rc <- Sys.getenv("RC_HOME")
Sys.setenv(RC_UPSTREAM = Sys.getenv("RC_FROZEN"))
source(file.path(rc, "Code", "patch", "rc_paths.R"))
root <- file.path(home, "tasks", "forecast_rate_low")
for (group in c("simulation", "salehi")) {
  d <- utils::read.delim(file.path(root, paste0(group, ".tsv")))
  path <- ifelse(d$source == "abm", file.path(rc_fig2d_truth, "step2"), file.path(rc_fig2d_misseg, "beta_fixed"))
  sim_fit <- file.path(path, "fits", d$source, d$input, d$design, "karst", "minobs_10", "karst_fit.Rds")
  salehi_fit <- file.path(rc_round, "fits", "salehi", d$input, "ends", "karst", "minobs_10", "karst_fit.Rds")
  bytes <- file.size(ifelse(d$source == "salehi", salehi_fit, sim_fit))
  ok <- which(is.finite(bytes) & bytes > 0)
  by_rate <- if (group == "simulation") paste(d$source, d$true_beta, d$multiple, d$design) else as.character(d$multiple)
  strata <- split(ok, by_rate[ok])
  if (group == "salehi") {
    strata <- unlist(lapply(strata, function(i) {
      i <- i[order(bytes[i], d$input[i])]
      split(i, ceiling(seq_along(i) * 3 / length(i)))
    }), recursive = FALSE)
  }
  pilot <- lapply(strata, function(i) {
    i <- i[order(bytes[i], d$input[i])]
    i[ceiling(length(i) / 2)]
  })
  idx <- unlist(pilot, use.names = FALSE)
  stopifnot(!anyDuplicated(idx), length(idx) > 0L)
  out <- cbind(index = idx - 1L, represented = lengths(strata), array_tasks = nrow(d),
               no_frozen_fit = nrow(d) - length(ok), d[idx, ])
  utils::write.table(out, file.path(root, paste0("pilot_", group, ".tsv")), sep = "\t", quote = FALSE,
                     row.names = FALSE)
  cat(group, nrow(d), "tasks,", length(ok), "frozen fits,", nrow(out), "timing rows\n")
}
