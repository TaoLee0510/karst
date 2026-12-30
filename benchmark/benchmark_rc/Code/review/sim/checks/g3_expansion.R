# Gate G3 for the landscape families of the review expansion (E1;
# Code/expansion/families/README.md), with the regression of the existing
# families. Every check must pass.
#
#   ROUND_HOME=... Rscript sim/checks/g3_expansion.R OUT_DIR
#
# BENCH_HOME defaults to ROUND_HOME/../.. (ROUND_HOME = Results/review).
#
# R. Regression: the families G, A, E, D, N and both simulators are unchanged.
#    The sources as they were before E1 (Code/expansion/families/baseline,
#    checked against Code/ORIGIN.tsv) are compiled next to the current ones on
#    the same machine, and:
#    - the constructors give identical landscapes (U0 and U2 seeds);
#    - fitness (both GRF styles) and viability are identical doubles on 5,000
#      random karyotypes (copy numbers 0-10) plus the founder's neighbours, also
#      when the current evaluator reads the lists made by the old code (stored
#      landscapes);
#    - both simulators give identical populations, passage records and
#      passage logs on G, A, E, D, N, and on their original GRF path.
# 1. Each new family's fitness (landscape.h) equals an independent R formula:
#    P, T, K, S, at both levels, on random karyotypes with copy numbers 0-10.
# 2. Strengths: A, E, D, P, T at wavelengths 0.2 and 1.6 have the founder's
#    fitness of the 0.8 definition, fitness differences from the founder
#    multiplied by the reference sd ratio, and at 0.8 the parameters of the
#    0.8 construction.
# 3. Limiting subunit: the one-to-one unsaturated example ((2,2) -> (3,2) no
#    gain, (2,3) -> (3,3) a gain); saturation at the demand; every single gain
#    from the founder neutral in both conditions.
# 4. Competing peaks: the valley between the peaks (the bottleneck over every
#    shortest path, by full enumeration in R), both peaks local maxima and
#    every shortest path from the founder to each peak rising; also at the
#    strengths 0.2 and 1.6.
# 5. Three-way epistasis: a triplet adds its b only when all three events are
#    present (each single event and each pair of events adds nothing).
# 6. Viability of K and S (decision D1): copy numbers 0 and > 8 not viable and
#    of fitness 0, in the evaluator and in both simulators (daughters of a
#    parent with 8 and 1 copies, high missegregation; with the flat landscape
#    alfak's ABM does make 9 copies).
# 7. Both simulators use the new families' fitness: growth of a clone over 10
#    steps equals (1 + f dt)^10.
# Writes OUT_DIR/g3_expansion.tsv (checks) and OUT_DIR/g3_expansion_summary.tsv
# (one-step effects of the founder per family, level and strength); exits
# with status 1 if any check fails.
args <- commandArgs(trailingOnly = TRUE)
out_dir <- args[[1L]]
home <- Sys.getenv("ROUND_HOME")
bench <- Sys.getenv("BENCH_HOME", normalizePath(file.path(home, "..", "..")))
source(file.path(home, "sim", "sim_api.R"))
build <- file.path(tempdir(), "g3e_build")
rv_load_simulators(file.path(build, "new"))
baseline <- file.path(bench, "Code", "expansion", "families", "baseline")
params_dir <- file.path(bench, "Code", "expansion", "families", "params")
checks <- list()
record <- function(group, name, passed, detail) {
  checks[[length(checks) + 1L]] <<- data.frame(group = group, check = name, passed = isTRUE(passed), detail = detail)
  cat(sprintf("[%s] %-11s %s: %s\n", if (isTRUE(passed)) "ok" else "XX", group, name, detail))
}
founder <- matrix(rep(2L, 22L), nrow = 1L)
sorted <- function(x) x[order(names(x))]
same_run <- function(a, b) {
  identical(names(a$snapshots), names(b$snapshots)) &&
    all(mapply(function(u, v) identical(sorted(u), sorted(v)), a$snapshots, b$snapshots)) &&
    identical(names(a$passage_snapshots), names(b$passage_snapshots)) &&
    all(mapply(function(u, v) identical(sorted(u), sorted(v)), a$passage_snapshots, b$passage_snapshots)) &&
    identical(a$passages, b$passages)
}

