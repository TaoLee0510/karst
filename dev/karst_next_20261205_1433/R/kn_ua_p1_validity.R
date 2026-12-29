# Where the first-order forward model holds (line UA, pre-diagnostic P1).
# Spec: design/D_UA_P1.md. Mathematics only: no data, no record, no fit.
#
# Usage: Rscript R/kn_ua_p1_validity.R <output directory>
#
# Time unit: one division at the baseline rate (b = 1), so T is "divisions".
#
# Choices where the spec is open (also in log/UA_P1.md):
#   * "beyond" grows with rate b exp(-kappa (R + 1)): all daughters of a cell in
#     it stay in it, so its net rate is the birth rate. The other reading,
#     (2 P_ii - 1) b_i of one karyotype at distance R + 1, is kept as
#     beyond = "stay" and is compared with the closed form.
#   * A number has "settled" at R when it differs from its value at R - 1 by at
#     most 1% of itself, or by at most 1e-9 (numbers that are zero to rounding).

suppressPackageStartupMessages(library(Matrix))

RATES <- c(r1 = 0.00005, lit1 = 0.00011, lit2 = 0.00049, lit3 = 0.0022, lit4 = 0.01)
DIVISIONS <- c(3.3, 11, 26, 70)
COPIES <- c(2L, 4L)
S_VALUES <- c(-0.2, -0.05, 0, 0.05, 0.2)
KAPPAS <- c(0, 0.05, 0.2)
PRE_DIVISIONS <- 30
RHO <- 0.02
R_FIRST <- 3L
R_LAST <- 10L
STARTS <- data.frame(start = c("S1", "S1", "S2", "S2"), rho0 = c(0, RHO, 0, RHO))

# --- chromosome-level probabilities ------------------------------------------

# Same formula as chromosome_transition_probability() in src/karst_core.h.
chromosome_prob <- function(parent, child, beta) {
  difference <- abs(parent - child)
  if (parent < 0 || child < 0 || difference > parent) return(0)
  if (beta == 0) return(as.numeric(difference == 0))
  m <- seq(difference, parent, by = 2)
  lost <- (m + parent - child) / 2
  keep <- lost >= 0 & lost <= m
  m <- m[keep]
  lost <- lost[keep]
  sum(choose(parent, m) * beta^m * (1 - beta)^(parent - m) * 0.5^m * choose(m, lost))
}

# --- lumped state space -------------------------------------------------------

# A state: copies of chromosome 1 and the multiset of non-zero copy deviations
# of the other chromosomes (sorted, decreasing). Copies >= 1, distance <= R.
lumped_states <- function(c0, radius, n_other) {
  down <- -(c0 - 1L)
  values <- c(seq_len(radius), if (down < 0) -seq_len(-down))
  values <- sort(values, decreasing = TRUE)
  multisets <- list()
  grow <- function(prefix, from, left) {
    multisets[[length(multisets) + 1L]] <<- prefix
    if (length(prefix) >= n_other) return(invisible(NULL))
    for (i in seq(from, length(values))) {
      if (abs(values[i]) <= left) grow(c(prefix, values[i]), i, left - abs(values[i]))
    }
  }
  grow(integer(), 1L, radius)
  cost <- vapply(multisets, function(x) sum(abs(x)), numeric(1))
  c1 <- integer()
  devs <- list()
  for (first in seq.int(max(1L, c0 - radius), c0 + radius)) {
    keep <- which(cost <= radius - abs(first - c0))
    c1 <- c(c1, rep(first, length(keep)))
    devs <- c(devs, multisets[keep])
  }
  distance <- abs(c1 - c0) + vapply(devs, function(x) sum(abs(x)), numeric(1))
  size <- vapply(devs, function(x) {
    if (!length(x)) return(1)
    exp(lchoose(n_other, length(x)) + lfactorial(length(x)) - sum(lfactorial(tabulate(match(x, unique(x))))))
  }, numeric(1))
  list(c1 = c1, devs = devs, distance = distance, size = round(size),
       key = state_key(c1, devs), c0 = c0, radius = radius, n_other = n_other, n = length(c1))
}

state_key <- function(c1, devs) {
  paste0(c1, "|", vapply(devs, paste, character(1), collapse = ","))
}

