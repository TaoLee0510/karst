# kn_d5_modes.R -- the modes check of D8 for the L2 forms (step D6 of karst_next; design/D5_L2.md 8.2).
#
# The engine is the multi-mode study's, copied unchanged: R/copied/multimode/mm_engine.R (sha256 6630b2e4..., from
# dev/multimode_20261204_1520/R/mm_engine.R; R/copied/multimode/SHA256SUMS). This file adds what note 8.2 asks for and
# changes nothing in the engine:
#   kn_d5_modes_check()  the engine's mm_check_fit() with the 5 starts of L2 appended to its 40 (a copy of its body with one
#                        line added, marked "D6:"; the seed is given, from SHA-256 of the task's key, in place of the
#                        engine's mm_seed(id): the study's seed rule, COMMON "Seeds")
#   kn_d5_l2_starts()    "wide": the inner mode of the fit's own problem with the dosage and curvature scales set to 0.5,
#                        searched from the stored mode; "wide_<c>" for the up to 4 chromosomes c outside group 3 with the
#                        largest ranking statistic R_c of the fit (R/kn_d5_lib.R kn_d5_rank): the stored mode with that
#                        pair's two coefficients taken from "wide"
#   kn_d5_modes_class()  the class of one checked fit, by the rule of the multi-mode study's R/analyse.R (sha256
#                        718b85b1...; its per-file block copied as a function, the same thresholds: same mode within
#                        1e-3, flat stored mode below 1e-6; R/tests/test_kn_d5.R checks it against that script)
# Pure functions on objects in memory; this file reads no file. The engine calls karst's internal functions of the loaded
# library (lib_d5_l2 in the L2 plug-in).

# The engine's mm_check_fit() (R/copied/multimode/mm_engine.R), with the L2 starts appended (D6) and the seed given.
kn_d5_modes_check <- function(fit, id, seed, polish = 3L) {
  S <- mm_setup(fit)
  st <- mm_starts(S, seed)
  l2 <- kn_d5_l2_starts(fit, S, polish = polish)                         # D6: the 5 starts of note 8.2
  st$starts <- c(st$starts, l2$starts)                                   # D6: appended after the engine's 40
  # The stored mode itself: its joint value directly, its Laplace value by a
  # search started there (TMB fails there when the inner Hessian is
  # numerically singular; the fit's posterior_objective is used then).
  J0 <- mm_joint(S, S$stored)
  grad0 <- mm_grad(S, S$stored)
  eig0 <- suppressWarnings(tryCatch(asNamespace("karst")$sparse_joint_inner_min_eigen(S$env, S$stored),
                                    error = function(e) NA_real_))
  results <- lapply(st$starts, function(s) c(list(type = s$type), mm_search(S, s$u, polish = polish)))
  self_run <- results[[1L]]
  self_return <- is.finite(self_run$value) && max(abs(self_run$u - S$u0)) < 1e-3
  L0 <- if (self_return) self_run$value else S$posterior_objective
  modes <- mm_modes(S, results)
  starts_table <- data.frame(
    start = seq_along(results), type = vapply(results, `[[`, "", "type"),
    value = vapply(results, `[[`, 0, "value"), joint = vapply(results, `[[`, 0, "joint"),
    grad = vapply(results, `[[`, 0, "grad"), min_eigen = vapply(results, `[[`, 0, "min_eigen"),
    runs = vapply(results, `[[`, 0L, "runs"), seconds = vapply(results, `[[`, 0, "seconds"),
    dist_stored = vapply(results, function(r) max(abs(r$u - S$u0)), 0),
    is_mode = modes$ok, cluster = modes$cluster, stringsAsFactors = FALSE)
  starts_table$delta_L <- starts_table$value - L0
  starts_table$delta_J <- starts_table$joint - J0
  compared <- lapply(modes$reps, mm_compare, S = S, L0 = L0, J0 = J0)
  mode_table <- if (length(compared)) do.call(rbind, lapply(seq_along(compared), function(i) {
    x <- compared[[i]]
    data.frame(mode = i, hits = sum(modes$cluster == i, na.rm = TRUE), delta_L = x$delta_L, delta_J = x$delta_J,
               dist_latent = x$dist_latent, max_dg_major = x$max_dg_major, max_dg_nonmajor = x$max_dg_nonmajor,
               max_drel_major = x$max_drel_major, max_drel_nonmajor = x$max_drel_nonmajor,
               spearman_g = x$spearman_g, min_eigen = x$min_eigen, n_moved_major = x$n_moved_major,
               n_moved_low = x$n_moved_low, n_moved_other = x$n_moved_other)
  })) else NULL
  list(id = id, seed = seed, n_latent = length(S$latent), n_states = S$n, n_major = S$n_major,
       low_states = st$low_states, flat = st$flat,
       stored = list(L0 = L0, L0_source = if (self_return) "search" else "fit", posterior_objective = S$posterior_objective,
                     self_value = self_run$value, J0 = J0, grad = grad0, min_eigen = eig0, self_return = self_return),
       starts = starts_table, modes = mode_table, mode_top = lapply(compared, `[[`, "top"),
       mode_u = lapply(modes$reps, `[[`, "u"), u0 = S$u0, latent_names = S$names, latent_state = S$state,
       labels = S$labels, relative_check = max(abs(mm_relative(S, S$u0) - fit$summary$relative_fitness)),
       self = S$self, weight = S$weight, g_index = S$g_index, cells = S$y,
       mode_value = vapply(modes$reps, `[[`, 0, "value"), mode_joint = vapply(modes$reps, `[[`, 0, "joint"),
       l2_starts = l2$info)                                              # D6: what the L2 starts were made from
}