# --- R. Regression --------------------------------------------------------------
sha256 <- function(path) {
  tool <- if (nzchar(Sys.which("sha256sum"))) c("sha256sum") else c("shasum", "-a", "256")
  sub(" .*", "", system2(tool[1L], c(tool[-1L], shQuote(path)), stdout = TRUE))
}
origin <- utils::read.delim(file.path(bench, "Code", "ORIGIN.tsv"), stringsAsFactors = FALSE)
base_files <- c("landscape.h", "landscape_eval.cpp", "landscape.R")
want <- origin$sha256_at_copy[match(file.path("review/sim/landscape", base_files), origin$path)]
got <- vapply(file.path(baseline, base_files), sha256, character(1))
record("regression", "baseline_is_origin", identical(unname(got), want),
       sprintf("sha256 of baseline/{%s} equal to Code/ORIGIN.tsv: %s", paste(base_files, collapse = ", "),
               paste(substr(got, 1, 8), collapse = " ")))

# compile the baseline sources (and the unchanged simulators) into env_old
env_old <- new.env(parent = globalenv())
srcs <- rv_sim_sources(home, file.path(build, "alfak_src"))
compile_into <- function(env, header, sources, dir) {
  for (nm in names(sources)) {
    folder <- file.path(dir, nm)
    dir.create(folder, recursive = TRUE, showWarnings = FALSE)
    file.copy(header, file.path(folder, "landscape.h"), overwrite = TRUE)
    target <- file.path(folder, basename(sources[[nm]]))
    file.copy(sources[[nm]], target, overwrite = TRUE)
    Rcpp::sourceCpp(target, cacheDir = file.path(dir, paste0("cache_", nm)), env = env)
  }
}
compile_into(env_old, file.path(baseline, "landscape.h"),
             list(abm_alfak = srcs$abm_alfak, abm_karst = srcs$abm_karst,
                  landscape = file.path(baseline, "landscape_eval.cpp")), file.path(build, "old"))
sys.source(file.path(baseline, "landscape.R"), envir = env_old)
# the current sources compiled the same way (sourceCpp, the same flags), so the
# regression compares code with code; the global functions may come from the
# prebuilt rvsim (RVSIM_LIB, other compiler flags), checked separately below
env_new <- new.env(parent = globalenv())
compile_into(env_new, srcs$header,
             list(abm_alfak = srcs$abm_alfak, abm_karst = srcs$abm_karst, landscape = srcs$landscape_eval),
             file.path(build, "cur"))
sys.source(file.path(home, "sim", "landscape", "landscape.R"), envir = env_new)
# the two builds really differ: the baseline evaluator does not know family 5
old_rejects <- inherits(tryCatch(env_old$rv_landscape_fitness_cpp(list(family = 5L, centroids = matrix(2, 1L, 22L), lambda = 1,
  grf_style = 0L, f0 = 0, scale = 1, optimum = rep(2, 22L), weight = rep(1, 22L), bonus = rep(0, 22L), pair_i = integer(0),
  pair_j = integer(0), pair_b = numeric(0), min_cn = integer(0)), founder), error = function(e) e), "error")
record("regression", "baseline_build", old_rejects && !identical(env_old$rv_landscape_fitness_cpp, env_new$rv_landscape_fitness_cpp),
       sprintf("the baseline build rejects family code 5: %s (it is the code before E1)", old_rejects))
run_old <- rv_sim_run
environment(run_old) <- env_old  # rv_sim_run with the old evaluator, list builder and simulators
run_new <- rv_sim_run
environment(run_new) <- env_new  # the same with the current sources, compiled the same way

targets_old <- env_old$rv_family_targets(n = 200L, wavelength = 0.8, seed = 20261201L)
targets <- env_new$rv_family_targets(n = 200L, wavelength = 0.8, seed = 20261201L)
record("regression", "targets_0.8", identical(targets_old, targets),
       sprintf("rv_family_targets(0.8) identical: founder %.6f, one-step sd %.6f", targets$founder_fitness, targets$one_step_sd))
