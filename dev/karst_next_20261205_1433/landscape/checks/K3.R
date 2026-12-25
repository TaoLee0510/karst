# K3 (PLAN.md 7.4): weights are positive and sum to 1 (abs <= 1e-12); a mixture with one component
# equals that component; constant weights give the global mixture. Also P1 (the founder returns
# f_founder bit for bit).
source("/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433/landscape/checks/common.R")
k0 <- rep(2L, 22L)
pts <- function(n, seed) {
  set.seed(seed)
  w <- n %/% 2L
  K <- matrix(2L, w, 22L)
  t <- sample.int(25L, w, replace = TRUE) - 1L
  for (s in 1:24) { a <- which(t >= s); ch <- sample.int(22L, length(a), replace = TRUE)
    nw <- K[cbind(a, ch)] + sample(c(-1L, 1L), length(a), replace = TRUE); nw[nw < 1L | nw > 8L] <- K[cbind(a, ch)][nw < 1L | nw > 8L]; K[cbind(a, ch)] <- nw }
  rbind(K, matrix(sample(1:8, (n - w) * 22L, replace = TRUE), n - w, 22L), k0)
}
# 1. weights, J = 2..6 x patch 2/4/8 x sharp/gradual
worst_sum <- 0; min_w <- Inf; n_cfg <- 0L; bad <- character(0)
for (J in 2:6) for (patch in c(2, 4, 8)) for (tau in c(0.1, 0.3)) {
  spec <- if (J <= 4) kn_spec_mixture(J = J, patch = patch, tau = tau) else kn_spec_mixture(J = J, patch = patch, tau = tau, continuous = TRUE)
  x <- kn_landscape(spec, 165100L + J)
  K <- pts(2000L, J * 100L + patch)
  p <- rv_landscape_parts(x, K)
  worst_sum <- max(worst_sum, max(abs(rowSums(p$weights) - 1))); min_w <- min(min_w, min(p$weights)); n_cfg <- n_cfg + 1L
  if (!all(p$weights > 0) || ncol(p$weights) != J) bad <- c(bad, sprintf("J%d p%d tau%.1f", J, patch, tau))
}
kn_check("K3 weights positive and summing to 1 (abs <= 1e-12): J 2-6, patch 2/4/8, sharp and gradual", worst_sum <= 1e-12 && min_w > 0 && !length(bad),
         sprintf("%d configurations x 2001 karyotypes; largest |sum - 1| %.3g; smallest weight %.3g", n_cfg, worst_sum, min_w))
# 2. a mixture with one component equals that component, bit for bit (amplitude 1, eta = 0, c = 1)
comps <- c("G:0.2", "G:0.4", "G:0.8", "G:1.6", "A:3@0.8", "A:8@0.4", "E:10@0.8", "E:40@1.6", "D:weak@0.8", "D:strong@0.8", "N:flat",
           "P:near@0.8", "P:far@0.4", "T:4@0.8", "T:12@0.2", "K:k1", "K:k4", "S:disjoint", "S:shared")
for (cs in comps) {
  x <- kn_mixture_draw(kn_spec_mixture(components = cs, amplitudes = FALSE, eta = 0, scale = 1, gate = "none"), 165200L, 0L)
  K <- rbind(pts(5000L, 77L), matrix(sample(0:9, 5000L * 22L, replace = TRUE), 5000L, 22L))
  ok <- vapply(c(0L, 1L), function(st) identical(rv_fitness(x, K, st), rv_fitness(x$components[[1L]], K, st)), TRUE)
  kn_check(paste("K3 one-component mixture equals its component bit for bit:", cs), all(ok) && identical(rv_viable(x, K), rv_viable(x$components[[1L]], K)),
           "10,000 karyotypes (half outside copy numbers 1-8), GRF styles 0 and 1")
}
# also through the reject-rule constructor and with the identity driver layer
x <- kn_landscape(kn_spec_mixture(components = "G:0.8", amplitudes = FALSE, eta = 0, gate = "none"), 165201L)
kn_check("K3 identity mixture via kn_landscape equals kn_control_grf of the same base seed", identical(rv_fitness(x, pts(4000L, 5L), 0L), rv_fitness(kn_control_grf(165201L, 0.8), pts(4000L, 5L), 0L)))
# 3. P1: the founder returns f_founder = F_1(k0) bit for bit (80 landscapes)
okp1 <- vapply(1:80, function(i) {
  x <- kn_landscape(kn_spec_mixture(J = NULL, J_set = 2:4, patch = c(2, 4, 8)[i %% 3 + 1], tau = c(0.1, 0.3)[i %% 2 + 1]), 165300L + i)
  identical(rv_fitness(x, matrix(k0, 1L), 0L), rv_fitness(x$components[[1L]], matrix(k0, 1L), 0L)) &&
    identical(rv_landscape_parts(x, matrix(k0, 1L))$height, 1)
}, TRUE)
kn_check("K3 (P1) f(k0) = F_1(k0) bit for bit and H(k0) = 1, 80 landscapes", all(okp1))
# 4. constant weights = the global mixture
worst <- 0; wexact <- TRUE
for (J in 2:4) for (eta in c(0, 0.5)) {
  x <- kn_landscape(kn_spec_mixture(J = J, gate = "global", eta = eta), 165400L + J)
  K <- pts(4000L, 9L + J)
  p <- rv_landscape_parts(x, K)
  wexact <- wexact && all(p$weights == 1 / J) && all(p$dominant == 0L)
  Fm <- sapply(x$components, function(cp) rv_fitness(cp, K, 0L)); F0 <- vapply(x$components, function(cp) rv_fitness(cp, matrix(k0, 1L), 0L), 1)
  H <- p$height
  f <- F0[1L] + x$c * H * as.vector((Fm - matrix(F0, nrow(K), J, byrow = TRUE)) %*% (x$amp / J))
  f[nrow(K)] <- F0[1L]
  worst <- max(worst, max(abs(f - p$fitness)))
}
kn_check("K3 gate global: every weight is exactly 1/J, dominant 0, fitness equals the formula with w = 1/J (1e-12)", wexact && worst <= 1e-12, sprintf("max diff %.3g", worst))
x <- kn_landscape(kn_spec_mixture(J = 3, tau = 1e8, patch = 4), 165410L); K <- pts(4000L, 11L)
wl <- max(abs(rv_landscape_parts(x, K)$weights - 1 / 3))
kn_check("K3 softmax with a very large temperature tends to constant weights", wl < 1e-6, sprintf("max |w - 1/3| = %.3g at tau = 1e8", wl))
kn_write_results("K3")
