# Rule R1 of patch/outside_rank for E1 (prediction only), as the runner needs it. VERBATIM COPY of bp_parse(), bp_z() and bp_e1_r1()
# from W1.3's R/bp_measures.R (read only), kept in a file of its own so that a later edit of bp_measures.R does not change the code hash of the
# fits (AU-14). scripts/bp_check_e1_copy.R compares this copy with bp_measures.R and prints any difference.

# Copy-number matrix of karyotype labels "a.b.c...".
bp_parse <- function(labels) {
  if (!length(labels)) return(matrix(integer(), 0L, 0L))
  do.call(rbind, lapply(strsplit(as.character(labels), ".", fixed = TRUE), as.integer))
}

# Population z-score (patch/outside_rank, or_z()): 0 for fewer than 3 values or
# zero spread.
bp_z <- function(x) {
  if (length(x) < 3L) return(0 * x)
  v <- sqrt(mean((x - mean(x))^2))
  if (!is.finite(v) || v == 0) 0 * x else (x - mean(x)) / v
}

# Rule R1 of patch/outside_rank (PLAN.md, with its refinement of 2026-11-25):
# for each observed karyotype o left out of the domain (O = fit$dropped),
#   lb(o) = L + sigma_m * z(tr(o)),
# L = trend$observed_level["log_birth"]; tr(o) = the trend's log division rate
# at o; z = population z-score within O; sigma_m = sd of log_birth_mean over
# the observed in-domain non-majors (>= 2 of them), else observed_level["sd"].
# fitness_mean(o) = self(o) exp(lb(o)), relative fitness = fitness_mean(o) -
# trend$reference$fitness. Every other row and every sd column is unchanged.
# tr(o) comes from the build's own predict() with the observed level removed
# (predict() then uses the trend for O), so variants that change the design
# (C1, C2) are handled by their own predict(): tr(o) = log(fitness_mean / self).
# MUST run where the full fit exists (the HPC runner). Returns the runner's
# prediction format (karyotype, fitness, fitness_sd, model_sd, shell) for
# `labels`, with attribute "e1" (n_O, L, sigma_m, applied).
bp_e1_r1 <- function(fit, labels, k = asNamespace("karst")) {
  base <- stats::predict(fit, labels)
  O <- fit$dropped
  trend <- fit$trend
  info <- list(n_O = length(O), L = NA_real_, sigma_m = NA_real_, applied = FALSE)
  if (length(O) && !is.null(trend$observed_level)) {
    fit_trend <- fit
    fit_trend$trend$observed_level <- NULL
    tp <- stats::predict(fit_trend, O)
    self <- 2 * k$sparse_joint_self_probability(bp_parse(tp$karyotype), fit$data$beta) - 1
    tr <- log(tp$fitness_mean / self)
    s <- fit$summary
    total <- rowSums(as.matrix(s[grep("^count_t[0-9]+$", names(s))]))
    minor <- !s$major & total > 0
    sigma_m <- if (sum(minor) >= 2L) stats::sd(s$log_birth_mean[minor]) else trend$observed_level[["sd"]]
    L <- trend$observed_level[["log_birth"]]
    lb <- L + sigma_m * bp_z(tr)
    fm <- self * exp(lb)
    i <- match(base$karyotype, tp$karyotype)
    hit <- which(!is.na(i))
    base$fitness_mean[hit] <- fm[i[hit]]
    base$relative_fitness[hit] <- fm[i[hit]] - trend$reference$fitness
    info <- list(n_O = length(O), L = L, sigma_m = sigma_m, applied = TRUE)
  }
  out <- data.frame(karyotype = base$karyotype, fitness = base$relative_fitness, fitness_sd = base$relative_sd,
                    model_sd = base$relative_sd_model, shell = base$shell, stringsAsFactors = FALSE)
  attr(out, "e1") <- info
  out
}
