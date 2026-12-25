# kn_l1e_toy.R -- synthetic risk study of the residual prior form for large steps (PLAN_OL1e step 2.3).
# Protocol L1E_TOY_v1 = design/D1e_FORM.md (frozen part A, revision r3) sections 0, 1, 3, 5, 6.
# Synthetic numbers only. No population, data set, fit record or results table is read.
#
# Usage (from the study folder):
#   Rscript R/kn_l1e_toy.R --part 1|2          generate, fit, write toy_datasets/toy_planted/toy_cpu of that part
#   Rscript R/kn_l1e_toy.R --pilot             timing pilot: replicate index 1 under pilot seeds, not summarised
#   Rscript R/kn_l1e_toy.R --summarise         toy_summary.tsv and toy_rule.tsv from the part files
#   Rscript R/kn_l1e_toy.R --hash --info_source_file=F --info_source_sha256=H --info_source_column=C --info_conversion=L
#                                              writes protocol_hash.txt (only this way, never as a side effect)
# Outputs under results_local/l1e_toy/ (STUDY = working directory, or --study=DIR).
# Sourcing the file defines the functions only; main runs only when the file is the script.

suppressPackageStartupMessages({
  library(digest)
  library(statmod)
})

L1E_ID        <- "L1E_TOY_v1"
L1E_FORMS     <- c("G", "Hk2", "Hk1", "Hk3", "Ha10", "Ha5", "Ha20", "S2", "T6", "C1")
L1E_PRIMARY   <- c("Hk2", "Ha10", "S2", "T6", "C1")
L1E_SENS      <- list(Hk2 = c("Hk1", "Hk3"), Ha10 = c("Ha5", "Ha20"))
L1E_NONLC     <- c("T6", "C1")
L1E_LOG_LO    <- log(1e-4)
L1E_LOG_HI    <- log(0.5)
L1E_LOG_MU    <- log(0.01)
L1E_LOG_SD    <- 1.5
L1E_STEP_A    <- c(x1.3 = 0.1231, x2 = 0.3579)   # r2 (ledger row 504): sizes in g of a x1.3 and a x2 event; labels are cell and seed-key labels
L1E_NS        <- c(50L, 200L, 1000L)
L1E_REP_MAX   <- function(s0, n) if (n == 1000L) 30L else 100L
L1E_CPU_STOP  <- 6600
L1E_MIN_REPS  <- function(n) if (n == 1000L) 15L else 50L
L1E_GRID_ETA  <- seq(log(1e-4), log(0.5), length.out = 87)

## ------------------------------------------------------------------------------------------------------
## Seeds (P10)
## ------------------------------------------------------------------------------------------------------
l1e_sha256_str <- function(s) digest::digest(s, algo = "sha256", serialize = FALSE)
l1e_fmt_s0 <- function(s0) format(s0, scientific = FALSE, trim = TRUE)
l1e_key <- function(stream, s0, n, k, size, cls, rep, pilot = FALSE) {
  id <- if (pilot) paste0(L1E_ID, "_pilot") else L1E_ID
  paste0(id, "|", stream, "|s0=", l1e_fmt_s0(s0), "|n=", n, "|k=", k, "|size=", size, "|class=", cls, "|rep=", rep)
}
l1e_seed_of <- function(key) strtoi(substr(l1e_sha256_str(key), 1, 7), 16L)
l1e_set_seed <- function(key) {
  RNGkind("Mersenne-Twister", "Inversion", "Rejection")
  set.seed(l1e_seed_of(key))
}

## ------------------------------------------------------------------------------------------------------
## Information table (P4)
## ------------------------------------------------------------------------------------------------------
l1e_fallback_info <- function() {
  d <- data.frame(state_class = c("major", "non_major", "non_major"),
                  info_class = c("major", "non_major_high", "non_major_low"),
                  share = c(0.10, 0.45, 0.45), stringsAsFactors = FALSE)
  d$label <- d$info_class
  d$lam_set <- list(c(1e3, 3e3, 1e4, 3e4, 1e5), c(100, 300, 1000), c(3, 10, 30))
  d$lam_q <- list(NULL, NULL, NULL)
  d
}
L1E_QP <- c(0.05, 0.25, 0.50, 0.75, 0.95)
l1e_read_info <- function(path) {
  if (!file.exists(path)) return(l1e_fallback_info())
  d <- read.delim(path, stringsAsFactors = FALSE)
  need <- c("state_class", "info_class", "share", paste0("lambda_q", c("05", "25", "50", "75", "95")))
  if (!all(need %in% names(d))) stop("information table: missing columns ", paste(setdiff(need, names(d)), collapse = ","))
  d <- d[, need]
  if (abs(sum(d$share) - 1) > 1e-8) stop("information table: shares do not sum to 1")
  if (!all(d$state_class %in% c("major", "non_major"))) stop("information table: state_class must be major or non_major")
  dup <- duplicated(d$info_class) | duplicated(d$info_class, fromLast = TRUE)
  d$label <- ifelse(dup, paste(d$state_class, d$info_class, sep = "/"), d$info_class)
  if (any(grepl("|", d$label, fixed = TRUE))) stop("information table: a class label must not contain '|'")
  q <- as.matrix(d[, paste0("lambda_q", c("05", "25", "50", "75", "95"))])
  if (any(!is.finite(q)) || any(q <= 0) || any(t(apply(q, 1, diff)) < 0)) stop("information table: quantiles must be positive and nondecreasing")
  d$lam_set <- replicate(nrow(d), NULL, simplify = FALSE)
  d$lam_q <- lapply(seq_len(nrow(d)), function(i) q[i, ])
  d
}
## n * share by largest remainder (ties by table order)
l1e_counts <- function(share, n) {
  x <- n * share; b <- floor(x + 1e-9); r <- n - sum(b)
  if (r > 0) { o <- order(-(x - b), seq_along(x)); b[o[seq_len(r)]] <- b[o[seq_len(r)]] + 1L }
  as.integer(b)
}
l1e_draw_lambda <- function(info, i, m) {
  if (m == 0L) return(numeric(0))
  if (!is.null(info$lam_set[[i]])) return(info$lam_set[[i]][sample.int(length(info$lam_set[[i]]), m, replace = TRUE)])
  u <- runif(m, 0.05, 0.95)
  exp(approx(L1E_QP, log(info$lam_q[[i]]), xout = u)$y)
}

