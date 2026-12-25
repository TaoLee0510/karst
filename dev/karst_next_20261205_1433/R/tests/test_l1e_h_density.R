# test_l1e_h_density.R -- P2 of design/D1e_FORM.md: unit test of the hyperbolic residual densities (H-kappa, H-a)
# against a 200-bit Rmpfr reference. A failure stops the study (exit status 1).
#
#   Rscript R/tests/test_l1e_h_density.R [--out=FILE.tsv] [--study=DIR]
# Writes the table only when --out is given. Synthetic numbers only.
#
# Reference: K_nu by the trapezoid rule (step 1/20) on  int_0^inf exp(-z cosh t) cosh(nu t) dt  at 200 bits;
# derivatives by five-point central differences (step 2^-40, relative) of the 200-bit -log p.
# Grid of D1d section 2: sigma in {1e-4, 3e-4, 1e-3, 0.01, 0.025, 0.1, 0.5}; e = 0 and both signs of
# {0.01 sigma, sigma, 3 sigma, 10 sigma, 0.001, 0.01, 0.1, 0.2, 0.5, 1, 2, 5, 10, 25}.
# Tolerances (D1d section 2): 1e-8 for the mass, 1e-7 * max(1, |reference|) otherwise.

args <- commandArgs(TRUE)
a_out <- sub("^--out=", "", grep("^--out=", args, value = TRUE))
a_study <- sub("^--study=", "", grep("^--study=", args, value = TRUE))
study <- if (length(a_study)) a_study else getwd()
suppressPackageStartupMessages(library(Rmpfr))
source(file.path(study, "R", "kn_l1e_toy.R"))

PREC <- 200L
SIGMAS <- c(1e-4, 3e-4, 1e-3, 0.01, 0.025, 0.1, 0.5)
E_ABS <- c(0.001, 0.01, 0.1, 0.2, 0.5, 1, 2, 5, 10, 25)
SETTINGS <- list(list(kind = "k", par = 1, id = "Hk1"), list(kind = "k", par = 2, id = "Hk2"), list(kind = "k", par = 3, id = "Hk3"),
                 list(kind = "a", par = 5, id = "Ha5"), list(kind = "a", par = 10, id = "Ha10"), list(kind = "a", par = 20, id = "Ha20"))
TOL_MASS <- 1e-8; TOL_REL <- 1e-7

mp <- function(x) mpfr(x, PREC)
## K_nu(z) at 200 bits
Kref <- function(nu, z) {
  zd <- asNumeric(z); Tm <- acosh(1 + 300 / zd); N <- ceiling(Tm * 20) + 2L
  t <- mpfr(0:N, PREC) / 20
  f <- exp(-z * cosh(t)) * cosh(nu * t)
  w <- c(mpfr(0.5, PREC), rep(mpfr(1, PREC), N))
  sum(w * f) / 20
}
## 200-bit -log p for a setting; K1 cached per z
make_F <- function(st) {
  cache <- new.env()
  K1 <- function(z) { key <- format(z, digits = 70); if (is.null(cache[[key]])) cache[[key]] <- Kref(1, z); cache[[key]] }
  function(e, eta) {
    sig <- exp(eta)
    if (st$kind == "k") { al <- st$par / sig; de <- st$par * sig; z <- mp(st$par^2) } else { al <- mp(st$par); de <- st$par * sig^2; z <- st$par^2 * sig^2 }
    r <- sqrt(de^2 + e^2)
    al * r + log(2 * de * K1(z))
  }
}
d1 <- function(f, x, h) (-f(x + 2 * h) + 8 * f(x + h) - 8 * f(x - h) + f(x - 2 * h)) / (12 * h)
d2 <- function(f, x, h) (-f(x + 2 * h) + 16 * f(x + h) - 30 * f(x) + 16 * f(x - h) - f(x - 2 * h)) / (12 * h^2)
d3 <- function(f, x, h) (f(x + 2 * h) - 2 * f(x + h) + 2 * f(x - h) - f(x - 2 * h)) / (2 * h^3)

