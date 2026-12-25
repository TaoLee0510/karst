# K2 part A: the worked examples of DEFINITION.md section 12 (Examples A to G), reproduced by the
# C++ code through the R constructors. Expected numbers are typed from the tables of that section;
# tolerance 1e-12 absolute unless stated.
source("/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433/landscape/checks/common.R")
tol <- 1e-12
near <- function(a, b, tl = tol) length(a) == length(b) && all(abs(a - b) <= tl)
maxd <- function(a, b) max(abs(a - b))
lab_to_k <- function(s) as.integer(strsplit(s, ".", fixed = TRUE)[[1L]])
KB_str <- c(K5 = "3.2.2.1.2.2.4.2.2.2.2.3.2.2.2.2.1.2.2.2.2.2", K6 = "3.1.2.3.3.2.2.1.2.3.2.2.1.4.2.2.3.2.1.2.3.3",
            K7 = "2.2.3.2.2.2.2.2.2.2.2.2.1.2.2.2.2.2.2.2.2.1", K8 = "2.2.2.3.1.3.4.1.1.2.2.1.2.1.2.2.2.2.1.2.2.2",
            K9 = "2.2.2.2.2.2.2.3.2.2.2.2.2.1.2.2.2.2.2.2.2.2", K10 = "2.2.2.2.2.2.2.2.2.2.2.2.2.1.1.2.2.2.1.2.2.2")
k0 <- rep(2L, 22L)
KB <- rbind(K1 = k0, K2 = replace(k0, 1, 3L), K3 = replace(k0, 22, 1L), K4 = replace(replace(k0, 5, 3L), 9, 1L),
            do.call(rbind, lapply(KB_str, lab_to_k)))
rownames(KB)[5:10] <- names(KB_str)
rug_f <- function(x, K) apply(K, 1L, function(k) {
  nb <- rv_one_step(k); nb <- nb[apply(nb >= 1L & nb <= 8L, 1L, all), , drop = FALSE]
  stats::sd(rv_fitness(x, nb, 0L) - rv_fitness(x, matrix(k, 1L), 0L))
})
hex <- function(v) paste0(sprintf("%04x", as.integer(v %/% 65536)), sprintf("%04x", as.integer(v %% 65536)))

# ---------------------------------------------------------------- Example A (3 chromosomes, 2 waves)
mkG <- function(cen, lam) { x <- rv_landscape_empty("G", 3L); x$centroids <- cen; x$lambda <- lam; x }
C1 <- rbind(c(5, -3, 10), c(-8, 14, 0)); C2 <- rbind(c(12, 7, -4), c(-1, -9, 16))
G1 <- rbind(c(3, 18, -6), c(-10, 4, 9)); G2 <- rbind(c(15, -2, 11), c(0, 20, -7)); V <- rbind(c(7, 7, -10), c(-5, 13, 2))
xA <- rv_landscape_empty("M", 3L)
xA$mix_founder <- rep(2L, 3L); xA$components <- list(mkG(C1, 0.8), mkG(C2, 0.2)); xA$amp <- c(1.2, 0.8)
xA$gate_code <- 2L; xA$gate_centroids <- list(G1, G2); xA$gate_lambda <- 0.5; xA$tau <- 0.3
xA$eta <- 0.5; xA$height_centroids <- V; xA$height_lambda <- 1.6; xA$c <- 1
KA <- rbind(c(2L, 2L, 2L), c(3L, 2L, 2L), c(2L, 1L, 2L), c(3L, 3L, 1L), c(4L, 2L, 5L), c(3L, 1L, 2L))
F1 <- c(0.123969790577554, 0.114104675116642, 0.0616815323045902, 0.342115098294161, 0.0797609025686473, -0.082397266717328)
F2 <- c(0.295047354836909, -0.00600221057618372, -0.0475648234495368, -0.366167328127512, 0.16285650827591, -0.109769435547537)
w1 <- c(0.00100210181408539, 0.00317536685944509, 0.556672040811734, 0.0275891487464323, 0.0455127198163097, 0.897031211082918)
Hh <- c(1, 0.99296644698023, 0.84340149437792, 1.13631428454124, 0.516504815286712, 0.811242758684184)
fA <- c(0.123969790577554, -0.114453854016645, -0.013606370984402, -0.452318514643086, 0.0705869181399878, -0.0832930198863252)
pA <- rv_landscape_parts(xA, KA)
kn_check("K2 A Example A: F_1, F_2 of the components", near(rv_fitness(xA$components[[1]], KA, 0L), F1) && near(rv_fitness(xA$components[[2]], KA, 0L), F2),
         sprintf("max diff %.2g", max(maxd(rv_fitness(xA$components[[1]], KA, 0L), F1), maxd(rv_fitness(xA$components[[2]], KA, 0L), F2))))
