# Reproduce the worked examples of landscape/DEFINITION.md section 12 with the
# independent reference kn_ref.R (package C3, phase 1). Expected values are
# read from the tables of section 12 itself (and, for numbers given in the
# text, typed in below with the section they come from). Tolerance 1e-12
# absolute unless stated.
#
#   Rscript landscape/ref/examples_check.R      (from the study folder or anywhere)
#
# Writes landscape/ref/out/examples_check.txt.
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
ref_dir <- dirname(normalizePath(script))
study <- normalizePath(file.path(ref_dir, "..", ".."))
karst <- normalizePath(file.path(study, "..", ".."))
source(file.path(ref_dir, "kn_ref.R"))
kn_ref_setup(karst)
out_dir <- file.path(ref_dir, "out")
dir.create(out_dir, showWarnings = FALSE)

# --- Section 12 tables -----------------------------------------------------------
def <- readLines(file.path(study, "landscape", "DEFINITION.md"), encoding = "UTF-8", warn = FALSE)
s12 <- def[(grep("^## 12\\.", def) + 1L):(grep("^## 13\\.", def) - 1L)]
heads <- grep("^### Example ", s12)
sections <- lapply(seq_along(heads), function(i) {
  end <- if (i < length(heads)) heads[i + 1L] - 1L else length(s12)
  s12[heads[i]:end]
})
names(sections) <- sub("^### Example ([A-G]).*$", "\\1", s12[heads])
clean <- function(x) {
  x <- gsub("−", "-", x)
  x <- gsub("`", "", x)
  trimws(x)
}
parse_tables <- function(lines) {
  is_row <- startsWith(lines, "|")
  runs <- rle(is_row)
  ends <- cumsum(runs$lengths); starts <- ends - runs$lengths + 1L
  out <- list()
  for (i in which(runs$values)) {
    tl <- lines[starts[i]:ends[i]]
    tl <- gsub("\\\\\\|", "\u0001", tl)
    cells <- lapply(tl, function(l) {
      l <- sub("^\\|", "", sub("\\|\\s*$", "", l))
      clean(gsub("\u0001", "|", strsplit(l, "|", fixed = TRUE)[[1L]]))
    })
    hdr <- cells[[1L]]
    body <- cells[-(1:2)]
    df <- as.data.frame(do.call(rbind, body), stringsAsFactors = FALSE)
    names(df) <- hdr
    out[[length(out) + 1L]] <- df
  }
  out
}
tabs <- lapply(sections, parse_tables)
num <- function(x) as.numeric(clean(x))

# --- Comparison log ------------------------------------------------------------------
res <- data.frame(example = character(0), item = character(0), n = integer(0), max_abs_diff = numeric(0),
                  tol = numeric(0), pass = logical(0), stringsAsFactors = FALSE)
detail <- character(0)
chk <- function(ex, item, got, expected, tol = 1e-12) {
  got <- as.numeric(got); expected <- as.numeric(expected)
  stopifnot(length(got) == length(expected))
  both_na <- is.na(got) & is.na(expected)
  d <- abs(got - expected); d[both_na] <- 0
  mx <- if (length(d)) max(d) else 0
  pass <- !anyNA(d) && mx <= tol
  res[nrow(res) + 1L, ] <<- list(ex, item, length(got), mx, tol, pass)
  if (!pass) detail <<- c(detail, sprintf("FAIL %s %s: got %s expected %s", ex, item,
                                            paste(sprintf("%.17g", got), collapse = " "),
                                            paste(sprintf("%.17g", expected), collapse = " ")))
  invisible(pass)
}
chk_same <- function(ex, item, got, expected) {
  pass <- identical(as.character(got), as.character(expected))
  res[nrow(res) + 1L, ] <<- list(ex, item, length(expected), if (pass) 0 else NA_real_, 0, pass)
  if (!pass) detail <<- c(detail, sprintf("FAIL %s %s: got [%s] expected [%s]", ex, item,
                                            paste(got, collapse = " "), paste(expected, collapse = " ")))
  invisible(pass)
}
lab3 <- function(K) apply(K, 1L, paste, collapse = ".")
yesno <- function(x) ifelse(startsWith(x, "yes"), TRUE, FALSE)