# Everything of the one-step kernel that does not depend on s, kappa, beta:
# for every state, its classes of chromosomes and the child of each one-step move.
lumped_graph <- function(space) {
  c0 <- space$c0
  n_other <- space$n_other
  from <- integer()
  child_key <- character()
  parent_cn <- integer()
  direction <- integer()
  count <- integer()
  occupancy <- matrix(0, space$n, c0 + space$radius + 1L)  # chromosomes (all n_other + 1) by copy number
  for (i in seq_len(space$n)) {
    first <- space$c1[i]
    dev <- space$devs[[i]]
    copies <- c(first, c0 + dev, rep(c0, n_other - length(dev)))
    occupancy[i, ] <- tabulate(copies, ncol(occupancy))
    own <- paste(dev, collapse = ",")
    for (step in c(-1L, 1L)) {
      from <- c(from, i)
      child_key <- c(child_key, paste0(first + step, "|", own))
      parent_cn <- c(parent_cn, first)
      direction <- c(direction, step)
      count <- c(count, 1L)
      classes <- unique(dev)
      if (length(dev) < n_other) classes <- c(classes, 0L)
      for (class in classes) {
        number <- if (class == 0L) n_other - length(dev) else sum(dev == class)
        moved <- if (class == 0L) dev else dev[-match(class, dev)]
        if (class + step != 0L) moved <- sort(c(moved, class + step), decreasing = TRUE)
        from <- c(from, i)
        child_key <- c(child_key, paste0(first, "|", paste(moved, collapse = ",")))
        parent_cn <- c(parent_cn, c0 + class)
        direction <- c(direction, step)
        count <- c(count, number)
      }
    }
  }
  # a child with copies 0 or distance > R has no state: it goes to "beyond"
  to <- match(child_key, space$key)
  keep <- !is.na(to)
  list(from = from[keep], to = to[keep], parent_cn = parent_cn[keep],
       direction = direction[keep], count = count[keep], occupancy = occupancy)
}

log_birth_rate <- function(c1, distance, c0, s, kappa, birth = 1) {
  advantaged <- as.numeric(c1 == c0 + 1L)
  log(birth) + s * advantaged - kappa * (distance - advantaged)
}

# Matrix A of dn/dt = A n on the lumped states plus "beyond" (last index).
system_matrix <- function(space, graph, beta, s, kappa, beyond = c("birth", "stay"), birth = 1) {
  beyond <- match.arg(beyond)
  c0 <- space$c0
  n <- space$n
  top <- ncol(graph$occupancy)
  copies <- seq_len(top)
  stay <- vapply(copies, function(cn) chromosome_prob(cn, cn, beta), numeric(1))
  up <- vapply(copies, function(cn) chromosome_prob(cn, cn + 1L, beta), numeric(1))
  down <- vapply(copies, function(cn) chromosome_prob(cn, cn - 1L, beta), numeric(1))
  log_self <- as.numeric(graph$occupancy %*% log(stay))
  b <- exp(log_birth_rate(space$c1, space$distance, c0, s, kappa, birth))
  step_prob <- ifelse(graph$direction > 0L, up[graph$parent_cn], down[graph$parent_cn])
  prob <- graph$count * step_prob * exp(log_self[graph$from]) / stay[graph$parent_cn]
  kept <- numeric(n)
  total_kept <- rowsum(prob, graph$from)
  kept[as.integer(rownames(total_kept))] <- total_kept[, 1L]
  rest <- pmax(-expm1(log_self) - kept, 0)
  if (beyond == "birth") {
    beyond_rate <- birth * exp(-kappa * (space$radius + 1L))
  } else {
    # one karyotype at distance R + 1: gains spread over chromosomes 2 onwards
    gains <- tabulate(rep_len(seq_len(space$n_other), space$radius + 1L), space$n_other)
    far <- c(c0, c0 + gains)
    far_stay <- prod(vapply(far, function(cn) chromosome_prob(cn, cn, beta), numeric(1)))
    beyond_rate <- (2 * far_stay - 1) * birth * exp(-kappa * (space$radius + 1L))
  }
  net <- (2 * exp(log_self) - 1) * b
  A <- sparseMatrix(i = c(seq_len(n), graph$to, rep(n + 1L, n), n + 1L),
                    j = c(seq_len(n), graph$from, seq_len(n), n + 1L),
                    x = c(net, 2 * prob * b[graph$from], 2 * rest * b, beyond_rate),
                    dims = c(n + 1L, n + 1L))
  list(A = A, net = net, b = b, log_self = log_self)
}

