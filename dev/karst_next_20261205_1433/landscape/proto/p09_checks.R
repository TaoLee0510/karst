# p09: checks of the definition's exact properties on the prototype (R double
# arithmetic, GRF style 0). Truth only.
#   Rscript landscape/proto/p09_checks.R > landscape/proto/out/p09_checks.txt   (cwd: the karst repository)
source("dev/karst_next_20261205_1433/landscape/proto/kn_proto_lib.R")
k0 <- rep(2L, 22L)
res <- list()
ok <- function(name, pass, detail = "") { res[[length(res) + 1L]] <<- data.frame(check = name, pass = isTRUE(pass), detail = detail) }
main <- list(gate = "softmax", eta = KN$eta, amp_sd = KN$amp_sd, c = 1, J = 3L, patch = 4L, boundary = "gradual")
kn_set_seed("proto|p09|points")
pts <- kn_omega(5000L, 16L, k0, rep(1L, 22L), rep(8L, 22L))

# P1: the founder's fitness is f_founder exactly, for 20 landscapes of 4 specifications
p1 <- TRUE
for (S in 160001:160020) for (spec in list(main, utils::modifyList(main, list(boundary = "sharp", J = 4L)),
                                           utils::modifyList(main, list(gate = "global")), utils::modifyList(main, list(c = 0.6433)))) {
  mx <- kn_mix_new(spec, S)
  p1 <- p1 && identical(kn_mix_fit(mx)(matrix(k0, nrow = 1L)), mx$f_founder) && identical(mx$f_founder, mx$F0[1L])
}
ok("P1 founder fitness equals f_founder = F_1(k0) bit for bit (80 landscapes)", p1)

# P2: the identity mixture returns the component bit for bit, at 5,000 karyotypes, 4 wavelengths x 5 seeds
p2 <- TRUE; n_low <- 0L
for (w in KN$grf_levels) for (S in 160001:160005) {
  m1 <- kn_mix_draw(list(components = paste0("G:", w), gate = "softmax", eta = 0, amp_sd = 0, c = 1), S)
  a <- kn_mix_fit(m1)(pts); b <- m1$comp[[1L]]$fit(pts)
  p2 <- p2 && identical(a, b)
  n_low <- n_low + sum(b < m1$F0 / 2)
  # the plan's algebraic form is not exact there:
  if (w == 0.2 && S == 160001L) alt_diff <- sum((m1$f_founder + (b - m1$F0)) != b)
}
ok("P2 identity mixture equals its component bit for bit (20 landscapes x 5,000 karyotypes)", p2,
   sprintf("%d of 100,000 values have F < F(k0)/2; the form f_founder + (F - F(k0)) differs in %d of 5,000 for the first landscape", n_low, alt_diff))

# P3, P4: weights
mx <- kn_mix_new(main, 160001L)
W <- kn_weights(mx, pts); attr(W, "dom") <- NULL
ok("P4 weights positive and summing to 1 (gradual)", all(W > 0) && max(abs(rowSums(W) - 1)) < 1e-12,
   sprintf("smallest weight %.3g; largest |sum - 1| %.3g", min(W), max(abs(rowSums(W) - 1))))
mxs <- kn_mix_new(utils::modifyList(main, list(boundary = "sharp")), 160001L)
Ws <- kn_weights(mxs, pts); attr(Ws, "dom") <- NULL
ok("P4 weights positive and summing to 1 (sharp)", all(Ws > 0) && max(abs(rowSums(Ws) - 1)) < 1e-12,
   sprintf("smallest weight %.3g; largest |sum - 1| %.3g", min(Ws), max(abs(rowSums(Ws) - 1))))
mxg <- kn_mix_new(utils::modifyList(main, list(gate = "global")), 160001L)
ok("P3 global gate: every weight is 1/J", all(kn_weights(mxg, pts) == 1 / 3))

# The evaluation order agrees with the plan's formula
p <- kn_mix_parts(mx, pts)
alg <- mx$f_founder + mx$c * p$H * rowSums(p$W * matrix(mx$amp, nrow(pts), 3L, byrow = TRUE) * (p$Fk - matrix(mx$F0, nrow(pts), 3L, byrow = TRUE)))
ok("evaluation order equals the formula of PLAN.md 7.1 to 1e-12", max(abs(alg - p$f)) < 1e-12, sprintf("largest difference %.3g", max(abs(alg - p$f))))

