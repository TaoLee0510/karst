# These computations are all on new tapes after both ordinary and traced fits.
tr_tape <- function(problem, inner) {
  MakeADFun(problem$tmb_data, problem$parameters, map = problem$map,
            random = problem$random, DLL = "karst", silent = TRUE, inner.control = inner)
}
tr_point <- function(z, u, origin, call = NA_integer_) {
  list(z = z, u = u, origin = origin, call = call)
}
tr_geometry <- function(problem, inner, point, full = FALSE) {
  o <- tr_tape(problem, inner)
  e <- o$env
  par <- e$par
  ri <- e$random
  stopifnot(length(par[-ri]) == length(point$z), length(ri) == length(point$u))
  par[-ri] <- point$z
  par[ri] <- point$u
  J <- as.numeric(e$f(par, order = 0L))
  G <- as.numeric(e$f(par, order = 1L))
  H <- as.matrix(e$spHess(par, random = TRUE))
  eig <- eigen(H, symmetric = TRUE)
  values <- eig$values
  minimum <- tail(values, 1L)
  v <- eig$vectors[,length(ri)]
  half <- if (minimum > 0) sum(log(diag(chol(H)))) else NA_real_
  L <- J + half - length(ri)*log(2*pi)/2
  ans <- list(J = J, L = L, min_eigen = minimum, half_logdet = half,
              max_joint_slope = max(abs(G[ri])), flat_joint_slope = sum(v*G[ri]))
  if (full) ans <- c(ans, list(joint_gradient = G, H = H, eigenvalues = values,
                               flat_direction = v, random = ri, full_parameters = par))
  ans
}
tr_replay <- function(problem, inner, z, u, kind = "fn") {
  o <- tr_tape(problem, inner)
  e <- o$env
  ns$sparse_joint_fix_inner_start(e, u)
  w <- character()
  result <- withCallingHandlers(o[[kind]](z), warning = function(v) {
    w <<- c(w, conditionMessage(v)); invokeRestart("muffleWarning")
  })
  valid <- tr_finite_result(result)
  list(result = result, finite = valid, u = if (valid) e$last.par.ok[e$random] else NULL,
       raw_last_ok = tr_copy(e$last.par.ok), warnings = w)
}
tr_check_calls <- function(problem, inner, rec) {
  rows <- lapply(rec$calls, function(a) {
    stopifnot(kn_split_guard_active())
    replay <- tr_replay(problem, inner, a$z, a$before$input, a$kind)
    live <- a$after$ok
    finite <- tr_finite_result(a$result)
    both <- finite && replay$finite
    x <- list(index = a$index, kind = a$kind, finite = finite, replay_finite = replay$finite,
              exact_z = if (finite) tr_same_num(a$z, live[-rec$random]) else NA,
              nonfinite_return_equal = if (!both) tr_same_num(replay$result, a$result) else NA,
              value_error = if (both) tr_delta(replay$result, a$result) else NA_real_,
              u_error = if (both) tr_delta(replay$u, live[rec$random]) else NA_real_,
              warnings_equal = identical(replay$warnings, a$warnings),
              laplace_error = NA_real_, J = NA_real_, L = NA_real_, min_eigen = NA_real_,
              max_joint_slope = NA_real_, flat_joint_slope = NA_real_)
    if (finite) {
      pt <- tr_point(a$z, live[rec$random], "recorded optimizer callback", a$index)
      geo <- tr_geometry(problem, inner, pt)
      x[names(geo)[names(geo) %in% names(x)]] <- geo[intersect(names(geo), names(x))]
      if (a$kind == "fn") x$laplace_error <- tr_delta(a$result, geo$L)
    }
    as.data.frame(x)
  })
  do.call(rbind, rows)
}
tr_modes <- function(f, z, problem, inner) {
  s <- mm_setup(f)
  starts <- mm_starts(s, km_seed("OL1d|starts|synthetic-tie|oracle"))$starts
  stopifnot(length(starts) == 40L)
  results <- lapply(starts, function(p) {
    stopifnot(kn_split_guard_active())
    mm_search(s, p$u)
  })
  # Preserve the inherited outputs. Reclassify here using only detached dense
  # curvatures and raw gradients, with the inherited clustering definition.
  fresh <- lapply(seq_along(results), function(i) {
    stopifnot(kn_split_guard_active())
    end <- results[[i]]
    if (tr_finite_result(end$value) && tr_finite_result(end$u)) {
      geo <- tr_geometry(problem, inner, tr_point(z, end$u, "40-start endpoint"))
      end$min_eigen <- geo$min_eigen
      end$grad <- geo$max_joint_slope
    } else {
      end$u <- NULL
      end$min_eigen <- end$grad <- NA_real_
    }
    end
  })
  clusters <- mm_modes(s, fresh)
  list(starts = starts, raw = results, fresh = fresh, clusters = clusters)
}
tr_slopes <- function(problem, inner, point, lower, upper) {
  # These slopes include the change of the mode/curvature during a new
  # inner solve. Save both coordinates and signs to make switching visible.
  z <- point$z
  lo <- rep_len(lower, length(z)); hi <- rep_len(upper, length(z))
  out <- list()
  for (step in c(1e-3, 5e-4)) {
    stopifnot(kn_split_guard_active())
    for (j in seq_along(z)) {
      stopifnot(kn_split_guard_active())
      a <- b <- z
      a[j] <- max(z[j] - step, lo[j]); b[j] <- min(z[j] + step, hi[j])
      neg <- tr_replay(problem, inner, a, point$u)
      pos <- tr_replay(problem, inner, b, point$u)
      out[[length(out) + 1L]] <- list(step = step, component = j, z_minus = a, z_plus = b,
        minus = neg, plus = pos,
        slope = if (neg$finite && pos$finite) as.numeric((pos$result-neg$result)/(b[j]-a[j])) else NA_real_,
        displacement_minus = if (neg$finite) max(abs(neg$u-point$u)) else NA_real_,
        displacement_plus = if (pos$finite) max(abs(pos$u-point$u)) else NA_real_)
    }
  }
  out
}
