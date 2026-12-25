source("/Users/4482173/Documents/GitHub/karst/benchmark/sparse_two_timepoint/landscape.R")
drv_w <- c(rep(0.4,3), rep(0.8,3), rep(1.2,3), rep(1.6,3), rep(0.2,3))
si_w  <- c(rep(0.2,5), rep(0.4,5), rep(0.8,5), rep(1.6,5))[1:15]
cen <- function(seed, w, mt = FALSE) { if (mt) RNGkind("Mersenne-Twister","Inversion","Rejection"); set.seed(seed); stt_generate_centroids(rep(2L,22L), 10L, w) }
# karyotypes: diploid, all one-step and a random set of two-step neighbours, plus random far ones
set.seed(7); base <- rep(2L,22)
one <- do.call(rbind, lapply(1:22, function(c) rbind(replace(base,c,1L), replace(base,c,3L))))
far <- matrix(sample(1:8, 22*500, TRUE), ncol=22)
K <- rbind(base, one, far)
out <- do.call(rbind, lapply(1:15, function(i) {
  s <- 93000L + i
  a <- cen(s, drv_w[i], TRUE); b <- cen(s, si_w[i], FALSE)
  fa <- stt_grf_fitness(K, a, drv_w[i]); fb <- stt_grf_fitness(K, b, si_w[i])
  # also: same centroids, same wavelength would be identical; test if centroids equal
  data.frame(seed = s, drv_id = sprintf("drv_L%02d", i), drv_w = drv_w[i], si_id = sprintf("si_L%02d", i), si_w = si_w[i],
             same_centroids = identical(a, b), cor_fitness = round(cor(fa, fb), 3),
             cor_near = round(cor(fa[1:45], fb[1:45]), 3))
}))
print(out, row.names = FALSE)
cat("RNGkind default here:", RNGkind(), "\n")
