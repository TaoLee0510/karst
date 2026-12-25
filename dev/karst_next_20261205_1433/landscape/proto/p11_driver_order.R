# p11: the order of the driver product (DEFINITION.md section 13b, point 7).
# Definition: f_D = f * D with D = ((1 * M_1) * M_2 ...) * M_iso. The other
# order, ((f * M_1) * M_2) * M_iso, is compared on Example B's background with two
# chromosome events (x1.3 each) and isolated events (m = 1.3, pi = 0.05, so that
# enough karyotypes carry two or three multipliers). Truth only.
#   Rscript landscape/proto/p11_driver_order.R > landscape/proto/out/p11_driver_order.txt   (cwd: the karst repository)
source("dev/karst_next_20261205_1433/landscape/proto/kn_proto_lib.R")
k0 <- rep(2L, 22L)
mx <- kn_mix_new(list(gate = "softmax", eta = KN$eta, amp_sd = KN$amp_sd, c = 1, J = 3L, patch = 4L, boundary = "gradual"), 160001L)
bg <- kn_mix_fit(mx)
ev <- kn_driver_event(160001L, k0, mx$lo, mx$hi, n_events = 2L)
cat("events: chromosomes", ev$chr, "directions", ev$dir, "\n")
drv <- list(k0 = k0, chr = ev$chr, dir = ev$dir, mult = c(1.3, 1.3), ctx = c(0L, 0L),
            iso_seed = kn_seed("drv|160001|iso"), iso_pi = 0.05, iso_m = 1.3)
kn_set_seed("proto|p11|points")
pts <- unique(kn_omega(20000L, 16L, k0, mx$lo, mx$hi))
f <- bg(pts)
on1 <- ev$dir[1] * (pts[, ev$chr[1]] - 2L) >= 1L; on2 <- ev$dir[2] * (pts[, ev$chr[2]] - 2L) >= 1L
iso <- kn_iso_multiplier(pts, drv$iso_seed, drv$iso_pi, drv$iso_m, k0)
D <- kn_driver_multiplier(drv)(pts)
defined <- f * D
sequential <- f; sequential[on1] <- sequential[on1] * 1.3; sequential[on2] <- sequential[on2] * 1.3; sequential <- sequential * iso
n_mult <- on1 + on2 + (iso != 1)
ulp <- function(x) 2^(floor(log2(abs(x))) - 52)
d_ulp <- ifelse(defined == sequential, 0, abs(defined - sequential) / ulp(defined))
tab <- data.frame(active_multipliers = 0:3,
                  karyotypes = as.integer(table(factor(n_mult, levels = 0:3))),
                  differ = vapply(0:3, function(n) sum(d_ulp[n_mult == n] > 0), numeric(1)),
                  largest_difference_ulp = vapply(0:3, function(n) if (any(n_mult == n)) max(d_ulp[n_mult == n]) else NA_real_, numeric(1)))
print(tab, row.names = FALSE)
cat("identical to the definition when D is taken from the label: ", identical(defined, bg(pts) * D), "\n")
i <- which(d_ulp > 0 & n_mult == 2 & on1 & on2)[1L]
cat("one karyotype with both events active and no isolated event:", paste(pts[i, ], collapse = "."), "\n")
cat("  f =", sprintf("%a", f[i]), "(", sprintf("%.17g", f[i]), ")\n")
cat("  D = (1 * 1.3) * 1.3 =", sprintf("%a", D[i]), "(", sprintf("%.17g", D[i]), ")\n")
cat("  definition f * D            =", sprintf("%a", defined[i]), "\n")
cat("  other order (f * 1.3) * 1.3 =", sprintf("%a", sequential[i]), "\n")
# pure arithmetic example with exactly stated doubles
for (cand in c(0.375, 0.3, 0.45, 0.46, 0.47, 0.5)) {
  a <- cand * ((1 * 1.3) * 1.3); b <- (cand * 1.3) * 1.3
  cat(sprintf("  arithmetic: f = %s: f * ((1 * 1.3) * 1.3) = %a ; (f * 1.3) * 1.3 = %a ; equal %s\n", format(cand), a, b, a == b))
}
