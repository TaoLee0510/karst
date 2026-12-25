# p08: where hill climbing ends with and without the height field (J = 3,
# patch 4, gradual; base seeds 160001-160015; amplitudes kept): fitness and H at
# the peaks, their distance from the founder, and H over the region Omega_16.
# Variants: eta 0; eta 0.5 as defined (centred field divided by sqrt(2)); eta 0.5
# without the division (the relative heights of PLAN.md's own form). Truth only.
#   Rscript landscape/proto/p08_heights.R     (cwd: the karst repository)
# Writes landscape/proto/out/p08_heights.tsv (per landscape) and p08_heights_summary.tsv
source("dev/karst_next_20261205_1433/landscape/proto/kn_proto_lib.R")
out <- "dev/karst_next_20261205_1433/landscape/proto/out"
k0 <- rep(2L, 22L)
base <- list(gate = "softmax", amp_sd = KN$amp_sd, c = 1, J = 3L, patch = 4L, boundary = "gradual")
rows <- list()
variants <- list(`eta 0` = list(eta = 0), `eta 0.5 (definition)` = list(eta = 0.5),
                 `eta 0.5, not divided by sqrt(2)` = list(eta = 0.5, height_div = 1),
                 `eta 0.5, wavelength 0.8` = list(eta = 0.5, lambda_v = 0.8))
for (vn in names(variants)) for (i in 1:15) {
  S <- 160000L + i
  mx <- kn_mix_new(utils::modifyList(base, variants[[vn]]), S)
  fit <- kn_mix_fit(mx)
  kn_set_seed(paste("proto|p08|peaks", S, sep = "|"))
  pk <- kn_peaks(fit, k0, mx$lo, mx$hi, n = 200L, W = 16L)
  d <- rowSums(abs(pk$K - matrix(k0, nrow(pk$K), 22L, byrow = TRUE)))
  p <- kn_mix_parts(mx, pk$K)
  kn_set_seed(paste("proto|p08|region", S, sep = "|"))
  reg <- kn_mix_parts(mx, kn_omega(400L, 16L, k0, mx$lo, mx$hi))
  u <- pk$distinct
  rows[[length(rows) + 1L]] <- data.frame(variant = vn, S = S, attempt = mx$attempt, peaks_distinct = sum(u),
    peak_sd = pk$peak_sd_distinct,
    peak_fitness_median = stats::median(pk$height[u]), peak_fitness_q90 = stats::quantile(pk$height[u], 0.9, names = FALSE),
    peak_fitness_max = max(pk$height), peak_H_median = stats::median(p$H[u]), peak_H_max = max(p$H),
    peak_distance_median = stats::median(d[u]), climb_steps_median = stats::median(pk$steps),
    region_logH_sd = stats::sd(log(reg$H)), region_fitness_median = stats::median(reg$f), region_share_f_le0 = mean(reg$f <= 0),
    region_fitness_max = max(reg$f))
}
tab <- do.call(rbind, rows)
write.table(format(tab, digits = 5), file.path(out, "p08_heights.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
sm <- aggregate(. ~ variant, tab[, setdiff(names(tab), c("S", "attempt"))], stats::median)
sm$peak_fitness_max_over_landscapes <- tapply(tab$peak_fitness_max, tab$variant, max)[as.character(sm$variant)]
sm$peak_H_max_over_landscapes <- tapply(tab$peak_H_max, tab$variant, max)[as.character(sm$variant)]
print(format(sm, digits = 3), row.names = FALSE)
write.table(format(sm, digits = 4), file.path(out, "p08_heights_summary.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