# U0's and U2's seeds (sim/design/10_design.R: 910000 + global index)
cases <- rbind(
  data.frame(family = "G", level = "0.2", seed = c(910001L, 910002L)),
  data.frame(family = "G", level = "0.4", seed = c(910026L, 910027L)),
  data.frame(family = "G", level = "0.8", seed = c(910051L, 910052L)),
  data.frame(family = "G", level = "1.6", seed = c(910076L, 910077L)),
  data.frame(family = "A", level = "3", seed = c(910101L, 910102L)),
  data.frame(family = "A", level = "8", seed = c(910116L, 910117L)),
  data.frame(family = "E", level = "10", seed = c(910131L, 910132L)),
  data.frame(family = "E", level = "40", seed = c(910146L, 910147L)),
  data.frame(family = "D", level = "weak", seed = c(910161L, 910162L)),
  data.frame(family = "D", level = "strong", seed = c(910176L, 910177L)),
  data.frame(family = "N", level = "flat", seed = c(910281L, 910282L)))
set.seed(20261203L)
K_reg <- rbind(matrix(sample(0:10, 22L * 5000L, replace = TRUE), ncol = 22L), founder, rv_one_step(founder[1L, ]))
storage.mode(K_reg) <- "integer"
reg_rows <- list()
for (i in seq_len(nrow(cases))) {
  cs <- cases[i, ]
  x_old <- env_old$rv_landscape_new(cs$family, cs$level, cs$seed, targets_old)
  x_new <- env_new$rv_landscape_new(cs$family, cs$level, cs$seed, targets)
  same_obj <- identical(x_old, x_new)
  same_list <- all(vapply(0:1, function(s) identical(env_old$rv_landscape_for_cpp(x_old, s), env_new$rv_landscape_for_cpp(x_new, s)),
                          logical(1)))
  same_fit <- all(vapply(0:1, function(s) identical(env_old$rv_fitness(x_old, K_reg, s), env_new$rv_fitness(x_new, K_reg, s)),
                         logical(1)))
  same_viable <- identical(env_old$rv_viable(x_old, K_reg), env_new$rv_viable(x_new, K_reg))
  # the current evaluator on the lists the old code made (landscapes stored before E1)
  same_stored <- all(vapply(0:1, function(s) identical(env_old$rv_landscape_fitness_cpp(env_old$rv_landscape_for_cpp(x_old, s), K_reg),
                                                       env_new$rv_landscape_fitness_cpp(env_old$rv_landscape_for_cpp(x_old, s), K_reg)),
                            logical(1))) &&
    identical(env_old$rv_landscape_viable_cpp(env_old$rv_landscape_for_cpp(x_old, 0L), K_reg),
              env_new$rv_landscape_viable_cpp(env_old$rv_landscape_for_cpp(x_old, 0L), K_reg))
  # the functions in use (rvsim when RVSIM_LIB is set) against the same-flag build: reported, not judged
  # here (other compiler flags may change the last bit; Code/expansion/families/check_rvsim_old_new.R
  # compares the old and the rebuilt rvsim, made with the same flags)
  prod_diff <- max(vapply(0:1, function(s) max(abs(env_new$rv_fitness(x_new, K_reg, s) - rv_fitness(x_new, K_reg, s))), numeric(1)))
  reg_rows[[i]] <- data.frame(cs, object = same_obj, cpp_list = same_list, fitness = same_fit, viable = same_viable,
                              stored = same_stored, in_use_max_abs_diff = prod_diff)
}
reg <- do.call(rbind, reg_rows)
reg_ok <- all(as.matrix(reg[, c("object", "cpp_list", "fitness", "viable", "stored")]))
record("regression", "families_evaluator", reg_ok,
       sprintf("%d landscapes (G 4 wavelengths, A, E, D 2 levels, N; 2 seeds each) x %d karyotypes x 2 GRF styles: objects, lists, fitness, viability and stored-list evaluation identical in %d of %d",
               nrow(reg), nrow(K_reg), sum(apply(reg[, c("object", "cpp_list", "fitness", "viable", "stored")], 1, all)), nrow(reg)))
# simulators: same seed, old and current sources
sim_cases <- list(G = rv_landscape_new("G", "0.8", 910051L, targets), A = rv_landscape_new("A", "8", 910116L, targets),
                  E = rv_landscape_new("E", "40", 910146L, targets), D = rv_landscape_new("D", "strong", 910176L, targets),
                  N = rv_landscape_new("N", "flat", 910281L, targets))