kn_check("K2 A Example A: weight w_1", near(pA$weights[, 1L], w1), sprintf("max diff %.2g", maxd(pA$weights[, 1L], w1)))
kn_check("K2 A Example A: dominant component", identical(pA$dominant, c(2L, 2L, 1L, 2L, 2L, 1L)))
kn_check("K2 A Example A: height H", near(pA$height, Hh), sprintf("max diff %.2g", maxd(pA$height, Hh)))
kn_check("K2 A Example A: fitness f", near(pA$fitness, fA) && near(rv_fitness(xA, KA, 0L), fA), sprintf("max diff %.2g", maxd(pA$fitness, fA)))
xAg <- xA; xAg$gate_code <- 1L
xAe <- xA; xAe$eta <- 0; xAe$amp <- c(1, 1)
fg <- c(NA, -0.00148049354468166, -0.0231344647517606, -0.0278403076243826, 0.0829584449422779, -0.10784035385657)
fe <- c(NA, -0.176155157383175, -0.0625938990666414, -0.512984098802307, -0.00421675775497349, -0.102831395394479)
kn_check("K2 A Example A: variants, gate global and eta = 0 with a = 1", near(rv_fitness(xAg, KA, 0L)[-1], fg[-1]) && near(rv_fitness(xAe, KA, 0L)[-1], fe[-1]),
         sprintf("max diff %.2g / %.2g", maxd(rv_fitness(xAg, KA, 0L)[-1], fg[-1]), maxd(rv_fitness(xAe, KA, 0L)[-1], fe[-1])))
drvA <- rv_landscape_empty("V", 3L)
drvA$drv_founder <- rep(2L, 3L); drvA$background <- xA; drvA$drv_chr <- c(2L, 1L); drvA$drv_dir <- c(-1L, 1L); drvA$drv_mult <- c(2, 1.3)
drvA$drv_ctx <- c(0L, 1L); drvA$drv_ctx_source <- 1L; drvA$ctx_centroids <- NULL; drvA$ctx_lambda <- 0.51; drvA$iso_threshold <- 0; drvA$iso_seed <- 1L; drvA$iso_mult <- 1
fD <- c(0.123969790577554, -0.148790010221639, -0.0272127419688041, -0.588014069036012, 0.0917629935819842, -0.16658603977265)
pD <- rv_landscape_parts(drvA, KA)
kn_check("K2 A Example A: driver layer (chromosome event 2 loss x2; context event 1 gain x1.3)", near(pD$fitness, fD), sprintf("max diff %.2g", maxd(pD$fitness, fD)))
kn_check("K2 A Example A: active events", identical(unname(pD$active), unname(cbind(c(0L, 0L, 1L, 0L, 0L, 1L), c(0L, 1L, 0L, 1L, 1L, 0L)))))
drvI <- drvA; drvI$drv_chr <- integer(0); drvI$drv_dir <- integer(0); drvI$drv_mult <- numeric(0); drvI$drv_ctx <- integer(0); drvI$drv_ctx_source <- 0L
drvI$iso_threshold <- 2147483648; drvI$iso_seed <- 123456789L; drvI$iso_mult <- 2
mI <- c(1, 2, 1, 0.5, 0.5, 1)
kn_check("K2 A Example A: isolated karyotypes, s = 123456789, pi = 0.5, m = 2", identical(rv_landscape_parts(drvI, KA)$multiplier, mI))
h1 <- c(3204304571, 1960275270, 3845793137, 1290322055, 1334560380, 2502062994)
h2 <- c(741687944, 1692722712, 2375738108, 3975963507, 3635494934, 1734253549)
kn_check("K2 A Example A: hash values h(B(1,k)), h(B(2,k)) of the table", identical(rv_iso_hash_cpp(rv_landscape_for_cpp(drvI, 0L), KA, 1L), h1) &&
           identical(rv_iso_hash_cpp(rv_landscape_for_cpp(drvI, 0L), KA, 2L), h2))
