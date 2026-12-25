# kn_start_lib.R -- the back-projection of the starting frequency (package S, step S4).
# Specification: start/DEFINITION_START.md, revision 2 (sha256 b3d7c206...). Reference script: start/example_S1.R.
#
# WHAT THIS FILE IS. The method library. For ONE two-time-point data set it computes, for every karyotype with no cell at
# the first time point and at least one at the second, the lower and the upper end of the range of its starting frequency,
# the detection probability, the ratio shown beside, the flag and the class (3, 2b, 2a, 0, 1), for every cap level and for
# every division scenario it is given ("unknown", "recorded"), in continuous time (y_hi = 0) or in the step form of the
# simulators (y_hi > 0).
#
# WHAT IT NEVER SEES. Its inputs are counts, labels, days, depths and bounds (the rate bound beta_hi, the divisions as
# Lambda_hi, the cap levels, the step bound y_hi). It has no argument and no variable for anything else, reads no file and
# names no field of a population or of a stored data set. The static check tests/kn_start_static_check.R shows this.
# Truth enters only in start/kn_start_tables.R (the scoring functions).
#
# Base R only (stats for qbeta, uniroot). Source it; it defines functions and constants and does nothing else.
#
# Names: ks_* functions; KS_* constants. Notation of the note: a = c - 1; e = own exponent; Lam = Lambda_hi;
# kvec = the copy numbers of karyotype j; v = neighbour class (the neighbour's own copy number of the changed chromosome).

## ---------------------------------------------------------------------------------------------------------------
## Constants of the design (note 7.2, 7.3). They are constants of the generators, not read from any data set.
## ---------------------------------------------------------------------------------------------------------------
KS_GAMMA      <- 0.01                      # error level of each limit of the range (note 3.6, 3.7)
KS_FWER       <- 0.05                      # level of the flag over a whole data set (note 4.2)
KS_CAPS       <- c(1.1, 1.3, 2, 4)         # the cap levels (note 6.1)
KS_BETA_MAIN  <- 0.01                      # beta_hi, main range (note 7.2)
KS_BETA_STABLE <- 0.00174                  # beta_hi, stable-line range, tables T1 and T4 beside (note 7.2)
KS_F_FOUNDER  <- 0.459894905394435         # fitness of the family founder (design/DESIGN.md 7.2; note 7.3)
KS_DT         <- 0.1                       # the step of both simulators, days
KS_MARGIN     <- 1.1                       # margin on the recorded divisions (note 7.3)
KS_R_REF      <- log(1 + KS_DT * KS_F_FOUNDER) / KS_DT     # founder's rate per day
KS_G_REF      <- KS_R_REF / log(2)                         # founder's divisions per day
KS_G_HI       <- 2 * KS_G_REF                              # "divisions unknown": twice the founder's rate
KS_G_LO       <- KS_G_REF / 2                              # used only with an absolute cap
KS_Y_HI       <- KS_DT * log(2) * KS_G_HI                  # largest clock of one 0.1-day step (both scenarios)

#' Lambda_hi of the scenario "divisions unknown": ln 2 x g_hi x T (note 7.3).
ks_lambda_unknown <- function(days, g_hi = KS_G_HI) log(2) * g_hi * days
#' Lambda_hi of the scenario "divisions recorded": margin x ln 2 x D_rec (note 7.3). NA when D_rec is NA.
ks_lambda_recorded <- function(d_rec, margin = KS_MARGIN) margin * log(2) * d_rec
#' Step bound y_hi = 0.1 ln 2 g_hi (note 7.3). y_hi = 0 is the continuous form.
ks_step_bound <- function(g_hi = KS_G_HI, dt = KS_DT) dt * log(2) * g_hi
#' An absolute cap b_max (per day) turned into a relative one and combined with the cap level (note 2.2):
#' c_abs = b_max / (ln 2 x g_lo); the cap used is min(c, c_abs).
ks_cap_used <- function(cap, b_max = NULL, g_lo = KS_G_LO) {
  if (is.null(b_max)) return(cap)
  pmin(cap, b_max / (log(2) * g_lo))
}

