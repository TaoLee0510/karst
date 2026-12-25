# p04: the worked numerical examples of DEFINITION.md section 12, computed with
# the prototype (grf_style 0, R arithmetic). Truth only.
#
#   Rscript landscape/proto/p04_examples.R > landscape/proto/out/p04_examples.txt   (cwd: the karst repository)
source("dev/karst_next_20261205_1433/landscape/proto/kn_proto_lib.R")
num <- function(x) formatC(x, digits = 15, format = "g")
lab <- function(K) apply(matrix(K, ncol = ncol(K)), 1L, paste, collapse = ".")
show <- function(d) print(d, row.names = FALSE, right = FALSE)

cat("===== Example E: seeds and hash =====\n")
keys <- c("ls|160001|0|J", "ls|160001|0|levels", "ls|160001|0|comp|1", "ls|160001|0|comp|2", "ls|160001|0|comp|3",
          "ls|160001|0|amp", "ls|160001|0|gate|1", "ls|160001|0|gate|2", "ls|160001|0|gate|3", "ls|160001|0|height",
          "drv|160001|order", "drv|160001|iso", "drv|160001|ctx|1", "drv|160001|ctx|2")
show(data.frame(key = keys, hashed_text = kn_key_text(keys),
                sha256_first8 = vapply(keys, function(k) substr(digest::digest(enc2utf8(kn_key_text(k)), algo = "sha256", serialize = FALSE), 1L, 8L), ""),
                seed = vapply(keys, kn_seed, integer(1))))
hx <- function(v) paste0(sprintf("%04x", v %/% 65536), sprintf("%04x", v %% 65536))
cat("one-at-a-time(\"a\") =", hx(kn_oaat(as.integer(charToRaw("a")))), " (published: ca2e9442)\n")
cat("one-at-a-time(\"The quick brown fox jumps over the lazy dog\") =",
    hx(kn_oaat(as.integer(charToRaw("The quick brown fox jumps over the lazy dog")))), " (published: 519e91f5)\n")
cat("thresholds floor(pi * 2^32): pi 0.001 ->", kn_iso_threshold(0.001), "; 0.005 ->", kn_iso_threshold(0.005),
    "; 0.02 ->", kn_iso_threshold(0.02), "\n")

cat("\n===== Example A: hand example, 3 chromosomes, 2 waves per field =====\n")
k0 <- c(2L, 2L, 2L)
C1 <- rbind(c(5, -3, 10), c(-8, 14, 0)); C2 <- rbind(c(12, 7, -4), c(-1, -9, 16))
G1 <- rbind(c(3, 18, -6), c(-10, 4, 9)); G2 <- rbind(c(15, -2, 11), c(0, 20, -7))
V <- rbind(c(7, 7, -10), c(-5, 13, 2))
mxA <- list(n_chr = 3L, k0 = k0,
            comp = list(list(fit = function(K) kn_grf(K, C1, 0.8)), list(fit = function(K) kn_grf(K, C2, 0.2))),
            amp = c(1.2, 0.8), gate = "softmax", gate_cen = list(G1, G2), lambda_g = 0.5, tau = 0.3,
            eta = 0.5, height_cen = V, lambda_v = 1.6, c = 1, lo = rep(1L, 3L), hi = rep(8L, 3L))
mxA$F0 <- vapply(mxA$comp, function(cp) cp$fit(matrix(k0, nrow = 1L)), numeric(1))
mxA$f_founder <- mxA$F0[1L]
mxA$v0 <- kn_unit(matrix(k0, nrow = 1L), V, 1.6)
KA <- rbind(c(2L, 2L, 2L), c(3L, 2L, 2L), c(2L, 1L, 2L), c(3L, 3L, 1L), c(4L, 2L, 5L), c(3L, 1L, 2L))
pA <- kn_mix_parts(mxA, KA)
zA <- cbind(kn_unit(KA, G1, 0.5), kn_unit(KA, G2, 0.5))
vA <- kn_unit(KA, V, 1.6)
dist <- function(K, cen) t(apply(K, 1L, function(k) sqrt(colSums((t(cen) - k)^2))))
cat("squared distances to the centroids of component 1 (rows of C1):\n"); print(dist(KA, C1)^2)
aw <- pA$W * matrix(mxA$amp, nrow(KA), 2L, byrow = TRUE)
show(data.frame(k = lab(KA), F1 = num(pA$Fk[, 1]), F2 = num(pA$Fk[, 2]), z1 = num(zA[, 1]), z2 = num(zA[, 2]),
                w1 = num(pA$W[, 1]), w2 = num(pA$W[, 2])))