# =============================== Example E =========================================
tE <- tabs$E[[1L]]
keys <- tE$Key
chk_same("E", "sha256 first 8 hex", vapply(keys, kn_ref_sha_first8, ""), tE[[2L]])
chk("E", "seeds", vapply(keys, kn_ref_seed, 1L), num(tE$Seed), 0)
chk_same("E", "OAT('a')", kn_ref_oat_string("a"), "ca2e9442")
chk_same("E", "OAT(quick brown fox)", kn_ref_oat_string("The quick brown fox jumps over the lazy dog"), "519e91f5")
chk("E", "iso thresholds pi 0.001 / 0.005 / 0.02 (section 6)", kn_ref_iso_threshold(c(0.001, 0.005, 0.02)),
    c(4294967, 21474836, 85899345), 0)
# gate wavelength table against its formula (section 2)
gl <- sapply(c(2, 4, 8), function(L) round(sqrt(L / (44 * (-log(kn_ref_const$rho_star)))), 2))
chk("E", "gate wavelength table = round(sqrt(L / (44 (-ln rho*))), 2)", gl, kn_ref_const$gate_lambda, 0)

# Version 2, section 13b point 7: f_D = f * D, D = ((1 * M_1) * M_2) * M_iso (exact check values)
bgN <- rv_landscape_empty("N", 22L); bgN$f0 <- 0.45
d7 <- kn_ref_driver(bgN, events = data.frame(chr = c(1L, 2L), dir = c(1L, 1L), mult = c(1.3, 1.3), ctx = c(0L, 0L)))
p7 <- kn_ref_drv_parts(d7, matrix(c(3L, 3L, rep(2L, 20)), nrow = 1L))
chk_same("E", "v2 13b.7: D and f x D as hexadecimal (exact)", sprintf("%a", c(p7$multiplier, p7$f_D)),
         c("0x1.b0a3d70a3d70bp+0", "0x1.85604189374bdp-1"))

# =============================== Example A =========================================
k0A <- c(2L, 2L, 2L)
gA <- function(R, lam) { x <- rv_landscape_empty("G", 3L); x$centroids <- R; x$lambda <- lam; x }
c1 <- gA(rbind(c(5, -3, 10), c(-8, 14, 0)), 0.8)
c2 <- gA(rbind(c(12, 7, -4), c(-1, -9, 16)), 0.2)
g1 <- rbind(c(3, 18, -6), c(-10, 4, 9)); g2 <- rbind(c(15, -2, 11), c(0, 20, -7))
hA <- rbind(c(7, 7, -10), c(-5, 13, 2))
mixA <- kn_ref_mixture(list(c1, c2), amp = c(1.2, 0.8), gate = "softmax", gate_centroids = list(g1, g2),
                       gate_lambda = 0.5, tau = 0.3, eta = 0.5, height_centroids = hA, height_lambda = 1.6,
                       c = 1, founder = k0A)
