# Multi-start search for posterior modes of a stored KARST fit, at the fit's
# own scales. Patch code: it calls karst's internal functions and changes
# nothing in the package. See ../PLAN.md.
#
# Every search: TMB's inner Newton (the fit's inner_control) from a given
# start, then up to `polish` further Newton runs from where the last one ended
# while the largest latent gradient is above `grad_tol`.

mm_load_karst <- function(lib) {
  suppressPackageStartupMessages(library(karst, lib.loc = lib))
  if (!identical(as.character(utils::packageVersion("karst", lib.loc = lib)), "1.1.4")) {
    stop("Expected karst 1.1.4 (50e5889) in ", lib, call. = FALSE)
  }
  invisible(asNamespace("karst"))
}

# Deterministic seed from a text key (no extra packages).
mm_seed <- function(key) {
  x <- utf8ToInt(key)
  as.integer(sum(as.numeric(x) * (seq_along(x) * 7919)) %% 2147483000)
}

# Everything the searches need about one fit.
mm_setup <- function(fit) {
  ns <- asNamespace("karst")
  rb <- ns$sparse_joint_rebuild(fit)
  objective <- rb$objective
  env <- objective$env
  latent <- env$random
  names_latent <- names(env$par)[latent]
  problem <- rb$problem
  n <- length(problem$domain$labels)
  n_major <- problem$domain$n_major
  # State (domain row) of each latent variable, NA for those without one.
  state <- ns$sparse_joint_latent_states(problem, names_latent)
  if (is.null(state)) state <- as.integer(stats::ave(seq_along(names_latent), names_latent, FUN = seq_along))
  state[!names_latent %in% c("zeta", "g", "zeta_later")] <- NA_integer_
  self <- 2 * exp(problem$kernel$log_self) - 1
  total <- rowSums(problem$domain$y)
  weight <- ifelse(seq_len(n) <= n_major, total, 0)
  start_init <- ns$sparse_joint_latent_vector(problem$parameters, problem$map, unique(names_latent))
  stored <- env$par
  list(fit = fit, rb = rb, objective = objective, env = env, latent = latent, names = names_latent,
       state = state, n = n, n_major = n_major, labels = problem$domain$labels, y = problem$domain$y,
       self = self, weight = weight / sum(weight), stored = stored, u0 = unname(stored[latent]),
       start_init = start_init, g_index = which(names_latent == "g"),
       posterior_objective = fit$diagnostics$posterior_objective)
}

# Relative fitness of the domain from the latent vector `u`, as the fit's
# summary defines it (fitness minus the count-weighted mean over majors).
mm_relative <- function(S, u) {
  f <- S$self * exp(u[S$g_index])
  f - sum(S$weight * f)
}

mm_grad <- function(S, par) {
  g <- tryCatch(as.numeric(S$env$f(par, order = 1L))[S$latent], error = function(e) NA_real_)
  if (any(!is.finite(g))) NA_real_ else max(abs(g))
}

mm_joint <- function(S, par) {
  tryCatch(as.numeric(S$env$f(par, order = 0L)), error = function(e) NA_real_)
}

# One search from latent start `u_start`.
mm_search <- function(S, u_start, polish = 3L, grad_tol = 1e-6) {
  ns <- asNamespace("karst")
  env <- S$env
  started <- proc.time()[["elapsed"]]
  run <- function(u) {
    ns$sparse_joint_fix_inner_start(env, u)
    suppressWarnings(tryCatch(as.numeric(S$objective$fn(numeric(0))), error = function(e) NA_real_))
  }
  value <- run(u_start)
  runs <- 1L
  grad <- mm_grad(S, env$last.par)
  while (is.finite(value) && is.finite(grad) && grad > grad_tol && runs <= polish) {
    value <- run(env$last.par[S$latent])
    runs <- runs + 1L
    grad <- mm_grad(S, env$last.par)
  }
  par <- env$last.par
  u <- unname(par[S$latent])
  min_eigen <- suppressWarnings(tryCatch(ns$sparse_joint_inner_min_eigen(env, par), error = function(e) NA_real_))
  list(value = value, joint = mm_joint(S, par), grad = grad, min_eigen = min_eigen, runs = runs, u = u,
       seconds = proc.time()[["elapsed"]] - started)
}

