# SL4 step 2a: the 29 settings of SL2 (speed/code/60_identity.R) plus extra settings for the rare cases, run with ONE library.
#   Rscript sl_identity.R TAG        TAG = U (unpatched) or B (patch B); SL_LIB is the library folder (rvsim inside)
# Writes <SIDE>/identity/identity_<TAG>.rds: per setting the result, the warnings raised, the seconds. sl_compare.R compares U with B.
args <- commandArgs(TRUE); tag <- args[1]
SIDE <- Sys.getenv("SL_SIDE"); lib <- Sys.getenv("SL_LIB")
f <- getExportedValue(loadNamespace("rvsim", lib.loc = lib), "rv_abm_alfak_cpp")
L <- readRDS(file.path(SIDE, "sl", "landscapes.rds"))
BETA <- c(r1 = 5e-5, lit1 = 0.00011, lit2 = 0.00049, lit3 = 0.0022, lit4 = 0.01)
founder <- stats::setNames(list(5e4), paste(rep(2L, 22), collapse = "."))
run_sim <- function(f, ls, beta, seed, days, end, rec = as.integer(round(days / 0.1)), pass_max = 0L, beta_chr = numeric(0), initial = founder, max_pop = 2e6, cull = 0.01, dt = 0.1)
  f(initial_population_r = initial, fitness_map_r = stats::setNames(list(), character(0)), p_missegregation = beta, dt = dt, n_steps = as.integer(round(end / dt)),
    max_population_size = max_pop, culling_survival_fraction = cull, record_interval = -1L, seed = as.integer(seed), grf_centroids = matrix(numeric(0), 0, 0), grf_lambda = NA_real_,
    landscape_r = ls, record_steps = if (length(rec)) rec else as.integer(round(end / dt)) + 1L, cull_record_max_step = pass_max, beta_chr = beta_chr)
seed <- function(key) { h <- digest::digest(paste0("karst_next|SL4|", key), algo = "sha256", serialize = FALSE); strtoi(substr(h, 1, 7), 16L) }
days <- c(3, 7.5, 14, 20, 30, 41, 56, 60)
ls_run <- function(l, b, end, ...) function(f, s) { d <- if (b == "lit4") c(2, 3, 10, 11.5) else days; run_sim(f, L[[l]], BETA[[b]], s, d[d <= end], end, ...) }
k2 <- function(...) { v <- rep(2L, 22); x <- c(...); if (length(x)) for (i in seq(1, length(x), 2)) v[x[i]] <- x[i + 1]; paste(v, collapse = ".") }
lut <- local({ k <- k2(); for (i in 1:22) k <- c(k, k2(i, 1L), k2(i, 3L)); for (i in 1:7) for (j in (i + 1):8) for (a in c(1L, 3L)) for (b in c(1L, 3L)) k <- c(k, k2(i, a, j, b))
  set.seed(seed("lut"), "Mersenne-Twister", "Inversion", "Rejection"); as.list(setNames(0.45 + rnorm(length(k), 0, 0.08), k)) })