A1 <- tabs$A[[2L]]; A2 <- tabs$A[[3L]]; A3 <- tabs$A[[4L]]; A4 <- tabs$A[[5L]]; A5 <- tabs$A[[6L]]
KA <- rv_parse_karyotypes(A1$k)
pA <- kn_ref_mix_parts(mixA, KA)
chk("A", "squared distances k0 to component 1 centroids", colSums((t(c1$centroids) - k0A)^2), c(98, 248), 0)
chk("A", "F_1(k0), F_2(k0)", pA$F0, c(0.123969790577554, 0.295047354836909))
chk("A", "f_founder", pA$f_founder, 0.123969790577554)
chk("A", "v(k0)", pA$v0, 1.61583115554325)
chk("A", "F_1", pA$F[, 1], num(A1$F_1)); chk("A", "F_2", pA$F[, 2], num(A1$F_2))
chk("A", "z_1", pA$Z[, 1], num(A1$z_1)); chk("A", "z_2", pA$Z[, 2], num(A1$z_2))
chk("A", "w_1", pA$W[, 1], num(A1$w_1))
chk("A", "v", pA$v, num(A2$v)); chk("A", "H", pA$H, num(A2$H))
chk("A", "T", pA$T, num(A2$T)); chk("A", "T0", pA$T0, num(A2$T0))
chk("A", "f", pA$f, num(A2$f)); chk("A", "dom", pA$dom, num(A2$dom), 0)
KA3 <- rv_parse_karyotypes(A3$k)
mixA_glob <- mixA; mixA_glob$gate <- "global"
chk("A", "f, gate global", kn_ref_mix_parts(mixA_glob, KA3)$f, num(A3[[2L]]))
mixA_eq <- mixA; mixA_eq$eta <- 0; mixA_eq$amp <- c(1, 1)
chk("A", "f, eta = 0 and a = (1, 1)", kn_ref_mix_parts(mixA_eq, KA3)$f, num(A3[[3L]]))
drvA <- kn_ref_driver(mixA, events = data.frame(chr = c(2L, 1L), dir = c(-1L, 1L), mult = c(2, 1.3), ctx = c(0L, 1L)),
                      ctx_source = 1L)
chk("A", "q(k0) of the context event", drvA$q0, 2, 0)
KA4 <- rv_parse_karyotypes(A4$k)
dA <- kn_ref_drv_parts(drvA, KA4)
chk("A", "event 1 active", dA$active[, 1], yesno(A4[[2L]]), 0)
chk("A", "event 2 active", dA$active[, 2], yesno(A4[[3L]]), 0)
chk("A", "f_D", dA$f_D, num(A4$f_D))
chk("A", "B(1, 3.2.2) bytes", kn_ref_hash_bytes(1, 123456789, c(3L, 2L, 2L)), c(1, 21, 205, 91, 7, 3, 2, 2, 0, 0, 0, 0), 0)
KA5 <- rv_parse_karyotypes(A5$k)
isoA <- kn_ref_driver(mixA, iso_threshold = 2147483648, iso_seed = 123456789, iso_mult = 2)
dAi <- kn_ref_drv_parts(isoA, KA5)
chk("A", "h(B(1, k))", dAi$h1, num(A5[[2L]]), 0)
chk("A", "h(B(2, k))", dAi$h2, num(A5[[3L]]), 0)
chk("A", "isolated multiplier (pi 0.5, m 2)", dAi$multiplier, num(sub(" .*$", "", A5$Multiplier)), 0)

# =============================== Example B =========================================
specB <- kn_ref_spec_mg(J = 3L, levels = "discrete", gate = "softmax", patch = 4, tau = 0.3, amp = TRUE, eta = 0.5, c = 1)
mixB <- kn_ref_build_mixture(160001L, specB)
B1 <- tabs$B[[1L]]; B2 <- tabs$B[[2L]]; B3 <- tabs$B[[3L]]
row <- function(tb, name) unlist(tb[tb$Quantity == name, -1L])
chk("B", "attempt", mixB$attempt, 0, 0); chk("B", "founder share f <= 0", mixB$founder_share, 0, 0)
chk("B", "gate wavelength (J = 3, patch 4)", mixB$gate_lambda, 0.55, 0)
chk("B", "wavelengths", mixB$levels_drawn, num(row(B1, "Wavelength")), 0)
chk("B", "constructor seeds", mixB$component_seeds, num(row(B1, "Constructor seed")), 0)
chk("B", "amplitudes", mixB$amp, num(row(B1, "Amplitude")))
k0 <- rep(2L, 22L)
pB0 <- kn_ref_mix_parts(mixB, matrix(k0, nrow = 1L))
chk("B", "F_j(k0)", pB0$F0, num(row(B1, "F_j(k0)")))
first6 <- function(R) paste(R[1L, 1:6], collapse = " ")
chk_same("B", "first centroid chr 1-6", vapply(mixB$components, function(x) first6(x$centroids), ""),
         row(B1, "First centroid, chromosomes 1–6"))