## double-precision mixture check: e | v ~ N(0, v), v ~ GIG(1, delta^2, alpha^2); u = log v
quad_log <- function(h, peak, w) {
  br <- sort(unique(pmin(pmax(peak + w * c(-1e3, -300, -100, -30, -10, -3, -1, 0, 1, 3, 10, 30, 100, 300, 1e3), -120), 80)))
  hm <- h(peak); tot <- 0
  for (i in seq_len(length(br) - 1)) tot <- tot + integrate(function(u) exp(h(u) - hm), br[i], br[i + 1], rel.tol = 1e-12, abs.tol = 0, subdivisions = 500L)$value
  hm + log(tot)
}
mixture_checks <- function(st, sig, e) {
  eta <- log(sig)
  if (st$kind == "k") { al <- st$par / sig; de <- st$par * sig; z <- st$par^2 } else { al <- st$par; de <- st$par * sig^2; z <- st$par^2 * sig^2 }
  logK1 <- log(besselK(z, 1, expon.scaled = TRUE)) - z
  hg <- function(u, extra = 0) { v <- exp(u); -(log(2 * pi) + u) / 2 - e^2 / (2 * v) - (de^2 / v + al^2 * v) / 2 - log(2 * de / al) - logK1 + u + extra * u }
  A <- (e^2 + de^2) / 2; B <- al^2 / 2
  vs <- (1 / 2 + sqrt(1 / 4 + 4 * A * B)) / (2 * B); w <- 1 / sqrt(A / vs + B * vs)
  lp <- quad_log(function(u) hg(u), log(vs), w)
  # E[1/v | e]: factor exp(-u)
  vq <- (-1 / 2 + sqrt(1 / 4 + 4 * A * B)) / (2 * B)   # peak of the integrand with the extra 1/v: h' = -1/2 + A/v - B v
  vq <- if (vq > 0) vq else vs
  lq1 <- quad_log(function(u) hg(u, -1), log(vq), 1 / sqrt(A / vq + B * vq))
  q <- exp(lq1 - lp)
  # E[v]: mean of v under g
  hv <- function(u) { v <- exp(u); -(de^2 / v + al^2 * v) / 2 - log(2 * de / al) - logK1 + 2 * u }
  vm <- (2 + sqrt(4 + al^2 * de^2)) / al^2
  lv <- quad_log(hv, log(vm), 1 / sqrt(de^2 / (2 * vm) + al^2 * vm / 2))
  c(logp = lp, q = q, var = exp(lv))
}
## integral of p over the line (double precision, from the toy code's stable -log p)
mass_check <- function(st, sig) {
  eta <- log(sig)
  if (st$kind == "k") { al <- st$par / sig; de <- st$par * sig } else { al <- st$par; de <- st$par * sig^2 }
  f <- function(w) { e <- exp(w); exp(-.l1e_ev_H(e, eta, FALSE, st$kind, st$par)$nld) * e }
  lo <- log(1e-12 * min(sig, de)); hi <- log(900 / al + 50 * de + 50 * sig)
  br <- sort(unique(pmin(pmax(log(c(de, sig, 1 / al) %o% c(1e-3, 1e-2, 0.1, 1, 10, 100, 1e3)), lo), hi))); br <- unique(c(lo, br, hi))
  tot <- 0; for (i in seq_len(length(br) - 1)) tot <- tot + integrate(f, br[i], br[i + 1], rel.tol = 1e-12, abs.tol = 0, subdivisions = 500L)$value
  2 * tot + 2 * exp(-.l1e_ev_H(0, eta, FALSE, st$kind, st$par)$nld) * 1e-12 * min(sig, de)
}

rows <- list(); t0 <- proc.time()[1]
add <- function(id, sig, e, quantity, val, ref, tol, relative = FALSE) rows[[length(rows) + 1L]] <<- data.frame(setting = id, sigma = sig, e = e, quantity = quantity, value = val, reference = ref,
  err_scaled = abs(val - ref) / (if (relative) abs(ref) else max(1, abs(ref))), tol = tol, stringsAsFactors = FALSE)