kn_check("K2 A Example A: B(1, 3.2.2) bytes = 1, 21, 205, 91, 7, 3, 2, 2, 0, 0, 0, 0 (hash of those bytes equals h(B(1,k)))",
         rv_oaat_hash_cpp(c(1L, 21L, 205L, 91L, 7L, 3L, 2L, 2L, 0L, 0L, 0L, 0L)) == h1[2L])

# ---------------------------------------------------------------- Example B (base seed 160001)
spB <- kn_spec_mixture(J = 3, patch = 4, boundary = "gradual")
xB <- kn_landscape(spB, 160001L)
kn_check("K2 A Example B: attempt 0 accepted, wavelengths 0.4 0.8 0.2", xB$attempt == 0L && identical(xB$wavelengths, c(0.4, 0.8, 0.2)))
kn_check("K2 A Example B: constructor, gate, height seeds", identical(c(kn_seed("ls|160001|0|comp|1"), kn_seed("ls|160001|0|comp|2"), kn_seed("ls|160001|0|comp|3")), c(2008053222L, 107268998L, 1887858593L)) &&
           identical(c(kn_seed("ls|160001|0|gate|1"), kn_seed("ls|160001|0|gate|2"), kn_seed("ls|160001|0|gate|3")), c(1960479034L, 576630173L, 766968519L)) &&
           kn_seed("ls|160001|0|height") == 486908192L)
kn_check("K2 A Example B: amplitudes", near(xB$amp, c(1.43119097745241, 0.750898744223375, 0.869883176588331), 1e-14))
F0B <- vapply(xB$components, function(cp) rv_fitness(cp, matrix(k0, 1L), 0L), numeric(1))
kn_check("K2 A Example B: F_j(k0)", near(F0B, c(0.469824479337434, 0.411938073546444, 0.463490488522842)))
eqv <- function(a, b) all(as.numeric(a) == b)
kn_check("K2 A Example B: first centroids (chromosomes 1-6)", eqv(xB$components[[1]]$centroids[1, 1:6], c(-8, -7, -8, 6, 1, 18)) && eqv(xB$components[[2]]$centroids[1, 1:6], c(7, -6, 20, 4, 3, 9)) &&
           eqv(xB$components[[3]]$centroids[1, 1:6], c(-4, -1, 17, 19, -7, -6)) && eqv(xB$gate_centroids[[1]][1, 1:6], c(10, -5, 11, 16, 13, 17)) &&
           eqv(xB$gate_centroids[[2]][1, 1:6], c(6, -3, 5, 5, 2, -6)) && eqv(xB$gate_centroids[[3]][1, 1:6], c(14, 11, 8, 7, 7, 18)) &&
           eqv(xB$height_centroids[1, 1:6], c(18, 1, -1, -4, 7, 0)), "three component, three gate and the height centroid rows")
v0 <- sum(sin(sqrt(colSums((t(xB$height_centroids) - k0)^2)) / 1.6)) / sqrt(5)
kn_check("K2 A Example B: v(k0) = -0.0660907668099068 (R formula on the stored centroids)", abs(v0 + 0.0660907668099068) <= tol, sprintf("%.15g", v0))
Fj <- sapply(xB$components, function(cp) rv_fitness(cp, KB, 0L))
FjDoc <- cbind(c(0.469824479337434, 0.327570156706639, 0.442226247510643, 0.409913566926101, -0.104245209907719, 0.0250094693351895, 0.394900893039978, -0.372952196317368, 0.386242419476551, 0.0870350989491578),
               c(0.411938073546444, 0.297295461312573, 0.27353856421577, 0.391648573149615, 0.360221714128791, 0.29403867527112, 0.184565825098668, 0.33487410845635, 0.308063946172421, 0.350815351619885),
               c(0.463490488522842, 0.164615101897931, -0.0245948194355528, 0.403620630964574, -0.0909980450653555, 0.156831381665552, -0.170394976933279, 0.114272353210688, 0.0229585410715757, 0.110736864056401))