chk("B", "gate seeds", vapply(1:3, function(j) kn_ref_seed(paste("ls", 160001, 0, "gate", j, sep = "|")), 1L),
    num(row(B1, "Gate seed")), 0)
chk_same("B", "first gate centroid chr 1-6", vapply(mixB$gate_centroids, first6, ""),
         row(B1, "First gate centroid, chromosomes 1–6"))
chk("B", "height seed", kn_ref_seed("ls|160001|0|height"), 486908192, 0)
chk_same("B", "first height centroid chr 1-6", first6(mixB$height_centroids), "18 1 -1 -4 7 0")
chk("B", "v(k0)", pB0$v0, -0.0660907668099068)
chk("B", "f_founder", pB0$f_founder, 0.469824479337434)
mk <- function(changes) { k <- k0; for (ch in changes) k[ch[1]] <- k[ch[1]] + ch[2]; k }
KB <- rbind(K1 = k0, K2 = mk(list(c(1, 1))), K3 = mk(list(c(22, -1))), K4 = mk(list(c(5, 1), c(9, -1))),
            K5 = as.integer(strsplit("3.2.2.1.2.2.4.2.2.2.2.3.2.2.2.2.1.2.2.2.2.2", ".", fixed = TRUE)[[1]]),
            K6 = as.integer(strsplit("3.1.2.3.3.2.2.1.2.3.2.2.1.4.2.2.3.2.1.2.3.3", ".", fixed = TRUE)[[1]]),
            K7 = as.integer(strsplit("2.2.3.2.2.2.2.2.2.2.2.2.1.2.2.2.2.2.2.2.2.1", ".", fixed = TRUE)[[1]]),
            K8 = as.integer(strsplit("2.2.2.3.1.3.4.1.1.2.2.1.2.1.2.2.2.2.1.2.2.2", ".", fixed = TRUE)[[1]]),
            K9 = as.integer(strsplit("2.2.2.2.2.2.2.3.2.2.2.2.2.1.2.2.2.2.2.2.2.2", ".", fixed = TRUE)[[1]]),
            K10 = as.integer(strsplit("2.2.2.2.2.2.2.2.2.2.2.2.2.1.1.2.2.2.1.2.2.2", ".", fixed = TRUE)[[1]]))
storage.mode(KB) <- "integer"
stopifnot(identical(B2$k, rownames(KB)), identical(B3$k, rownames(KB)))
chk("B", "distances K7, K8 from the founder (3, 10 steps)", rowSums(abs(sweep(KB[c("K7", "K8"), ], 2, k0))), c(3, 10), 0)
pB <- kn_ref_mix_parts(mixB, KB)
for (j in 1:3) chk("B", paste0("F_", j), pB$F[, j], num(B2[[paste0("F_", j)]]))
for (j in 1:3) chk("B", paste0("w_", j), pB$W[, j], num(B3[[paste0("w_", j)]]))
chk("B", "dom", pB$dom, num(B3$dom), 0)
chk("B", "H", pB$H, num(B3$H)); chk("B", "f", pB$f, num(B3$f))
labB <- kn_ref_labels(mixB, KB, generator = "karst")
chk("B", "rug_f (copy numbers 1-8)", labB$rug_f, num(B3$rug_f))
rB_k <- kn_ref_true_rate(pB$f, "karst", 5e-5); rB_a <- kn_ref_true_rate(pB$f, "alfak", 5e-5)
chk("B", "true rate K1 ABM-Karst", rB_k[1], 0.459121675967274)
chk("B", "true rate K1 ABM-alfak (6 digits given)", rB_a[1], 0.459099, 5e-7)
chk("B", "true rate K8 ABM-Karst", rB_k[8], 0.0992342913734466)
chk("B", "true rate K10 missing", is.na(rB_k[10]) && is.na(rB_a[10]), 1, 0)
# Version 2: the ABM-alfak truth from the style-1 fitness (fourth table of Example B)
if (length(tabs$B) >= 4L) {
  B4 <- tabs$B[[4L]]
  pB1 <- kn_ref_mix_parts(mixB, KB[B4$k, ], grf_style = 1L)
  chk("B", "v2: F_j(k0) in GRF style 1", pB1$F0, c(0.46982487618153, 0.411938421495943, 0.46349088001684))
  chk("B", "v2: f_founder in GRF style 1", pB1$f_founder, 0.46982487618153)
  chk("B", "v2: f, GRF style 1", pB1$f, num(B4[[2L]]))
  labB1 <- kn_ref_labels(mixB, KB[B4$k, ], generator = "alfak")
  chk("B", "v2: true rate ABM-alfak (style 1)", labB1$rate, num(sub("^missing$", "NA", B4[[3L]])))
  chk("B", "v2: ABM-alfak formula on the style-0 f", kn_ref_true_rate(pB$f[match(B4$k, rownames(KB))], "alfak"),
      num(sub("^missing$", "NA", B4[[4L]])))
  chk("B", "v2: style-1 f = style-0 f * pi / 3.14159", pB1$f[1:2] / pB$f[match(B4$k[1:2], rownames(KB))],
      rep(1.00000084466458, 2), 1e-13)
}