# exp(A time) n0 by uniformisation; n0 may be a matrix (one start per column).
# The shift is the largest column sum, so that the columns of the uniformised
# operator sum to at most one and the Poisson tail bounds the truncation error.
propagate <- function(A, n0, time) {
  n0 <- as.matrix(n0)
  if (time == 0) return(n0)
  diagonal <- diag(A)
  shift <- max(colSums(A))
  rate <- max(shift - diagonal) + 1e-12
  U <- (A + Diagonal(x = rep(-shift, nrow(A)))) / rate + Diagonal(nrow(A))
  # pieces of at most 200 expected jumps keep the Poisson weights representable
  pieces <- max(1, ceiling(rate * time / 200))
  mean_jumps <- rate * time / pieces
  terms <- as.integer(qpois(1e-30, mean_jumps, lower.tail = FALSE)) + 20L
  weight <- dpois(0:terms, mean_jumps)
  value <- n0
  for (piece in seq_len(pieces)) {
    term <- value
    total <- weight[1L] * term
    for (k in seq_len(terms)) {
      term <- as.matrix(U %*% term)
      total <- total + weight[k + 1L] * term
    }
    value <- total * exp(shift * time / pieces)
  }
  value
}

# --- quantities ---------------------------------------------------------------

named_states <- function(space) {
  c0 <- space$c0
  find <- function(c1, dev) match(state_key(c1, list(dev)), space$key)
  list(p = find(c0, integer()), j = find(c0 + 1L, integer()), m = find(c0 - 1L, integer()),
       u = find(c0, 1L), v = find(c0, -1L))
}

# The four starts at the first time point, as columns (lumped masses).
start_matrix <- function(space, A, id) {
  p_only <- numeric(space$n + 1L)
  p_only[id$p] <- 1
  s1_rho <- p_only
  s1_rho[id$j] <- RHO
  grown <- propagate(A, p_only, PRE_DIVISIONS)[, 1L]
  s2_rho <- grown
  s2_rho[id$j] <- RHO * grown[id$p]
  cbind(p_only, s1_rho, grown, s2_rho)
}

outside_shares <- function(space, graph, n) {
  total <- sum(n)
  mass <- n[seq_len(space$n)]
  one <- space$distance <= 1
  out_one <- (sum(mass[!one]) + n[space$n + 1L]) / total
  major <- mass / space$size / total >= 0.01
  major[match(state_key(space$c0, list(integer())), space$key)] <- TRUE
  domain <- major
  domain[graph$to[major[graph$from]]] <- TRUE
  out_majors <- (sum(mass[!domain]) + n[space$n + 1L]) / total
  c(out_one = out_one, out_majors = out_majors, n_majors = sum(space$size[major]))
}

# log phi1(a, b; T) = log int_0^T exp(a (T - s) + b s) ds
log_phi1_value <- function(a, b, dt) {
  gap <- abs(a - b) * dt
  ratio <- ifelse(gap < 1e-6, 1 - gap / 2, -expm1(-gap) / pmax(gap, .Machine$double.xmin))
  pmax(a, b) * dt + log(dt) + log(ratio)
}

# Parameters of the first-order formula on the domain of p (per karyotype).
first_order_parts <- function(c0, beta, s, kappa, n_other, birth = 1) {
  stay0 <- chromosome_prob(c0, c0, beta)
  self <- function(first, other) chromosome_prob(first, first, beta) * chromosome_prob(other, other, beta) *
    stay0^(n_other - 1L)
  P_self <- c(p = self(c0, c0), j = self(c0 + 1L, c0), m = self(c0 - 1L, c0),
              u = self(c0, c0 + 1L), v = self(c0, c0 - 1L))
  rest0 <- stay0^n_other
  P_to_p <- c(j = chromosome_prob(c0 + 1L, c0, beta) * rest0,
              m = chromosome_prob(c0 - 1L, c0, beta) * rest0,
              u = chromosome_prob(c0 + 1L, c0, beta) * stay0^n_other,
              v = chromosome_prob(c0 - 1L, c0, beta) * stay0^n_other)
  P_pj <- chromosome_prob(c0, c0 + 1L, beta) * rest0
  log_b <- c(p = log_birth_rate(c0, 0, c0, s, kappa, birth), j = log_birth_rate(c0 + 1L, 1, c0, s, kappa, birth),
             m = log_birth_rate(c0 - 1L, 1, c0, s, kappa, birth), u = log_birth_rate(c0, 1, c0, s, kappa, birth),
             v = log_birth_rate(c0, 1, c0, s, kappa, birth))
  list(P_self = P_self, P_to_p = P_to_p, P_pj = P_pj, b = exp(log_b), n_other = n_other, birth = birth)
}