## ---------------------------------------------------------------------------------------------------------------
## Kernel: probability that one daughter of a cell with p copies of a chromosome has ch copies (note 1.1;
## src/karst_core.h chromosome_transition_probability). Each copy missegregates with probability beta; a missegregating
## copy goes to one daughter (+1) and is missing in the other (-1).
## ---------------------------------------------------------------------------------------------------------------
ks_pij <- function(p, ch, beta) {
  d <- abs(p - ch)
  if (d > p) return(0)
  total <- 0
  m <- d
  while (m <= p) {
    lost <- (m + p - ch) / 2                       # missegregating copies that went to the other daughter
    if (lost >= 0 && lost <= m)
      total <- total + choose(p, m) * beta^m * (1 - beta)^(p - m) * 0.5^m * choose(m, lost)
    m <- m + 2
  }
  total
}

## The fixed ladder of rates (note 3.4): 0, then 10^(-7 + k/50), k = 0, 1, 2, ... (steps of 4.7%), up to 0.1.
KS_LADDER <- c(0, 10^(-7 + (0:300) / 50))
## log P(k -> k) on the ladder, k = 1..10 (rows)
KS_LOGSTAY <- t(vapply(1:10, function(k) log(vapply(KS_LADDER, function(b) ks_pij(k, k, b), numeric(1))),
                       numeric(length(KS_LADDER))))

# Cells of the rate ladder below beta_hi: cell i is [lo_i, hi_i]; the last cell ends at beta_hi (note 3.4).
.ks_cache <- new.env(parent = emptyenv())
ks_rate_cells <- function(beta_hi) {
  if (!is.finite(beta_hi) || beta_hi <= 0) stop("beta_hi must be positive (the rate bound of the method)", call. = FALSE)
  key <- paste0("cells|", format(beta_hi, digits = 17))
  hit <- .ks_cache[[key]]
  if (!is.null(hit)) return(hit)
  idx <- which(KS_LADDER < beta_hi)                # includes the rate 0
  out <- list(idx = idx, lo = KS_LADDER[idx], hi = c(KS_LADDER[idx[-1L]], beta_hi))
  .ks_cache[[key]] <- out
  out
}
# s_i = max(0, 2 P_jj(lo_i) - 1) on the cells; P_jj = the product over the chromosomes of j of P(k -> k) (note 12).
# Depends on the multiset of copy numbers only; memoised.
.ks_stay_s <- function(kvec, beta_hi) {
  tab <- tabulate(kvec, nbins = 10L)
  key <- paste0("stay|", format(beta_hi, digits = 17), "|", paste(tab, collapse = ","))
  hit <- .ks_cache[[key]]
  if (!is.null(hit)) return(hit)
  cl <- ks_rate_cells(beta_hi)
  logp <- as.numeric(crossprod(tab, KS_LOGSTAY[, cl$idx, drop = FALSE]))
  out <- pmax(0, 2 * exp(logp) - 1)
  .ks_cache[[key]] <- out
  out
}

## ---------------------------------------------------------------------------------------------------------------
## Functions of the note, 3.2
## ---------------------------------------------------------------------------------------------------------------
ks_H <- function(a, lam) if (abs(a) < 1e-12) lam else (1 - exp(-a * lam)) / a          # integral_0^lam exp(-a t) dt
ks_J <- function(a, lam) if (abs(a) < 1e-12) lam^2 / 2 else (lam - ks_H(a, lam)) / a    # integral_0^lam (lam - t) exp(-a t) dt
ks_I <- function(X, a, lam) {                                                           # integral_0^lam min(exp(-a t), X) dt
  X <- pmin(pmax(X, 0), 1)
  if (abs(a) < 1e-12) return(X * lam)
  lim <- exp(-a * lam)
  ifelse(X <= lim, X * lam, X * (-log(X) / a) + (X - lim) / a)
}

## One-sided Clopper-Pearson limits (note 3.6)
ks_cp_lower <- function(y, N, level) ifelse(y <= 0, 0, stats::qbeta(level, y, N - y + 1))
ks_cp_upper <- function(y, N, level) ifelse(y >= N, 1, stats::qbeta(1 - level, y + 1, N - y))