# =============================== Example C =========================================
C1 <- tabs$C[[1L]]; C2 <- tabs$C[[2L]]
drvB13 <- kn_ref_build_driver(mixB, 160001L, "chromosome", 1.3)
chk("C", "order, first 6", drvB13$order[1:6], c(16, 20, 17, 2, 7, 21), 0)
chk("C", "directions of chromosomes 1-22", drvB13$dir_draw,
    c(1, 1, 1, -1, -1, -1, -1, -1, 1, 1, 1, 1, 1, 1, -1, 1, -1, 1, -1, 1, -1, -1), 0)
chk("C", "event chromosome, direction", c(drvB13$events$chr, drvB13$events$dir), c(16, 1), 0)
drv <- list(chr13 = drvB13, ctx13 = kn_ref_build_driver(mixB, 160001L, "context", 1.3),
            chr2 = kn_ref_build_driver(mixB, 160001L, "chromosome", 2),
            ctx2 = kn_ref_build_driver(mixB, 160001L, "context", 2))
chk("C", "context source = background gate; q(k0)", c(drv$ctx13$ctx_source, drv$ctx13$q0), c(1, 2), 0)
base <- KB[c("K1", "K5", "K7", "K9", "K10"), ]
plus <- base; plus[, 16] <- 3L
rownames(plus) <- paste0(rownames(base), "+")
stopifnot(identical(C1$k, rownames(plus)))
pP <- kn_ref_mix_parts(mixB, plus)
chk("C", "dom (K+)", pP$dom, num(C1$dom), 0)
chk("C", "background f (K+)", pP$f, num(C1[["Background f"]]))
cols <- c(chr13 = "Chromosome ×1.3", ctx13 = "Context ×1.3", chr2 = "Chromosome ×2", ctx2 = "Context ×2")
for (nm in names(cols)) chk("C", paste(cols[[nm]], "(K+)"), kn_ref_drv_parts(drv[[nm]], plus)$f_D, num(C1[[cols[[nm]]]]))
for (nm in names(cols)) chk("C", paste(cols[[nm]], "(K themselves: background f)"),
                            kn_ref_drv_parts(drv[[nm]], base)$f_D, kn_ref_mix_parts(mixB, base)$f, 0)
iso <- kn_ref_build_driver(mixB, 160001L, "isolated", 2)
chk("C", "isolated seed s", iso$iso_seed, 86145781, 0)
chk("C", "isolated threshold T (pi 0.005)", iso$iso_threshold, 21474836, 0)
two <- list()
for (a in 1:22) for (d in c(1L, -1L)) { k <- k0; k[a] <- k[a] + d; two[[length(two) + 1L]] <- k
  k2 <- k0; k2[a] <- k2[a] + 2L * d; two[[length(two) + 1L]] <- k2 }
for (a in 1:21) for (b in (a + 1):22) for (da in c(1L, -1L)) for (db in c(1L, -1L)) {
  k <- k0; k[a] <- k[a] + da; k[b] <- k[b] + db; two[[length(two) + 1L]] <- k }