# log(n_j(T) / n_p(T)) of the first-order formula when j has birth rate
# birth * exp(s_j) (vector). `n0` holds per-karyotype numbers at the first time point.
first_order_log_rho <- function(parts, s_j, n0, dt) {
  d <- (2 * parts$P_self - 1) * parts$b
  b_j <- parts$birth * exp(s_j)
  d_j <- (2 * parts$P_self[["j"]] - 1) * b_j
  number <- c(j = 1, m = 1, u = parts$n_other, v = parts$n_other)
  vapply(seq_along(s_j), function(i) {
    log_nj <- c(d_j[i] * dt + log(n0[["j"]]),
                log(2 * parts$P_pj * parts$b[["p"]]) + log_phi1_value(d_j[i], d[["p"]], dt) + log(n0[["p"]]))
    rate <- d
    rate[["j"]] <- d_j[i]
    flux <- 2 * parts$P_to_p * parts$b[c("j", "m", "u", "v")]
    flux[["j"]] <- 2 * parts$P_to_p[["j"]] * b_j[i]
    others <- c("j", "m", "u", "v")
    log_np <- c(d[["p"]] * dt + log(n0[["p"]]),
                log(number[others] * flux[others]) + log_phi1_value(d[["p"]], rate[others], dt) + log(n0[others]))
    log_sum(log_nj) - log_sum(log_np)
  }, numeric(1))
}

log_sum <- function(x) {
  top <- max(x)
  if (!is.finite(top)) return(top)
  top + log(sum(exp(x - top)))
}

# Net rate of j that gives the target log(n_j / n_p), |s_j| <= 3.
solve_rate <- function(parts, target, n0, dt, true_s) {
  gap <- function(s_j) first_order_log_rho(parts, s_j, n0, dt) - target
  grid <- seq(-3, 3, length.out = 241)
  value <- gap(grid)
  value[value == -Inf] <- -1e300
  if (!is.finite(target)) return(list(s = NA_real_, roots = 0L))
  cross <- which(value[-length(value)] * value[-1L] < 0)
  roots <- c(grid[value == 0], vapply(cross, function(i)
    uniroot(gap, grid[c(i, i + 1L)], f.lower = value[i], f.upper = value[i + 1L], tol = 1e-13)$root, numeric(1)))
  if (!length(roots)) return(list(s = NA_real_, roots = 0L))
  list(s = roots[which.min(abs(roots - true_s))], roots = length(roots))
}

bias_quantities <- function(space, parts, id, n0_lumped, n_t, s, dt) {
  per_karyotype <- function(x) c(p = x[[id$p]], j = x[[id$j]], m = x[[id$m]],
                                 u = x[[id$u]] / space$size[id$u], v = x[[id$v]] / space$size[id$v])
  n0 <- per_karyotype(n0_lumped)
  exact <- log(n_t[[id$j]]) - log(n_t[[id$p]])
  solved <- solve_rate(parts, exact, n0, dt, s)
  d_of <- function(s_j) (2 * parts$P_self[["j"]] - 1) * parts$birth * exp(s_j)
  c(rho_exact = exp(exact), solved_s = solved$s, bias = (d_of(solved$s) - d_of(s)) / parts$birth,
    log_rho_error = first_order_log_rho(parts, s, n0, dt) - exact, n_roots = solved$roots)
}