# A softmax gate with identical components equals that component (weights sum to 1), to rounding
x <- rv_landscape_grf(kn_seed("ls|160001|0|comp|1"), 0.8)
mxi <- kn_mix_draw(list(components = c("G:0.8", "G:0.8"), gate = "softmax", patch = 4L, boundary = "gradual", eta = 0, amp_sd = 0, c = 1), 160001L)
mxi$comp[[2L]] <- mxi$comp[[1L]]; mxi$F0[2L] <- mxi$F0[1L]
d <- max(abs(kn_mix_fit(mxi)(pts) - mxi$comp[[1L]]$fit(pts)))
ok("two identical components under a softmax gate give that component (to 1e-12)", d < 1e-12, sprintf("largest difference %.3g", d))

# Driver layer
bg <- kn_mix_fit(mx)
ev <- kn_driver_event(160001L, k0, mx$lo, mx$hi)
d1 <- list(k0 = k0, chr = ev$chr, dir = ev$dir, mult = 1, ctx = 0L)
ok("K4 multiplier 1 changes nothing", identical(kn_driver_fit(bg, d1)(pts), bg(pts)))
d2 <- list(k0 = k0, chr = ev$chr, dir = ev$dir, mult = 2, ctx = 0L)
fav <- ev$dir * (pts[, ev$chr] - 2L) >= 1L
fd <- kn_driver_fit(bg, d2)(pts); fb <- bg(pts)
ok("K4 a favoured karyotype has exactly f x m; others are unchanged", identical(fd[fav], fb[fav] * 2) && identical(fd[!fav], fb[!fav]),
   sprintf("%d favoured of %d", sum(fav), length(fav)))
dc <- list(k0 = k0, chr = ev$chr, dir = ev$dir, mult = 2, ctx = 1L, ctx_source = "background", q0 = kn_mix_parts(mx, matrix(k0, nrow = 1L))$dom)
fc <- kn_driver_fit(bg, dc, mx)(pts)
inside <- p$dom == dc$q0
ok("K4 a context event is inactive outside its context and active inside", identical(fc[fav & !inside], fb[fav & !inside]) && identical(fc[fav & inside], fb[fav & inside] * 2),
   sprintf("favoured: %d inside, %d outside", sum(fav & inside), sum(fav & !inside)))
ok("driver layer keeps the sign of f", all((fd <= 0) == (fb <= 0)))
iso <- kn_iso_multiplier(rbind(k0, pts[1:2000, ]), kn_seed("drv|160001|iso"), 0.005, 2, k0)
ok("isolated events: the founder is never affected; multipliers are 1, m or 1/m", iso[1L] == 1 && all(iso %in% c(1, 2, 0.5)),
   sprintf("affected share %.4f of %d distinct karyotypes", mean(iso[-1L][!duplicated(pts[1:2000, ])] != 1), sum(!duplicated(pts[1:2000, ]))))

# Hash
hx <- function(v) paste0(sprintf("%04x", v %/% 65536), sprintf("%04x", v %% 65536))
ok("one-at-a-time hash reproduces the published values", hx(kn_oaat(as.integer(charToRaw("a")))) == "ca2e9442" &&
     hx(kn_oaat(as.integer(charToRaw("The quick brown fox jumps over the lazy dog")))) == "519e91f5")

# Seeds: reproducible, and the shared-prefix property of section 10
m2 <- kn_mix_draw(utils::modifyList(main, list(J = 2L)), 160001L); m3 <- kn_mix_draw(main, 160001L)
ok("same base seed: J = 2 uses the first two wavelengths, amplitudes and gate centroids of J = 3",
   identical(m2$comp_specs, m3$comp_specs[1:2]) && identical(m2$amp, m3$amp[1:2]) && identical(m2$gate_cen, m3$gate_cen[1:2]))
ok("a repeated draw is identical", identical(kn_mix_fit(kn_mix_new(main, 160007L))(pts), kn_mix_fit(kn_mix_new(main, 160007L))(pts)))

out <- do.call(rbind, res)
print(out, row.names = FALSE, right = FALSE)
cat(sprintf("\n%d of %d checks pass\n", sum(out$pass), nrow(out)))