## ------------------------------------------------------------------------------------------------------
## Cells and data sets (P3, P5)
## ------------------------------------------------------------------------------------------------------
l1e_cells <- function(info) {
  d <- data.frame(k = 0L, size = "none", cls = "none", stringsAsFactors = FALSE)
  for (k in c(1L, 2L, 5L)) for (sz in names(L1E_STEP_A)) for (cl in info$label)
    d <- rbind(d, data.frame(k = k, size = sz, cls = cl, stringsAsFactors = FALSE))
  d$cell <- paste(d$k, d$size, d$cls, sep = "|")
  d
}
l1e_cell_skipped <- function(info, n, k, cls) k > 0 && l1e_counts(info$share, n)[match(cls, info$label)] < k
l1e_make_dataset <- function(info, s0, n, k, size, cls, rep, pilot = FALSE) {
  cnt <- l1e_counts(info$share, n)
  st_lab <- rep(info$label, cnt); st_class <- rep(info$state_class, cnt)
  l1e_set_seed(l1e_key("design", s0, n, k, size, cls, rep, pilot))
  lam <- unlist(lapply(seq_len(nrow(info)), function(i) l1e_draw_lambda(info, i, cnt[i])))
  large <- integer(0); sgn <- numeric(0)
  if (k > 0) {
    pool <- which(st_lab == cls)
    large <- pool[sample.int(length(pool), k)]
    sgn <- sample(c(-1, 1), k, replace = TRUE)
  }
  l1e_set_seed(l1e_key("core", s0, n, k, size, cls, rep, pilot))
  e <- rnorm(n, 0, s0)
  if (k > 0) e[large] <- sgn * L1E_STEP_A[[size]]
  l1e_set_seed(l1e_key("noise", s0, n, k, size, cls, rep, pilot))
  eps <- rnorm(n)
  isl <- rep(FALSE, n); isl[large] <- TRUE
  list(s0 = s0, n = n, k = k, size = size, cls = cls, rep = rep, pilot = pilot,
       x = e + eps / sqrt(lam), lam = lam, e = e, large = isl, st_lab = st_lab, st_class = st_class)
}

## ------------------------------------------------------------------------------------------------------
## Prior forms (section 1): negative log density nld, pull psi = nld', dpsi, d2psi, and the eta derivatives
## ------------------------------------------------------------------------------------------------------
l1e_spec <- function(form) {
  switch(form,
         G = list(type = "G"), S2 = list(type = "G"),
         Hk1 = list(type = "Hk", par = 1), Hk2 = list(type = "Hk", par = 2), Hk3 = list(type = "Hk", par = 3),
         Ha5 = list(type = "Ha", par = 5), Ha10 = list(type = "Ha", par = 10), Ha20 = list(type = "Ha", par = 20),
         T6 = list(type = "T", par = 6), C1 = list(type = "C1"),
         stop("unknown form ", form))
}
l1e_logconcave <- function(spec) spec$type %in% c("G", "Hk", "Ha")
l1e_has_grad <- function(spec) spec$type != "C1"

.l1e_scale_family <- function(out, e) {   # rho(e; sigma) = rho0(e / sigma) + eta + const
  out$nld_eta <- 1 - e * out$psi
  out$nld_etaeta <- e * out$psi + e^2 * out$dpsi
  out$psi_eta <- -out$psi - e * out$dpsi
  out$dpsi_eta <- -2 * out$dpsi - e * out$d2psi
  out
}
.l1e_ev_G <- function(e, eta, deriv) {
  v0 <- exp(2 * eta)
  out <- list(nld = 0.5 * log(2 * pi) + eta + e^2 / (2 * v0), psi = e / v0, dpsi = rep_len(1 / v0, length(e)))
  if (deriv) { out$d2psi <- numeric(length(e)); out <- .l1e_scale_family(out, e) }
  out
}
.l1e_ev_H <- function(e, eta, deriv, kind, par) {
  s <- exp(eta)
  if (kind == "k") { al <- par / s; de <- par * s; z <- rep_len(par^2, length(e)) }
  else { al <- rep_len(par, length(e)); de <- par * s^2; z <- par^2 * s^2 }
  r <- sqrt(de^2 + e^2)
  k1s <- besselK(z, 1, expon.scaled = TRUE)
  out <- list(nld = al * e^2 / (de + r) + log(2 * de) + log(k1s), psi = al * e / r, dpsi = al * de^2 / r^3)
  if (deriv) {
    out$d2psi <- -3 * al * de^2 * e / r^5
    if (kind == "k") out <- .l1e_scale_family(out, e)
    else {
      R <- besselK(z, 0, expon.scaled = TRUE) / k1s
      out$nld_eta <- 2 * z * (de / r - R)
      out$nld_etaeta <- 8 * al * de^2 / r - 4 * al * de^4 / r^3 - 8 * z * R - 4 * z^2 * R^2 + 4 * z^2
      out$psi_eta <- -2 * e * out$dpsi
      out$dpsi_eta <- 4 * al * de^2 / r^3 - 6 * al * de^4 / r^5
    }
    out$q <- al / r
  }
  out
}
## variance of the hyperbolic density: (delta/alpha) K2(z)/K1(z)
l1e_H_var <- function(kind, par, eta) {
  s <- exp(eta)
  if (kind == "k") { al <- par / s; de <- par * s; z <- par^2 } else { al <- par; de <- par * s^2; z <- par^2 * s^2 }
  (de / al) * besselK(z, 2, expon.scaled = TRUE) / besselK(z, 1, expon.scaled = TRUE)
}
.l1e_ev_T <- function(e, eta, deriv, nu = 6) {
  v0 <- exp(2 * eta); w <- nu * v0 + e^2
  out <- list(nld = -(lgamma((nu + 1) / 2) - lgamma(nu / 2) - log(nu * pi) / 2 - eta - (nu + 1) * log1p(e^2 / (nu * v0)) / 2),
              psi = (nu + 1) * e / w, dpsi = (nu + 1) * (nu * v0 - e^2) / w^2)
  if (deriv) { out$d2psi <- -2 * (nu + 1) * e * (3 * nu * v0 - e^2) / w^3; out <- .l1e_scale_family(out, e) }
  out
}
## C1 quadrature of D1d section 2: Gauss-Legendre order 16 on 12 panels in u, weights 2/pi, unit sum.
L1E_C1 <- local({
  a <- c(0, 0.001, 0.004, 0.016, 0.064, 0.256, pi / 4)
  brk <- sort(unique(c(a, pi / 2 - a)))
  gl <- statmod::gauss.quad(16, "legendre")
  u <- NULL; w <- NULL
  for (i in seq_len(length(brk) - 1)) {
    h <- (brk[i + 1] - brk[i]) / 2; m <- (brk[i + 1] + brk[i]) / 2
    u <- c(u, m + h * gl$nodes); w <- c(w, h * gl$weights)
  }
  w <- w * 2 / pi; w <- w / sum(w)
  tau <- 0.05; cc <- 0.35
  list(u = u, logw = log(w), s2 = cc^2 * tau^2 * sin(u)^2 / (cc^2 * cos(u)^2 + tau^2 * sin(u)^2))
})
.l1e_ev_C1_one <- function(e, eta1) {
  v <- exp(2 * eta1) + L1E_C1$s2
  A <- L1E_C1$logw - (log(2 * pi) + log(v)) / 2
  lf <- matrix(A, length(e), length(v), byrow = TRUE) - outer(e^2, 0.5 / v)
  mx <- lf[cbind(seq_along(e), max.col(lf, ties.method = "first"))]
  W <- exp(lf - mx); sw <- rowSums(W)
  p <- 1 / v
  q <- as.vector(W %*% p) / sw; q2 <- as.vector(W %*% p^2) / sw
  list(nld = -(mx + log(sw)), psi = e * q, dpsi = q - e^2 * (q2 - q^2))
}
.l1e_ev_C1 <- function(e, eta, deriv) {
  eta <- rep_len(eta, length(e)); ue <- unique(eta)
  if (length(ue) == 1L) return(.l1e_ev_C1_one(e, ue))
  out <- list(nld = numeric(length(e)), psi = numeric(length(e)), dpsi = numeric(length(e)))
  for (u in ue) { i <- which(eta == u); o <- .l1e_ev_C1_one(e[i], u); for (nm in names(out)) out[[nm]][i] <- o[[nm]] }
  out
}
## deriv = TRUE adds d2psi, nld_eta, nld_etaeta, psi_eta, dpsi_eta (not for C1)
l1e_ev <- function(spec, e, eta, deriv = FALSE) {
  switch(spec$type,
         G = .l1e_ev_G(e, eta, deriv), Hk = .l1e_ev_H(e, eta, deriv, "k", spec$par), Ha = .l1e_ev_H(e, eta, deriv, "a", spec$par),
         T = .l1e_ev_T(e, eta, deriv, spec$par), C1 = .l1e_ev_C1(e, eta, deriv))
}