kn_check("K2 A Example B: component fitness table K1-K10", near(Fj, FjDoc), sprintf("max diff %.2g", maxd(Fj, FjDoc)))
pB <- rv_landscape_parts(xB, KB)
wDoc <- cbind(c(0.000204387935705688, 0.000666120895346279, 0.0146679936596294, 0.00279660875157789, 0.00595010278741271, 0.0739147583895041, 0.917556242408621, 0.00347863049077682, 0.442194858665792, 0.728607321571138),
              c(0.999794946383537, 0.999332078027802, 0.985311768751912, 0.997199921806295, 0.993453000394886, 0.926061701432874, 0.0823045150213484, 0.0180324673759064, 0.557745006072043, 0.271124723698554),
              c(6.6568075716209e-07, 1.80107685216975e-06, 2.02375884585183e-05, 3.46944212697076e-06, 0.000596896817701441, 2.35401776221507e-05, 0.000139242570030987, 0.978488902133317, 6.0135262165631e-05, 0.000267954730307961))
HDoc <- c(1, 0.994341640309078, 1.04374019730257, 0.994794309281755, 1.0323850625063, 0.884187469465093, 1.07153839886053, 1.2235244438219, 1.01828979212512, 1.2093299321466)
fDoc <- c(0.469824479337434, 0.384148442494839, 0.362334361164326, 0.45447214390314, 0.424651400757177, 0.355723397528493, 0.349256650388313, 0.0997282963248474, 0.371638172110752, -0.0280441888659625)
rugDoc <- c(0.0489987825731646, 0.0503718802779105, 0.0498144972037215, 0.0523789421235448, 0.0789346698764762, 0.113465864368604, 0.157377485809763, 0.27197951495609, 0.13686928355231, 0.237142184326198)
kn_check("K2 A Example B: weights K1-K10", near(pB$weights, wDoc), sprintf("max diff %.2g", maxd(pB$weights, wDoc)))
kn_check("K2 A Example B: dominant component", identical(pB$dominant, c(2L, 2L, 2L, 2L, 2L, 2L, 1L, 3L, 2L, 1L)))
kn_check("K2 A Example B: H", near(pB$height, HDoc), sprintf("max diff %.2g", maxd(pB$height, HDoc)))
kn_check("K2 A Example B: f", near(pB$fitness, fDoc), sprintf("max diff %.2g", maxd(pB$fitness, fDoc)))
rg <- rug_f(xB, KB)
kn_check("K2 A Example B: rug_f (copy numbers 1-8)", near(rg, rugDoc), sprintf("max diff %.2g", maxd(rg, rugDoc)))
rk <- log1p(pB$fitness[1L] * 0.1) / 0.1
x1 <- xB; fa <- rv_fitness(xB, matrix(k0, 1L), 1L); ra <- log1p(fa * 0.1 * (1 - 5e-5)) / 0.1
kn_check("K2 A Example B: true rates of K1 (ABM-Karst 0.459121675967274; ABM-alfak 0.459099), K10 missing (f <= 0)",
         abs(rk - 0.459121675967274) <= tol && abs(ra - 0.459099) < 1e-6 && pB$fitness[10L] <= 0, sprintf("%.15g / %.7g", rk, ra))
kn_check("K2 A Example B: K8 true rate 0.0992342913734466", abs(log1p(pB$fitness[8L] * 0.1) / 0.1 - 0.0992342913734466) <= tol)