show(data.frame(k = lab(KA), v = num(vA), H = num(pA$H), T = num(rowSums(aw * pA$Fk)),
                T0 = num(rowSums(aw * matrix(mxA$F0, nrow(KA), 2L, byrow = TRUE))), f = num(pA$f), dominant = pA$dom))
cat("F_j(k0) =", num(mxA$F0), "  f_founder =", num(mxA$f_founder), "  v(k0) =", num(mxA$v0), "\n")
# the same with the global gate and with equal heights
mxG <- mxA; mxG$gate <- "global"
mxE <- mxA; mxE$eta <- 0; mxE$amp <- c(1, 1)
show(data.frame(k = lab(KA), f_global_gate = num(kn_mix_parts(mxG, KA)$f), f_equal_heights = num(kn_mix_parts(mxE, KA)$f)))
# driver layer on the hand example: chromosome event on chromosome 2, loss, multiplier 2; context event on
# chromosome 1, gain, multiplier 1.3, active where the dominant component is that of the founder
drvA <- list(k0 = k0, chr = c(2L, 1L), dir = c(-1L, 1L), mult = c(2, 1.3), ctx = c(0L, 1L), ctx_source = "background",
             q0 = pA$dom[1L])
fD <- kn_driver_fit(kn_mix_fit(mxA), drvA, mxA)(KA)
show(data.frame(k = lab(KA), chromosome_event = as.integer(-1L * (KA[, 2] - 2L) >= 1L),
                context_event = as.integer((KA[, 1] - 2L) >= 1L & pA$dom == pA$dom[1L]), f_driver = num(fD)))
isoA <- 123456789L
hA <- vapply(seq_len(nrow(KA)), function(i) kn_oaat(kn_iso_bytes(isoA, KA[i, ], 1)), numeric(1))
hA2 <- vapply(seq_len(nrow(KA)), function(i) kn_oaat(kn_iso_bytes(isoA, KA[i, ], 2)), numeric(1))
cat("isolated hash, seed 123456789; bytes of k = 3.2.2 with salt 1:", kn_iso_bytes(isoA, KA[2, ], 1), "\n")
show(data.frame(k = lab(KA), hash_salt1 = format(hA, scientific = FALSE), hash_salt2 = format(hA2, scientific = FALSE),
                affected_pi_0.5 = as.integer(hA < kn_iso_threshold(0.5) & seq_len(nrow(KA)) > 1L),
                multiplier_m2 = kn_iso_multiplier(KA, isoA, 0.5, 2, k0)))