# The `k` flattest eigen-directions of the inner (observed) Hessian at the
# stored mode: block inverse iteration with Rayleigh-Ritz. A Hessian without
# a Cholesky factor is shifted until it has one (as karst does for one
# direction).
mm_flattest <- function(S, k = 4L, iterations = 300L, tol = 1e-8) {
  H <- tryCatch(S$env$spHess(S$stored, random = TRUE), error = function(e) NULL)
  if (is.null(H)) return(NULL)
  H <- Matrix::forceSymmetric(H, uplo = "L")
  cholesky <- function(M) tryCatch(Matrix::Cholesky(M, LDL = FALSE), warning = function(w) NULL,
                                   error = function(e) NULL)
  factor <- cholesky(H)
  shift <- 0
  if (is.null(factor)) {
    scale <- max(abs(Matrix::diag(H)), 1)
    for (s in scale * 10^seq(-8, 2)) {
      factor <- cholesky(H + Matrix::Diagonal(nrow(H), s))
      if (!is.null(factor)) { shift <- s; break }
    }
    if (is.null(factor)) return(NULL)
  }
  m <- nrow(H)
  k <- min(k, m)
  X <- qr.Q(qr(matrix(sin(seq_len(m * k) * 1.618), m, k)))
  previous <- rep(Inf, k)
  for (it in seq_len(iterations)) {
    Y <- as.matrix(Matrix::solve(factor, X))
    X <- qr.Q(qr(Y))
    T <- crossprod(X, as.matrix(H %*% X))
    e <- eigen((T + t(T)) / 2, symmetric = TRUE)
    values <- rev(e$values)
    if (max(abs(values - previous) / pmax(abs(values), 1e-12)) < tol) break
    previous <- values
  }
  e <- eigen((T + t(T)) / 2, symmetric = TRUE)
  order <- order(e$values)
  list(values = e$values[order], vectors = X %*% e$vectors[, order, drop = FALSE], shift = shift, iterations = it)
}

# The 40 starts of the plan, as a list of (type, u).
mm_starts <- function(S, seed, n_draw = 12L, n_flat = 4L, n_flip_groups = 3L, flip = 4) {
  set.seed(seed)
  starts <- list(list(type = "stored", u = S$u0), list(type = "init", u = S$start_init))
  draw <- S$rb$solver$draw
  d1 <- draw(n_draw)
  d3 <- draw(n_draw)
  for (j in seq_len(n_draw)) starts[[length(starts) + 1L]] <- list(type = "draw_x1", u = S$u0 + d1[, j])
  for (j in seq_len(n_draw)) starts[[length(starts) + 1L]] <- list(type = "draw_x3", u = S$u0 + 3 * d3[, j])
  flat <- mm_flattest(S, n_flat)
  flat_info <- NULL
  if (!is.null(flat)) {
    flat_info <- data.frame(direction = seq_along(flat$values), eigenvalue = flat$values, shift = flat$shift)
    for (j in seq_along(flat$values)) {
      v <- flat$vectors[, j]
      sd <- if (flat$values[j] > 0) 1 / sqrt(flat$values[j]) else Inf
      step <- min(3 * sd, 5 / max(abs(v)))
      for (sign in c(1, -1)) {
        starts[[length(starts) + 1L]] <- list(type = sprintf("flat%d%s", j, if (sign > 0) "+" else "-"),
                                              u = S$u0 + sign * step * v)
      }
    }
  }
  # Targeted flips: initial abundance of non-major states with at most two
  # cells over all time points, lowered ("absent") or raised ("present") by
  # `flip` log units, in random halves.
  low <- which(seq_len(S$n) > S$n_major & rowSums(S$y) <= 2)
  zeta_at <- which(S$names == "zeta" & S$state %in% low)
  for (j in seq_len(n_flip_groups)) {
    if (length(zeta_at) == 0L) break
    pick <- zeta_at[stats::runif(length(zeta_at)) < 0.5]
    if (!length(pick)) pick <- zeta_at[1L]
    for (sign in c(-1, 1)) {
      u <- S$u0
      u[pick] <- u[pick] + sign * flip
      starts[[length(starts) + 1L]] <- list(type = sprintf("flip%d%s", j, if (sign > 0) "+" else "-"), u = u)
    }
  }
  # Fill up to 40 with further wide draws where a fit has fewer directions
  # or no low-count states.
  extra <- 40L - length(starts)
  if (extra > 0L) {
    dx <- draw(extra)
    for (j in seq_len(extra)) starts[[length(starts) + 1L]] <- list(type = "draw_x3_fill", u = S$u0 + 3 * dx[, j])
  }
  list(starts = starts, flat = flat_info, low_states = length(low))
}

