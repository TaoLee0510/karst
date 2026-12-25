# test_kn_start_exact.R -- exact propagation on small made-up systems (package S, step S4; note 12, "contains the true start, noise-free").
#   Rscript start/tests/test_kn_start_exact.R [--quick]       (about 20 seconds; one R process; base R and `digest` for the seeds)
# Reads only start/kn_start_lib.R. Writes nothing. Exit status 1 if a check fails.
#
# The made-up systems are NOT the reference script's: other keys, other geometry for half of them, own propagation code.
# Each system: nchr chromosomes with copy numbers 1..kmax (the box); the exact one-daughter kernel with every multi-error transition (daughters
# outside the box die); birth rates 0.45 exp(N(0, spread)); a start (sparse: three karyotypes; dense: random shares; point: one karyotype).
# Three dynamics, as the note says:
#   cont   dn/dt = A n, A = diag(-b) + 2 P^T diag(b), propagated exactly (matrix exponential of a small step)
#   karst  the expected step of 0.1 day of ABM-Karst: n' = n + dt (2 P^T diag(b) - diag(b)) n; true rate ln(1 + dt b) / dt
#   alfak  the expected step of ABM-alfak: the same with the extra loss -beta b dt n; true rate ln(1 + dt b (1 - beta)) / dt
# Noise-free test: the limits are replaced by true shares (x = x_j(T); U_v = X_v(0) summed over the neighbours of class v, including neighbours
# outside the box, which have share 0), beta_hi = the true rate, c = the largest rate over the population's rate met on the path, Lambda_hi = the
# realised ln growth, y_hi = the largest step clock. Claim: the lower end is never above the true start.
# Negative control: the same with the cap set to 1 (no differential growth allowed) must be violated in some system, or the test has no power.
here <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(here), "..", ".."))
source(file.path(study, "start", "kn_start_lib.R"))
quick <- "--quick" %in% commandArgs(TRUE)
res <- data.frame(check = character(), ok = logical(), detail = character(), stringsAsFactors = FALSE)
chk <- function(name, ok, detail = "") { res[nrow(res) + 1L, ] <<- list(name, isTRUE(ok), detail); cat(if (isTRUE(ok)) "PASS " else "FAIL ", name, if (nzchar(detail)) paste0("  [", detail, "]") else "", "\n", sep = "") }
seed_of <- function(key) {                                   # SHA-256 of an identity key (no path in it), as the study's rule
  h <- digest::digest(enc2utf8(paste0("karst_next|", key)), algo = "sha256", serialize = FALSE)
  as.integer((strtoi(substr(h, 1L, 4L), 16L) * 65536 + strtoi(substr(h, 5L, 8L), 16L)) %% 2147483647)
}
lab <- function(m) apply(m, 1L, paste, collapse = ".")

one_system <- function(key, beta, Tt, spread, start, form, nchr, kmax, cap_override = NULL) {
  RNGkind("Mersenne-Twister", "Inversion", "Rejection"); set.seed(seed_of(key))
  K <- as.matrix(expand.grid(rep(list(1:kmax), nchr)))
  n <- nrow(K)
  tab <- outer(1:kmax, 1:kmax, Vectorize(function(p, ch) ks_pij(p, ch, beta)))      # P(p -> ch) inside the box
  P <- matrix(1, n, n)
  for (cc in seq_len(nchr)) P <- P * tab[K[, cc], K[, cc]]                           # P[i, j] = probability that a daughter of i is j
  b <- 0.45 * exp(rnorm(n, 0, spread))
  x0 <- switch(start, sparse = { z <- numeric(n); z[sample(n, 3L)] <- c(0.9, 0.08, 0.02); z }, dense = { z <- rexp(n)^3; z / sum(z) },
               point = { z <- numeric(n); z[sample(n, 1L)] <- 1; z })
  nn <- x0; cmax <- 0; ymax <- 0; lam <- 0
  if (form == "cont") {
    A <- t(2 * P) %*% diag(b) - diag(b)
    h <- 0.02; Ah <- A * h; E <- diag(n); term <- diag(n)
    for (k in 1:22) { term <- term %*% Ah / k; E <- E + term }
    for (s in seq_len(round(Tt / h))) { rb <- sum(A %*% nn) / sum(nn); cmax <- max(cmax, max(b) / rb); nn <- as.numeric(E %*% nn) }
    rb <- sum(A %*% nn) / sum(nn); cmax <- max(cmax, max(b) / rb)
    lam <- log(sum(nn) / sum(x0))
  } else {
    dl <- 0.1; loss <- if (form == "alfak") beta else 0
    S <- diag(n) + dl * (t(2 * P) %*% diag(b) - diag(b) - diag(loss * b))
    rate <- log(1 + dl * b * (1 - loss)) / dl
    for (s in seq_len(round(Tt / dl))) {
      new <- as.numeric(S %*% nn); y <- log(sum(new) / sum(nn))
      cmax <- max(cmax, max(rate) * dl / y); ymax <- max(ymax, y); lam <- lam + y; nn <- new
    }
  }
  xT <- nn / sum(nn); x0 <- x0 / sum(x0)
  if (!is.null(cap_override)) cmax <- cap_override
  names(x0) <- lab(K)
  nb <- ks_neighbour_table(K, x0, maxv = kmax + 2L)                                   # classes and true shares by class, through the library's own neighbour rule
  yh <- if (form == "cont") 0 else ymax
  bound <- vapply(seq_len(n), function(j) { v <- which(nb$occ[j, ]); ks_lower_core(xT[j], nb$Y0v[j, v], v, K[j, ], cmax, lam, beta, yh) }, 1)
  pos <- bound > 0
  data.frame(form = form, beta = beta, T = Tt, spread = spread, start = start, nchr = nchr, n = n, cap = cmax, Lambda = lam, y_hi = yh,
             n_below = sum(x0 - bound < -1e-12), worst = min(x0 - bound), n_pos = sum(pos), min_margin_pos = if (any(pos)) min(x0[pos] - bound[pos]) else NA_real_,
             max_ratio = if (any(pos & x0 > 0)) max(bound[pos & x0 > 0] / x0[pos & x0 > 0]) else NA_real_, max_bound = max(bound))
}