## The level of the flag, alpha*(N0): the root of 3 alpha / (1 - alpha^(1/N0)) = 0.05, in ln alpha on [ln 1e-12, ln 0.01],
## uniroot with tolerance 1e-14 (note 4.2, 12). A first time point of fewer than 6 cells has no root there: NA, no flag.
ks_alpha_star <- function(N0, fwer = KS_FWER) {
  key <- paste0("alpha|", format(N0, digits = 17), "|", format(fwer, digits = 17))
  hit <- .ks_cache[[key]]
  if (!is.null(hit)) return(hit)
  f <- function(la) 3 * exp(la) - fwer * (1 - exp(la / N0))
  lo <- log(1e-12); hi <- log(0.01)
  out <- if (is.finite(N0) && N0 >= 1 && f(lo) < 0 && f(hi) > 0)
    exp(stats::uniroot(f, c(lo, hi), tol = 1e-14)$root) else NA_real_
  .ks_cache[[key]] <- out
  out
}
## l* = 1 - alpha*^(1/N0): the share that N0 fair cells show with probability 1 - alpha*
ks_l_star <- function(N0, fwer = KS_FWER) { as <- ks_alpha_star(N0, fwer); 1 - as^(1 / N0) }
## Detection probability when the share is x (note 4.1)
ks_detection <- function(x, N0) 1 - (1 - x)^N0

## ---------------------------------------------------------------------------------------------------------------
## Conditions (B4) of the note (3.1): where one fails the lower end is 0. A copy number below 1 cannot occur in either
## simulator (a daughter with a zero copy dies) and the note's kernel table starts at 1: it is treated as (B4) failing.
## ---------------------------------------------------------------------------------------------------------------
ks_b4_ok <- function(kvec, beta_hi) {
  kmax <- max(kvec); k1 <- kmax + 1; kp <- kmax + 2; K <- sum(kvec)
  all(kvec >= 1) && kmax <= 10 && (K + k1) * beta_hi <= 2 && beta_hi * kp^2 <= 2 * k1 && beta_hi <= 0.05
}

## ---------------------------------------------------------------------------------------------------------------
## The lower end (note 3.4, 3.5)
##   x     lower limit of the later share of j (or any later share)
##   Xv    shares (or upper limits) of the neighbours of j, by class v
##   v     the classes (copy numbers of the neighbours in the changed chromosome); length(v) = length(Xv)
##   kvec  copy numbers of j;  cap  c;  lam  Lambda_hi;  beta_hi;  y_hi  largest clock of one step (0: continuous)
## detail = TRUE returns the table of rate cells instead of the minimum.
## ---------------------------------------------------------------------------------------------------------------
ks_lower_core <- function(x, Xv, v, kvec, cap, lam, beta_hi, y_hi = 0, detail = FALSE) {
  a <- cap - 1
  kmax <- max(kvec); k1 <- kmax + 1; kp <- kmax + 2
  if (!ks_b4_ok(kvec, beta_hi)) return(if (detail) NULL else 0)
  cl <- ks_rate_cells(beta_hi)
  s <- .ks_stay_s(kvec, beta_hi)
  if (y_hi > 0) {                                   # step form (note 3.5)
    cb <- (exp(cap * y_hi) - 1) / (y_hi * (1 - beta_hi))
    e <- log1p((exp(cap * y_hi) - 1) * s) / y_hi - 1
  } else {                                          # continuous time
    cb <- cap
    e <- cap * s - 1
  }
  b <- cl$hi                                        # the upper rate of each cell
  m <- b * k1
  # form 1 (no data), at the cell's own exponent e(lower rate) and production at the upper rate
  ex <- exp(-e * lam)
  lfree <- ifelse(abs(e) < 1e-12, x - cb * m * lam, x * ex - cb * m * (1 - ex) / e)
  # Overflow (S4-F2): with e < 0 and -e * lam above about 709, exp(-e * lam) is Inf and the form above is Inf - Inf = NaN. The form is
  # ex * (x + w) - w with w = cb * m / e < 0; its limit is +Inf, -Inf or -w by the sign of x + w. Only these cells are rewritten;
  # where exp() is finite the value above is untouched (bit for bit).
  ov <- !is.finite(ex) & abs(e) >= 1e-12
  if (any(ov)) {
    xw <- rep_len(x, length(lfree)) + cb * m / e
    lfree[ov] <- ifelse(xw[ov] > 0, Inf, ifelse(xw[ov] < 0, -Inf, -(cb * m / e)[ov]))
  }
  g_free <- pmin(x, lfree)
  # form 2 (data)
  lam2 <- 2 * b * k1 + 2 * (b * kp)^2
  eps2 <- (b * kp)^2 / 2
  q1 <- cb * b * sum(v * ks_I(Xv, a, lam))
  q2 <- cb^2 * b * k1 * lam2 * ks_J(a, lam) + cb * eps2 * ks_H(a, lam)
  Q <- pmin(q1 + q2, cb * b * k1 * ks_H(a, lam))
  d <- a - e
  D <- exp(e * lam) + cb * b * k1 * exp(e * lam) * ifelse(d < 1e-12, lam, expm1(d * lam) / pmax(d, 1e-300))
  # Overflow (S4-F2): with e < 0 and d * lam above about 709, exp(e lam) = 0 and expm1(d lam) = Inf make D = 0 * Inf = NaN. The product is
  # exp(e lam) (exp(d lam) - 1) = exp(a lam) - exp(e lam) (d + e = a), so D = exp(e lam) + cb b k1 (exp(a lam) - exp(e lam)) / d, and it is
  # Inf where exp(a lam) is. Only the NaN cells are rewritten.
  nan_D <- is.nan(D) & d >= 1e-12
  if (any(nan_D)) D[nan_D] <- (exp(e * lam) + cb * b * k1 * (exp(a * lam) - exp(e * lam)) / d)[nan_D]
  d_bar <- pmin(exp(a * lam), ifelse(cb * b * k1 <= d, pmax(1, D), Inf))
  g_data <- pmax(0, x - exp(a * lam) * Q) / d_bar
  cell <- pmax(g_free, g_data, 0)
  if (detail) return(data.frame(b_lo = cl$lo, b_hi = b, e = e, g_free = g_free, g_data = g_data, cell = cell))
  min(cell)
}