two <- do.call(rbind, two)
two <- two[rowSums(two < 1L | two > 8L) == 0, , drop = FALSE]
chk("C", "karyotypes within two steps (copy numbers 1-8)", nrow(two), 990, 0)
dI <- kn_ref_drv_parts(iso, two)
aff <- which(dI$iso != 0)
chk("C", "affected count", length(aff), 3, 0)
desc <- function(k) {
  dch <- which(k != 2L)
  paste(ifelse(k[dch] > 2L, "gain", "loss"), dch, collapse = ",")
}
exp_aff <- data.frame(d = c("loss 4", "loss 7,loss 10", "loss 13,loss 21"), steps = c(1, 2, 2),
                      h = num(C2[[3L]]), m = num(C2[[4L]]))
got_aff <- data.frame(d = apply(two[aff, , drop = FALSE], 1L, desc), steps = rowSums(abs(sweep(two[aff, , drop = FALSE], 2, k0))),
                      h = dI$h1[aff], m = dI$multiplier[aff])
got_aff <- got_aff[match(exp_aff$d, got_aff$d), ]
chk_same("C", "affected karyotypes", got_aff$d, exp_aff$d)
chk("C", "affected steps", got_aff$steps, num(C2$Steps), 0)
chk("C", "affected h(B(1, k))", got_aff$h, exp_aff$h, 0)
chk("C", "affected multiplier", got_aff$m, exp_aff$m, 0)
chk("C", "K+ not affected", sum(kn_ref_drv_parts(iso, plus)$iso != 0), 0, 0)
# own context gate: a background without a softmax gate (here plain GRF 0.8)
bgG <- mixB$components[[2L]]
ctxG <- kn_ref_build_driver(bgG, 160001L, "context", 1.3)
chk("C", "own context gate seeds", vapply(1:2, function(i) kn_ref_seed(paste("drv", 160001, "ctx", i, sep = "|")), 1L),
    c(153609802, 1591450355), 0)
chk("C", "own context gate: source 2, wavelength 0.51", c(ctxG$ctx_source, ctxG$ctx_lambda), c(2, 0.51), 0)
chk_same("C", "own context gate field 1, first centroid starts", first6(ctxG$ctx_centroids[[1L]]), "15 13 6 18 10 -6")
zc <- kn_ref_context(ctxG, KB[c("K1", "K5"), ])
chk("C", "z^c_1, z^c_2 at K1", zc$z[1, ], c(-0.90930970932208, 1.31880968343873))
chk("C", "z^c_1, z^c_2 at K5", zc$z[2, ], c(-0.381363282704457, 0.0016053644203039))
chk("C", "q at K1, K5; q(k0)", c(zc$q, ctxG$q0), c(2, 2, 2), 0)

# =============================== Example D =========================================
specD <- kn_ref_spec_mf(c("D:weak@0.8", "D:strong@0.8"), gate = "softmax", patch = 4, tau = 0.3, amp = TRUE, eta = 0.5, c = 1)
mixD <- kn_ref_build_mixture(160001L, specD)
D1 <- tabs$D[[1L]]
chk("D", "attempt", mixD$attempt, 0, 0)
chk("D", "component seeds = Example B's", mixD$component_seeds, mixB$component_seeds[1:2], 0)
chk("D", "amplitudes = Example B's first two", mixD$amp, mixB$amp[1:2], 0)
chk("D", "gate wavelength (J = 2, patch 4)", mixD$gate_lambda, 0.51, 0)
chk("D", "gate centroids = Example B's fields 1, 2", unlist(mixD$gate_centroids), unlist(mixB$gate_centroids[1:2]), 0)
chk("D", "component 1 lethal monosomies", which(mixD$components[[1]]$min_cn == 2L), c(3, 7, 11, 18, 20), 0)
chk("D", "component 2 lethal monosomies", which(mixD$components[[2]]$min_cn == 2L), c(1, 2, 4, 7, 13), 0)
chk("D", "component scales", c(mixD$components[[1]]$scale, mixD$components[[2]]$scale), c(0.122652163766535, 0.49060865506614))
chk("D", "mixture min_cn = 2 chromosomes", which(mixD$min_cn == 2L), c(1, 2, 3, 4, 7, 11, 13, 18, 20), 0)
chk("D", "mixture min_cn = 1 elsewhere", all(mixD$min_cn[-c(1, 2, 3, 4, 7, 11, 13, 18, 20)] == 1L), 1, 0)
pD0 <- kn_ref_mix_parts(mixD, matrix(k0, nrow = 1L))
chk("D", "F_1(k0), F_2(k0), f_founder", c(pD0$F0, pD0$f_founder), rep(0.459894905394435, 3))
KD <- KB[D1$k, ]
pD <- kn_ref_mix_parts(mixD, KD)
chk("D", "F_1", pD$F[, 1], num(D1$F_1)); chk("D", "F_2", pD$F[, 2], num(D1$F_2))
chk("D", "w_1", pD$W[, 1], num(D1$w_1)); chk("D", "f", pD$f, num(D1$f))
chk("D", "viable (ABM-Karst)", kn_ref_viable(mixD, KD, "karst"), yesno(D1$Viable), 0)