## ------------------------------------------------------------------------------------------------------
## Inner solve (P7): root of g(e) = lam (e - x) + psi(e) on [0, |x|], to 1e-10 * max(|x|, sigma)
## ------------------------------------------------------------------------------------------------------
## Vectorised safeguarded Newton. Needs g(lo) < 0 <= g(hi) for every element.
l1e_refine <- function(spec, eta, lam, x, lo, hi, tol, e0 = NULL, maxit = 200L) {
  n <- length(x); eta <- rep_len(eta, n)
  e <- if (is.null(e0)) (lo + hi) / 2 else pmin(pmax(e0, lo), hi)
  active <- rep(TRUE, n)
  for (it in seq_len(maxit)) {
    idx <- which(active); if (!length(idx)) break
    ev <- l1e_ev(spec, e[idx], eta[idx], FALSE)
    g <- lam[idx] * (e[idx] - x[idx]) + ev$psi
    gp <- lam[idx] + ev$dpsi
    neg <- g < 0
    lo[idx[neg]] <- e[idx[neg]]; hi[idx[!neg]] <- e[idx[!neg]]
    en <- e[idx] - g / gp
    bad <- !is.finite(en) | gp <= 0 | en <= lo[idx] | en >= hi[idx]
    en[bad] <- (lo[idx][bad] + hi[idx][bad]) / 2
    done <- abs(en - e[idx]) <= tol[idx] | (hi[idx] - lo[idx]) <= tol[idx]
    e[idx] <- en
    active[idx[done]] <- FALSE
  }
  e
}
## Sign scan for a non-log-concave form at one scale (see log, open item 1): returns first and last
## local-minimum brackets and the number of minima. A monotone certificate (lam + min psi' > 0) skips the scan.
.l1e_scan_one <- function(spec, ax, lam, eta1, need_last) {
  n <- length(ax); s <- exp(eta1)
  first <- numeric(n); last <- numeric(n); ncross <- rep(1L, n)
  pos <- which(ax > 0)
  if (!length(pos)) return(list(first = first, last = last, ncross = ncross))
  mx <- max(ax[pos])
  gl <- sort(unique(c(0, s * 10^seq(-3, 3, length.out = 600), seq(0, mx, length.out = 600))))
  gl <- gl[gl <= mx]
  evg <- l1e_ev(spec, gl, eta1, FALSE)
  m <- min(evg$dpsi)
  mono <- lam + (if (m < 0) 1.1 * m else 0) > 0
  Lam <- lam * s^2
  tol <- 1e-10 * pmax(ax, s)
  im <- pos[mono[pos]]
  if (length(im)) {
    first[im] <- l1e_refine(spec, eta1, lam[im], ax[im], rep(0, length(im)), ax[im], tol[im], ax[im] * Lam[im] / (1 + Lam[im]))
    last[im] <- first[im]
  }
  iu <- pos[!mono[pos]]
  if (length(iu)) {
    chunks <- split(iu, ceiling(seq_along(iu) / 150))
    for (ci in chunks) {
      axc <- ax[ci]; lamc <- lam[ci]; nc <- length(ci)
      Gk <- gl[gl <= max(axc)]; K <- length(Gk)
      if (K < 2L) {   # no positive grid point below the chunk's largest |x|: g(0) < 0 <= g(|x|), bracket [0, |x|]
        first[ci] <- l1e_refine(spec, eta1, lamc, axc, rep(0, nc), axc, tol[ci], axc * Lam[ci] / (1 + Lam[ci]))
        last[ci] <- first[ci]; ncross[ci] <- 1L
        next
      }
      Gm <- matrix(Gk, nc, K, byrow = TRUE)
      M <- lamc * (Gm - axc) + matrix(evg$psi[seq_len(K)], nc, K, byrow = TRUE)
      inval <- Gm >= axc
      psie <- l1e_ev(spec, axc, eta1, FALSE)$psi
      M[inval] <- rep(psie, K)[inval]
      cross <- M[, -K, drop = FALSE] < 0 & M[, -1, drop = FALSE] >= 0
      nx <- rowSums(cross)
      fk <- max.col(cross + 0, ties.method = "first")
      lo <- Gk[fk]; hi <- pmin(Gk[pmin(fk + 1L, K)], axc)
      none <- nx == 0L
      lo[none] <- 0; hi[none] <- axc[none]
      lo <- pmin(lo, hi)
      first[ci] <- l1e_refine(spec, eta1, lamc, axc, lo, hi, tol[ci], (lo + hi) / 2)
      ncross[ci] <- pmax(nx, 1L)
      if (need_last) {
        lk <- K - max.col(cross[, (K - 1L):1L, drop = FALSE] + 0, ties.method = "first")
        lo2 <- Gk[lk]; hi2 <- pmin(Gk[pmin(lk + 1L, K)], axc)
        lo2[none] <- 0; hi2[none] <- axc[none]
        lo2 <- pmin(lo2, hi2)
        last[ci] <- ifelse(nx <= 1L, first[ci], l1e_refine(spec, eta1, lamc, axc, lo2, hi2, tol[ci], (lo2 + hi2) / 2))
      } else last[ci] <- first[ci]
    }
  }
  list(first = first, last = last, ncross = ncross)
}
## all local minima structure; `first` is the mode a descent from e = 0 reaches, `last` the one from e = |x|
l1e_modes <- function(spec, x, lam, eta, need_last = FALSE) {
  n <- length(x); eta <- rep_len(eta, n); ax <- abs(x)
  if (l1e_logconcave(spec)) {
    s <- exp(eta); Lam <- lam * s^2
    f <- l1e_refine(spec, eta, lam, ax, rep(0, n), ax, 1e-10 * pmax(ax, s), ax * Lam / (1 + Lam))
    return(list(first = f, last = f, ncross = rep(1L, n)))
  }
  first <- numeric(n); last <- numeric(n); ncross <- rep(1L, n)
  ue <- unique(eta)
  for (u in ue) {
    i <- which(eta == u)
    sc <- .l1e_scan_one(spec, ax[i], lam[i], u, need_last)
    first[i] <- sc$first; last[i] <- sc$last; ncross[i] <- sc$ncross
  }
  list(first = first, last = last, ncross = ncross)
}
## Laplace term per state (3.1), at the default-start mode
l1e_eval <- function(spec, x, lam, eta, deriv = FALSE) {
  n <- length(x); eta <- rep_len(eta, n); ax <- abs(x)
  m <- l1e_modes(spec, x, lam, eta)$first
  ev <- l1e_ev(spec, m, eta, deriv)
  l <- lam / 2 * (ax - m)^2 + ev$nld + 0.5 * log((lam + ev$dpsi) / lam)
  list(l = l, e = ifelse(x < 0, -m, m), ev = ev)
}
l1e_score <- function(ev, lam) {   # d l_j / d eta
  den <- lam + ev$dpsi
  ev$nld_eta + 0.5 * (ev$dpsi_eta + ev$d2psi * (-ev$psi_eta / den)) / den
}
l1e_hyper <- function(eta) (eta - L1E_LOG_MU)^2 / (2 * L1E_LOG_SD^2)

