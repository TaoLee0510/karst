# Exact W1 on common karyotypes with Euclidean copy-number cost. The
# Kantorovich-Rubinstein dual depends only on the difference in mass, so
# common mass can stay in place and be removed before solving transport.
rv_sim_w1 <- function(karyotypes, observed, forecast) {
  observed <- observed / sum(observed)
  forecast <- forecast / sum(forecast)
  delta <- observed - forecast
  from <- which(delta > 0)
  to <- which(delta < 0)
  mass <- sum(delta[from])
  if (mass <= 16 * .Machine$double.eps) return(0)
  a <- transport::wpp(karyotypes[from, , drop = FALSE], mass = delta[from] / mass)
  b <- transport::wpp(karyotypes[to, , drop = FALSE], mass = -delta[to] / sum(-delta[to]))
  mass * transport::wasserstein(a, b, method = "revsimplex")
}