cat("\n===== Example B: base seed 160001, mixed GRF, J = 3, patch 4, gradual =====\n")
specB <- list(gate = "softmax", eta = KN$eta, amp_sd = KN$amp_sd, c = 1, J = 3L, patch = 4L, boundary = "gradual")
mxB <- kn_mix_new(specB, 160001L)
cat("attempt:", mxB$attempt, "  share of the founder's 44 neighbours with f <= 0:", mxB$founder_dead_share, "\n")
cat("wavelengths (components 1-3):", vapply(mxB$comp, function(cp) cp$level, ""), "\n")
cat("component seeds:", vapply(mxB$comp, function(cp) cp$seed, integer(1)), "\n")
cat("amplitudes:", num(mxB$amp), "\n")
cat("gate wavelength:", mxB$lambda_g, " tau:", mxB$tau, " eta:", mxB$eta, " height wavelength:", mxB$lambda_v, "\n")
for (j in 1:3) cat("component", j, "centroid row 1:", mxB$comp[[j]]$object$centroids[1L, ], "\n")
for (j in 1:3) cat("gate", j, "centroid row 1:", mxB$gate_cen[[j]][1L, ], "\n")
cat("height centroid row 1:", mxB$height_cen[1L, ], "\n")
cat("F_j(k0):", num(mxB$F0), "  f_founder:", num(mxB$f_founder), "  v(k0):", num(mxB$v0), "\n")
k0 <- rep(2L, 22L)
KB <- rbind(k0, k0, k0, k0, k0, k0, k0, k0, k0, k0)
KB[2L, 1L] <- 3L
KB[3L, 22L] <- 1L
KB[4L, 5L] <- 3L; KB[4L, 9L] <- 1L
KB[5L, ] <- as.integer(strsplit("3.2.2.1.2.2.4.2.2.2.2.3.2.2.2.2.1.2.2.2.2.2", ".", fixed = TRUE)[[1L]])
KB[6L, ] <- as.integer(strsplit("3.1.2.3.3.2.2.1.2.3.2.2.1.4.2.2.3.2.1.2.3.3", ".", fixed = TRUE)[[1L]])
KB[7L, ] <- as.integer(strsplit("2.2.3.2.2.2.2.2.2.2.2.2.1.2.2.2.2.2.2.2.2.1", ".", fixed = TRUE)[[1L]])
KB[8L, ] <- as.integer(strsplit("2.2.2.3.1.3.4.1.1.2.2.1.2.1.2.2.2.2.1.2.2.2", ".", fixed = TRUE)[[1L]])
KB[9L, ] <- as.integer(strsplit("2.2.2.2.2.2.2.3.2.2.2.2.2.1.2.2.2.2.2.2.2.2", ".", fixed = TRUE)[[1L]])
KB[10L, ] <- as.integer(strsplit("2.2.2.2.2.2.2.2.2.2.2.2.2.1.1.2.2.2.1.2.2.2", ".", fixed = TRUE)[[1L]])
KBn <- paste0("K", 1:10)
pB <- kn_mix_parts(mxB, KB)
show(data.frame(k = lab(KB), F1 = num(pB$Fk[, 1]), F2 = num(pB$Fk[, 2]), F3 = num(pB$Fk[, 3])))
show(data.frame(k = KBn, w1 = num(pB$W[, 1]), w2 = num(pB$W[, 2]), w3 = num(pB$W[, 3]),
                dominant = pB$dom, H = num(pB$H), f = num(pB$f)))
rugB <- kn_local_rug(kn_mix_fit(mxB), KB, mxB$lo, mxB$hi)
rate <- function(f) ifelse(f > 0, log1p(f * 0.1) / 0.1, NA_real_)
show(data.frame(k = KBn, local_ruggedness_f = num(rugB), true_rate_abm_karst = num(rate(pB$f)),
                true_rate_abm_alfak = num(ifelse(pB$f > 0, log1p(pB$f * 0.1 * (1 - 5e-5)) / 0.1, NA_real_))))
# (the column true_rate_abm_alfak above is the ABM-alfak formula applied to the style-0 fitness)
# ABM-alfak evaluates GRF components in its own style (grf_style 1):
# acc * (1 / (3.14159 * sqrt(n_waves))). Gate and height fields have no style, so
# the weights, the dominant component and H are the same in both styles.
comp1 <- lapply(mxB$comp, function(cp) {
  cen <- cp$object$centroids; lam <- cp$object$lambda
  list(fit = function(K) kn_sines(K, cen, lam) * (1 / (3.14159 * sqrt(nrow(cen)))))
})
mxB1 <- mxB; mxB1$comp <- comp1
mxB1$F0 <- vapply(comp1, function(cp) cp$fit(matrix(k0, nrow = 1L)), numeric(1)); mxB1$f_founder <- mxB1$F0[1L]
pB1 <- kn_mix_parts(mxB1, KB)
alfak_rate <- function(f) ifelse(f > 0, log1p(f * 0.1 * (1 - 5e-5)) / 0.1, NA_real_)
cat("GRF style 1 (ABM-alfak): F_j(k0) =", num(mxB1$F0), "  f_founder =", num(mxB1$f_founder), "\n")
show(data.frame(k = KBn, f_style1 = num(pB1$f), true_rate_abm_alfak_style1 = num(alfak_rate(pB1$f)),
                alfak_formula_on_style0_f = num(alfak_rate(pB$f)), ratio_f_style1_to_style0 = num(pB1$f / pB$f)))
