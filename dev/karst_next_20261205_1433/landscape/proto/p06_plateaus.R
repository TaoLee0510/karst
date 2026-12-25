# p06: what the mixture does to the neutral steps (plateaus) of family S and to
# the triplet structure of T. Share of one-step effects that are exactly zero
# (|effect| <= 1e-12) over 100 points of Omega_8, for the pure levels and for the
# J = 2 mixture (patch 4) with heights on (eta 0.5, amplitudes) and off.
# Truth only; existing constructors and evaluator.
#   Rscript landscape/proto/p06_plateaus.R     (cwd: the karst repository)
# Writes landscape/proto/out/p06_plateaus.tsv
source("dev/karst_next_20261205_1433/landscape/proto/kn_proto_lib.R")
out <- "dev/karst_next_20261205_1433/landscape/proto/out"
kn_load_eval()
k0 <- rep(2L, 22L)
fam_dir <- file.path(kn_repo(), "benchmark", "benchmark_rc", "Code", "expansion", "families")
params <- list(K = rv_read_family_params(file.path(fam_dir, "params", "nk.tsv")),
               S = rv_read_family_params(file.path(fam_dir, "params", "subunit.tsv")))
targets_4w <- do.call(rbind, lapply(c(0.2, 0.4, 0.8, 1.6), function(w) rv_family_targets(n = 200L, wavelength = w, seed = 20261201L)))
zero_share <- function(fit, lo, hi, key) {
  kn_set_seed(key)
  pts <- kn_omega(100L, 8L, k0, lo, hi)
  lr <- kn_local_rug(fit, pts, lo, hi, keep_effects = TRUE)
  c(zero = mean(abs(lr$effects) <= 1e-12), small = mean(abs(lr$effects) <= 0.002), median_abs = stats::median(abs(lr$effects)))
}
rows <- list()
for (i in 1:10) {
  S <- 160000L + i
  for (spec in c("S:disjoint", "S:shared")) {
    cp <- kn_component(spec, kn_seed(paste("proto|p05|level", spec, S, sep = "|")), 22L, targets_4w, params)
    z <- zero_share(cp$fit, rep(1L, 22L), rep(8L, 22L), paste("proto|p06", spec, S, sep = "|"))
    rows[[length(rows) + 1L]] <- data.frame(landscape = paste("pure", spec), S = S, t(z))
  }
  for (b in c("sharp", "gradual")) for (h in c("heights on", "heights off")) {
    spec <- list(components = c("S:disjoint", "S:shared"), gate = "softmax", patch = 4L, boundary = b,
                 eta = if (h == "heights on") KN$eta else 0, amp_sd = if (h == "heights on") KN$amp_sd else 0, c = 1)
    mx <- kn_mix_new(spec, S, targets_4w = targets_4w, params = params)
    z <- zero_share(kn_mix_fit(mx), mx$lo, mx$hi, paste("proto|p06|mix", b, h, S, sep = "|"))
    rows[[length(rows) + 1L]] <- data.frame(landscape = paste("mixture", b, h), S = S, t(z))
  }
}
tab <- do.call(rbind, rows)
sm <- aggregate(cbind(zero, small, median_abs) ~ landscape, tab, median)
print(sm, digits = 3, row.names = FALSE)
write.table(format(sm, digits = 4), file.path(out, "p06_plateaus.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
