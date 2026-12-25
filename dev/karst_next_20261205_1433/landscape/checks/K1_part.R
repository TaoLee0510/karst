# K1, one half: families 0-8 and both ABMs, run by the review round's unmodified code ("old") or by
# the study's code ("new"). K1.R runs both and compares them bit for bit.
#   Rscript K1_part.R old|new
# old: ROUND_HOME = landscape/code/orig, library build/lib_rvsim_old (the copies of benchmark_rc's code)
# new: ROUND_HOME = landscape/code,      library build/lib_rvsim_kn
mode <- commandArgs(trailingOnly = TRUE)[[1L]]
stopifnot(mode %in% c("old", "new"))
STUDY <- "/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433"
source(file.path(STUDY, "R", "kn_guard.R"))
kn_guard_install(sealed = file.path(STUDY, "isolation", "SEALED.tsv"), allowed = STUDY)
home <- if (mode == "old") file.path(STUDY, "landscape", "code", "orig") else file.path(STUDY, "landscape", "code")
Sys.setenv(ROUND_HOME = home, RVSIM_LIB = file.path(STUDY, "build", if (mode == "old") "lib_rvsim_old" else "lib_rvsim_kn"))
source(file.path(home, "sim", "sim_api.R"))
rv_load_simulators()
tg <- do.call(rbind, lapply(c(0.2, 0.4, 0.8, 1.6), function(w) rv_family_targets(n = 200L, wavelength = w, seed = 20261201L)))  # run time, as targets.R
params <- list(K = rv_read_family_params(file.path(STUDY, "landscape", "code", "expansion", "families", "params", "nk.tsv")),
               S = rv_read_family_params(file.path(STUDY, "landscape", "code", "expansion", "families", "params", "subunit.tsv")))
t08 <- tg[abs(tg$wavelength - 0.8) < 1e-12, ]

# ---- landscapes of every family and level (two seeds each; strengths 0.8 and 0.4 for A, E, D, P, T)
specs <- list()
add <- function(family, level, strength = NA_real_) for (s in c(1L, 2L)) specs[[length(specs) + 1L]] <<- list(family = family, level = level, strength = strength, seed = 7000L + 17L * length(specs) + s)
for (w in c("0.2", "0.4", "0.8", "1.6")) add("G", w)
for (f in list(c("A", "3"), c("A", "8"), c("E", "10"), c("E", "40"), c("D", "weak"), c("D", "strong"), c("P", "near"), c("P", "far"), c("T", "4"), c("T", "12")))
  for (st in c(0.8, 0.4)) add(f[1L], f[2L], st)
add("N", "flat"); for (l in c("k1", "k4")) add("K", l); for (l in c("disjoint", "shared")) add("S", l)
build <- function(sp) {
  switch(sp$family,
         G = rv_landscape_grf(sp$seed, as.numeric(sp$level)),
         A = , E = , D = , P = , T = rv_landscape_at_strength(sp$family, sp$level, sp$seed, tg, sp$strength),
         N = rv_landscape_new("N", "flat", sp$seed, t08),
         K = rv_landscape_new("K", sp$level, sp$seed, NULL, params = params$K),
         S = rv_landscape_new("S", level = sp$level, seed = sp$seed, NULL, params = params$S))
}
landscapes <- lapply(specs, build)
fam <- vapply(specs, function(s) s$family, "")

# ---- 10,000 random karyotypes per family: half random walks from the founder (copy numbers
# clipped to 0..10), half uniform on 0..9 (so non-viable karyotypes occur)
set.seed(20261205)
draw_k <- function(n) {
  w <- n %/% 2L
  walk <- matrix(2L, w, 22L)
  steps <- sample.int(17L, w, replace = TRUE) - 1L
  for (i in seq_len(w)) for (s in seq_len(steps[i])) {
    c <- sample.int(22L, 1L); walk[i, c] <- max(0L, min(10L, walk[i, c] + sample(c(-1L, 1L), 1L)))
  }
  rbind(walk, matrix(sample(0:9, (n - w) * 22L, replace = TRUE), n - w, 22L))
}
fit <- list(); via <- list()
for (f in unique(fam)) {
  idx <- which(fam == f)
  K <- draw_k(10000L)
  owner <- rep_len(seq_along(idx), nrow(K))
  r <- lapply(c(0L, 1L), function(style) {
    out <- numeric(nrow(K))
    for (j in seq_along(idx)) { u <- owner == j; out[u] <- rv_fitness(landscapes[[idx[j]]], K[u, , drop = FALSE], style) }
    out
  })
  v <- logical(nrow(K))
  for (j in seq_along(idx)) { u <- owner == j; v[u] <- rv_viable(landscapes[[idx[j]]], K[u, , drop = FALSE]) }
  fit[[f]] <- list(K = K, owner = owner, f0 = r[[1L]], f1 = r[[2L]], viable = v)
}

# ---- trajectories of both simulators on one landscape per family and level, 40 days, 5e4 founders
founder <- stats::setNames(5e4, paste(rep(2L, 22), collapse = "."))
runs <- list()
traj_idx <- which(!duplicated(vapply(specs, function(s) paste(s$family, s$level, if (s$family %in% c("A", "E", "D", "P", "T")) s$strength else 0), "")) &
                  vapply(specs, function(s) is.na(s$strength) || s$strength == 0.8, TRUE))
beta_chr <- rv_chromosome_length_mb(); beta_chr <- 5e-5 * beta_chr / mean(beta_chr)
for (i in traj_idx) for (sim in c("abm_alfak", "abm_karst")) {
  nm <- paste(sim, specs[[i]]$family, specs[[i]]$level, sep = "|")
  runs[[nm]] <- rv_sim_run(sim, landscapes[[i]], founder, beta = 5e-5, seed = 4242L + i, record_days = c(10, 20, 40), passages_until = 40, end_day = 40)
}
for (sim in c("abm_alfak", "abm_karst")) {   # per-chromosome rates (the extension), one landscape
  runs[[paste(sim, "beta_chr", sep = "|")]] <- rv_sim_run(sim, landscapes[[1L]], founder, beta = 5e-5, seed = 99L, record_days = c(10, 40),
                                                         passages_until = 40, end_day = 40, beta_chr = beta_chr)
}
runs <- lapply(runs, function(r) r[c("snapshots", "passages", "passage_snapshots", "missing_days")])
saveRDS(list(mode = mode, specs = specs, landscapes = landscapes, fit = fit, runs = runs, sessions = sessionInfo()$R.version$version.string),
        file.path(STUDY, "landscape", "checks", "out", paste0("K1_", mode, ".rds")))
cat(sprintf("K1 part %s: %d landscapes, %d karyotypes per family, %d trajectories\n", mode, length(landscapes), 10000L, length(runs)))