## ------------------------------------------------------------------------------------------------------
## Scale fit (P7): nlminb from log 0.01, bounds, one start. S2 has two scales (groups).
## ------------------------------------------------------------------------------------------------------
l1e_fit <- function(spec, x, lam, group = NULL, ngroup = 1L) {
  n <- length(x); if (is.null(group)) group <- rep(1L, n)
  hg <- l1e_has_grad(spec)
  cache <- new.env(); cache$key <- NULL; cache$nonfinite <- 0L
  evalat <- function(par) {
    key <- paste(format(par, digits = 17), collapse = ",")
    if (identical(cache$key, key)) return(cache$val)
    r <- l1e_eval(spec, x, lam, par[group], deriv = hg)
    bad <- !is.finite(r$l)
    if (any(bad)) { cache$nonfinite <- cache$nonfinite + sum(bad); r$l[bad] <- 1e10 }
    cache$key <- key; cache$val <- r; r
  }
  obj <- function(par) { r <- evalat(par); sum(r$l) + sum(l1e_hyper(par)) }
  grd <- function(par) {
    sc <- l1e_score(evalat(par)$ev, lam); sc[!is.finite(sc)] <- 0
    vapply(seq_len(ngroup), function(g) sum(sc[group == g]), 0) + (par - L1E_LOG_MU) / L1E_LOG_SD^2
  }
  res <- nlminb(rep(L1E_LOG_MU, ngroup), obj, gradient = if (hg) grd else NULL, lower = L1E_LOG_LO, upper = L1E_LOG_HI)
  fin <- evalat(res$par)
  list(eta = res$par, code = res$convergence, iter = res$iterations, L = res$objective, e_hat = fin$e,
       nonfinite = cache$nonfinite, msg = res$message)
}
## L(eta) on the fixed grid of 87 values (single-scale forms): diagnostics only
l1e_grid_L <- function(spec, x, lam) {
  n <- length(x); ng <- length(L1E_GRID_ETA)
  if (l1e_logconcave(spec)) {
    r <- l1e_eval(spec, rep(x, ng), rep(lam, ng), rep(L1E_GRID_ETA, each = n))
    L <- colSums(matrix(r$l, n, ng))
  } else {
    L <- vapply(L1E_GRID_ETA, function(h) sum(l1e_eval(spec, x, lam, h)$l), 0)
  }
  L + l1e_hyper(L1E_GRID_ETA)
}
l1e_n_local_min <- function(v) sum(diff(sign(diff(v))) > 0) + (v[1] < v[2]) + (v[length(v)] < v[length(v) - 1])

## ------------------------------------------------------------------------------------------------------
## Second mode at the fitted scale (P8): 40 starts
## ------------------------------------------------------------------------------------------------------
l1e_modes40 <- function(spec, x, lam, eta_hat, starts_key) {
  n <- length(x); ax <- abs(x); sg <- ifelse(x < 0, -1, 1)
  m <- l1e_modes(spec, x, lam, eta_hat, need_last = TRUE)
  tolm <- 1e-8 + 1e-6 * exp(eta_hat)
  amb <- abs(m$last - m$first) > tolm
  jobj <- function(e) lam / 2 * (ax - e)^2 + l1e_ev(spec, e, eta_hat, FALSE)$nld
  jf <- jobj(m$first); jl <- jobj(m$last)
  l1e_set_seed(starts_key)
  P <- rbind(rep(0L, n), rep(1L, n), matrix(rbinom(38L * n, 1L, 0.5), 38L, n))   # 1 = start at x, 0 = start at 0
  eb <- m$first
  if (any(amb)) {
    Pa <- P[, amb, drop = FALSE]
    keep <- !duplicated(Pa)
    Pu <- Pa[keep, , drop = FALSE]
    J <- sum(jf[!amb]) + as.vector(Pu %*% jl[amb]) + as.vector((1L - Pu) %*% jf[amb])
    ib <- which.min(J)
    eb[amb] <- ifelse(Pu[ib, ] == 1L, m$last[amb], m$first[amb])
    nmodes <- sum(keep); jbest <- J[ib]
  } else { nmodes <- 1L; jbest <- sum(jf) }
  list(e_first = sg * m$first, e_best = sg * eb, n_modes = nmodes, n_two_min = sum(m$ncross >= 2L), J_best = jbest,
       J_first = sum(jf))
}

## ------------------------------------------------------------------------------------------------------
## One data set, all ten form settings
## ------------------------------------------------------------------------------------------------------
l1e_cpu <- function() sum(proc.time()[1:2])
l1e_run_dataset <- function(ds, info, part, forms = L1E_FORMS) {
  labs <- info$label; cn <- make.names(labs)
  oth <- !ds$large; rows <- list(); pl <- list()
  starts_key <- l1e_key("starts", ds$s0, ds$n, ds$k, ds$size, ds$cls, ds$rep, ds$pilot)
  for (fm in forms) {
    t0 <- l1e_cpu()
    spec <- l1e_spec(fm); s2 <- fm == "S2"
    grp <- if (s2) ifelse(ds$st_class == "major", 1L, 2L) else NULL
    ft <- l1e_fit(spec, ds$x, ds$lam, grp, if (s2) 2L else 1L)
    e_def <- ft$e_hat; e_b40 <- e_def; nm <- 1L; ntwo <- 0L
    if (fm %in% L1E_NONLC) {
      m40 <- l1e_modes40(spec, ds$x, ds$lam, ft$eta, starts_key)
      e_b40 <- m40$e_best; nm <- m40$n_modes; ntwo <- m40$n_two_min
    }
    gl <- if (s2) NULL else l1e_grid_L(spec, ds$x, ds$lam)
    cpu <- l1e_cpu() - t0
    err_d <- (e_def - ds$e)^2; err_b <- (e_b40 - ds$e)^2
    r <- data.frame(part = part, rep = ds$rep, sigma0 = ds$s0, n = ds$n, k = ds$k, size = ds$size, class = ds$cls, form = fm,
                    cpu_s = cpu, eta_hat = ft$eta[1], sigma_hat = exp(ft$eta[1]),
                    sigma_hat_nonmajor = if (s2) exp(ft$eta[2]) else NA_real_,
                    at_bound = paste(ifelse(ft$eta <= L1E_LOG_LO + 1e-8, "lower", ifelse(ft$eta >= L1E_LOG_HI - 1e-8, "upper", "none")), collapse = "/"),
                    code = ft$code, iters = ft$iter, nonfinite = ft$nonfinite, L_opt = ft$L,
                    grid_nlocmin = if (is.null(gl)) NA_integer_ else as.integer(l1e_n_local_min(gl)),
                    grid_better = if (is.null(gl)) NA else (min(gl) < ft$L - 1e-6),
                    n_modes40 = nm, n_two_min = ntwo, n_other = sum(oth),
                    sse_def = sum(err_d[oth]), sse_b40 = sum(err_b[oth]), stringsAsFactors = FALSE)
    for (i in seq_along(labs)) {
      sel <- oth & ds$st_lab == labs[i]
      r[[paste0("nn_", cn[i])]] <- sum(sel)
      r[[paste0("sse_def_", cn[i])]] <- sum(err_d[sel])
      r[[paste0("sse_b40_", cn[i])]] <- sum(err_b[sel])
    }
    rows[[fm]] <- r
    if (ds$k > 0) {
      il <- which(ds$large)
      pl[[fm]] <- data.frame(rep = ds$rep, sigma0 = ds$s0, n = ds$n, k = ds$k, size = ds$size, class = ds$cls, form = fm,
                             j = il, lambda = ds$lam[il], x = ds$x[il], e = ds$e[il], eh_def = e_def[il], eh_b40 = e_b40[il],
                             stringsAsFactors = FALSE)
    }
  }
  list(rows = do.call(rbind, rows), planted = if (length(pl)) do.call(rbind, pl) else NULL)
}