# The 5 starts of L2 (note 8.2), deterministic (no random number). Returns `starts` (a list of (type, u), as mm_starts()) and
# `info`: the wide search (value, gradient, smallest eigenvalue), the ranking table and the chromosomes taken. When the wide
# problem cannot be set up or searched, no L2 start is added and `info$error` says why (the engine's 40 still run).
kn_d5_l2_starts <- function(fit, S, polish = 3L) {
  n_chr <- (length(fit$trend$coefficients) - 2L) %/% 2L
  coef_at <- which(S$names == "coef")
  info <- list(wide_scale = KD5$wide_scale, n_wide_j = KD5$n_wide_j)
  if (length(coef_at) != 2L * n_chr + 2L) { info$error <- "the latent coefficients do not match the trend design"; return(list(starts = list(), info = info)) }
  wide_fit <- fit
  wide_fit$posterior$log_scale[1:2] <- log(KD5$wide_scale)
  Sw <- tryCatch(mm_setup(wide_fit), error = function(e) e)
  if (inherits(Sw, "error")) { info$error <- paste("wide problem:", conditionMessage(Sw)); return(list(starts = list(), info = info)) }
  if (!identical(Sw$names, S$names)) { info$error <- "the wide problem has other latent variables"; return(list(starts = list(), info = info)) }
  wide <- mm_search(Sw, S$u0, polish = polish)
  info$wide <- list(value = wide$value, grad = wide$grad, min_eigen = wide$min_eigen, runs = wide$runs,
                    dist_stored = max(abs(wide$u - S$u0)))
  if (!all(is.finite(wide$u))) { info$error <- "the wide search ended without a finite latent vector"; return(list(starts = list(), info = info)) }
  starts <- list(list(type = "wide", u = wide$u))
  rank <- kn_d5_rank(fit)
  score <- ifelse(is.finite(rank$R), rank$R, -Inf)
  take <- rank$chromosome[order(-score, rank$chromosome)][seq_len(min(KD5$n_wide_j, sum(is.finite(rank$R))))]
  for (j in take) {
    u <- S$u0
    at <- coef_at[c(1L + j, 1L + n_chr + j)]
    u[at] <- wide$u[at]
    starts[[length(starts) + 1L]] <- list(type = sprintf("wide_%d", j), u = u)
  }
  info$rank <- rank
  info$taken <- as.integer(take)
  list(starts = starts, info = info)
}