# Closed form for s = kappa = 0 and a start of p alone (spec section 3).
closed_form <- function(c0, beta, divisions, n_chr = 22L, size = 120L) {
  P1 <- outer(0:size, 0:size, Vectorize(function(i, k) chromosome_prob(i, k, beta)))
  mean_k <- 2 * divisions
  k_max <- as.integer(qpois(1e-18, mean_k, lower.tail = FALSE)) + 20L
  row <- numeric(size + 1L)
  row[c0 + 1L] <- 1
  total <- c(p = 0, one = 0, j = 0)
  for (k in 0:k_max) {
    q <- row[c0 + 1L]
    u <- row[c0] + row[c0 + 2L]
    weight <- dpois(k, mean_k)
    total <- total + weight * c(q^n_chr, n_chr * q^(n_chr - 1L) * u, q^(n_chr - 1L) * row[c0 + 2L])
    row <- as.numeric(row %*% P1)
  }
  c(share_p = total[["p"]], share_one = total[["one"]], rho = total[["j"]] / total[["p"]])
}

word_share <- function(x) ifelse(x < 0.05, "small", ifelse(x <= 0.20, "visible", "large"))
word_bias <- function(x) ifelse(is.na(x), "no solution",
                                ifelse(abs(x) < 0.005, "small", ifelse(abs(x) <= 0.02, "visible", "large")))

# --- one system (c0, rate, s, kappa) at one radius ----------------------------

solve_system <- function(space, graph, beta, s, kappa, beyond = "birth", times = DIVISIONS,
                         want_bias = TRUE) {
  A <- system_matrix(space, graph, beta, s, kappa, beyond)$A
  id <- named_states(space)
  n0 <- start_matrix(space, A, id)
  parts <- first_order_parts(space$c0, beta, s, kappa, space$n_other)
  current <- n0
  previous <- 0
  outside <- bias <- shares <- list()
  for (time in times) {
    current <- propagate(A, current, time - previous)
    previous <- time
    for (k in seq_len(nrow(STARTS))) {
      tag <- data.frame(divisions = time, start = STARTS$start[k], rho0 = STARTS$rho0[k])
      if (s == 0) {
        outside[[length(outside) + 1L]] <- cbind(tag, t(outside_shares(space, graph, current[, k])))
      }
      if (want_bias) {
        bias[[length(bias) + 1L]] <- cbind(tag, t(bias_quantities(space, parts, id, n0[, k], current[, k], s, time)))
      }
    }
    if (s == 0 && kappa == 0) {
      x <- current[, 1L]
      shares[[length(shares) + 1L]] <- data.frame(divisions = time, share_p = x[id$p] / sum(x),
        share_one = sum(x[which(space$distance == 1)]) / sum(x), rho = x[id$j] / x[id$p],
        total_log = log(sum(x)))
    }
  }
  list(outside = do.call(rbind, outside), bias = do.call(rbind, bias), shares = do.call(rbind, shares))
}

# --- R raised until settled ---------------------------------------------------

unchanged <- function(new, old) {
  both_na <- is.na(new) & is.na(old)
  same <- !is.na(new) & !is.na(old) & (abs(new - old) <= pmax(0.01 * abs(new), 1e-9))
  both_na | same
}

# Keeps for each row the values at the first R where all `columns` have settled;
# rows that never settle keep the values at R_LAST with settled = FALSE.
merge_radius <- function(state, table, previous, columns, radius) {
  if (is.null(table)) return(state)
  if (is.null(state)) state <- cbind(table, R = radius, settled = FALSE)
  if (is.null(previous)) return(state)
  settled <- Reduce(`&`, lapply(columns, function(x) unchanged(table[[x]], previous[[x]])))
  open <- which(!state$settled)
  if (length(open)) {
    state[open, names(table)] <- table[open, ]
    state$R[open] <- radius
    state$settled[open] <- settled[open]
  }
  state
}

COMPARED <- list(outside = c("out_one", "out_majors"), bias = c("bias", "log_rho_error"),
                 shares = c("share_p", "share_one", "rho"))

settle_system <- function(spaces, c0, beta, s, kappa, beyond = "birth", times = DIVISIONS, want_bias = TRUE,
                          r_last = R_LAST) {
  state <- previous <- list(outside = NULL, bias = NULL, shares = NULL)
  for (radius in R_FIRST:r_last) {
    cached <- spaces(c0, radius)
    result <- solve_system(cached$space, cached$graph, beta, s, kappa, beyond, times, want_bias)
    for (name in names(COMPARED)) {
      state[[name]] <- merge_radius(state[[name]], result[[name]], previous[[name]], COMPARED[[name]], radius)
    }
    previous <- result
    done <- vapply(state, function(x) is.null(x) || all(x$settled), logical(1))
    if (radius > R_FIRST && all(done)) break
  }
  state
}