abm_small <- rv_abm_settings(max_pop = 2e5)
start <- stats::setNames(5e3, paste(rep(2L, 22L), collapse = "."))
for (sim in c("abm_alfak", "abm_karst")) {
  same <- vapply(names(sim_cases), function(nm) {
    a <- run_old(sim, sim_cases[[nm]], start, beta = 2e-3, seed = 4242L, record_days = seq(5, 30, by = 5),
                 passages_until = 30, abm = abm_small)
    b <- run_new(sim, sim_cases[[nm]], start, beta = 2e-3, seed = 4242L, record_days = seq(5, 30, by = 5),
                 passages_until = 30, abm = abm_small)
    same_run(a, b) && length(b$snapshots) == 6L
  }, logical(1))
  record("regression", paste0("simulator_", sim), all(same),
         sprintf("30 days, 5e3 founders, cap 2e5, beta 2e-3, seed 4242: identical populations, passage records and log for %s",
                 paste0(names(same), "=", ifelse(same, "yes", "NO"), collapse = " ")))
}
# the simulators' original GRF path (no landscape)
cen <- rv_grf_centroids(910051L, 0.8)
orig_alfak <- function(env) {
  f <- get("rv_abm_alfak_cpp", envir = env)
  f(initial_population_r = as.list(start), fitness_map_r = stats::setNames(list(), character(0)), p_missegregation = 2e-3,
    dt = 0.1, n_steps = 300L, max_population_size = 2e5, culling_survival_fraction = 0.01, record_interval = 50L,
    seed = 4242L, grf_centroids = cen, grf_lambda = 0.8)
}
orig_karst <- function(env) {
  f <- get("rv_abm_karst_cpp", envir = env)
  f(initial_karyotypes = founder, initial_counts = 5e3, centroids = cen, wavelength = 0.8, beta = 2e-3, delta_t = 0.1,
    n_steps = 300L, record_steps = c(100L, 200L, 300L), max_population = 2e5, culling_survival = 0.01, min_cn = 1L,
    max_cn = 8L, seed = 4242)
}
record("regression", "simulators_original_path",
       identical(orig_alfak(env_old), orig_alfak(env_new)) && identical(orig_karst(env_old), orig_karst(env_new)),
       "alfak's ABM (record_interval 50) and KARST's ABM without a landscape, GRF 910051 at 0.8, 300 steps: identical output")

# --- Families of E1 -------------------------------------------------------------
p_nk <- rv_read_family_params(file.path(params_dir, "nk.tsv"))
p_sub <- rv_read_family_params(file.path(params_dir, "subunit.tsv"))
targets_table <- do.call(rbind, lapply(c(0.2, 0.4, 0.8, 1.6), function(w) rv_family_targets(n = 200L, wavelength = w, seed = 20261201L)))
new_fams <- list(
  `P-near` = rv_landscape_new("P", "near", 7001L, targets), `P-far` = rv_landscape_new("P", "far", 7002L, targets),
  `T-4` = rv_landscape_new("T", "4", 7003L, targets), `T-12` = rv_landscape_new("T", "12", 7004L, targets),
  `K-k1` = rv_landscape_new("K", "k1", 7005L, NULL, params = p_nk), `K-k4` = rv_landscape_new("K", "k4", 7006L, NULL, params = p_nk),
  `S-disjoint` = rv_landscape_new("S", "disjoint", 7007L, NULL, params = p_sub),
  `S-shared` = rv_landscape_new("S", "shared", 7008L, NULL, params = p_sub))

