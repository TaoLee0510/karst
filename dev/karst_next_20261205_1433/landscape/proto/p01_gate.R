# p01: the GRF's correlation by step distance, the gate's patch size and the
# share of blended karyotypes by temperature. Truth only; no landscape of the
# design is drawn (seeds 160001-160400 are the calibration/prototype range).
#
#   Rscript landscape/proto/p01_gate.R        (cwd: the karst repository)
#
# Writes landscape/proto/out/p01_correlation.tsv, p01_agreement.tsv,
# p01_half_distance.tsv, p01_blend.tsv
# With the argument "single-row" the J = 2 gate wavelengths are used for every J
# (the first draft of the note) and only the patch-size table is written, to
# out/draft1/p01_half_distance_single_row.tsv.
source("dev/karst_next_20261205_1433/landscape/proto/kn_proto_lib.R")
out <- "dev/karst_next_20261205_1433/landscape/proto/out"
single_row <- identical(commandArgs(trailingOnly = TRUE), "single-row")
k0 <- rep(2L, 22L); lo <- rep(1L, 22L); hi <- rep(8L, 22L)
n_fields <- 400L
s_values <- c(1L, 2L, 3L, 4L, 6L, 8L, 12L, 16L)

# (a) correlation of a unit field at s single-copy changes on distinct chromosomes
lambdas <- c(0.2, 0.36, 0.4, 0.51, 0.72, 0.8, 1.6)
cor_rows <- list()
for (lam in if (single_row) numeric(0) else lambdas) {
  acc <- matrix(0, length(s_values), 3L)   # sum z(x) z(y), sum z(x)^2, sum z(y)^2
  for (i in seq_len(n_fields)) {
    cen <- kn_free_centroids(kn_seed(paste("proto|p01|field", lam, i, sep = "|")))
    kn_set_seed(paste("proto|p01|points", lam, i, sep = "|"))
    x <- kn_omega(40L, 16L, k0, lo, hi)
    zx <- kn_unit(x, cen, lam)
    for (j in seq_along(s_values)) {
      zy <- kn_unit(kn_move(x, s_values[j], lo, hi), cen, lam)
      acc[j, ] <- acc[j, ] + c(sum(zx * zy), sum(zx^2), sum(zy^2))
    }
  }
  cor_rows[[length(cor_rows) + 1L]] <- data.frame(lambda = lam, s = s_values, n_pairs = n_fields * 40L,
    correlation = acc[, 1L] / sqrt(acc[, 2L] * acc[, 3L]), variance = acc[, 2L] / (n_fields * 40L),
    formula = exp(-s_values / (44 * lam^2)))
}
if (!single_row) {
  cor_tab <- do.call(rbind, cor_rows)
  write.table(format(cor_tab, digits = 6), file.path(out, "p01_correlation.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  print(cor_tab, digits = 4, row.names = FALSE)
}

# (b) agreement of the dominant component (argmax of J unit gate fields) at
# distance s, pooled over gate draws; (c) share of blended karyotypes.
ag_rows <- list(); half_rows <- list(); blend_rows <- list()
for (patch in colnames(KN$gate_lambda)) for (J in 2:6) {
  lam <- KN$gate_lambda[if (single_row) "2" else as.character(J), patch]
  same <- numeric(length(s_values)); counts <- numeric(J); n_pts <- 0
  wmax <- list(sharp = numeric(0), gradual = numeric(0))
  chance_l <- numeric(n_fields); half_l <- numeric(n_fields)
  for (i in seq_len(n_fields)) {
    cens <- lapply(seq_len(J), function(j) kn_free_centroids(kn_seed(paste("proto|p01|gate", patch, J, i, j, sep = "|"))))
    kn_set_seed(paste("proto|p01|gatepoints", patch, J, i, sep = "|"))
    x <- kn_omega(60L, 16L, k0, lo, hi)
    zmat <- function(K) matrix(vapply(cens, function(cen) kn_unit(K, cen, lam), numeric(nrow(K))), nrow = nrow(K))
    zx <- zmat(x)
    dx <- max.col(zx, ties.method = "first")
    a_l <- numeric(length(s_values))
    for (j in seq_along(s_values)) {
      dy <- max.col(zmat(kn_move(x, s_values[j], lo, hi)), ties.method = "first")
      a_l[j] <- mean(dx == dy)
      same[j] <- same[j] + sum(dx == dy)
    }
    p_l <- tabulate(dx, J) / length(dx)
    chance_l[i] <- sum(p_l^2)
    half_l[i] <- kn_half_distance(s_values, a_l, sum(p_l^2))
    counts <- counts + tabulate(dx, J); n_pts <- n_pts + length(dx)
    for (b in names(KN$tau)) {
      e <- exp((zx - apply(zx, 1L, max)) / KN$tau[[b]])
      wmax[[b]] <- c(wmax[[b]], apply(e / rowSums(e), 1L, max))
    }
  }
  agree <- same / n_pts
  chance <- 1 / J   # exchangeable components: the ensemble's chance level
  ag_rows[[length(ag_rows) + 1L]] <- data.frame(patch = patch, lambda_g = lam, J = J, s = s_values, agreement = agree,
                                                chance = chance, half_level = (1 + chance) / 2)
  half_rows[[length(half_rows) + 1L]] <- data.frame(patch = patch, lambda_g = lam, J = J,
    half_distance_pooled = kn_half_distance(s_values, agree, chance),
    per_landscape_median = stats::median(half_l), per_landscape_q10 = stats::quantile(half_l, 0.1, names = FALSE),
    per_landscape_q90 = stats::quantile(half_l, 0.9, names = FALSE),
    one_component_share = mean(chance_l > 0.999))
  for (b in names(KN$tau)) blend_rows[[length(blend_rows) + 1L]] <- data.frame(patch = patch, J = J, boundary = b,
    tau = KN$tau[[b]], share_wmax_below_0.9 = mean(wmax[[b]] < 0.9), share_wmax_below_0.6 = mean(wmax[[b]] < 0.6),
    median_wmax = stats::median(wmax[[b]]))
}
ag <- do.call(rbind, ag_rows); half <- do.call(rbind, half_rows); blend <- do.call(rbind, blend_rows)
if (single_row) {
  write.table(format(half, digits = 5), file.path(out, "draft1", "p01_half_distance_single_row.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  print(half[, 1:4], digits = 4, row.names = FALSE)
  quit(status = 0L)
}
write.table(format(ag, digits = 5), file.path(out, "p01_agreement.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
write.table(format(half, digits = 5), file.path(out, "p01_half_distance.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
write.table(format(blend, digits = 5), file.path(out, "p01_blend.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(half, digits = 4, row.names = FALSE)
print(blend, digits = 4, row.names = FALSE)
cat("p01 done\n")