space_cache <- function(n_other = 21L) {
  cache <- new.env()
  function(c0, radius) {
    key <- paste(c0, radius)
    if (is.null(cache[[key]])) {
      space <- lumped_states(c0, radius, n_other)
      cache[[key]] <- list(space = space, graph = lumped_graph(space))
    }
    cache[[key]]
  }
}

# --- full grid ----------------------------------------------------------------

main <- function() {
  arguments <- commandArgs(trailingOnly = TRUE)
  if (length(arguments) != 1L) stop("Give the output directory.")
  out_dir <- arguments[[1L]]
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
  files <- file.path(out_dir, c("ua_p1_outside.tsv", "ua_p1_bias.tsv", "ua_p1_closed_form.tsv"))
  if (any(file.exists(files))) stop("Refusing to overwrite ", paste(files[file.exists(files)], collapse = ", "))
  write_table <- function(x, file) {
    numeric_columns <- vapply(x, is.double, logical(1))
    x[numeric_columns] <- lapply(x[numeric_columns], function(v) ifelse(is.na(v), NA_character_, sprintf("%.17g", v)))
    utils::write.table(x, file, sep = "\t", quote = FALSE, row.names = FALSE)
  }
  started <- proc.time()[["elapsed"]]
  spaces <- space_cache()
  outside <- bias <- closed <- list()
  for (c0 in COPIES) for (rate in names(RATES)) {
    beta <- RATES[[rate]]
    for (kappa in KAPPAS) for (s in S_VALUES) {
      result <- settle_system(spaces, c0, beta, s, kappa)
      label <- data.frame(c0 = c0, rate = rate, beta = beta, kappa = kappa, s = s)
      tag <- function(x) cbind(label[rep(1L, nrow(x)), ], x, row.names = NULL)
      if (!is.null(result$outside)) outside[[length(outside) + 1L]] <- tag(result$outside)
      bias[[length(bias) + 1L]] <- tag(result$bias)
      if (!is.null(result$shares)) {
        recursion <- result$shares
        exact <- t(vapply(recursion$divisions, function(x) closed_form(c0, beta, x), numeric(3)))
        # the same system with the other reading of the growth of "beyond"
        other <- settle_system(spaces, c0, beta, 0, 0, beyond = "stay", want_bias = FALSE)$shares
        closed[[length(closed) + 1L]] <- data.frame(
          c0 = c0, rate = rate, beta = beta, divisions = recursion$divisions,
          closed_share_p = exact[, "share_p"], closed_share_one = exact[, "share_one"], closed_rho = exact[, "rho"],
          recursion_share_p = recursion$share_p, recursion_share_one = recursion$share_one,
          recursion_rho = recursion$rho,
          difference_share_p = recursion$share_p - exact[, "share_p"],
          difference_share_one = recursion$share_one - exact[, "share_one"],
          log_rho_difference = log(recursion$rho / exact[, "rho"]),
          total_log_error = recursion$total_log - recursion$divisions,
          closed_out_one = 1 - exact[, "share_p"] - exact[, "share_one"],
          R = recursion$R, settled = recursion$settled,
          stay_share_p = other$share_p, stay_share_one = other$share_one,
          stay_difference_share_p = other$share_p - exact[, "share_p"],
          stay_difference_share_one = other$share_one - exact[, "share_one"],
          stay_R = other$R, stay_settled = other$settled)
      }
    }
    cat(sprintf("c0 = %d, %s done, %.0f s\n", c0, rate, proc.time()[["elapsed"]] - started))
  }
  outside <- do.call(rbind, outside)
  outside$word_one <- word_share(outside$out_one)
  outside$word_majors <- word_share(outside$out_majors)
  bias <- do.call(rbind, bias)
  bias$word <- word_bias(bias$bias)
  write_table(outside, files[1L])
  write_table(bias, files[2L])
  write_table(do.call(rbind, closed), files[3L])
  cat(sprintf("rows: outside %d, bias %d; %.0f s\n", nrow(outside), nrow(bias), proc.time()[["elapsed"]] - started))
}

if (sys.nframe() == 0L) main()