lut[[5]] <- -0.1
lut_run <- function(beta, end, ri) function(f, s) f(founder, lut, beta, 0.1, as.integer(end * 10), 2e6, 0.01, ri, s, matrix(numeric(0), 0, 0), NA_real_)
G <- matrix(as.numeric(L[["G-w0p8"]]$centroids), nrow = nrow(L[["G-w0p8"]]$centroids)); off <- setNames(list(), character(0))
grf_run <- function(lam, beta, end, ri, cap = 2e6) function(f, s) f(founder, off, beta, 0.1, as.integer(end * 10), cap, 0.01, ri, s, G, lam)
chr <- 0.0022 * (1:22) / mean(1:22); many <- as.list(setNames(c(3e4, 5e3, 700, 60, 5, 1, 0), c(k2(), k2(1, 3), k2(2, 1), k2(3, 4, 5, 1), k2(7, 3, 8, 3), k2(22, 12), k2(9, 3))))
base29 <- list(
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
# ---- extra settings (SL4): rare cases the 29 do not reach ----
call_f <- function(f, initial = founder, fmap = off, p, dt = 0.1, steps, cap = 2e6, cull = 0.01, ri = -1L, seed, centroids = matrix(numeric(0), 0, 0), lambda = NA_real_,
                   ls = NULL, rec = integer(0), cull_max = -1L, chr = numeric(0))
  f(initial, fmap, p, dt, as.integer(steps), cap, cull, as.integer(ri), as.integer(seed), centroids, lambda, ls, as.integer(rec), as.integer(cull_max), chr)
lut3 <- local({ g <- expand.grid(a = 1:4, b = 1:4, c = 1:4); k <- paste(g$a, g$b, g$c, sep = "."); set.seed(seed("lut3"), "Mersenne-Twister", "Inversion", "Rejection"); v <- rnorm(nrow(g), 0.2, 0.3); v[k == "2.2.2"] <- 0.4; as.list(setNames(v, k)) })
lut1 <- as.list(setNames(c(0.3, 0.5, 0.2, -0.2), c("1", "2", "3", "4")))
G3 <- local({ set.seed(seed("g3"), "Mersenne-Twister", "Inversion", "Rejection"); matrix(rnorm(15, 2, 1.5), 5, 3) })
lutbig <- lapply(lut, function(v) 12 + abs(v) * 20)
nonviable <- as.list(setNames(c(3e4, 2e4, 1e4, 5e3, 100), c(k2(), k2(1, 1), k2(6, 1), k2(2, 1, 7, 1), k2(21, 1))))
bad_init <- as.list(setNames(c(1e4, 5, 7, 3, -5, 0, 3e3, 2e3, 9), c(k2(), "2.2.2", paste(c(0, rep(2, 21)), collapse = "."), "a.b.c", k2(3, 3), k2(4, 3), k2(5, 1), k2(5, 1), "")))
extras <- list(
  "X01 restart with non-viable clones (family D: fitness > 0 but not viable), lit3" = ls_run("MF-D-c2", "lit3", 20, initial = nonviable),
  "X02 non-viable restart, driver landscape, lit4, passages" = ls_run("MD-G0p8-iso-x2", "lit4", 6, initial = nonviable, pass_max = 40L),
  "X03 table, clones outside the table, record_interval 0, requested records" = function(f, s) call_f(f, initial = c(many, setNames(list(4000), k2(15, 4))), fmap = lut, p = 0.01, steps = 250, ri = 0L, seed = s, rec = c(50, 100, 200, 250)),
  "X04 table + requested records + passage records + rate per chromosome" = function(f, s) call_f(f, fmap = lut, p = 0.01, steps = 400, cap = 3e5, ri = -1L, seed = s, rec = c(100, 250, 400), cull_max = 300L, chr = chr * 4),
  "X05 table, fitness 12-50 (divisions capped at the clone size), dt 0.1" = function(f, s) call_f(f, fmap = lutbig, p = 0.003, steps = 50, cap = 1e6, ri = 10L, seed = s),
  "X06 table, high fitness, dt 1" = function(f, s) call_f(f, fmap = lutbig, p = 0.02, dt = 1, steps = 8, cap = 1e6, ri = 1L, seed = s),
  "X07 per-chromosome rates, half of them 0, p 0, flat, lit4 scale" = function(f, s) call_f(f, p = 0, steps = 120, ls = L[["N-flat"]], rec = c(30, 60, 120), cull_max = 40L, chr = rep(c(0, 0.01), 11), seed = s),
  "X08 per-chromosome rates all 0, p 0.01, G-w0p8" = function(f, s) call_f(f, p = 0.01, steps = 200, ls = L[["G-w0p8"]], rec = c(100, 200), cull_max = 200L, chr = rep(0, 22), seed = s),
  "X09 beta 0.7 (binomial reflected), GRF argument, small cap" = function(f, s) call_f(f, p = 0.7, steps = 40, cap = 3e4, ri = 10L, seed = s, centroids = G, lambda = 0.8),
  "X10 beta 1.0, flat" = function(f, s) call_f(f, p = 1, steps = 30, cap = 1e5, ls = L[["N-flat"]], rec = c(10, 20, 30), cull_max = 30L, seed = s),
  "X11 beta 0.9, driver landscape" = function(f, s) call_f(f, p = 0.9, steps = 30, cap = 1e5, ls = L[["MD-G0p8-iso-x2"]], rec = c(10, 30), cull_max = 30L, seed = s),
  "X12 no thinning (cap 0), flat, lit2" = function(f, s) call_f(f, p = BETA[["lit2"]], steps = 150, cap = 0, ls = L[["N-flat"]], rec = c(50, 100, 150), cull_max = 150L, seed = s, initial = setNames(list(2e3), k2())),
  "X13 no thinning (cap -1), G-w0p2, lit3" = function(f, s) call_f(f, p = BETA[["lit3"]], steps = 150, cap = -1, ls = L[["G-w0p2"]], rec = c(50, 150), seed = s, initial = setNames(list(2e3), k2())),
  "X14 thinning fraction 0 (population cleared)" = function(f, s) call_f(f, p = 0.0022, steps = 120, cap = 1e5, cull = 0, ls = L[["G-w0p8"]], rec = c(5, 50, 120), cull_max = 120L, seed = s),
  "X15 thinning fraction 1 (keeps all)" = function(f, s) call_f(f, p = 0.0022, steps = 120, cap = 1e5, cull = 1, ls = L[["G-w0p8"]], rec = c(5, 50, 120), cull_max = 20L, seed = s),
  "X16 thinning fraction 1.5 (invalid, cleared)" = function(f, s) call_f(f, p = 0.0022, steps = 120, cap = 1e5, cull = 1.5, ls = L[["G-w0p8"]], rec = c(5, 50, 120), cull_max = 120L, seed = s),
  "X17 one clone of 2.2e9 cells (counts above 2^31), flat, no thinning, 2 steps" = function(f, s) call_f(f, initial = setNames(list(2.2e9), k2()), p = 5e-5, steps = 2, cap = 0, ls = L[["N-flat"]], rec = c(1, 2), seed = s),
  "X18 invalid and duplicate restart entries (warnings compared)" = function(f, s) call_f(f, initial = bad_init, p = 0.0022, steps = 100, ls = L[["MF-D-c2"]], rec = c(40, 100), cull_max = 100L, seed = s),
  "X21 table with all fitness < 0: extinct after step 1, records after it" = function(f, s) call_f(f, fmap = lapply(lut, function(v) -abs(v) - 0.1), p = 0.01, steps = 30, ri = 5L, seed = s, rec = c(1, 5, 20)),
  "X22 two cells, beta 0.3, table: extinction at a random step" = function(f, s) call_f(f, initial = setNames(list(2), k2()), fmap = lut, p = 0.3, steps = 100, ri = 10L, seed = s, rec = c(10, 50, 100)),
  "X23 three chromosomes, table, interval records" = function(f, s) call_f(f, initial = setNames(list(3e4), "2.2.2"), fmap = lut3, p = 0.02, steps = 150, cap = 2e5, ri = 25L, seed = s),
  "X24 three chromosomes, GRF argument, passage records" = function(f, s) call_f(f, initial = setNames(list(3e4), "2.2.2"), p = 0.03, steps = 150, cap = 2e4, ri = -1L, seed = s, centroids = G3, lambda = 1.2),
  "X25 one chromosome, table, rate per chromosome" = function(f, s) call_f(f, initial = setNames(list(1e4), "2"), fmap = lut1, p = 0.05, steps = 100, cap = 1e5, ri = 10L, seed = s, chr = 0.05),
  "X26 interval records + unsorted, duplicate and out-of-range requested records" = function(f, s) call_f(f, p = 0.0022, steps = 200, cap = 3e5, ls = L[["G-w0p8"]], ri = 40L, rec = c(50, 25, 25, 10, 200, 500), seed = s),
  "X27 passage records limited to a step, requested at step 1 and the last step" = function(f, s) call_f(f, p = 0.0022, steps = 300, cap = 2e5, ls = L[["MG-J3-P4-g"]], ri = -1L, rec = c(1, 300), cull_max = 150L, seed = s),
  "X28 seed 0" = function(f, s) call_f(f, p = 0.0022, steps = 200, ls = L[["G-w0p8"]], rec = c(100, 200), cull_max = 200L, seed = 0L),
  "X29 seed 2^31-1" = function(f, s) call_f(f, p = 0.0022, steps = 200, ls = L[["MF-D-c2"]], rec = c(100, 200), cull_max = 200L, seed = .Machine$integer.max),
  "X30 150 days, r1, many thinnings (state carried between passages), flat" = function(f, s) call_f(f, p = 5e-5, steps = 1500, ls = L[["N-flat"]], rec = c(300, 600, 1000, 1500), cull_max = 1500L, seed = s),
  "X31 200 days, G-w0p2, lit2, many thinnings" = function(f, s) call_f(f, p = BETA[["lit2"]], steps = 2000, ls = L[["G-w0p2"]], rec = c(500, 1000, 2000), cull_max = 2000L, seed = s),
  "X32 150 days, driver landscape, lit2" = function(f, s) call_f(f, p = BETA[["lit2"]], steps = 1500, ls = L[["MD-J3P4g-ctx-x2"]], rec = c(500, 1500), cull_max = 1500L, seed = s),
  "X33 120 days, family K (lookup table), lit1, passage records" = function(f, s) call_f(f, p = BETA[["lit1"]], steps = 1200, ls = L[["MF-K-c2"]], rec = c(600, 1200), cull_max = 1200L, seed = s),
  "X34 120 days, family E, lit2" = function(f, s) call_f(f, p = BETA[["lit2"]], steps = 1200, ls = L[["MF-E-P4-g"]], rec = c(600, 1200), cull_max = 1200L, seed = s))
for (r in 1:5) extras[[sprintf("X35 repeat %d: MG-cont-P4-g lit3, 30 days", r)]] <- local({ rr <- r; function(f, s) call_f(f, p = BETA[["lit3"]], steps = 300, ls = L[["MG-cont-P4-g"]], rec = c(150, 300), seed = seed(paste("rep", rr, "a"))) })
for (r in 1:5) extras[[sprintf("X36 repeat %d: MF-D-c2 lit4, 8 days", r)]] <- local({ rr <- r; function(f, s) call_f(f, p = BETA[["lit4"]], steps = 80, ls = L[["MF-D-c2"]], rec = c(20, 40), seed = seed(paste("rep", rr, "b"))) })
tests <- c(base29, extras)
vmhwm <- function() as.numeric(sub("[^0-9]*([0-9]+).*", "\\1", grep("VmHWM", readLines("/proc/self/status"), value = TRUE))) / 1024
out <- list(); dir.create(file.path(SIDE, "identity"), showWarnings = FALSE)
for (n in names(tests)) {
  s <- seed(n); w <- character(0); res <- NULL
  tm <- system.time(res <- tryCatch(withCallingHandlers(capture.output(r <- tests[[n]](f, s), type = "output") -> printed, warning = function(x) { w <<- c(w, conditionMessage(x)); invokeRestart("muffleWarning") }),
                                    error = function(e) structure(conditionMessage(e), class = "sl_error")))[[3]]
  out[[n]] <- list(result = if (inherits(res, "sl_error")) res else r, printed = printed, warnings = w, seconds = tm, seed = s)
  cat(sprintf("%s [%s] %.1f s, peak %.0f MB\n", n, tag, tm, vmhwm())); flush.console()
}
saveRDS(list(tag = tag, lib = lib, settings = out, peak_mb = vmhwm()), file.path(SIDE, "identity", paste0("identity_", tag, ".rds")))
cat("done", tag, length(out), "settings\n")
