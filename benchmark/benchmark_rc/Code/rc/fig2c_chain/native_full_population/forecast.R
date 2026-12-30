# Step `nfp_forecast`: the archived inputs (read_archives.R) and KARST's
# native first-order forward forecasts of every window. Ported from the old
# forecast.R (which ran on the Mac with KARST 6ae2a24); now in the image with
# KARST 50e5889 (KARST_LIB), reading A1's round directly.
#
#   Rscript native_full_population/forecast.R -
#
# Writes native_full_population/archived_inputs.rds and native_forecasts.rds.
# Deterministic (closed-form forward equation, no random draws).

chain_dir <- dirname(dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1]))))
source(file.path(chain_dir, "R", "common.R"))
source(file.path(chain_dir, "native_full_population", "read_archives.R"))
library(karst)
step <- "nfp_forecast"
inputs <- f2c_need(file.path(F2C$aw, "windows.tsv"))
outputs <- file.path(F2C$nfp, c("archived_inputs.rds", "native_forecasts.rds"))
f2c_skip_if_done(step)

windows <- f2c_read_tsv(inputs[1])
if (!nrow(windows) || anyDuplicated(windows$window)) stop("windows.tsv is empty or repeats a window", call. = FALSE)
archive <- nfp_read_archives(windows)
f2c_save_rds(archive, outputs[1])
stopifnot(identical(windows$window, names(archive)))
parse <- karst:::parse_karyotypes
format_cn <- karst:::format_karyotypes

# For the first-order forward equation only edges with a positive initial source
# can carry flux. Generating just these edges is exact at this order.
active_kernel <- function(parent, fit) {
  cn <- parse(names(parent))
  beta <- fit$data$beta
  stopifnot(all(parent > 0), ncol(cn) == 22L, beta == F2C_ABM$pm)
  bounds <- unlist(fit$settings[c("min_cn", "max_cn")], use.names = FALSE)
  states <- 0:max(cn)
  pij <- karst:::karst_pij_cpp
  stay <- vapply(states, function(k) pij(k, k, beta), numeric(1))
  gain <- vapply(states, function(k) pij(k, k + 1L, beta), numeric(1))
  loss <- vapply(states, function(k) if (k > 0) pij(k, k - 1L, beta) else 0, numeric(1))
  log_stay <- matrix(log(stay)[cn + 1L], nrow = nrow(cn))
  log_self <- rowSums(log_stay)
  blocks <- list()
  for (chr in seq_len(ncol(cn))) for (step_cn in c(-1L, 1L)) {
    new_cn <- cn[, chr] + step_cn
    prob <- if (step_cn == 1L) gain[cn[, chr] + 1L] else loss[cn[, chr] + 1L]
    i <- which(new_cn >= bounds[1] & new_cn <= bounds[2] & prob > 0)
    if (!length(i)) next
    moved <- cn[i, , drop = FALSE]
    moved[, chr] <- new_cn[i]
    blocks[[length(blocks) + 1L]] <- data.frame(from = i, target = format_cn(moved),
      log_prob = log(prob[i]) + log_self[i] - log_stay[cbind(i, chr)])
  }
  edges <- do.call(rbind, blocks)
  keys <- unique(c(names(parent), edges$target))
  self <- karst:::sparse_joint_self_probability(parse(keys), beta)
  kernel <- list(n = length(keys), from = edges$from, to = match(edges$target, keys),
                 log_prob = edges$log_prob, log_self = log(self))
  list(keys = keys, kernel = kernel)
}
forward <- function(keys, kernel, birth, counts, day) {
  x0 <- setNames(numeric(length(keys)), keys)
  stopifnot(all(names(counts) %in% keys), sum(counts) > 0)
  x0[names(counts)] <- counts / sum(counts)
  y <- karst:::closed_form_forward_r(log(x0), birth, kernel, day, order = 1L)
  p <- exp(y - max(y))
  p <- setNames(p / sum(p), keys)
  stopifnot(all(is.finite(p)), abs(sum(p) - 1) < 1e-12)
  p[p > 0]
}
one_window <- function(i) {
  window <- windows$window[i]
  fit <- archive[[window]]$karst
  parent <- fit$data$counts[, 2]
  parent <- parent[parent > 0]
  a <- active_kernel(parent, fit)
  keys <- a$keys
  k <- a$kernel
  pred <- predict(fit, keys)
  birth <- log(pred$fitness_mean / (2 * exp(k$log_self) - 1))
  domain <- fit$summary$karyotype
  ix <- match(keys, domain)
  inside <- !is.na(ix)
  stopifnot(identical(pred$karyotype, keys), identical(pred$in_domain, inside),
            all(is.finite(birth)), max(abs(birth[inside] - fit$summary$log_birth_mean[ix[inside]])) < 1e-10)
  birth[inside] <- fit$summary$log_birth_mean[ix[inside]]
  full <- forward(keys, k, birth, parent, windows$day[i])

  # The unmodified reference kernel on the directly fitted domain is also a
  # sensitivity analysis and independently checks the active-edge calculation.
  strict_parent <- parent[names(parent) %in% domain]
  ref_kernel <- karst:::sparse_division_kernel(parse(domain), fit$data$beta)
  strict <- forward(domain, ref_kernel, fit$summary$log_birth_mean, strict_parent, windows$day[i])
  kept <- which(inside)
  kept_edges <- which(inside[k$from] & inside[k$to])
  restricted <- list(n = length(kept), log_self = k$log_self[kept],
                     from = match(k$from[kept_edges], kept), to = match(k$to[kept_edges], kept),
                     log_prob = k$log_prob[kept_edges])
  check <- forward(keys[kept], restricted, birth[kept], strict_parent, windows$day[i])
  stopifnot(setequal(names(strict), names(check)))
  error <- max(abs(strict - check[names(strict)]))
  stopifnot(error < 1e-10)
  list(full = full, domain_only = strict, parent = parent,
       n_domain = length(domain), n_forecast_states = length(keys),
       n_covered_parent = sum(strict_parent), kernel_max_abs_error = error,
       train_interval_days = fit$data$dt)
}
forecasts <- setNames(lapply(seq_len(nrow(windows)), one_window), windows$window)
f2c_save_rds(forecasts, outputs[2])
f2c_mark_done(step, inputs, outputs)
cat("Forecasts verified for", length(forecasts), "windows\n")