grid_a <- expand.grid(s = if (quick) 1L else 1:4, beta = c(1e-4, 0.002, 0.01, 0.03), Tt = c(3, 11, 26), spread = c(0.05, 0.3), start = c("sparse", "dense"),
                      form = c("cont", "karst", "alfak"), nchr = 3L, kmax = 4L, stringsAsFactors = FALSE)
grid_b <- expand.grid(s = if (quick) 1L else 1:2, beta = c(1e-4, 0.002, 0.01, 0.03), Tt = c(3, 11, 26), spread = c(0.05, 0.3), start = c("point", "dense"),
                      form = c("cont", "karst", "alfak"), nchr = 4L, kmax = 3L, stringsAsFactors = FALSE)
grid <- rbind(grid_a, grid_b)
if (quick) grid <- grid[seq(1L, nrow(grid), by = 3L), ]
cat(sprintf("%d systems ...\n", nrow(grid)))
t0 <- proc.time()[["elapsed"]]
out <- do.call(rbind, lapply(seq_len(nrow(grid)), function(i) { z <- grid[i, ]
  one_system(sprintf("S4exact|%d|%g|%g|%g|%s|%s|%d|%d", z$s, z$beta, z$Tt, z$spread, z$start, z$form, z$nchr, z$kmax), z$beta, z$Tt, z$spread, z$start, z$form, z$nchr, z$kmax) }))
cat(sprintf("done in %.0f s\n", proc.time()[["elapsed"]] - t0))
for (fm in c("cont", "karst", "alfak")) {
  z <- out[out$form == fm, ]
  chk(sprintf("exact propagation, form %-5s: %d systems, %d karyotypes: none with a true start below the lower end", fm, nrow(z), sum(z$n)), sum(z$n_below) == 0L,
      sprintf("positive lower ends %d; smallest (start - lower end) among them %.2e; largest lower end / start %.4f; cap %.3f to %.3f; Lambda %.2f to %.2f; y_hi to %.3f",
              sum(z$n_pos), min(z$min_margin_pos, na.rm = TRUE), max(z$max_ratio, na.rm = TRUE), min(z$cap), max(z$cap), min(z$Lambda), max(z$Lambda), max(z$y_hi)))
}
chk("exact propagation: the cap met on the path is above 1 in every system and Lambda is positive (the systems grow)", all(out$cap > 1) && all(out$Lambda > 0), sprintf("cap %.3f to %.3f", min(out$cap), max(out$cap)))
chk("exact propagation: the lower end is above 0 in at least 200 karyotypes of each of the three forms (the test is not empty)", all(tapply(out$n_pos, out$form, sum) >= if (quick) 50 else 200), paste(names(tapply(out$n_pos, out$form, sum)), tapply(out$n_pos, out$form, sum), collapse = ", "))
chk("exact propagation: for several systems the lower end exceeds 0.5 of the true start (the bound is tight where it speaks)", sum(out$max_ratio > 0.5, na.rm = TRUE) >= 5L, sprintf("%d systems", sum(out$max_ratio > 0.5, na.rm = TRUE)))
# negative control: the cap set to 1 must be violated somewhere
ctrl <- do.call(rbind, lapply(which(grid$form == "cont" & grid$Tt == 11 & grid$beta %in% c(1e-4, 0.002)), function(i) { z <- grid[i, ]
  one_system(sprintf("S4exact|%d|%g|%g|%g|%s|%s|%d|%d", z$s, z$beta, z$Tt, z$spread, z$start, z$form, z$nchr, z$kmax), z$beta, z$Tt, z$spread, z$start, z$form, z$nchr, z$kmax, cap_override = 1) }))
chk("negative control: with the cap set to 1 (no growth difference allowed) the lower end is above the true start in some systems (the test can fail)", sum(ctrl$n_below) > 0L, sprintf("%d karyotypes in %d systems", sum(ctrl$n_below), sum(ctrl$n_below > 0)))
nf <- sum(!res$ok); cat(sprintf("\n%d of %d checks pass\n", nrow(res) - nf, nrow(res))); if (nf) quit(status = 1L)