# =============================== Example F =========================================
mc <- kn_ref_matched_c(specB)
chk("F", "all 200 accepted at t = 0 (count)", sum(mc$attempts == 0), 200, 0)
chk("F", "founder one-step SD, first three", mc$sds[1:3], c(0.0489987825731646, 0.104785369880554, 0.0447091970321004))
chk("F", "median of the 200", mc$sigma_tilde, 0.0870999243675586)
chk("F", "c", mc$c, 0.642546230272524)
# Version 2 gives the exact doubles in hexadecimal
chk_same("F", "v2: sigma_ref, median, c as hexadecimal (exact)",
         sprintf("%a", c(kn_ref_t08()$one_step_sd, mc$sigma_tilde, mc$c)),
         c("0x1.ca78a376c833cp-5", "0x1.64c2e3ea48a78p-4", "0x1.48fbd1ca608d2p-1"))
# The literal 0.055965728059396785 typed in R is 1 ulp from the computed value
# (R's parser is not correctly rounded; C++ strtod gives the computed value).
chk("F", "sigma_ref: computed vs the note's literal (1 ulp allowed)", kn_ref_t08()$one_step_sd, kn_ref_const$sigma_ref, 1e-17)

# =============================== Example G =========================================
specG <- kn_ref_spec_mf(c("G:0.4", "K:k4"), gate = "softmax", patch = 4, tau = 0.1, amp = TRUE, eta = 0.5, c = 1)
mixG <- kn_ref_build_mixture(160002L, specG)
chk("G", "attempt", mixG$attempt, 0, 0)
pG <- kn_ref_mix_parts(mixG, KB[c("K1", "K2", "K3", "K4", "K5"), ])
chk("G", "F_1(k0) = f_founder, F_2(k0)", c(pG$F0[1], pG$f_founder, pG$F0[2]), c(0.452829324130743, 0.452829324130743, 0.5))
chk("G", "amplitudes", mixG$amp, c(0.629816712760647, 0.678861853219366))
chk("G", "bounds 1..8 from K", c(range(mixG$min_cn), range(mixG$max_cn)), c(1, 1, 8, 8), 0)
chk("G", "K2: F_1, F_2, w_1, H, f", c(pG$F[2, 1], pG$F[2, 2], pG$W[2, 1], pG$H[2], pG$f[2]),
    c(0.500451873079788, 0.549058756714119, 0.150515370115146, 1.05682869809282, 0.487499452053733))

# =============================== Supplementary ======================================
# Numbers printed in landscape/proto/out/p04_examples.txt but not in section 12.
chk("supp", "B true rates ABM-Karst K1-K9", rB_k[1:9],
    c(0.459121675967274, 0.37695362175107, 0.355924428922641, 0.44444750223939, 0.415882353554412,
      0.349542591457752, 0.343296029195447, 0.0992342913734466, 0.364898890093498))