# 1. independent R formulas
r_fitness <- function(x, k) {
  in_states <- function() rowSums(k < 1L | k > x$n_states) == 0L
  switch(x$family,
         P = {
           acc <- 0
           for (r in seq_len(nrow(x$centroids))) acc <- acc + exp(-rowSums(sweep(k, 2, x$centroids[r, ])^2) / (2 * x$lambda^2))
           x$f0 + x$scale * acc
         },
         T = {
           add <- x$f0 - x$scale * as.vector(((t(k) - x$optimum)^2 * x$weight) |> colSums())
           for (t in seq_along(x$trip_b)) {
             present <- (k[, x$trip_c[, t], drop = FALSE] - 2) * matrix(x$trip_d[, t], nrow(k), 3L, byrow = TRUE) >= 1
             add <- add + x$trip_b[t] * (rowSums(present) == 3L)
           }
           add
         },
         K = {
           ok <- in_states()
           out <- numeric(nrow(k))
           s <- x$n_states
           nb <- ncol(x$nk_neighbours)
           tab <- array(x$nk_table, dim = c(rep(s, nb + 1L), x$n_chr))  # own copy number, neighbours, chromosome
           kk <- k[ok, , drop = FALSE]
           total <- 0
           for (c in seq_len(x$n_chr)) total <- total + tab[cbind(kk[, c], kk[, x$nk_neighbours[c, ], drop = FALSE], c)]
           out[ok] <- x$f0 + x$scale * total / x$n_chr
           out
         },
         S = {
           ok <- in_states()
           out <- numeric(nrow(k))
           kk <- k[ok, , drop = FALSE]
           sup <- matrix(x$supply[kk[, x$sub_src]], nrow = nrow(kk))  # supply of each subunit
           score <- 0
           for (j in seq_along(x$cx_weight)) {
             scarcest <- apply(sup[, x$sub_cx == j, drop = FALSE], 1, min)
             score <- score + x$cx_weight[j] * pmin(scarcest, x$cx_demand[j]) / x$cx_demand[j]
           }
           out[ok] <- x$f0 + x$scale * score
           out
         })
}
set.seed(20261205L)
K_any <- matrix(sample(0:10, 22L * 3000L, replace = TRUE), ncol = 22L)
K_in <- matrix(sample(1:8, 22L * 3000L, replace = TRUE), ncol = 22L)
K_near <- do.call(rbind, lapply(1:300, function(i) { k <- rep(2L, 22L); j <- sample.int(22L, 4L); k[j] <- k[j] + sample(c(-1L, 1L), 4L, TRUE); k }))
K_test <- rbind(K_any, K_in, K_near, founder, rv_one_step(founder[1L, ]))
storage.mode(K_test) <- "integer"
for (nm in names(new_fams)) {
  x <- new_fams[[nm]]
  d <- max(abs(rv_fitness(x, K_test) - r_fitness(x, K_test)))
  record("formula", nm, d < 1e-12, sprintf("max |C++ - R| = %.2e over %d karyotypes (copy numbers 0-10, 1-8, near the founder)", d, nrow(K_test)))
}

# 2. strengths
for (fam in list(c("A", "8"), c("E", "40"), c("D", "strong"), c("P", "far"), c("T", "12"))) {
  x08 <- rv_landscape_new(fam[1], fam[2], 7100L, targets_table[3, ])
  s08 <- rv_landscape_at_strength(fam[1], fam[2], 7100L, targets_table, 0.8)
  keep08 <- identical(s08[names(x08)], x08) && s08$strength_ratio == 1
  for (w in c(0.2, 1.6)) {
    xw <- rv_landscape_at_strength(fam[1], fam[2], 7100L, targets_table, w)
    ratio <- targets_table$one_step_sd[targets_table$wavelength == w] / targets_table$one_step_sd[targets_table$wavelength == 0.8]
    F0 <- rv_fitness(x08, founder)
    dev <- max(abs((rv_fitness(xw, K_test) - F0) - ratio * (rv_fitness(x08, K_test) - F0)) / pmax(1, abs(rv_fitness(x08, K_test))))
    sd_ratio <- rv_one_step_sd(xw) / rv_one_step_sd(x08)
    record("strength", sprintf("%s-%s_w%s", fam[1], fam[2], w),
           keep08 && abs(rv_fitness(xw, founder) - F0) < 1e-12 && dev < 1e-12 && abs(sd_ratio - ratio) < 1e-10,
           sprintf("founder %.6f (0.8: %.6f); differences x %.4f, max rel. deviation %.1e; one-step sd ratio %.6f; at 0.8 parameters unchanged: %s",
                   rv_fitness(xw, founder), F0, ratio, dev, sd_ratio, keep08))
  }
}

