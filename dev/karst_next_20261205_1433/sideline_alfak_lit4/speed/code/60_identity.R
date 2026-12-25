# Rscript 60_identity.R LIB   identical(unpatched, patch A, patch B) on settings over landscapes, rates and extensions
lib <- commandArgs(TRUE)[1]; source("/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433/sideline_alfak_lit4/speed/code/lib.R")
f <- lapply(c(base = "kbase", A = "kfastA", B = "kfastB"), get_sim, lib = lib)
seed <- function(key) { h <- digest::digest(paste0("karst_next|SL2|", key), algo = "sha256", serialize = FALSE); strtoi(substr(h, 1, 7), 16L) }
days <- c(3, 7.5, 14, 20, 30, 41, 56, 60)
# lit4: record days at which the population is small (the unpatched simulator needs (clones)^2 time per record)
ls_run <- function(l, b, end, ...) function(f, s) { d <- if (b == "lit4") c(2, 3, 10, 11.5) else days; run_sim(f, L[[l]], BETA[[b]], s, d[d <= end], end, ...) }
k2 <- function(...) { v <- rep(2L, 22); x <- c(...); if (length(x)) for (i in seq(1, length(x), 2)) v[x[i]] <- x[i + 1]; paste(v, collapse = ".") }
# fitness table (LUT mode): diploid, all one-step and the two-step karyotypes on chromosomes 1-8
lut <- local({ k <- k2(); for (i in 1:22) k <- c(k, k2(i, 1L), k2(i, 3L)); for (i in 1:7) for (j in (i + 1):8) for (a in c(1L, 3L)) for (b in c(1L, 3L)) k <- c(k, k2(i, a, j, b))
  set.seed(seed("lut"), "Mersenne-Twister", "Inversion", "Rejection"); as.list(setNames(0.45 + rnorm(length(k), 0, 0.08), k)) })
lut[[5]] <- -0.1
lut_run <- function(beta, end, ri) function(f, s) f(founder, lut, beta, 0.1, as.integer(end * 10), 2e6, 0.01, ri, s, matrix(numeric(0), 0, 0), NA_real_)
G <- matrix(as.numeric(L[["G-w0p8"]]$centroids), nrow = nrow(L[["G-w0p8"]]$centroids)); off <- setNames(list(), character(0))
grf_run <- function(lam, beta, end, ri, cap = 2e6) function(f, s) f(founder, off, beta, 0.1, as.integer(end * 10), cap, 0.01, ri, s, G, lam)
chr <- 0.0022 * (1:22) / mean(1:22); many <- as.list(setNames(c(3e4, 5e3, 700, 60, 5, 1, 0), c(k2(), k2(1, 3), k2(2, 1), k2(3, 4, 5, 1), k2(7, 3, 8, 3), k2(22, 12), k2(9, 3))))
tests <- list(
  "GRF argument, extensions off, r1, passage records" = grf_run(0.8, 5e-5, 60, -1L), "GRF argument, extensions off, 1e-3, every 25 steps" = grf_run(0.8, 1e-3, 40, 25L),
  "GRF argument, extensions off, lit4, small cap, passages" = grf_run(0.8, 0.01, 30, -1L, 1e5),
  "table (LUT), extensions off, r1, passage records" = lut_run(5e-5, 60, -1L), "table (LUT), extensions off, lit4, every 50 steps" = lut_run(0.01, 40, 50L),
  "N-flat r1" = ls_run("N-flat", "r1", 60), "N-flat lit2" = ls_run("N-flat", "lit2", 60), "N-flat lit3" = ls_run("N-flat", "lit3", 41), "N-flat lit4" = ls_run("N-flat", "lit4", 20),
  "G-w0p2 lit1" = ls_run("G-w0p2", "lit1", 60), "G-w0p2 lit3" = ls_run("G-w0p2", "lit3", 60), "G-w0p2 lit4" = ls_run("G-w0p2", "lit4", 20), "G-w0p8 lit3" = ls_run("G-w0p8", "lit3", 41),
  "MG-cont-P4-g lit2" = ls_run("MG-cont-P4-g", "lit2", 60), "MG-cont-P4-g lit4" = ls_run("MG-cont-P4-g", "lit4", 14), "MG-J3-P4-g lit3" = ls_run("MG-J3-P4-g", "lit3", 30), "MF-E-P4-g lit3" = ls_run("MF-E-P4-g", "lit3", 30),
  "driver MD-G0p8-iso-x2 lit3" = ls_run("MD-G0p8-iso-x2", "lit3", 41), "driver MD-J3P4g-ctx-x2 lit2" = ls_run("MD-J3P4g-ctx-x2", "lit2", 41), "driver MD-G0p8-iso-x2 lit4" = ls_run("MD-G0p8-iso-x2", "lit4", 14),
  "family D MF-D-c2 r1" = ls_run("MF-D-c2", "r1", 60), "family D MF-D-c2 lit4" = ls_run("MF-D-c2", "lit4", 20), "family K (lookup table) MF-K-c2 lit3" = ls_run("MF-K-c2", "lit3", 41),
  "rate per chromosome, family D, passage snapshots" = ls_run("MF-D-c2", "lit3", 41, pass_max = 300L, beta_chr = chr), "passage snapshots, small cap, G-w0p8 lit3" = ls_run("G-w0p8", "lit3", 41, pass_max = 410L, max_pop = 1e5),
  "restart from 7 clones, family D, lit3" = ls_run("MF-D-c2", "lit3", 30, initial = many),
  "beta 0.3 (N p >= 8, normal-based binomial), flat" = function(f, s) run_sim(f, L[["N-flat"]], 0.3, s, c(1, 3, 5), 5, max_pop = 2e5), "beta 0, G-w0p8" = function(f, s) run_sim(f, L[["G-w0p8"]], 0, s, c(10, 30), 30),
  "extinction (tiny cap, harsh thinning), G-w0p2 lit4" = function(f, s) run_sim(f, L[["G-w0p2"]], 0.01, s, c(1, 5, 30), 30, initial = setNames(list(30), k2()), max_pop = 40, cull = 0.01))
res <- do.call(rbind, lapply(names(tests), function(n) {
  s <- seed(n); t <- numeric(0); r <- list()
  for (v in names(f)) { t[v] <- system.time(r[[v]] <- tests[[n]](f[[v]], s))[[3]] }
  b <- r$base; nc <- max(0, lengths(b)); d <- data.frame(lib = lib, test = n, seed = s, records = length(b), largest_record = nc, thinnings = NROW(attr(b, "passages")),
    A_identical = identical(b, r$A) , B_identical = identical(b, r$B), bytes = identical(serialize(b, NULL), serialize(r$B, NULL)), t_base = t[["base"]], t_A = t[["A"]], t_B = t[["B"]])
  print(d, row.names = FALSE); d }))
write.table(res, file.path(D, "out", paste0("identity_", lib, ".tsv")), sep = "\t", quote = FALSE, row.names = FALSE)
cat("ALL IDENTICAL:", all(res$A_identical, res$B_identical), nrow(res), "settings\n")
