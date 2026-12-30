# The worked example of how a scale is chosen (document, step 11): six residuals
# estimated from their own counts with sampling SD 0.03, prior r ~ N(0, sigma^2).
# Gaussian throughout, so the Laplace approximation is exact.
#   Rscript 03_toy_sigma.R RESULTS_DIR
res <- commandArgs(TRUE)[[1]]
rhat <- c(0.06, -0.04, 0.09, -0.07, 0.03, 0.05); s <- 0.03
logml <- function(sig) {
  v <- sig^2 + s^2
  c(fit = -0.5 * sum(rhat^2) / v, occam = -0.5 * length(rhat) * log(2 * pi * v))
}
grid <- c(0.005, 0.01, 0.02, 0.04, 0.06, 0.1, 0.3, 1)
best <- sqrt(max(mean(rhat^2) - s^2, 0))
tab <- do.call(rbind, lapply(sort(c(grid, best)), function(g) {
  p <- logml(g); data.frame(sigma = g, fit = p[["fit"]], occam = p[["occam"]], log_ml = sum(p), best = g == best)
}))
w <- best^2 / (best^2 + s^2)
post <- data.frame(rhat = rhat, posterior_mean = w * rhat, posterior_sd = sqrt(1 / (1 / best^2 + 1 / s^2)))
write.table(tab, file.path(res, "toy_sigma.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
write.table(post, file.path(res, "toy_sigma_posterior.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(tab, digits = 4); print(post, digits = 3); cat("shrinkage", w, "\n")