# ---------------------------------------------------------------- Example C (driver layer on B)
dB <- kn_driver(xB, 160001L, kinds = "chromosome", effect = 1.3)
kn_check("K2 A Example C: order starts 16 20 17 2 7 21; directions; event = chromosome 16, gain",
         identical(dB$order[1:6], c(16L, 20L, 17L, 2L, 7L, 21L)) &&
           identical(dB$dir, c(1L, 1L, 1L, -1L, -1L, -1L, -1L, -1L, 1L, 1L, 1L, 1L, 1L, 1L, -1L, 1L, -1L, 1L, -1L, 1L, -1L, -1L)) &&
           dB$drv_chr == 16L && dB$drv_dir == 1L)
sel <- c(1L, 5L, 7L, 9L, 10L)
KC <- KB[sel, ]; KC[, 16] <- 3L
bgC <- c(0.506792440032515, 0.463775415008939, 0.344513936030208, 0.0301888220453389, -0.293364899475892)
domC <- c(2L, 2L, 1L, 1L, 1L)
tabC <- list(`1.3` = list(chr = c(0.658830172042269, 0.60290803951162, 0.447868116839271, 0.0392454686589405, -0.381374369318659),
                          ctx = c(0.658830172042269, 0.60290803951162, 0.344513936030208, 0.0301888220453389, -0.293364899475892)),
             `2` = list(chr = c(1.01358488006503, 0.927550830017877, 0.689027872060416, 0.0603776440906778, -0.586729798951783),
                        ctx = c(1.01358488006503, 0.927550830017877, 0.344513936030208, 0.0301888220453389, -0.293364899475892)))
for (m in c(1.3, 2)) {
  dc <- kn_driver(xB, 160001L, "chromosome", m); dx <- kn_driver(xB, 160001L, "context", m)
  pc <- rv_landscape_parts(dc, KC); px <- rv_landscape_parts(dx, KC)
  t <- tabC[[as.character(m)]]
  kn_check(sprintf("K2 A Example C: background, dominant, chromosome and context event, effect x%s (K1+, K5+, K7+, K9+, K10+)", m),
           near(pc$background, bgC) && identical(pc$dominant, domC) && near(pc$fitness, t$chr) && near(px$fitness, t$ctx),
           sprintf("max diff %.2g", max(maxd(pc$background, bgC), maxd(pc$fitness, t$chr), maxd(px$fitness, t$ctx))))
}
kn_check("K2 A Example C: K1, K5, K7, K9, K10 themselves keep their background fitness (not favoured)",
         identical(rv_landscape_parts(dB, KB[sel, ])$fitness, rv_landscape_parts(dB, KB[sel, ])$background))
dI <- kn_driver(xB, 160001L, kinds = character(0), effect = 2, iso = TRUE)
kn_check("K2 A Example C: isolated seed s = 86145781, threshold 21474836", dI$iso_seed == 86145781L && dI$iso_threshold == 21474836)
n1 <- rv_one_step(k0)
n2 <- unique(do.call(rbind, lapply(seq_len(nrow(n1)), function(i) rv_one_step(n1[i, ]))))
ball <- unique(rbind(n1, n2)); ball <- ball[apply(ball >= 1L & ball <= 8L, 1L, all) & rowSums(abs(ball - 2L)) > 0L, , drop = FALSE]
pI <- rv_landscape_parts(dI, ball)
aff <- ball[pI$multiplier != 1, , drop = FALSE]
want <- rbind(replace(k0, 4, 1L), replace(replace(k0, 7, 1L), 10, 1L), replace(replace(k0, 13, 1L), 21, 1L))
ord <- order(rowSums(abs(aff - 2L)), aff[, 4]); 
hh <- rv_iso_hash_cpp(rv_landscape_for_cpp(dI, 0L), aff, 1L)
kn_check("K2 A Example C: 990 karyotypes within two steps, 3 affected: loss of 4 (x2), losses 7 and 10 (x0.5), losses 13 and 21 (x0.5)",
         nrow(ball) == 990L && nrow(aff) == 3L && all(vapply(1:3, function(i) any(apply(aff, 1L, function(r) all(r == want[i, ]))), TRUE)) &&
           identical(sort(pI$multiplier[pI$multiplier != 1]), c(0.5, 0.5, 2)) &&
           identical(sort(hh), sort(c(2076230, 19644050, 13080923))), sprintf("%d karyotypes, %d affected, hashes %s", nrow(ball), nrow(aff), paste(sort(hh), collapse = " ")))