cat("weights and H identical in both styles:", identical(pB1$W, pB$W) && identical(pB1$H, pB$H) && identical(pB1$dom, pB$dom), "\n")

cat("\n===== Example C: driver layer on Example B =====\n")
dd <- kn_driver_draw(160001L)
cat("chromosome order (first 6):", dd$order[1:6], "\n directions of chromosomes 1-22:", dd$dir, "\n")
ev <- kn_driver_event(160001L, k0, mxB$lo, mxB$hi)
cat("event: chromosome", ev$chr, "direction", ev$dir, "\n")
iso_seed <- kn_seed("drv|160001|iso")
bg <- kn_mix_fit(mxB)
for (m in c(1.3, 2)) {
  d_chr <- list(k0 = k0, chr = ev$chr, dir = ev$dir, mult = m, ctx = 0L)
  d_ctx <- list(k0 = k0, chr = ev$chr, dir = ev$dir, mult = m, ctx = 1L, ctx_source = "background", q0 = pB$dom[1L])
  d_iso <- list(k0 = k0, chr = integer(0), iso_seed = iso_seed, iso_pi = 0.005, iso_m = m)
  KC <- rbind(KB[c(1L, 5L, 7L, 9L, 10L), ], KB[c(1L, 5L, 7L, 9L, 10L), ]); KC[6:10, ev$chr] <- 2L + ev$dir
  KCn <- c("K1", "K5", "K7", "K9", "K10", paste(c("K1", "K5", "K7", "K9", "K10"), "+ favoured state"))
  pc <- kn_mix_parts(mxB, KC)
  cat("effect x", m, "\n")
  show(data.frame(k = KCn, favoured = as.integer(ev$dir * (KC[, ev$chr] - 2L) >= 1L), dominant = pc$dom,
                  background = num(pc$f), chromosome = num(kn_driver_fit(bg, d_chr)(KC)),
                  context = num(kn_driver_fit(bg, d_ctx, mxB)(KC)), isolated = num(kn_driver_fit(bg, d_iso)(KC))))
}
n1 <- rv_one_step(k0)
n2 <- unique(do.call(rbind, lapply(seq_len(nrow(n1)), function(i) rv_one_step(n1[i, ]))))
n2 <- n2[rowSums(n2 < 1L | n2 > 8L) == 0L, , drop = FALSE]
ball <- unique(rbind(n1, n2)); ball <- ball[rowSums(abs(ball - 2L)) > 0L, , drop = FALSE]
mult <- kn_iso_multiplier(ball, iso_seed, 0.005, 2, k0)
cat("isolated seed:", iso_seed, "; karyotypes within 2 steps of the founder (copy numbers 1-8):", nrow(ball),
    "; affected at pi = 0.005:", sum(mult != 1), "\n")
aff <- ball[mult != 1, , drop = FALSE]
show(data.frame(karyotype = lab(aff), steps = rowSums(abs(aff - 2L)),
                hash_salt1 = vapply(seq_len(nrow(aff)), function(i) format(kn_oaat(kn_iso_bytes(iso_seed, aff[i, ], 1)), scientific = FALSE), ""),
                multiplier = mult[mult != 1]))
# context event on a single GRF 0.8 background: its own two gate fields
gcen <- lapply(1:2, function(i) kn_free_centroids(kn_seed(paste("drv", 160001L, "ctx", i, sep = "|"))))
zc <- cbind(kn_unit(KB[1:6, ], gcen[[1L]], KN$gate_lambda["2", "4"]), kn_unit(KB[1:6, ], gcen[[2L]], KN$gate_lambda["2", "4"]))
cat("own context gate (single-component background), wavelength", KN$gate_lambda["2", "4"], ": row 1 of field 1:", gcen[[1L]][1L, ], "\n")
show(data.frame(k = c("K1", "K2", "K3", "K4", "K5", "K6"), z1 = num(zc[, 1]), z2 = num(zc[, 2]), q = max.col(zc, ties.method = "first")))