# Group search end points into distinct modes. A mode: finite Laplace
# value, largest latent gradient below `grad_tol`, positive smallest
# eigenvalue of the inner Hessian. Two end points are the same mode when
# every latent variable differs by less than `same_tol`.
mm_modes <- function(S, results, grad_tol = 1e-6, same_tol = 1e-3, flat_eigen = 1e-6) {
  ok <- vapply(results, function(r) is.finite(r$value) && is.finite(r$grad) && r$grad < grad_tol &&
                 is.finite(r$min_eigen) && r$min_eigen > 0, logical(1))
  cluster <- rep(NA_integer_, length(results))
  reps <- list()
  for (i in which(ok)) {
    hit <- NA_integer_
    for (c in seq_along(reps)) if (max(abs(results[[i]]$u - reps[[c]]$u)) < same_tol) { hit <- c; break }
    if (is.na(hit)) { reps[[length(reps) + 1L]] <- results[[i]]; hit <- length(reps) }
    cluster[i] <- hit
  }
  list(ok = ok, cluster = cluster, reps = reps)
}

# Describe mode `r` against the stored mode.
mm_compare <- function(S, r, L0, J0, top = 5L) {
  g0 <- S$u0[S$g_index]
  g1 <- r$u[S$g_index]
  rel0 <- mm_relative(S, S$u0)
  rel1 <- mm_relative(S, r$u)
  major <- seq_len(S$n) <= S$n_major
  dg <- g1 - g0
  drel <- rel1 - rel0
  moved <- order(-abs(dg))[seq_len(min(top, length(dg)))]
  cells <- apply(S$y, 1L, paste, collapse = ">")
  low <- !major & rowSums(S$y) <= 2
  shift <- abs(drel) > 0.01
  list(
    n_moved_major = sum(shift & major), n_moved_low = sum(shift & low), n_moved_other = sum(shift & !major & !low),
    delta_L = r$value - L0, delta_J = r$joint - J0, dist_latent = max(abs(r$u - S$u0)),
    max_dg_major = max(abs(dg[major])), max_dg_nonmajor = if (any(!major)) max(abs(dg[!major])) else NA_real_,
    max_drel_major = max(abs(drel[major])), max_drel_nonmajor = if (any(!major)) max(abs(drel[!major])) else NA_real_,
    spearman_g = suppressWarnings(stats::cor(g0, g1, method = "spearman")),
    min_eigen = r$min_eigen,
    top = data.frame(karyotype = S$labels[moved], cells = cells[moved], major = major[moved], dg = dg[moved],
                     drel = drel[moved], stringsAsFactors = FALSE)
  )
}

# The whole check for one fit.
mm_check_fit <- function(fit, id, polish = 3L) {
  S <- mm_setup(fit)
  seed <- mm_seed(id)
  st <- mm_starts(S, seed)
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
       # What the analysis needs to compare any two modes (relative fitness
       # as in mm_relative()).
       self = S$self, weight = S$weight, g_index = S$g_index, cells = S$y,
       mode_value = vapply(modes$reps, `[[`, 0, "value"), mode_joint = vapply(modes$reps, `[[`, 0, "joint"))
}