# 3. limiting subunit
toy <- rv_landscape_empty("S", 2L)
toy <- rv_states_viability(toy, p_sub)
toy$sub_src <- c(1L, 2L)
toy$sub_cx <- c(1L, 1L)
toy$cx_weight <- 1
toy$cx_demand <- 4
toy$supply <- p_sub$supply
toy <- rv_score_to_rate(toy, p_sub)
ft <- rv_fitness(toy, rbind(c(2L, 2L), c(3L, 2L), c(2L, 3L), c(3L, 3L), c(4L, 4L), c(5L, 5L)))
record("subunit", "one_to_one_example", ft[2] == ft[1] && ft[4] > ft[3] && ft[3] == ft[1] && ft[6] == ft[5],
       sprintf("f(2,2) %.4f, f(3,2) %.4f (no gain), f(2,3) %.4f, f(3,3) %.4f (gain %.4f); saturation f(4,4) %.4f = f(5,5) %.4f",
               ft[1], ft[2], ft[3], ft[4], ft[4] - ft[3], ft[5], ft[6]))
for (nm in c("S-disjoint", "S-shared")) {
  x <- new_fams[[nm]]
  steps <- rv_one_step(founder[1L, ])
  eff <- rv_fitness(x, steps) - rv_fitness(x, founder)
  gains_neutral <- all(eff[1:22] == 0)
  is_src <- seq_len(22L) %in% x$sub_src
  loss_ok <- all(eff[22L + which(is_src)] < 0) && all(eff[22L + which(!is_src)] == 0)
  # the two sources of a 2-subunit complex, raised together: a gain
  j <- which(tabulate(x$sub_cx) == 2L)[1L]
  pair <- x$sub_src[x$sub_cx == j]
  k1 <- founder; k1[pair[1]] <- 3L
  k2 <- k1; k2[pair[2]] <- 3L
  all4 <- matrix(4L, 1L, 22L)
  all5 <- matrix(5L, 1L, 22L)
  record("subunit", nm, gains_neutral && loss_ok && rv_fitness(x, k1) == rv_fitness(x, founder) &&
           rv_fitness(x, k2) > rv_fitness(x, k1) && rv_fitness(x, all4) == rv_fitness(x, all5),
         sprintf("22 single gains neutral: %s; losses of the %d source chromosomes harmful, others neutral: %s; complex %d (chromosomes %d, %d): one gain %+.4f, both %+.4f; all 4 copies = all 5 copies = %.4f",
                 gains_neutral, sum(is_src), loss_ok, j, pair[1], pair[2], rv_fitness(x, k1) - rv_fitness(x, founder),
                 rv_fitness(x, k2) - rv_fitness(x, founder), rv_fitness(x, all4)))
}

# 4. competing peaks: enumeration of every shortest path, R formula
permutations <- function(v) {
  if (length(v) <= 1L) return(matrix(v, nrow = 1L))
  do.call(rbind, lapply(seq_along(v), function(i) cbind(v[i], permutations(v[-i]))))
}
path_fitness <- function(x, from, to) {
  diff <- which(from != to)
  P <- permutations(seq_along(diff))
  states <- as.matrix(expand.grid(rep(list(0:1), length(diff))))
  k <- matrix(from, nrow(states), 22L, byrow = TRUE)
  for (j in seq_along(diff)) k[states[, j] == 1L, diff[j]] <- to[diff[j]]
  f <- r_fitness(x, k)
  mask <- matrix(0, nrow(P), ncol(P) + 1L)
  for (s in seq_len(ncol(P))) mask[, s + 1L] <- mask[, s] + 2^(P[, s] - 1)
  matrix(f[mask + 1], nrow = nrow(P))  # one row per path: fitness along it
}
for (nm in c("P-near", "P-far")) {
  for (w in c(0.8, 0.2, 1.6)) {
    x <- if (w == 0.8) new_fams[[nm]] else rv_landscape_at_strength("P", sub("P-", "", nm), 7001L + (nm == "P-far"), targets_table, w)
    p1 <- as.integer(x$centroids[1, ])
    p2 <- as.integer(x$centroids[2, ])
    between <- path_fitness(x, p1, p2)
    barrier <- max(apply(between, 1, min))
    peaks <- r_fitness(x, rbind(p1, p2))
    rising <- all(vapply(list(p1, p2), function(p) all(apply(path_fitness(x, founder[1L, ], p), 1, function(v) all(diff(v) > 0))),
                         logical(1)))
    tops <- all(vapply(list(p1, p2), function(p) all(r_fitness(x, rv_one_step(p)) < r_fitness(x, matrix(p, 1L))), logical(1)))
    geo <- rv_peaks_geometry(x)
    record("peaks", sprintf("%s_w%s", nm, w),
           min(peaks) - barrier > 0 && rising && tops && abs(geo$barrier - barrier) < 1e-12,
           sprintf("separation %d; peaks %.4f/%.4f, founder %.4f, barrier %.4f over %d paths: valley %.4f (%.2f one-step sd); all %d+%d paths from the founder rise: %s; peaks local maxima: %s; rv_peaks_geometry agrees: %s",
                   sum(p1 != p2), peaks[1], peaks[2], r_fitness(x, founder), barrier, nrow(between), min(peaks) - barrier,
                   (min(peaks) - barrier) / rv_one_step_sd(x), factorial(sum(p1 != 2)), factorial(sum(p2 != 2)), rising, tops,
                   abs(geo$barrier - barrier) < 1e-12))
  }
}