gdrv <- kn_driver(kn_control_grf(160001L, 0.8), 160001L, "context", 1.3)
cen1 <- gdrv$ctx_centroids
zc <- function(K, cen) apply(K, 1L, function(k) sum(sin(sqrt(colSums((t(cen) - k)^2)) / 0.51)) / sqrt(5))
kn_check("K2 A Example C: own context gate seeds, first centroid, z at K1 and K5, q = 2",
         identical(c(kn_seed("drv|160001|ctx|1"), kn_seed("drv|160001|ctx|2")), c(153609802L, 1591450355L)) && eqv(cen1[[1]][1, 1:6], c(15, 13, 6, 18, 10, -6)) &&
           near(c(zc(KB[1, , drop = FALSE], cen1[[1]]), zc(KB[1, , drop = FALSE], cen1[[2]]), zc(KB[5, , drop = FALSE], cen1[[1]]), zc(KB[5, , drop = FALSE], cen1[[2]])),
                c(-0.90930970932208, 1.31880968343873, -0.381363282704457, 0.0016053644203039)))
set.seed(1)
Kq <- walk_k <- do.call(rbind, lapply(1:2000, function(i) { k <- k0; k[sample.int(22, sample.int(10, 1))] <- sample(1:3, 1); k }))
Kq[, 16] <- 3L                                   # the favoured state of the event
qR <- ifelse(zc(Kq, cen1[[1]]) >= zc(Kq, cen1[[2]]), 1L, 2L)
actC <- rv_landscape_parts(gdrv, Kq)$active[, 1]
kn_check("K2 A Example C: a context event on a background without a gate is active exactly where its own gate gives q = q(k0) = 2 (R formula, 2,000 karyotypes with chromosome 16 gained)",
         identical(unname(actC), as.integer(qR == 2L)) && gdrv$drv_ctx_source == 2L && length(unique(qR)) == 2L, sprintf("active at %d of 2000", sum(actC)))

# ---------------------------------------------------------------- Example D (D weak + D strong)
xD <- kn_landscape(kn_spec_mixture(components = c("D:weak@0.8", "D:strong@0.8"), patch = 4, boundary = "gradual"), 160001L)
leth <- function(cp) which(cp$min_cn == 2L)
kn_check("K2 A Example D: lethal monosomies, scales, mixture min_cn",
         identical(leth(xD$components[[1]]), c(3L, 7L, 11L, 18L, 20L)) && identical(leth(xD$components[[2]]), c(1L, 2L, 4L, 7L, 13L)) &&
           near(c(xD$components[[1]]$scale, xD$components[[2]]$scale), c(0.122652163766535, 0.49060865506614)) &&
           identical(which(xD$min_cn == 2L), c(1L, 2L, 3L, 4L, 7L, 11L, 13L, 18L, 20L)) && all(xD$min_cn[xD$min_cn != 2L] == 1L))
KD <- KB[c(2, 3, 4, 5), ]
pDm <- rv_landscape_parts(xD, KD)
FD <- sapply(xD$components, function(cp) rv_fitness(cp, KD, 0L))
kn_check("K2 A Example D: F_1(k0) = F_2(k0) = f_founder; table K2-K5 (F_1, F_2, w_1, f); K5 not viable",
         near(c(rv_fitness(xD$components[[1]], matrix(k0, 1), 0L), rv_fitness(xD$components[[2]], matrix(k0, 1), 0L), rv_fitness(xD, matrix(k0, 1), 0L)), rep(0.459894905394435, 3)) &&
           near(FD, cbind(c(0.442926131318315, 0.442699667367281, 0.40156918380728, 0.245376799675529), c(0.228162649731297, 0.391113953285818, 0.226592019045815, -0.557816025239423))) &&
           near(pDm$weights[, 1], c(0.000273301566787353, 0.0250846606416674, 0.0333086091917459, 0.958900484673749)) &&
           near(pDm$fitness, c(0.286912730112297, 0.406696203378882, 0.288658913043987, 0.123537332778935)) &&
           identical(rv_viable(xD, KD), c(TRUE, TRUE, TRUE, FALSE)))