for (st in SETTINGS) {
  Fm <- make_F(st); spec <- list(type = if (st$kind == "k") "Hk" else "Ha", par = st$par)
  for (sig in SIGMAS) {
    eta_d <- log(sig); eta <- log(mp(sig)); k <- mp(2)^-40 * max(1, abs(eta_d))
    es <- c(0, sig * c(0.01, 1, 3, 10), E_ABS); es <- sort(unique(c(-es, es)))
    d <- l1e_ev(spec, es, eta_d, deriv = TRUE)
    for (i in seq_along(es)) {
      e <- es[i]; em <- mp(e); h <- mp(2)^-40 * max(abs(e), sig)
      Fe <- function(x) Fm(x, eta)
      ref <- list(nld = asNumeric(Fe(em)), psi = asNumeric(d1(Fe, em, h)), dpsi = asNumeric(d2(Fe, em, h)), d2psi = asNumeric(d3(Fe, em, h)))
      Fn <- function(x) Fm(em, x)
      ref$nld_eta <- asNumeric(d1(Fn, eta, k)); ref$nld_etaeta <- asNumeric(d2(Fn, eta, k))
      ref$psi_eta <- asNumeric((Fm(em + h, eta + k) - Fm(em + h, eta - k) - Fm(em - h, eta + k) + Fm(em - h, eta - k)) / (4 * h * k))
      g <- function(x) d2(function(y) Fm(y, x), em, h)
      ref$dpsi_eta <- asNumeric((g(eta + k) - g(eta - k)) / (2 * k))
      for (qn in names(ref)) add(st$id, sig, e, qn, d[[qn]][i], ref[[qn]], TOL_REL)
      if (e != 0) add(st$id, sig, e, "q_is_psi_over_e", d$q[i], ref$psi / e, TOL_REL) else add(st$id, sig, e, "q_at_0", d$q[i], ref$dpsi, TOL_REL)
      mc <- mixture_checks(st, sig, e)
      add(st$id, sig, e, "mixture_logp", mc[["logp"]], -ref$nld, TOL_REL)
      add(st$id, sig, e, "mixture_q", mc[["q"]], d$q[i], TOL_REL)
      # symmetry
      j <- match(-e, es); add(st$id, sig, e, "symmetry_nld", d$nld[i] - d$nld[j], 0, TOL_REL)
      add(st$id, sig, e, "symmetry_psi_odd", d$psi[i] + d$psi[j], 0, TOL_REL)
    }
    # variance and mass (one value per setting and sigma)
    zz <- if (st$kind == "k") mp(st$par^2) else mp(st$par)^2 * exp(2 * eta)
    vref <- asNumeric(exp(2 * eta) * Kref(2, zz) / Kref(1, zz))   # delta / alpha = sigma^2 for both families
    add(st$id, sig, NA, "variance_formula", l1e_H_var(st$kind, st$par, eta_d), vref, TOL_REL, relative = TRUE)
    mc0 <- mixture_checks(st, sig, 0)
    add(st$id, sig, NA, "variance_mixture", mc0[["var"]], vref, TOL_REL, relative = TRUE)
    add(st$id, sig, NA, "integral_one", mass_check(st, sig), 1, TOL_MASS)
  }
  cat(sprintf("%s done, %.0f CPU s\n", st$id, proc.time()[1] - t0))
}
R <- do.call(rbind, rows)
R$pass <- is.finite(R$err_scaled) & R$err_scaled <= R$tol
cat(sprintf("rows %d, failures %d, CPU %.1f s\n", nrow(R), sum(!R$pass), proc.time()[1] - t0))
agg <- aggregate(err_scaled ~ quantity, R, max); print(agg)
if (length(a_out)) write.table(R, a_out, sep = "\t", quote = FALSE, row.names = FALSE)
if (any(!R$pass)) { print(head(R[!R$pass, ], 20)); cat("P2: FAIL\n"); quit(status = 1) }
cat("P2: PASS\n")