## ------------------------------------------------------------------------------------------------------
## Part runner (P3, P11)
## ------------------------------------------------------------------------------------------------------
l1e_design_list <- function() list(c(0.01, 50L), c(0.01, 200L), c(0.01, 1000L), c(0.05, 200L))
l1e_append <- function(df, path) {
  if (is.null(df) || !nrow(df)) return(invisible())
  new <- !file.exists(path)
  write.table(df, path, sep = "\t", quote = FALSE, row.names = FALSE, col.names = new, append = !new)
}
l1e_ledger_key <- function(d) paste(d$rep, l1e_fmt_s0(d$sigma0), d$n, d$cell, sep = "#")
l1e_clean_partial <- function(dir, part) {
  lf <- file.path(dir, sprintf("toy_cpu_part%d.tsv", part)); if (!file.exists(lf)) return(invisible())
  lg <- read.delim(lf, stringsAsFactors = FALSE); lg$cell <- paste(lg$k, lg$size, lg$class, sep = "|")
  keys <- l1e_ledger_key(lg)
  for (f in c("toy_datasets_part%d.tsv", "toy_planted_part%d.tsv")) {
    p <- file.path(dir, sprintf(f, part)); if (!file.exists(p)) next
    d <- read.delim(p, stringsAsFactors = FALSE, check.names = FALSE)
    kk <- paste(d$rep, l1e_fmt_s0(d$sigma0), d$n, paste(d$k, d$size, d$class, sep = "|"), sep = "#")
    if (any(!kk %in% keys)) write.table(d[kk %in% keys, ], p, sep = "\t", quote = FALSE, row.names = FALSE)
  }
}
l1e_run_part <- function(dir, info, part, pilot = FALSE, log = message) {
  if (!dir.exists(dir)) dir.create(dir, recursive = TRUE)
  suf <- if (pilot) "pilot" else sprintf("part%d", part)
  reps <- if (pilot) 1L else if (part == 1L) seq(1L, 99L, by = 2L) else seq(2L, 100L, by = 2L)
  cpu_path <- file.path(dir, sprintf("toy_cpu_%s.tsv", suf))
  if (!pilot) l1e_clean_partial(dir, part)
  done <- character(0)
  if (!pilot && file.exists(cpu_path)) { lg <- read.delim(cpu_path, stringsAsFactors = FALSE); lg$cell <- paste(lg$k, lg$size, lg$class, sep = "|"); done <- l1e_ledger_key(lg) }
  if (pilot && file.exists(cpu_path)) file.remove(cpu_path)
  prior <- if (!pilot && file.exists(cpu_path)) sum(read.delim(cpu_path, stringsAsFactors = FALSE)$cpu_s) else 0
  cells <- l1e_cells(info); t_start <- l1e_cpu(); cum <- prior
  for (r in reps) {
    cum <- prior + (l1e_cpu() - t_start)   # CPU of this part, whole process
    if (!pilot && cum > L1E_CPU_STOP) { log(sprintf("part %d: CPU %.0f s exceeds %d s; no new replicate index", part, cum, L1E_CPU_STOP)); break }
    for (dsg in l1e_design_list()) {
      s0 <- dsg[1]; n <- as.integer(dsg[2])
      if (r > L1E_REP_MAX(s0, n)) next
      for (ci in seq_len(nrow(cells))) {
        ce <- cells[ci, ]
        key <- paste(r, l1e_fmt_s0(s0), n, ce$cell, sep = "#")
        if (key %in% done) next
        t0 <- l1e_cpu()
        if (l1e_cell_skipped(info, n, ce$k, ce$cls)) {
          led <- data.frame(part = part, rep = r, sigma0 = s0, n = n, k = ce$k, size = ce$size, class = ce$cls, status = "skipped", cpu_s = 0, stringsAsFactors = FALSE)
          l1e_append(led, cpu_path); next
        }
        ds <- l1e_make_dataset(info, s0, n, ce$k, ce$size, ce$cls, r, pilot)
        out <- l1e_run_dataset(ds, info, part)
        if (!pilot) { l1e_append(out$rows, file.path(dir, sprintf("toy_datasets_part%d.tsv", part))); l1e_append(out$planted, file.path(dir, sprintf("toy_planted_part%d.tsv", part))) }
        cpu <- l1e_cpu() - t0
        led <- data.frame(part = part, rep = r, sigma0 = s0, n = n, k = ce$k, size = ce$size, class = ce$cls, status = "done", cpu_s = cpu, stringsAsFactors = FALSE)
        l1e_append(led, cpu_path)
      }
    }
    log(sprintf("%s: replicate index %d complete, part CPU %.0f s", suf, r, cum))
  }
  invisible(cum)
}
## Projection from the pilot ledger: complete replicate indices inside the budget (P11)
l1e_project <- function(dir) {
  lg <- read.delim(file.path(dir, "toy_cpu_pilot.tsv"), stringsAsFactors = FALSE)
  cost <- aggregate(cpu_s ~ sigma0 + n, lg, sum)
  rep_cost <- function(r) sum(cost$cpu_s[vapply(seq_len(nrow(cost)), function(i) r <= L1E_REP_MAX(cost$sigma0[i], cost$n[i]), TRUE)])
  m <- integer(2)
  for (p in 1:2) {
    reps <- if (p == 1L) seq(1L, 99L, 2L) else seq(2L, 100L, 2L); cum <- 0; c <- 0L
    for (r in reps) { if (cum > L1E_CPU_STOP) break; cum <- cum + rep_cost(r); c <- c + 1L }
    m[p] <- c
  }
  prefix <- if (m[1] == m[2]) 2L * m[1] else if (m[1] > m[2]) 2L * m[2] + 1L else 2L * m[1]
  out <- cost[, c("sigma0", "n")]
  out$projected_complete <- vapply(seq_len(nrow(out)), function(i) min(prefix, L1E_REP_MAX(out$sigma0[i], out$n[i])), 0)
  out$required <- vapply(out$n, L1E_MIN_REPS, 0L)
  out$ok <- out$projected_complete >= out$required
  out$pilot_cpu_s <- cost$cpu_s
  out$part1_reps <- m[1]; out$part2_reps <- m[2]
  out
}