## ---------------------------------------------------------------------------------------------------------------
## Neighbours (note 3.2): the one-step neighbours of j differ by one copy of one chromosome: j - e_h (if k_h >= 2) and
## j + e_h. A neighbour counts whether or not a simulator could hold it. Its class is its own copy number v in the
## chromosome where it differs from j.
## ---------------------------------------------------------------------------------------------------------------
ks_parse_labels <- function(labels) {
  parts <- strsplit(labels, ".", fixed = TRUE)
  n <- unique(lengths(parts))
  if (length(n) != 1L) stop("karyotype labels of different lengths", call. = FALSE)
  m <- matrix(suppressWarnings(as.integer(unlist(parts, use.names = FALSE))), ncol = n, byrow = TRUE)
  if (anyNA(m)) stop("a karyotype label is not a dot-separated list of integers", call. = FALSE)
  m
}
ks_format_labels <- function(m) {
  out <- as.character(m[, 1L])
  for (i in seq_len(ncol(m))[-1L]) out <- paste(out, m[, i], sep = ".")
  out
}

# For the rows of K (copy numbers of the karyotypes j): the classes that occur (logical matrix, columns = classes
# 1..maxv) and the summed first-time-point counts by class. y0 is a named numeric vector (names = labels).
ks_neighbour_table <- function(K, y0, maxv = max(K) + 1L) {
  nr <- nrow(K)
  occ <- matrix(FALSE, nr, maxv)
  Y0v <- matrix(0, nr, maxv)
  nms <- names(y0)
  for (h in seq_len(ncol(K))) for (dir in c(-1L, 1L)) {
    Kn <- K
    Kn[, h] <- K[, h] + dir
    ok <- if (dir < 0L) K[, h] >= 2L else rep(TRUE, nr)
    vcl <- Kn[, h]                                 # the neighbour's own copy number: the class
    idx <- which(ok)
    if (!length(idx)) next
    cnt <- y0[match(ks_format_labels(Kn[idx, , drop = FALSE]), nms)]
    cnt[is.na(cnt)] <- 0
    pos <- cbind(idx, vcl[idx])
    occ[pos] <- TRUE
    Y0v[pos] <- Y0v[pos] + cnt
  }
  list(occ = occ, Y0v = Y0v)
}

