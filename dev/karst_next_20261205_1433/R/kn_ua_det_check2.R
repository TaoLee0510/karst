# kn_ua_det_check2.R -- DET, expected cell numbers of karyotypes on a fixed map, step by step.
# Second, independent implementation (step 2A.2D), written from design/D_UA_STAGE2A_r3.md sections 5.2 and 1.1 only.
# Plain R, dense matrix. No package kernel: the chance of a daughter's change is computed here (rule 5).
#
# One step (rules 2, 3, 8): d_i = min(dt * max(f_i, 0), 1) * x_i;  x_j <- x_j - d_j + sum_i 2 Q_ij d_i.
# Q_ij = product over chromosomes of P(change | parent copy number) (rule 6). Culling (rule 9) and the rounding of
# the start to whole cells (rule 10) are left out, as 5.2 says.
# Lost mass (per requested step): daughters off the map or in dropped entries, summed from step 1 to that step,
# as a share of all daughters born up to that step; 0 if no daughter was ever born.
#
# Memory: Q is n x n doubles, 8 n^2 bytes (200 MB for 5,000 nodes). It is filled in blocks of 500 columns, whose
# temporary matrices are 20 MB each; expect below 0.6 GB for 5,000 nodes, R included. Time grows as n^2 per step.
#
# Script use: Rscript R/kn_ua_det_check2.R --input FILE.rds --out FILE.rds
#   input: list(nodes, values, start, beta); output: list(shares, lost_mass, checks, input_sha256). No overwrite.

# Chance of the change -m..m of one chromosome with m copies in one daughter (rule 5): the sum of m independent
# terms, each -1, 0, +1 with chance beta/2, 1 - beta, beta/2. Computed by convolving the one-copy term m times.
kua_det2_change <- function(m, beta) {
  p <- 1
  one <- c(beta / 2, 1 - beta, beta / 2)
  for (k in seq_len(m)) p <- c(p, 0, 0) * one[1L] + c(0, p, 0) * one[2L] + c(0, 0, p) * one[3L]
  names(p) <- -m:m
  p
}

# A[m, h] = chance that a daughter of a parent with m copies has h copies, m and h in 1..mmax.
kua_det2_table <- function(mmax, beta) {
  A <- matrix(0, mmax, mmax)
  for (m in seq_len(mmax)) {
    p <- kua_det2_change(m, beta)
    h <- (-m:m) + m
    keep <- h >= 1L & h <= mmax
    A[m, h[keep]] <- p[keep]
  }
  A
}

