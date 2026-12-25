# p01b: Gaussian model of the gate. J independent unit-normal pairs (x_j, y_j)
# with correlation rho stand for the J gate fields at two karyotypes.
#  (1) rho*_J: the correlation at which the agreement of the argmax is halfway
#      between 1 and chance 1/J; kappa_J = -log(rho*_J) gives the gate wavelength
#      lambda_g(L, J) = sqrt(L / (2 n_chr kappa_J)) for the patch level L.
#  (2) the share of karyotypes whose largest weight is below 0.9 and below 0.6,
#      by temperature tau.
# Pure Monte Carlo on normal draws; no landscape.
#   Rscript landscape/proto/p01b_gauss_model.R     (cwd: the karst repository)
source("dev/karst_next_20261205_1433/landscape/proto/kn_proto_lib.R")
out <- "dev/karst_next_20261205_1433/landscape/proto/out"
n <- 2000000L
rhos <- seq(0.60, 0.85, by = 0.005)
res <- list(); blend <- list()
for (J in 2:6) {
  kn_set_seed(paste("proto|p01b", J, sep = "|"))
  X <- matrix(rnorm(n * J), n, J); E <- matrix(rnorm(n * J), n, J)
  ax <- max.col(X, ties.method = "first")
  a <- vapply(rhos, function(r) mean(ax == max.col(r * X + sqrt(1 - r^2) * E, ties.method = "first")), numeric(1))
  half <- (1 + 1 / J) / 2
  i <- max(which(a <= half))
  rho_star <- rhos[i] + (half - a[i]) / (a[i + 1L] - a[i]) * (rhos[i + 1L] - rhos[i])
  res[[length(res) + 1L]] <- data.frame(J = J, half_level = half, rho_star = rho_star, kappa = -log(rho_star),
    lambda_g_2 = sqrt(2 / (44 * -log(rho_star))), lambda_g_4 = sqrt(4 / (44 * -log(rho_star))),
    lambda_g_8 = sqrt(8 / (44 * -log(rho_star))))
  for (tau in c(0.05, 0.1, 0.2, 0.25, 0.3, 0.35, 0.4, 0.5, 1)) {
    Z <- X[seq_len(500000L), , drop = FALSE]
    e <- exp((Z - apply(Z, 1L, max)) / tau)
    wmax <- apply(e / rowSums(e), 1L, max)
    blend[[length(blend) + 1L]] <- data.frame(J = J, tau = tau, share_wmax_below_0.9 = mean(wmax < 0.9),
      share_wmax_below_0.6 = mean(wmax < 0.6), median_wmax = median(wmax))
  }
}
res <- do.call(rbind, res); blend <- do.call(rbind, blend)
cat("exact J = 2: rho* = cos(pi/4) =", cos(pi / 4), " kappa =", log(2) / 2, "\n")
print(res, digits = 5, row.names = FALSE)
print(blend, digits = 4, row.names = FALSE)
write.table(format(res, digits = 6), file.path(out, "p01b_rho_star.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
write.table(format(blend, digits = 5), file.path(out, "p01b_blend_model.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