cat("\n===== Example F: matched-strength scale =====\n")
sigma_ref <- rv_family_targets(n = 200L, wavelength = 0.8, seed = 20261201L)$one_step_sd
sds <- vapply(160001:160200, function(S) kn_founder_sd(kn_mix_fit(kn_mix_new(specB, S)), k0), numeric(1))
cat("sigma_ref =", num(sigma_ref), "; median founder one-step sd over base seeds 160001-160200 =", num(stats::median(sds)),
    "; c =", num(sigma_ref / stats::median(sds)), "\n")
cat("as hexadecimal (exact): sigma_ref =", sprintf("%a", sigma_ref), "; median =", sprintf("%a", stats::median(sds)),
    "; c =", sprintf("%a", sigma_ref / stats::median(sds)), "\n")
cat("first three founder sds:", num(sds[1:3]), "\n")

if (requireNamespace("Rcpp", quietly = TRUE)) {
  cat("\n===== Example D: same-family mixture, D weak and D strong (0.8 definition), base seed 160001 =====\n")
  kn_load_eval()
  fam_dir <- file.path(kn_repo(), "benchmark", "benchmark_rc", "Code", "expansion", "families")
  params <- list(K = rv_read_family_params(file.path(fam_dir, "params", "nk.tsv")),
                 S = rv_read_family_params(file.path(fam_dir, "params", "subunit.tsv")))
  targets_4w <- do.call(rbind, lapply(c(0.2, 0.4, 0.8, 1.6), function(w) rv_family_targets(n = 200L, wavelength = w, seed = 20261201L)))
  cat("targets 0.8: founder_fitness", num(targets_4w$founder_fitness[3]), "one_step_sd", num(targets_4w$one_step_sd[3]),
      "one_step_abs", num(targets_4w$one_step_abs[3]), "\n")
  specD <- list(components = c("D:weak@0.8", "D:strong@0.8"), gate = "softmax", patch = 4L, boundary = "gradual",
                eta = KN$eta, amp_sd = KN$amp_sd, c = 1)
  mxD <- kn_mix_new(specD, 160001L, targets_4w = targets_4w, params = params)
  cat("attempt:", mxD$attempt, " component seeds:", vapply(mxD$comp, function(cp) cp$seed, integer(1)), "\n")
  for (j in 1:2) cat("component", j, ": lethal monosomies (min_cn 2) on chromosomes", which(mxD$comp[[j]]$min_cn == 2L),
                     "; favoured (bonus) chromosomes", which(mxD$comp[[j]]$object$bonus != 0), "; scale", num(mxD$comp[[j]]$object$scale), "\n")
  cat("mixture: min_cn 2 on chromosomes", which(mxD$lo == 2L), "; amplitudes", num(mxD$amp), "; gate wavelength", mxD$lambda_g, "\n")
  cat("F_j(k0):", num(mxD$F0), " f_founder:", num(mxD$f_founder), "\n")
  KD <- KB[1:5, ]
  pD <- kn_mix_parts(mxD, KD)
  viable <- apply(KD, 1L, function(k) all(k >= mxD$lo & k <= mxD$hi))
  show(data.frame(k = c("K1", "K2", "K3", "K4", "K5"), F1 = num(pD$Fk[, 1]), F2 = num(pD$Fk[, 2]), w1 = num(pD$W[, 1]),
                  H = num(pD$H), f = num(pD$f), viable = viable))
  cat("\n===== Example G: cross-family mixture, G 0.4 and K k4, base seed 160002 =====\n")
  specX <- list(components = c("G:0.4", "K:k4"), gate = "softmax", patch = 4L, boundary = "sharp", eta = KN$eta, amp_sd = KN$amp_sd, c = 1)
  mxX <- kn_mix_new(specX, 160002L, targets_4w = targets_4w, params = params)
  pX <- kn_mix_parts(mxX, KB[1:5, ])
  cat("attempt:", mxX$attempt, " F_j(k0):", num(mxX$F0), " amplitudes:", num(mxX$amp), " bounds:", range(mxX$lo), range(mxX$hi), "\n")
  show(data.frame(k = c("K1", "K2", "K3", "K4", "K5"), F1 = num(pX$Fk[, 1]), F2 = num(pX$Fk[, 2]), w1 = num(pX$W[, 1]),
                  H = num(pX$H), f = num(pX$f)))
}
cat("\nexamples done\n")