chk("supp", "B true rates ABM-alfak K1-K9", rB_a[1:9],
    c(0.459099238866856, 0.376935124866135, 0.355906945667167, 0.444425766439076, 0.415861985878943,
      0.349525416235445, 0.343279155667384, 0.0992293541950386, 0.364880973998718))
chk("supp", "G K3-K5 F_1", pG$F[3:5, 1], c(0.502799826565703, 0.368474783052868, 0.223271770940192))
chk("supp", "G K3-K5 F_2", pG$F[3:5, 2], c(0.476389714205597, 0.550162545477857, 0.625165477955876))
chk("supp", "G K1, K3-K5 w_1", pG$W[c(1, 3:5), 1], c(0.999999993844127, 0.999999999334709, 0.999840088531881, 0.99171694737337))
chk("supp", "G K3-K5 H", pG$H[3:5], c(0.970057913284315, 0.998925695083315, 1.0379396125156))
chk("supp", "G K3-K5 f", pG$f[3:5], c(0.483359236613115, 0.399772426245182, 0.304738368108577))
chk("supp", "D K1 w_1", kn_ref_mix_parts(mixD, matrix(k0, nrow = 1L))$W[1, 1], 0.000936892504309637)
chk("supp", "C own gate z at K2, K3, K4, K6",
    as.vector(t(kn_ref_context(ctxG, KB[c("K2", "K3", "K4", "K6"), ])$z)),
    c(-0.987568026608106, 0.499436298068679, -0.971512898042065, 1.22040062871451,
      -1.32668286031456, 1.73765819935445, -0.499356673249204, 1.79433707534083))

# =============================== Properties ========================================
# P1 f(k0) = f_founder exactly; P2 identity mixture (to 1e-12 here: the
# reference uses the formula, not the evaluation order); P3, P4 weights.
set.seed(1)
Krand <- matrix(sample(1:8, 2000 * 22, replace = TRUE), ncol = 22)
chk("P", "P1 f(k0) = f_founder (B, D, G)", c(pB0$f, pD0$f, pG$f[1]) - c(pB0$f_founder, pD0$f_founder, pG$f_founder), c(0, 0, 0), 0)
idm <- kn_ref_mixture(list(mixB$components[[1]]), gate = "none", eta = 0, c = 1)
chk("P", "P2 identity mixture = F_1 (2000 karyotypes)", kn_ref_mix_parts(idm, Krand)$f,
    rv_fitness(mixB$components[[1]], Krand, 0L))
WB <- kn_ref_mix_parts(mixB, Krand)$W
chk("P", "P4 weights positive (min > 0)", min(WB) > 0, 1, 0)
chk("P", "P4 weights sum to 1", rowSums(WB), rep(1, nrow(WB)))
chk("P", "P3 global weights 1/J", kn_ref_mix_parts(mixA_glob, KA)$W, rep(0.5, 12), 0)

# --- Output -----------------------------------------------------------------------
options(width = 200)
res$max_abs_diff <- signif(res$max_abs_diff, 3)
lines <- c(
  "C3: section 12 of landscape/DEFINITION.md (version read at run time) reproduced with landscape/ref/kn_ref.R",
  sprintf("Run %s, %s", format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z"), R.version.string),
  "Expected values: the tables of section 12 (parsed from DEFINITION.md) and numbers typed from its text;",
  "'supp' rows: numbers of landscape/proto/out/p04_examples.txt not printed in the note.",
  "Tolerance: 1e-12 absolute; 0 for integers, labels, hashes; 5e-7 where the note gives 6 digits.",
  "", utils::capture.output(print(res, row.names = FALSE, right = FALSE)), "",
  sprintf("Checks: %d; passed: %d; failed: %d; largest difference among the 1e-12 checks: %.3g",
          nrow(res), sum(res$pass), sum(!res$pass), max(res$max_abs_diff[res$tol == 1e-12])),
  if (length(detail)) c("", "Failures:", detail) else "No failures.")
writeLines(lines, file.path(out_dir, "examples_check.txt"))
cat(lines, sep = "\n")