# 5. three-way epistasis
for (nm in c("T-4", "T-12")) {
  x <- new_fams[[nm]]
  background <- x
  background$trip_b <- 0 * x$trip_b
  ok <- TRUE
  n_cases <- 0L
  for (t in seq_along(x$trip_b)) {
    for (subset in list(1L, 2L, 3L, 1:2, c(1L, 3L), 2:3, 1:3)) {
      k <- founder
      k[x$trip_c[subset, t]] <- k[x$trip_c[subset, t]] + x$trip_d[subset, t]
      extra <- rv_fitness(x, k) - rv_fitness(background, k)
      # all three events: (A + b) - A equals b up to rounding; fewer: exactly 0
      ok <- ok && (if (length(subset) == 3L) abs(extra - x$trip_b[t]) < 1e-12 else extra == 0)
      n_cases <- n_cases + 1L
    }
  }
  extra_any <- rv_fitness(x, K_test) - rv_fitness(background, K_test)
  complete <- vapply(seq_along(x$trip_b), function(t)
    rowSums((K_test[, x$trip_c[, t], drop = FALSE] - 2) * matrix(x$trip_d[, t], nrow(K_test), 3L, byrow = TRUE) >= 1) == 3L,
    logical(nrow(K_test)))
  none <- rowSums(matrix(complete, nrow = nrow(K_test))) == 0L
  record("threeway", nm, ok && all(extra_any[none] == 0),
         sprintf("%d triplets x 7 event subsets (%d cases): b only with all three events: %s; random karyotypes without a complete triplet: %d, all with zero contribution: %s",
                 length(x$trip_b), n_cases, ok, sum(none), all(extra_any[none] == 0)))
}

# 6. viability of K and S (decision D1)
for (nm in c("K-k1", "K-k4", "S-disjoint", "S-shared")) {
  x <- new_fams[[nm]]
  bad <- rbind(replace(founder, 3L, 0L), replace(founder, 3L, 9L), replace(founder, 5L, 10L))
  good <- rbind(replace(founder, 3L, 1L), replace(founder, 3L, 8L), K_in[1:100, ])
  record("viability", nm, !any(rv_viable(x, bad)) && all(rv_fitness(x, bad) == 0) && all(rv_viable(x, good)) && all(rv_fitness(x, good) > 0),
         "copy number 0, 9 or 10 on any chromosome: not viable, fitness 0; copy numbers 1-8: viable, fitness > 0")
}
parent <- c(8L, 8L, 8L, 1L, 1L, 1L, rep(2L, 16L))
plabel <- paste(parent, collapse = ".")
one_step <- function(sim, landscape) {
  abm <- rv_abm_settings(delta_t = 1, max_pop = 0, karst_min_cn = 0L, karst_max_cn = 20L)  # only the landscape's rule
  rv_sim_run(sim, landscape, stats::setNames(2e5, plabel), beta = 0.05, seed = 17L, record_days = 1, abm = abm)$snapshots[[1L]]
}
for (sim in c("abm_alfak", "abm_karst")) {
  ranges <- vapply(c("K-k4", "S-shared"), function(nm) {
    km <- rv_parse_karyotypes(names(one_step(sim, new_fams[[nm]])))
    c(min(km), max(km), nrow(km))
  }, numeric(3))
  flat <- rv_parse_karyotypes(names(one_step(sim, rv_landscape_flat(targets))))
  record("viability", paste0("simulator_", sim), all(ranges[1, ] >= 1) && all(ranges[2, ] <= 8) && all(ranges[3, ] > 50),
         sprintf("one step from %s (beta 0.05, 2e5 cells; simulator's own bounds relaxed for KARST's ABM): K-k4 %d..%d (%d karyotypes), S-shared %d..%d (%d); flat landscape for contrast %d..%d",
                 plabel, ranges[1, 1], ranges[2, 1], ranges[3, 1], ranges[1, 2], ranges[2, 2], ranges[3, 2], min(flat), max(flat)))
}