kua_det2 <- function(nodes, values, start, beta, steps = c(110, 260, 700), dt = 0.1, cut = 1e-12) {
  bad <- function(...) stop("kua_det2: ", ..., call. = FALSE)
  whole <- function(v) is.numeric(v) && length(v) > 0L && all(is.finite(v)) && all(v == round(v))
  if (!is.character(nodes) || length(nodes) == 0L) bad("nodes must be a non-empty character vector")
  if (anyNA(nodes)) bad("NA in nodes")
  if (any(grepl("(^|[.])-", nodes))) bad("a node has a chromosome with a negative copy number")
  if (!all(grepl("^[0-9]+([.][0-9]+)*$", nodes))) bad("a node is not whole copy numbers separated by '.'")
  parts <- strsplit(nodes, ".", fixed = TRUE)
  nchr <- lengths(parts)
  if (any(nchr != nchr[1L])) bad("nodes differ in the number of chromosomes")
  n <- length(nodes)
  nchr <- nchr[1L]
  K <- matrix(as.integer(unlist(parts)), nrow = n, ncol = nchr, byrow = TRUE)
  if (anyNA(K)) bad("a copy number is too large")
  if (any(K < 1L)) bad("a node has a chromosome with 0 copies; 5.2 expects no such node on a map")
  if (anyDuplicated(K)) bad("duplicate nodes")
  vec <- function(v, what) {
    if (!is.numeric(v) || length(v) != n) bad(what, " must be numeric with one entry per node")
    if (!all(is.finite(v))) bad("NA or non-finite entry in ", what)
    if (!is.null(names(v)) && !identical(names(v), nodes)) bad("names of ", what, " differ from nodes")
    as.numeric(v)
  }
  f <- vec(values, "values")
  s <- vec(start, "start")
  if (any(s < 0)) bad("negative start")
  if (!is.finite(sum(s)) || sum(s) <= 0) bad("start has no positive finite sum")
  if (!is.numeric(beta) || length(beta) != 1L || !is.finite(beta) || beta < 0 || beta > 1)
    bad("beta must be one number from 0 to 1")
  if (!whole(steps) || any(steps < 1) || any(diff(steps) <= 0)) bad("steps must be increasing whole numbers from 1")
  if (!is.numeric(dt) || length(dt) != 1L || !is.finite(dt) || dt <= 0) bad("dt must be one positive number")
  if (!is.numeric(cut) || length(cut) != 1L || !is.finite(cut) || cut < 0) bad("cut must be one number from 0")

  mmax <- max(K)
  dist_err <- max(vapply(seq_len(mmax), function(m) abs(sum(kua_det2_change(m, beta)) - 1), numeric(1)))
  if (dist_err > 1e-10) bad("a one-chromosome change distribution does not sum to 1")
  A <- kua_det2_table(mmax, beta)

  # Q[i, j]: parent i, daughter j. Built by blocks of columns; entries below cut are set to 0.
  Q <- matrix(0, n, n)
  dropped <- numeric(n)
  n_dropped <- 0
  for (first in seq(1L, n, by = 500L)) {
    cols <- first:min(first + 499L, n)
    B <- matrix(1, n, length(cols))
    for (k in seq_len(nchr)) B <- B * A[K[, k], K[cols, k], drop = FALSE]
    small <- which(B > 0 & B < cut)
    if (length(small)) {
      n_dropped <- n_dropped + length(small)
      D <- matrix(0, n, length(cols))
      D[small] <- B[small]
      dropped <- dropped + rowSums(D)
      B[small] <- 0
    }
    Q[, cols] <- B
  }
  kept <- rowSums(Q)
  if (any(kept > 1 + 1e-10)) bad("a row of the kernel sums to more than 1")
  miss <- pmax(1 - kept, 0)   # share of a daughter of parent i that is off the map or dropped

  rate <- pmin(dt * pmax(f, 0), 1)
  x <- s / sum(s)
  last <- max(steps)
  shares <- matrix(NA_real_, n, length(steps), dimnames = list(nodes, as.character(steps)))
  lost_mass <- stats::setNames(numeric(length(steps)), as.character(steps))
  ledger <- matrix(0, last, 4L, dimnames = list(NULL, c("before", "divisions", "lost", "after")))
  born_sum <- 0
  lost_sum <- 0
  n_rescale <- 0L
  worst <- 0
  for (t in seq_len(last)) {
    before <- sum(x)
    d <- rate * x
    x <- x - d + 2 * as.vector(crossprod(Q, d))
    born <- 2 * sum(d)
    lost <- 2 * sum(d * miss)
    born_sum <- born_sum + born
    lost_sum <- lost_sum + lost
    ledger[t, ] <- c(before, sum(d), lost, sum(x))
    scale <- before + sum(d)
    if (scale > 0) worst <- max(worst, abs(sum(x) + lost - scale) / scale)
    w <- match(t, steps)
    if (!is.na(w)) {
      shares[, w] <- x / sum(x)     # NaN if no cell is left
      lost_mass[w] <- if (born_sum > 0) lost_sum / born_sum else 0
    }
    total <- sum(x)
    if (total > 1e100) {
      x <- x / total
      born_sum <- born_sum / total
      lost_sum <- lost_sum / total
      n_rescale <- n_rescale + 1L
    }
  }
  if (worst > 1e-9) bad("cells do not balance, relative residual ", format(worst))
  if (any(x < 0)) bad("negative cell numbers")
  checks <- list(
    input = "nodes, values, start, beta, steps, dt, cut accepted",
    n_nodes = n, n_chromosomes = nchr, max_copy = mmax,
    change_distribution_max_abs_sum_minus_1 = dist_err,
    kernel_row_sum_range = range(kept),
    dropped_entries = n_dropped, dropped_max_row_sum = max(dropped),
    nodes_value_not_above_0 = sum(f <= 0),
    balance_max_rel_residual = worst, n_rescale = n_rescale,
    all_cells_lost = any(!is.finite(shares)),
    ledger = ledger)
  list(shares = shares, lost_mass = lost_mass, checks = checks)
}

kua_det2_sha256 <- function(path) {
  if (requireNamespace("digest", quietly = TRUE)) return(digest::digest(file = path, algo = "sha256"))
  tool <- if (nzchar(Sys.which("sha256sum"))) list("sha256sum", character(0)) else list("shasum", c("-a", "256"))
  out <- system2(tool[[1L]], c(tool[[2L]], shQuote(path)), stdout = TRUE)
  h <- sub("[[:space:]].*$", "", out[1L])
  if (!grepl("^[0-9a-f]{64}$", h)) stop("kua_det2: no sha256 of ", path, call. = FALSE)
  h
}

kua_det2_main <- function(args) {
  if (length(args) != 4L || !setequal(args[c(1L, 3L)], c("--input", "--out")))
    stop("usage: Rscript R/kn_ua_det_check2.R --input FILE.rds --out FILE.rds", call. = FALSE)
  input <- args[which(args == "--input")[1L] + 1L]
  out <- args[which(args == "--out")[1L] + 1L]
  if (file.exists(out)) stop("kua_det2: refuses to overwrite ", out, call. = FALSE)
  if (!file.exists(input)) stop("kua_det2: no input file ", input, call. = FALSE)
  sha <- kua_det2_sha256(input)
  z <- readRDS(input)
  need <- c("nodes", "values", "start", "beta")
  if (!is.list(z) || !setequal(names(z), need) || length(z) != 4L)
    stop("kua_det2: the input must be a list with exactly nodes, values, start, beta", call. = FALSE)
  res <- kua_det2(z$nodes, z$values, z$start, z$beta)
  res$input_sha256 <- sha
  tmp <- tempfile("kua_det2_", tmpdir = dirname(out), fileext = ".tmp")
  on.exit(unlink(tmp), add = TRUE)
  saveRDS(res, tmp)
  if (file.exists(out) || !file.rename(tmp, out)) stop("kua_det2: could not write ", out, call. = FALSE)
  invisible(out)
}

if (sys.nframe() == 0L) kua_det2_main(commandArgs(trailingOnly = TRUE))