# ---------------------------------------------------------------- Example E (seeds and hash)
keys <- c("ls|160001|0|J", "ls|160001|0|levels", "ls|160001|0|comp|1", "ls|160001|0|amp", "ls|160001|0|gate|1", "ls|160001|0|height", "drv|160001|order", "drv|160001|iso")
hexd <- c("a24c7647", "2318732e", "f7b075e5", "42ca5efd", "74da893a", "9d05a11f", "4333782a", "05227af5")
sd <- c(575436360L, 588804910L, 2008053222L, 1120558845L, 1960479034L, 486908192L, 1127446570L, 86145781L)
kn_check("K2 A Example E: seeds of the eight keys (and the hex digits)", identical(vapply(keys, kn_seed, 1L, USE.NAMES = FALSE), sd) &&
           identical(vapply(keys, function(k) substr(digest::digest(paste0("karst_next|", k), algo = "sha256", serialize = FALSE), 1L, 8L), "", USE.NAMES = FALSE), hexd))
kn_check("K2 A Example E: one-at-a-time hash of 'a' = ca2e9442 and of 'The quick brown fox...' = 519e91f5 (C++)",
         hex(rv_oaat_hash_cpp(as.integer(charToRaw("a")))) == "ca2e9442" &&
           hex(rv_oaat_hash_cpp(as.integer(charToRaw("The quick brown fox jumps over the lazy dog")))) == "519e91f5")

# ---------------------------------------------------------------- Example F (matched strength)
spF <- spB
sdsF <- vapply(160001:160200, function(S) { x <- kn_landscape(spF, S); f <- rv_fitness(x, rbind(k0, rv_one_step(k0)), 0L); stats::sd(f[-1L] - f[1L]) }, numeric(1))
cF <- kn_sigma_ref() / stats::median(sdsF)
mS <- kn_matched_scale(spF)
kn_check("K2 A Example F: founder SD of the first three; median of 200; c = 0.642546230272524",
         near(sdsF[1:3], c(0.0489987825731646, 0.104785369880554, 0.0447091970321004)) && near(stats::median(sdsF), 0.0870999243675586) &&
           abs(cF - 0.642546230272524) <= tol && identical(mS$c, cF),
         sprintf("sigma_ref %.17g (computed at run time), median %.15g, c %.15g", kn_sigma_ref(), stats::median(sdsF), cF))

# ---------------------------------------------------------------- Example G (cross-family)
xG <- kn_landscape(kn_spec_mixture(components = c("G:0.4", "K:k4"), patch = 4, boundary = "sharp"), 160002L)
K2G <- matrix(replace(k0, 1, 3L), 1L)
pG <- rv_landscape_parts(xG, K2G)
FG <- c(rv_fitness(xG$components[[1]], K2G, 0L), rv_fitness(xG$components[[2]], K2G, 0L))
kn_check("K2 A Example G: f_founder, F_2(k0), amplitudes, copy numbers 1-8; K2 values (F_1, F_2, w_1, H, f)",
         near(rv_fitness(xG, matrix(k0, 1L), 0L), 0.452829324130743) && near(rv_fitness(xG$components[[2]], matrix(k0, 1L), 0L), 0.5) &&
           near(xG$amp, c(0.629816712760647, 0.678861853219366), 1e-14) && all(xG$min_cn == 1L) && all(xG$max_cn == 8L) &&
           near(FG, c(0.500451873079788, 0.549058756714119)) && near(pG$weights[1, 1], 0.150515370115146) && near(pG$height, 1.05682869809282) &&
           near(pG$fitness, 0.487499452053733), sprintf("f %.15g", pG$fitness))
kn_write_results("K2_partA")
