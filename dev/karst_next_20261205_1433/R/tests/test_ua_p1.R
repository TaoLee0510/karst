# Tests of R/kn_ua_p1_validity.R (spec design/D_UA_P1.md, section 6).
# Usage, from the study folder: Rscript R/tests/test_ua_p1.R

source("R/kn_ua_p1_validity.R")
failed <- 0L
check <- function(name, value, limit) {
  ok <- is.finite(value) && value <= limit
  if (!ok) failed <<- failed + 1L
  cat(sprintf("%s  %s: %.3g (limit %.3g)\n", if (ok) "PASS" else "FAIL", name, value, limit))
}
spaces <- space_cache()

# 0. Chromosome probabilities sum to one; uniformisation against Matrix::expm.
check("chromosome probabilities sum to 1",
      max(abs(vapply(1:12, function(cn) sum(vapply(0:(2 * cn), function(k) chromosome_prob(cn, k, 0.01), 0)), 0) - 1)), 1e-13)
small <- lumped_states(2L, 4L, 2L)
A <- system_matrix(small, lumped_graph(small), 0.01, 0.2, 0.05)$A
n0 <- numeric(small$n + 1L)
n0[named_states(small)$p] <- 1
direct <- as.numeric(Matrix::expm(A * 70) %*% n0)
ours <- propagate(A, n0, 70)[, 1L]
check("uniformisation against expm, total, T = 70", abs(sum(ours) / sum(direct) - 1), 1e-8)

# 1. Closed form (s = kappa = 0, p alone): shares within 0.005 up to lit3.
worst <- c(share_p = 0, share_one = 0)
for (c0 in COPIES) for (rate in c("r1", "lit1", "lit2", "lit3")) {
  result <- settle_system(spaces, c0, RATES[[rate]], 0, 0, want_bias = FALSE)$shares
  exact <- t(vapply(result$divisions, function(x) closed_form(c0, RATES[[rate]], x), numeric(3)))
  worst <- pmax(worst, c(max(abs(result$share_p - exact[, "share_p"])), max(abs(result$share_one - exact[, "share_one"]))))
}
check("closed form, share of p, up to lit3", worst[["share_p"]], 0.005)
check("closed form, share one step from p, up to lit3", worst[["share_one"]], 0.005)
# the closed form itself at no missegregation
none <- closed_form(2L, 0, 26)
check("closed form without missegregation", abs(none[["share_p"]] - 1) + none[["share_one"]] + none[["rho"]], 1e-12)

# 2. R settled: the settled values against those at R = 10, for a low and a middle rate.
for (rate in c("r1", "lit2")) {
  settled <- settle_system(spaces, 2L, RATES[[rate]], 0, 0.05)
  top <- spaces(2L, R_LAST)
  reference <- solve_system(top$space, top$graph, RATES[[rate]], 0, 0.05)
  check(paste("all rows settled,", rate), sum(!settled$outside$settled) + sum(!settled$bias$settled), 0)
  relative <- function(a, b) max(ifelse(abs(a - b) <= 1e-9, 0, abs(a - b) / abs(b)), na.rm = TRUE)
  check(paste("settled R against R = 10, out_one,", rate), relative(settled$outside$out_one, reference$outside$out_one), 0.01)
  check(paste("settled R against R = 10, out_majors,", rate), relative(settled$outside$out_majors, reference$outside$out_majors), 0.01)
  check(paste("settled R against R = 10, bias,", rate), relative(settled$bias$bias, reference$bias$bias), 0.01)
}

# 3. No missegregation: pure growth.
cached <- spaces(2L, 3L)
space <- cached$space
id <- named_states(space)
A <- system_matrix(space, cached$graph, 0, 0.2, 0.05)$A
n0 <- numeric(space$n + 1L)
n0[id$p] <- 1
n0[id$j] <- RHO
x <- propagate(A, n0, 70)[, 1L]
check("no missegregation, p grows as exp(T)", abs(x[id$p] / exp(70) - 1), 1e-10)
check("no missegregation, j grows as exp(e^s T)", abs(x[id$j] / (RHO * exp(exp(0.2) * 70)) - 1), 1e-10)
check("no missegregation, nothing else", sum(x[-c(id$p, id$j)]) / sum(x), 0)