# 7. the simulators use the new families' fitness
for (nm in names(new_fams)) {
  x <- new_fams[[nm]]
  k <- if (x$family == "P") as.integer(x$centroids[1, ]) else replace(founder[1L, ], 4L, 3L)
  f <- rv_fitness(x, matrix(k, 1L))
  want <- (1 + f * 0.1)^10
  got <- vapply(c("abm_alfak", "abm_karst"), function(sim) {
    run <- rv_sim_run(sim, x, stats::setNames(1e6, paste(k, collapse = ".")), beta = 0, seed = 23L, record_days = 1,
                      abm = rv_abm_settings(delta_t = 0.1, max_pop = 0))
    sum(run$snapshots[[1L]]) / 1e6
  }, numeric(1))
  record("simulators", nm, all(abs(got / want - 1) < 5e-3),
         sprintf("f = %.4f; growth over 10 steps of 0.1 day: alfak %.4f, KARST %.4f, (1 + f dt)^10 = %.4f", f, got[1], got[2], want))
}

# --- Summary: the founder's one-step effects -------------------------------------
summ <- list()
add_summary <- function(label, x, wavelength) {
  steps <- rv_one_step(founder[1L, ])
  viable <- rv_viable(x, steps) & rowSums(steps < 1L) == 0L
  eff <- rv_fitness(x, steps) - rv_fitness(x, founder)
  summ[[length(summ) + 1L]] <<- data.frame(
    condition = label, family = x$family, reference_grf_wavelength = wavelength,
    founder_fitness = rv_fitness(x, founder), one_step_sd = stats::sd(eff), one_step_mean = mean(eff),
    one_step_min = min(eff), one_step_max = max(eff), beneficial = sum(eff > 1e-12), neutral = sum(abs(eff) <= 1e-12),
    viable_neighbours = sum(viable), nonpositive_viable = sum(viable & rv_fitness(x, steps) <= 0),
    valley_depth = if (x$family == "P") rv_peaks_geometry(x)$valley_depth else NA_real_)
}
for (fam in list(c("A", "3"), c("A", "8"), c("E", "10"), c("E", "40"), c("D", "weak"), c("D", "strong"), c("P", "near"),
                 c("P", "far"), c("T", "4"), c("T", "12"))) {
  for (w in c(0.2, 0.4, 0.8, 1.6)) add_summary(paste(fam, collapse = "-"), rv_landscape_at_strength(fam[1], fam[2], 7200L, targets_table, w), w)
}
for (nm in c("K-k1", "K-k4", "S-disjoint", "S-shared")) add_summary(nm, new_fams[[nm]], NA_real_)
for (w in c(0.2, 0.4, 0.8, 1.6)) add_summary("G", rv_landscape_new("G", w, 7300L, NULL), w)  # native GRF, as U0

res <- do.call(rbind, checks)
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
utils::write.table(res, file.path(out_dir, "g3_expansion.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(do.call(rbind, summ), file.path(out_dir, "g3_expansion_summary.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(reg, file.path(out_dir, "g3_expansion_regression.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
cat(sprintf("%d checks, %d failed\n", nrow(res), sum(!res$passed)))
cat(if (any(!res$passed)) "G3-expansion FAIL\n" else "G3-expansion PASS\n")
if (any(!res$passed)) quit(status = 1L)