## ------------------------------------------------------------------------------------------------------
## Summary (P9) and the rule (section 6)
## ------------------------------------------------------------------------------------------------------
l1e_load_parts <- function(dir) {
  rd <- function(f) { l <- lapply(1:2, function(p) { fp <- file.path(dir, sprintf(f, p)); if (file.exists(fp)) read.delim(fp, stringsAsFactors = FALSE, check.names = FALSE) }); l <- l[!vapply(l, is.null, TRUE)]; if (length(l)) do.call(rbind, l) }
  list(D = rd("toy_datasets_part%d.tsv"), P = rd("toy_planted_part%d.tsv"), L = rd("toy_cpu_part%d.tsv"))
}
l1e_complete_reps <- function(L, info, s0, n) {
  cells <- l1e_cells(info)$cell
  Ls <- L[abs(L$sigma0 - s0) < 1e-12 & L$n == n, ]
  Ls$cell <- paste(Ls$k, Ls$size, Ls$class, sep = "|")
  ok <- vapply(split(Ls$cell, Ls$rep), function(cc) all(cells %in% cc), TRUE)
  have <- as.integer(names(ok))[ok]
  R <- 0L; cap <- L1E_REP_MAX(s0, n)
  while (R < cap && (R + 1L) %in% have) R <- R + 1L
  R
}
.l1e_rep_sums <- function(v, rep, R) { s <- numeric(R); if (length(v)) { t <- rowsum(v, rep); s[as.integer(rownames(t))] <- t[, 1] }; s }
l1e_summarise <- function(dir, info, B = 2000L) {
  pr <- l1e_load_parts(dir); D <- pr$D; P <- pr$P; L <- pr$L
  if (is.null(D)) stop("no part files")
  cn <- make.names(info$label); out <- list(); skipped <- unique(L[L$status == "skipped", c("sigma0", "n", "k", "size", "class")])
  l1e_set_seed(paste0(L1E_ID, "|bootstrap"))
  push <- function(...) out[[length(out) + 1L]] <<- data.frame(..., stringsAsFactors = FALSE)
  for (dsg in l1e_design_list()) {
    s0 <- dsg[1]; n <- as.integer(dsg[2])
    R <- l1e_complete_reps(L, info, s0, n)
    if (R == 0L) next
    complete <- R >= L1E_MIN_REPS(n)
    idx <- matrix(sample.int(R, B * R, replace = TRUE), B, R)
    C <- t(apply(idx, 1, tabulate, nbins = R))
    Ds <- D[abs(D$sigma0 - s0) < 1e-12 & D$n == n & D$rep <= R, ]
    Ps <- if (is.null(P)) NULL else P[abs(P$sigma0 - s0) < 1e-12 & P$n == n & P$rep <= R, ]
    ests <- function(f) if (f %in% L1E_NONLC) c("default", "best40") else "default"
    ## per form, per est, per statistic: (num, den) by replicate index
    stat_slope <- function(f, est, sel) { p <- Ps[Ps$form == f & sel(Ps), ]; eh <- if (est == "default") p$eh_def else p$eh_b40
      list(num = .l1e_rep_sums(eh * p$e, p$rep, R), den = .l1e_rep_sums(p$e^2, p$rep, R)) }
    stat_rmse <- function(f, est, sel, cls = NULL) { d <- Ds[Ds$form == f & sel(Ds), ]
      pre <- if (est == "default") "sse_def" else "sse_b40"
      if (is.null(cls)) list(num = .l1e_rep_sums(d[[pre]], d$rep, R), den = .l1e_rep_sums(d$n_other, d$rep, R))
      else list(num = .l1e_rep_sums(d[[paste0(pre, "_", make.names(cls))]], d$rep, R), den = .l1e_rep_sums(d[[paste0("nn_", make.names(cls))]], d$rep, R)) }
    boot <- function(st, type) { v <- sum(st$num) / sum(st$den); bv <- as.vector(C %*% st$num) / as.vector(C %*% st$den)
      if (type == "rmse") { v <- sqrt(v); bv <- sqrt(bv) }; list(v = v, b = bv) }
    emit <- function(measure, group, f, est, getstat, type) {
      a <- boot(getstat(f, est), type); g <- boot(getstat("G", "default"), type)
      if (f == "G") { contrast <- NA_real_; mcse <- NA_real_; ctype <- NA_character_ }
      else if (type == "slope") { ctype <- "diff"; contrast <- a$v - g$v; mcse <- sd(a$b - g$b) }
      else { ctype <- "ratio"; contrast <- a$v / g$v; mcse <- sd(a$b / g$b) }
      push(sigma0 = s0, n = n, R_star = R, complete = complete, form = f, est = est, measure = measure, group = group,
           value = a$v, contrast_type = ctype, contrast = contrast, mcse = mcse)
    }
    for (f in L1E_FORMS) for (est in ests(f)) {
      if (!is.null(Ps)) for (cl in info$label) {
        emit("slope", cl, f, est, function(ff, ee) stat_slope(ff, ee, function(p) p$class == cl), "slope")
        for (sz in names(L1E_STEP_A)) emit("slope_size", paste0(cl, "|size=", sz), f, est, function(ff, ee) stat_slope(ff, ee, function(p) p$class == cl & p$size == sz), "slope")
        for (kk in c(1L, 2L, 5L)) emit("slope_k", paste0(cl, "|k=", kk), f, est, function(ff, ee) stat_slope(ff, ee, function(p) p$class == cl & p$k == kk), "slope")
      }
      emit("rmse_pooled", "all", f, est, function(ff, ee) stat_rmse(ff, ee, function(d) rep(TRUE, nrow(d))), "rmse")
      emit("rmse_k0", "all", f, est, function(ff, ee) stat_rmse(ff, ee, function(d) d$k == 0), "rmse")
      for (cl in info$label) emit("rmse_k0_class", cl, f, est, function(ff, ee) stat_rmse(ff, ee, function(d) d$k == 0, cl), "rmse")
      for (ce in l1e_cells(info)$cell[-1]) { sp <- strsplit(ce, "|", fixed = TRUE)[[1]]
        emit("rmse_cell", ce, f, est, function(ff, ee) stat_rmse(ff, ee, function(d) d$k == as.integer(sp[1]) & d$size == sp[2] & d$class == sp[3]), "rmse") }
    }
    ## second modes, fitted scale, bounds, codes (report only)
    for (f in L1E_FORMS) {
      d <- Ds[Ds$form == f, ]
      push(sigma0 = s0, n = n, R_star = R, complete = complete, form = f, est = "default", measure = "p_second_mode_40", group = "all", value = mean(d$n_modes40 > 1), contrast_type = NA, contrast = NA, mcse = NA)
      push(sigma0 = s0, n = n, R_star = R, complete = complete, form = f, est = "default", measure = "p_second_mode_exact", group = "all", value = mean(d$n_two_min > 0), contrast_type = NA, contrast = NA, mcse = NA)
      push(sigma0 = s0, n = n, R_star = R, complete = complete, form = f, est = "default", measure = "share_at_bound", group = "all", value = mean(d$at_bound != "none" & d$at_bound != "none/none"), contrast_type = NA, contrast = NA, mcse = NA)
      push(sigma0 = s0, n = n, R_star = R, complete = complete, form = f, est = "default", measure = "share_code_nonzero", group = "all", value = mean(d$code != 0), contrast_type = NA, contrast = NA, mcse = NA)
      push(sigma0 = s0, n = n, R_star = R, complete = complete, form = f, est = "default", measure = "share_nonfinite", group = "all", value = mean(d$nonfinite > 0), contrast_type = NA, contrast = NA, mcse = NA)
      push(sigma0 = s0, n = n, R_star = R, complete = complete, form = f, est = "default", measure = "share_grid_better", group = "all", value = mean(d$grid_better %in% TRUE), contrast_type = NA, contrast = NA, mcse = NA)
      for (ce in unique(paste(d$k, d$size, d$class, sep = "|"))) {
        dd <- d[paste(d$k, d$size, d$class, sep = "|") == ce, ]
        for (nm in c("sigma_hat", "sigma_hat_nonmajor")) if (any(is.finite(dd[[nm]]))) {
          qq <- quantile(dd[[nm]], c(0.05, 0.5, 0.95), na.rm = TRUE)
          for (j in 1:3) push(sigma0 = s0, n = n, R_star = R, complete = complete, form = f, est = "default", measure = paste0(nm, c("_q05", "_q50", "_q95")[j]), group = ce, value = unname(qq[j]), contrast_type = NA, contrast = NA, mcse = NA)
        }
      }
    }
  }
  S <- do.call(rbind, out)
  list(summary = S, skipped = skipped)
}
## The rule of section 6. S = summary rows. Returns list(table, verdict).
l1e_rule <- function(S, s0 = 0.01, ns = L1E_NS, thr_b = 0.10, thr_r = 1.02, mc_k = 2) {
  est_of <- function(f) if (f %in% L1E_NONLC) "best40" else "default"
  eval_form <- function(f, s0u = s0, nsu = ns) {
    R <- S[S$form == f & S$est == est_of(f) & abs(S$sigma0 - s0u) < 1e-12 & S$n %in% nsu, ]
    sl <- R[R$measure == "slope" & !grepl("|", R$group, fixed = TRUE), ]
    classes <- sort(unique(S$group[S$measure == "slope" & !grepl("|", S$group, fixed = TRUE)]))
    d <- m <- matrix(NA_real_, length(classes), length(nsu), dimnames = list(classes, nsu))
    for (i in seq_len(nrow(sl))) { d[sl$group[i], as.character(sl$n[i])] <- sl$contrast[i]; m[sl$group[i], as.character(sl$n[i])] <- sl$mcse[i] }
    okc <- apply(d >= thr_b, 1, function(v) all(v %in% TRUE))
    gainc <- apply(d, 1, function(v) if (any(is.na(v))) -Inf else min(v))
    clause1 <- any(okc)
    ic <- if (clause1) which(okc)[which.max(gainc[okc])] else if (length(gainc)) which.max(gainc) else NA_integer_
    gain <- if (length(gainc)) max(gainc) else NA_real_
    rr <- function(meas) { v <- m2 <- rep(NA_real_, length(nsu)); names(v) <- names(m2) <- nsu
      x <- R[R$measure == meas & R$group == "all", ]; for (i in seq_len(nrow(x))) { v[as.character(x$n[i])] <- x$contrast[i]; m2[as.character(x$n[i])] <- x$mcse[i] }; list(v = v, m = m2) }
    rp <- rr("rmse_pooled"); r0 <- rr("rmse_k0")
    clause2 <- all(rp$v <= thr_r, na.rm = FALSE) && all(r0$v <= thr_r) && !anyNA(c(rp$v, r0$v))
    clause2 <- isTRUE(clause2)
    # within two standard errors of a threshold: every class at every n, and the six RMSE ratios
    within_ratio <- any(abs(c(rp$v, r0$v) - thr_r) <= mc_k * c(rp$m, r0$m), na.rm = TRUE)
    within_all <- any(abs(d - thr_b) <= mc_k * m, na.rm = TRUE) || within_ratio
    within_dec <- (!is.na(ic) && any(abs(d[ic, ] - thr_b) <= mc_k * m[ic, ], na.rm = TRUE)) || within_ratio
    list(form = f, est = est_of(f), lc = !(f %in% L1E_NONLC), clause1 = clause1, clause2 = clause2, qualifies = clause1 && clause2,
         gain = gain, best_class = if (is.na(ic)) NA_character_ else classes[ic], within_mc = within_all, within_mc_deciding = within_dec)
  }
  rows <- lapply(setdiff(L1E_FORMS, "G"), eval_form)
  tab <- do.call(rbind, lapply(rows, function(z) as.data.frame(z, stringsAsFactors = FALSE)))
  tab$kind <- ifelse(tab$form %in% L1E_PRIMARY, "primary", "sensitivity")
  tab$s05_qualifies <- NA
  for (i in seq_len(nrow(tab))) if (any(abs(S$sigma0 - 0.05) < 1e-12 & S$form == tab$form[i])) tab$s05_qualifies[i] <- eval_form(tab$form[i], 0.05, 200L)$qualifies
  tab$sens_both_fail <- NA
  for (f in names(L1E_SENS)) { i <- tab$form == f; sf <- tab$qualifies[match(L1E_SENS[[f]], tab$form)]; tab$sens_both_fail[i] <- tab$qualifies[i] && all(!sf) }
  prim <- tab[tab$kind == "primary" & tab$qualifies, ]
  prim <- prim[order(!prim$lc, -prim$gain), ]
  tab$rank <- NA_integer_; tab$rank[match(prim$form, tab$form)] <- seq_len(nrow(prim))
  mcp <- tab$form[tab$kind == "primary" & tab$within_mc %in% TRUE]
  if (nrow(prim) == 0) verdict <- "no form qualifies: the default Gaussian stays"
  else if (prim$lc[1]) verdict <- paste0("form ", prim$form[1], " goes on")
  else verdict <- "no log-concave form qualifies and T or C1 does: the remaining route is a non-log-concave prior with a fixed multi-start search whose instability is measured, not removed; that route is Tao's decision at the gate"
  if (length(mcp)) verdict <- paste0(verdict, " (within Monte Carlo error: ", paste(mcp, collapse = ", "), ")")
  if (nrow(prim) && isTRUE(tab$sens_both_fail[match(prim$form[1], tab$form)])) verdict <- paste(verdict, "[flag: primary qualifies while both of its sensitivity constants fail]")
  list(table = tab, verdict = verdict)
}