# 4. The solver returns the true rate from the formula's own numbers, and the
#    lumped formula equals the formula on the 45 karyotypes of the domain of p.
dyson <- function(karyotypes, c0, beta, s, kappa, n0, dt) {
  key <- apply(karyotypes, 1L, paste, collapse = ".")
  distance <- rowSums(abs(karyotypes - c0))
  b <- exp(log_birth_rate(karyotypes[, 1L], distance, c0, s, kappa))
  stay <- apply(karyotypes, 1L, function(k) prod(vapply(k, function(cn) chromosome_prob(cn, cn, beta), 0)))
  net <- (2 * stay - 1) * b
  value <- exp(net * dt) * n0
  for (i in seq_len(nrow(karyotypes))) for (chr in seq_len(ncol(karyotypes))) for (step in c(-1L, 1L)) {
    child <- karyotypes[i, ]
    child[chr] <- child[chr] + step
    j <- match(paste(child, collapse = "."), key)
    if (is.na(j)) next
    cn <- karyotypes[i, chr]
    prob <- chromosome_prob(cn, cn + step, beta) * stay[i] / chromosome_prob(cn, cn, beta)
    value[j] <- value[j] + 2 * prob * b[i] * exp(log_phi1_value(net[j], net[i], dt)) * n0[i]
  }
  value
}
worst_rate <- 0
worst_formula <- 0
for (c0 in COPIES) for (s in c(-0.2, 0, 0.2)) for (rate in c("r1", "lit3")) for (dt in c(3.3, 70)) {
  beta <- RATES[[rate]]
  parts <- first_order_parts(c0, beta, s, 0.05, 21L)
  n0 <- c(p = 1, j = 0.02, m = 0.001, u = 0.002, v = 0.0015)
  own <- first_order_log_rho(parts, s, n0, dt)
  worst_rate <- max(worst_rate, abs(solve_rate(parts, own, n0, dt, s)$s - s))
  one <- matrix(c0, 45L, 22L)
  for (chr in 1:22) {
    one[1L + chr, chr] <- c0 + 1L
    one[23L + chr, chr] <- c0 - 1L
  }
  full0 <- c(n0[["p"]], n0[["j"]], rep(n0[["u"]], 21L), n0[["m"]], rep(n0[["v"]], 21L))
  full <- dyson(one, c0, beta, s, 0.05, full0, dt)
  worst_formula <- max(worst_formula, abs(log(full[2L] / full[1L]) - own))
}
check("formula returns the true s from its own numbers", worst_rate, 1e-8)
check("lumped formula against 45 karyotypes, log rho", worst_formula, 1e-10)

# 5. Lumped against a full lattice with 3 chromosomes (both readings of "beyond").
full_lattice <- function(c0, radius, beta, s, kappa, beyond) {
  grid <- as.matrix(expand.grid(rep(list(seq.int(max(1L, c0 - radius), c0 + radius)), 3L)))
  grid <- grid[rowSums(abs(grid - c0)) <= radius, , drop = FALSE]
  n <- nrow(grid)
  key <- apply(grid, 1L, paste, collapse = ".")
  distance <- rowSums(abs(grid - c0))
  b <- exp(log_birth_rate(grid[, 1L], distance, c0, s, kappa))
  stay <- apply(grid, 1L, function(k) prod(vapply(k, function(cn) chromosome_prob(cn, cn, beta), 0)))
  A <- matrix(0, n + 1L, n + 1L)
  for (i in seq_len(n)) {
    A[i, i] <- (2 * stay[i] - 1) * b[i]
    kept <- 0
    for (chr in 1:3) for (step in c(-1L, 1L)) {
      child <- grid[i, ]
      child[chr] <- child[chr] + step
      j <- match(paste(child, collapse = "."), key)
      if (is.na(j)) next
      cn <- grid[i, chr]
      prob <- chromosome_prob(cn, cn + step, beta) * stay[i] / chromosome_prob(cn, cn, beta)
      A[j, i] <- 2 * prob * b[i]
      kept <- kept + prob
    }
    A[n + 1L, i] <- 2 * (1 - stay[i] - kept) * b[i]
  }
  A[n + 1L, n + 1L] <- exp(-kappa * (radius + 1L))
  if (beyond == "stay") {
    gains <- tabulate(rep_len(1:2, radius + 1L), 2L)
    far <- prod(vapply(c(c0, c0 + gains), function(cn) chromosome_prob(cn, cn, beta), 0))
    A[n + 1L, n + 1L] <- (2 * far - 1) * exp(-kappa * (radius + 1L))
  }
  list(A = A, grid = grid)
}
worst <- 0
for (c0 in COPIES) for (beyond in c("birth", "stay")) {
  space <- lumped_states(c0, 4L, 2L)
  lumped <- system_matrix(space, lumped_graph(space), 0.01, 0.2, 0.05, beyond)$A
  full <- full_lattice(c0, 4L, 0.01, 0.2, 0.05, beyond)
  start <- numeric(space$n + 1L)
  start[named_states(space)$p] <- 1
  x <- propagate(lumped, start, 11)[, 1L]
  full_start <- numeric(nrow(full$grid) + 1L)
  full_start[which(apply(full$grid, 1L, function(k) all(k == c0)))] <- 1
  y <- as.numeric(Matrix::expm(Matrix(full$A) * 11) %*% full_start)
  class <- apply(full$grid, 1L, function(k) {
    dev <- k[-1L] - c0
    state_key(k[1L], list(sort(unname(dev[dev != 0L]), decreasing = TRUE)))
  })
  summed <- c(vapply(space$key, function(k) sum(y[which(class == k)]), 0), y[length(y)])
  sizes <- vapply(space$key, function(k) sum(class == k), 0)
  stopifnot(setequal(unique(class), space$key), all(sizes == space$size))
  worst <- max(worst, abs(x - summed) / sum(summed))
}
check("lumped against full lattice with 3 chromosomes", worst, 1e-10)

cat(sprintf("%d test(s) failed\n", failed))
if (failed > 0L) quit(status = 1L)
