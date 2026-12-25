# W1.1: how exactly a rebuilt fit reproduces the model variance of the relative
# fitness, and on what scale. Written after one fit of check 4 (A1 + E2 with
# max_states 1100) passed the limit of 1e-12 that opt_compare.R sets on the
# absolute difference of that variance.
#
#   Rscript checks/w11/rebuild_precision.R <variant> <dataset_id> [...more pairs]
#
# For each saved fit (out/opt/<variant>/<dataset_id>.rds): the fit is rebuilt
# twice with sparse_joint_rebuild(); the model variance of the relative
# fitness of every state is recomputed from each rebuild and compared with the
# fit's own and with the other rebuild's.
# Writes out/rebuild_precision.txt (appends).

source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "common.R"))
bp_setup("bp")
args <- commandArgs(TRUE)
lines <- character(0)
for (k in seq(1L, length(args), by = 2L)) {
  variant <- args[[k]]; id <- args[[k + 1L]]
  fit <- bp_read("opt", variant, paste0(id, ".rds"))$fit
  summary <- fit$summary
  variance_of <- function() {
    rebuilt <- karst:::sparse_joint_rebuild(fit)
    solver <- rebuilt$solver
    g_index <- which(solver$names == "g")
    relative <- karst:::sparse_joint_relative(solver, g_index, summary$fitness_mean, summary$log_birth_sd,
                                              ifelse(summary$major, rebuilt$problem$total, 0))
    list(variance = relative$sd^2, g_variance = solver$variance(g_index), reference = relative$reference$variance)
  }
  first <- variance_of()
  second <- variance_of()
  stored <- summary$relative_sd_model^2
  difference <- abs(first$variance - stored)
  worst <- which.max(difference)
  # The three terms whose sum the variance is: fitness^2 x var(g), the
  # reference's variance, and minus twice their covariance.
  term <- summary$fitness_mean^2 * first$g_variance
  lines <- c(lines,
    sprintf("%s on %s: %d states, %d majors", variant, id, nrow(summary), sum(summary$major)),
    sprintf("  model variance of the relative fitness, fit against rebuild: largest absolute difference %.3g, at state %s (major: %s, cells %g -> %g)",
            max(difference), summary$karyotype[[worst]], summary$major[[worst]], summary$count_t0[[worst]],
            summary$count_t1[[worst]]),
    sprintf("  there: variance %.6g (sd %.4g); relative difference %.3g", stored[[worst]], sqrt(stored[[worst]]),
            difference[[worst]] / stored[[worst]]),
    sprintf("  largest relative difference over the states with a variance above 1e-8: %.3g; variances range from %.3g to %.3g (median %.3g)",
            max((difference / stored)[stored > 1e-8]), min(stored), max(stored), stats::median(stored)),
    sprintf("  the terms that nearly cancel in it: fitness^2 x var(log birth rate) up to %.4g, variance of the reference %.4g",
            max(term), first$reference),
    sprintf("  rebuild against a second rebuild: largest absolute difference %.3g", max(abs(first$variance - second$variance))),
    "")
}
cat(lines, sep = "\n")
cat(c(sprintf("W1.1: precision of the rebuilt model variance (lib_bp), %s", format(Sys.time(), "%Y-%m-%d %H:%M:%S")), lines),
    sep = "\n", file = file.path(bp_out, "rebuild_precision.txt"), append = TRUE)