# The class of one checked fit `r` (the list kn_d5_modes_check() returns, or list(id, error) for an engine failure), by the
# per-file block of the multi-mode study's R/analyse.R, copied as a function: the reference is the stored mode; where the
# stored point is not stationary and no mode lies within 1e-3 of it, the mode nearest to it, and Delta is taken from there;
# "better" (another mode with Delta L < 0), "comparable" (0 <= Delta L < 3), "minor", "single"; the stored mode is flat when
# the smallest eigenvalue of its inner Hessian is below 1e-6; "undetermined": flat and another mode with Delta J < 0.
kn_d5_modes_class <- function(r, same_tol = 1e-3, flat_eigen = 1e-6) {
  mx <- function(v) if (!length(v) || all(is.na(v))) NA_real_ else max(v, na.rm = TRUE)
  if (!is.null(r$error)) return(data.frame(id = r$id, error = r$error, stringsAsFactors = FALSE))
  m <- r$modes
  stationary <- isTRUE(r$stored$grad < 1e-6)
  reference <- "stored"
  if (!is.null(m) && nrow(m) && !stationary && !any(m$dist_latent < same_tol)) {
    k <- which.min(m$dist_latent)
    m$delta_L <- m$delta_L - m$delta_L[k]
    m$delta_J <- m$delta_J - m$delta_J[k]
    if (!is.null(r$mode_u) && !is.null(r$self)) {
      rel <- function(u) { f <- r$self * exp(u[r$g_index]); f - sum(r$weight * f) }
      major <- seq_along(r$self) <= r$n_major
      low <- !major & rowSums(r$cells) <= 2
      for (i in seq_len(nrow(m))) {
        dg <- r$mode_u[[i]][r$g_index] - r$mode_u[[k]][r$g_index]
        drel <- rel(r$mode_u[[i]]) - rel(r$mode_u[[k]])
        m$max_dg_major[i] <- max(abs(dg[major]))
        m$max_dg_nonmajor[i] <- if (any(!major)) max(abs(dg[!major])) else NA
        m$max_drel_major[i] <- max(abs(drel[major]))
        m$max_drel_nonmajor[i] <- if (any(!major)) max(abs(drel[!major])) else NA
        m$n_moved_major[i] <- sum(abs(drel) > 0.01 & major)
        m$n_moved_low[i] <- sum(abs(drel) > 0.01 & low)
        m$n_moved_other[i] <- sum(abs(drel) > 0.01 & !major & !low)
        m$dist_latent[i] <- max(abs(r$mode_u[[i]] - r$mode_u[[k]]))
      }
    } else {
      m$dist_latent[k] <- 0
    }
    reference <- "nearest mode"
  }
  other <- if (is.null(m)) m else m[m$dist_latent >= same_tol, , drop = FALSE]
  st <- r$starts
  near <- if (is.null(m)) 0L else sum(m$hits[m$dist_latent < same_tol])
  class <- if (is.null(other) || !nrow(other)) "single" else if (any(other$delta_L < 0)) "better" else
    if (any(other$delta_L < 3)) "comparable" else "minor"
  relevant <- if (is.null(other)) NULL else other[other$delta_L < 3, , drop = FALSE]
  data.frame(
    id = r$id, error = NA_character_, n_latent = r$n_latent, n_states = r$n_states, n_major = r$n_major,
    stored_min_eigen = r$stored$min_eigen, stored_flat = isTRUE(r$stored$min_eigen < flat_eigen),
    self_return = r$stored$self_return, L0_source = r$stored$L0_source,
    stored_grad = r$stored$grad, stored_stationary = stationary, reference = reference,
    starts_failed = sum(!is.finite(st$value)), starts_not_mode = sum(!st$is_mode),
    starts_to_stored = near, other_modes = if (is.null(other)) 0L else nrow(other),
    min_delta_L = if (is.null(other) || !nrow(other)) NA_real_ else min(other$delta_L),
    delta_J_at_min = if (is.null(other) || !nrow(other)) NA_real_ else other$delta_J[which.min(other$delta_L)],
    min_delta_J = if (is.null(other) || !nrow(other)) NA_real_ else min(other$delta_J),
    class = class,
    undetermined = isTRUE(r$stored$min_eigen < flat_eigen) && !is.null(other) && nrow(other) > 0 &&
      any(other$delta_J < 0),
    max_drel_nonmajor = if (is.null(relevant) || !nrow(relevant)) NA_real_ else mx(relevant$max_drel_nonmajor),
    moved_low = if (is.null(relevant) || !nrow(relevant)) NA_real_ else mx(relevant$n_moved_low),
    max_drel_major = if (is.null(relevant) || !nrow(relevant)) NA_real_ else mx(relevant$max_drel_major),
    moved_major = if (is.null(relevant) || !nrow(relevant)) NA_real_ else mx(relevant$n_moved_major),
    moved_other_nonmajor = if (is.null(relevant) || !nrow(relevant)) NA_real_ else mx(relevant$n_moved_other),
    seconds = if (is.null(r$seconds_total)) NA_real_ else r$seconds_total, stringsAsFactors = FALSE)
}