## ------------------------------------------------------------------------------------------------------
## protocol_hash.txt (only from --hash)
## ------------------------------------------------------------------------------------------------------
l1e_file_sha <- function(p) digest::digest(file = p, algo = "sha256")
l1e_write_hash <- function(study, dir, src) {
  if (!dir.exists(dir)) dir.create(dir, recursive = TRUE)
  ip <- file.path(dir, "input", "information_classes.tsv")
  v <- c(protocol_id = L1E_ID,
         note_sha256 = l1e_file_sha(file.path(study, "design", "D1e_FORM.md")),
         code_toy_sha256 = l1e_file_sha(file.path(study, "R", "kn_l1e_toy.R")),
         code_test_h_density_sha256 = l1e_file_sha(file.path(study, "R", "tests", "test_l1e_h_density.R")),
         info_table = if (file.exists(ip)) l1e_file_sha(ip) else "fallback",
         info_source_file = src$file, info_source_sha256 = src$sha256, info_source_column = src$column, info_conversion = src$conversion)
  v[is.na(v)] <- "NA"
  writeLines(paste(names(v), v, sep = "\t"), file.path(dir, "protocol_hash.txt"))
  v
}
l1e_check_hash <- function(dir) {   # a recorded table sha must match the file in use
  hp <- file.path(dir, "protocol_hash.txt"); if (!file.exists(hp)) return(invisible("no hash file"))
  h <- read.delim(hp, header = FALSE, stringsAsFactors = FALSE, col.names = c("k", "v"), quote = ""); rec <- setNames(h$v, h$k)
  ip <- file.path(dir, "input", "information_classes.tsv")
  now <- if (file.exists(ip)) l1e_file_sha(ip) else "fallback"
  if (!identical(unname(rec["info_table"]), now)) stop("protocol_hash.txt records info_table=", rec["info_table"], " but the file in use gives ", now)
  invisible("ok")
}