## ---------------------------------------------------------------------------------------------------------------
## The range of one karyotype at one error level (note 3.6, 3.7)
##   y1, N1     its count and the depth at the second time point;  Y0v  summed neighbour counts by class (length(v));
##   v          the classes that occur;  N0  depth of the first time point;  level  the error level e
## Returns x_low, ceiling, L, U, u_det.
## ---------------------------------------------------------------------------------------------------------------
ks_range_one <- function(y1, N1, Y0v, v, N0, kvec, cap, lam, beta_hi, level, y_hi = 0) {
  x_low <- ks_cp_lower(y1, N1, level)
  x_up <- ks_cp_upper(y1, N1, level)
  Uv <- ks_cp_upper(Y0v, N0, level / length(v))
  L <- ks_lower_core(x_low, Uv, v, kvec, cap, lam, beta_hi, y_hi)
  delta <- cap * max(0, 1 - 2 * (1 - beta_hi)^sum(kvec))
  u_det <- 1 - level^(1 / N0)
  c(x_low = x_low, ceiling = exp(-(cap - 1) * lam) * x_low, L = L, U = min(u_det, x_up * exp((1 + delta) * lam), 1), u_det = u_det)
}

## ks_class(): the class of note 4.4, first rule that holds decides. Vectorised.
##   "3" flagged; "2b" L > U; "2a" 0 < L <= U; "0" L = 0 and the ceiling is below one expected cell; "1" otherwise.
ks_class <- function(flag, L, U, ceiling_cells) {
  ifelse(flag, "3", ifelse(L > U, "2b", ifelse(L > 0, "2a", ifelse(ceiling_cells < 1, "0", "1"))))
}
KS_CLASS_NAMES <- c(`3` = "inconsistent with a fair first sample (flag)", `2b` = "above the detection limit, not flagged",
                    `2a` = "present below detection", `0` = "empty: no inference possible", `1` = "may have arisen in the interval")

## One karyotype, both levels: the range at gamma, the flag at alpha*(N0), the class (note 4.3, 4.4).
ks_classify_one <- function(y1, N1, Y0v, v, N0, kvec, cap, lam, beta_hi, y_hi = 0, gamma = KS_GAMMA, fwer = KS_FWER) {
  as <- ks_alpha_star(N0, fwer)
  ls <- 1 - as^(1 / N0)
  r <- ks_range_one(y1, N1, Y0v, v, N0, kvec, cap, lam, beta_hi, gamma, y_hi)
  Ls <- if (is.na(as)) NA_real_ else ks_range_one(y1, N1, Y0v, v, N0, kvec, cap, lam, beta_hi, as, y_hi)[["L"]]
  flag <- y1 >= 2 && !is.na(Ls) && Ls >= ls
  cc <- N0 * r[["ceiling"]]
  data.frame(cap = cap, N0 = N0, y1 = y1, x_low = r[["x_low"]], ceiling = r[["ceiling"]], ceiling_cells = cc, L = r[["L"]], U = r[["U"]],
             u_det = r[["u_det"]], cells0 = N0 * r[["L"]], D = ks_detection(r[["L"]], N0), ratio = r[["L"]] / (y1 / N1),
             L_star = Ls, l_star = ls, flag = flag, class = ks_class(flag, r[["L"]], r[["U"]], cc), stringsAsFactors = FALSE)
}

## ---------------------------------------------------------------------------------------------------------------
## A whole data set (note 12). counts: a numeric matrix with two columns (the first and the second time point; the
## input's two columns) and the karyotype labels as row names; every karyotype of the input, inside the domain or not.
##   caps       the cap levels
##   lambda_hi  named numeric vector, one Lambda_hi per division scenario ("unknown", "recorded"): an INPUT, not chosen
##              here. A scenario whose value is NA is left out (no record).
##   beta_hi    rate bound;  y_hi  step bound (0 = continuous time)
## Returns one row per karyotype with no cell at the first time point and at least one at the second (set U), cap and
## scenario. The data set's own depths are the column sums (note 12 step 1); N0, N1 may be given for a constructed case.
## ---------------------------------------------------------------------------------------------------------------
ks_backproject <- function(counts, caps = KS_CAPS, lambda_hi, beta_hi = KS_BETA_MAIN, y_hi = KS_Y_HI,
                           gamma = KS_GAMMA, fwer = KS_FWER, N0 = NULL, N1 = NULL) {
  if (!is.matrix(counts) || ncol(counts) != 2L || is.null(rownames(counts))) stop("counts: a matrix of two columns with karyotype labels as row names", call. = FALSE)
  if (is.null(names(lambda_hi)) || anyDuplicated(names(lambda_hi))) stop("lambda_hi: a named vector, one value per scenario", call. = FALSE)
  lambda_hi <- lambda_hi[!is.na(lambda_hi)]
  if (is.null(N0)) N0 <- sum(counts[, 1L])
  if (is.null(N1)) N1 <- sum(counts[, 2L])
  y0 <- stats::setNames(as.numeric(counts[, 1L]), rownames(counts))
  y1 <- as.numeric(counts[, 2L])
  inU <- which(y0 == 0 & y1 >= 1)
  cols <- c("label", "y0", "y1", "N0", "N1", "n_classes", "b4_ok", "cap", "scenario", "lambda_hi", "beta_hi", "y_hi", "x_low", "ceiling", "ceiling_cells",
            "L", "U", "u_det", "cells0", "D", "ratio", "L_star", "l_star", "flag", "class")
  if (!length(inU) || !length(lambda_hi)) return(stats::setNames(data.frame(matrix(nrow = 0L, ncol = length(cols))), cols))
  lab <- rownames(counts)[inU]
  K <- ks_parse_labels(lab)
  nb <- ks_neighbour_table(K, y0)
  as <- ks_alpha_star(N0, fwer)
  ls <- 1 - as^(1 / N0)
  rows <- vector("list", length(inU) * length(caps) * length(lambda_hi)); n <- 0L
  for (i in seq_along(inU)) {
    kvec <- K[i, ]
    v <- which(nb$occ[i, ])
    Y0v <- nb$Y0v[i, v]
    b4 <- ks_b4_ok(kvec, beta_hi)
    for (sc in names(lambda_hi)) for (cap in caps) {
      lam <- lambda_hi[[sc]]
      r <- ks_range_one(y1[inU[i]], N1, Y0v, v, N0, kvec, cap, lam, beta_hi, gamma, y_hi)
      Ls <- if (is.na(as)) NA_real_ else ks_range_one(y1[inU[i]], N1, Y0v, v, N0, kvec, cap, lam, beta_hi, as, y_hi)[["L"]]
      n <- n + 1L
      rows[[n]] <- list(label = lab[i], y0 = 0, y1 = y1[inU[i]], N0 = N0, N1 = N1, n_classes = length(v), b4_ok = b4, cap = cap, scenario = sc,
                        lambda_hi = lam, beta_hi = beta_hi, y_hi = y_hi, x_low = r[["x_low"]], ceiling = r[["ceiling"]],
                        ceiling_cells = N0 * r[["ceiling"]], L = r[["L"]], U = r[["U"]], u_det = r[["u_det"]], cells0 = N0 * r[["L"]],
                        D = ks_detection(r[["L"]], N0), ratio = r[["L"]] / (y1[inU[i]] / N1), L_star = Ls, l_star = ls, flag = NA, class = NA_character_)
    }
  }
  rows <- rows[seq_len(n)]
  out <- as.data.frame(stats::setNames(lapply(cols, function(cn) unlist(lapply(rows, function(r) r[[cn]]), use.names = FALSE)), cols),
                       stringsAsFactors = FALSE)
  out$flag <- out$y1 >= 2 & !is.na(out$L_star) & out$L_star >= out$l_star
  out$class <- ks_class(out$flag, out$L, out$U, out$ceiling_cells)
  out
}

## Does a data set carry a flag? (note 4.3) One value per cap level and scenario.
ks_dataset_flags <- function(out) {
  if (!nrow(out)) return(data.frame(scenario = character(), cap = numeric(), flagged = logical(), n_flagged = integer()))
  key <- paste(out$scenario, out$cap)
  agg <- tapply(out$flag, key, sum)
  first <- !duplicated(key)
  data.frame(scenario = out$scenario[first], cap = out$cap[first], n_flagged = as.integer(agg[key[first]]), flagged = agg[key[first]] > 0,
             row.names = NULL, stringsAsFactors = FALSE)
}