## ------------------------------------------------------------------------------------------------------
## Command line
## ------------------------------------------------------------------------------------------------------
l1e_parse_args <- function(args) {
  a <- list(); i <- 1L
  while (i <= length(args)) {
    t <- args[i]
    if (startsWith(t, "--")) {
      t <- sub("^--", "", t)
      if (grepl("=", t, fixed = TRUE)) { a[[sub("=.*$", "", t)]] <- sub("^[^=]*=", "", t) }
      else if (i < length(args) && !startsWith(args[i + 1L], "--")) { a[[t]] <- args[i + 1L]; i <- i + 1L }
      else a[[t]] <- TRUE
    }
    i <- i + 1L
  }
  a
}
## verdict-line note when a fit ever replaced a non-finite state term (Fix D)
l1e_nonfinite_note <- function(S) {
  fm <- unique(S$form[S$measure == "share_nonfinite" & S$value > 0 & !is.na(S$value)])
  if (length(fm)) paste0("[note: non-finite state terms occurred: ", paste(fm, collapse = ", "), "]") else ""
}
## Fix A: completeness over all four design points
l1e_incomplete_points <- function(S) {
  inc <- unique(S[, c("sigma0", "n", "R_star", "complete")])
  bad <- character(0)
  for (dsg in l1e_design_list()) { s0 <- dsg[1]; n <- as.integer(dsg[2])
    if (!any(abs(inc$sigma0 - s0) < 1e-12 & inc$n == n & inc$complete)) bad <- c(bad, sprintf("sigma0 = %s, n = %d", l1e_fmt_s0(s0), n)) }
  bad
}
## Fix C: the guard of --part (P11: "the run is not started and the main session is told")
l1e_part_guard <- function(study, dir) {
  fail <- function(why) stop("run not started; tell the main session. Guard failed: ", why, call. = FALSE)
  hp <- file.path(dir, "protocol_hash.txt")
  if (!file.exists(hp)) fail("protocol_hash.txt does not exist")
  h <- read.delim(hp, header = FALSE, stringsAsFactors = FALSE, col.names = c("k", "v"), quote = ""); rec <- setNames(h$v, h$k)
  ip <- file.path(dir, "input", "information_classes.tsv")
  now <- c(note_sha256 = l1e_file_sha(file.path(study, "design", "D1e_FORM.md")),
           code_toy_sha256 = l1e_file_sha(file.path(study, "R", "kn_l1e_toy.R")),
           code_test_h_density_sha256 = l1e_file_sha(file.path(study, "R", "tests", "test_l1e_h_density.R")),
           info_table = if (file.exists(ip)) l1e_file_sha(ip) else "fallback")
  for (nm in names(now)) if (!identical(unname(rec[nm]), unname(now[nm]))) fail(sprintf("%s recorded %s, files in use give %s", nm, rec[nm], now[nm]))
  pp <- file.path(dir, "toy_pilot_projection.tsv")
  if (!file.exists(pp)) fail("toy_pilot_projection.tsv does not exist (no pilot run)")
  pj <- read.delim(pp, stringsAsFactors = FALSE)
  if (!nrow(pj) || !all(as.logical(pj$ok) %in% TRUE)) fail("the pilot projection has fewer complete replicate indices than the minimum at some design point")
  invisible(TRUE)
}
l1e_main <- function(args = commandArgs(TRUE)) {
  a <- l1e_parse_args(args)
  study <- if (!is.null(a$study)) a$study else getwd()
  dir <- file.path(study, "results_local", "l1e_toy")
  info <- l1e_read_info(file.path(dir, "input", "information_classes.tsv"))
  if (!is.null(a$hash)) {
    v <- l1e_write_hash(study, dir, list(file = a$info_source_file, sha256 = a$info_source_sha256, column = a$info_source_column, conversion = a$info_conversion))
    print(v); return(invisible())
  }
  if (!dir.exists(dir)) dir.create(dir, recursive = TRUE)
  if (!is.null(a$part)) l1e_part_guard(study, dir) else l1e_check_hash(dir)
  sess <- file.path(dir, "toy_session.txt")
  mode <- if (!is.null(a$summarise)) "summarise" else if (!is.null(a$pilot)) "pilot" else if (!is.null(a$part)) paste0("part", a$part) else stop("one of --part 1|2, --pilot, --summarise, --hash is required")
  cat(sprintf("== %s | mode %s | table %s\n", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), mode, if (file.exists(file.path(dir, "input", "information_classes.tsv"))) "file" else "fallback"), file = sess, append = TRUE)
  cat(capture.output(print(sessionInfo())), sep = "\n", file = sess, append = TRUE)
  t0 <- l1e_cpu()
  if (mode == "summarise") {
    r <- l1e_summarise(dir, info)
    write.table(r$summary, file.path(dir, "toy_summary.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
    if (nrow(r$skipped)) write.table(r$skipped, file.path(dir, "toy_skipped_cells.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
    ru <- l1e_rule(r$summary)
    bad <- l1e_incomplete_points(r$summary)
    if (length(bad)) ru$verdict <- sprintf("study incomplete (fewer complete replicate indices than the minimum at %s); nothing is selected", paste(bad, collapse = "; "))
    nf <- l1e_nonfinite_note(r$summary)
    if (nzchar(nf)) ru$verdict <- paste(ru$verdict, nf)
    tb <- ru$table; tb$verdict <- NA_character_
    tb[nrow(tb) + 1L, ] <- NA
    tb$form[nrow(tb)] <- "VERDICT"; tb$verdict[nrow(tb)] <- ru$verdict
    write.table(tb, file.path(dir, "toy_rule.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
    cat("verdict:", ru$verdict, "\n")
  } else if (mode == "pilot") {
    l1e_run_part(dir, info, part = 0L, pilot = TRUE)
    pj <- l1e_project(dir)
    write.table(pj, file.path(dir, "toy_pilot_projection.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
    print(pj)
  } else {
    p <- as.integer(a$part); if (!p %in% 1:2) stop("--part must be 1 or 2")
    l1e_run_part(dir, info, part = p, pilot = FALSE)
  }
  cat(sprintf("   CPU %.1f s\n", l1e_cpu() - t0), file = sess, append = TRUE)
  invisible()
}
if (!interactive()) {
  .l1e_file <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  if (length(.l1e_file) == 1L && basename(.l1e_file) == "kn_l1e_toy.R") l1e_main()
}
