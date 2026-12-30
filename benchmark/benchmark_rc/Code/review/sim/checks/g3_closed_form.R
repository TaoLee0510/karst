# Gate G3 (sim/README.md): both simulators against results known in closed
# form, including the round's extensions. Deviations that follow from alfak's
# own rules are expected and listed, not failures.
#
#   Rscript sim/checks/g3_closed_form.R OUT_DIR
#
# 1. Daughter karyotypes of one step follow the single-chromosome
#    missegregation kernel (uniform rate; and rates per chromosome).
# 2. Mean growth per step: KARST's ABM 1 + f dt exactly; alfak's ABM
#    1 + f dt (1 - beta), because each step it also removes a
#    Binomial(divisions, beta) number of cells (sim/README.md, "alfak's
#    extra loss"); both checked.
# 3. Viability: no daughter below a chromosome's min_cn (family D's lethal
#    monosomies) and, for alfak's ABM, none with a zero copy; KARST's ABM keeps
#    copy numbers in 1..8.
# 4. The families' fitness in landscape.h equals an independent R formula.
# 5. Passages: thinning when the population exceeds the cap, to about 1%,
#    and the passage record is the population before thinning.
# Writes OUT_DIR/g3_closed_form.tsv; exits with status 1 on an unexpected
# failure.
args <- commandArgs(trailingOnly = TRUE)
out_dir <- args[[1L]]
home <- Sys.getenv("ROUND_HOME")
source(file.path(home, "sim", "sim_api.R"))
rv_load_simulators(file.path(tempdir(), "g3_build"))
checks <- list()
record <- function(simulator, name, passed, detail, expected = TRUE) {
  checks[[length(checks) + 1L]] <<- data.frame(simulator = simulator, check = name, passed = isTRUE(passed),
                                               expected = expected, detail = detail)
  cat(sprintf("[%s] %-10s %s: %s\n", if (isTRUE(passed) == expected) "ok" else "XX", simulator, name, detail))
}

# Single-chromosome kernel: a daughter of a parent with i copies gets
# i + (plus - minus), each of e ~ Bin(i, beta) missegregating copies being +1
# or -1 with probability 1/2.
pij <- function(i, j, beta) {
  e <- 0:i
  sum(stats::dbinom(e, i, beta) * vapply(e, function(ee) {
    plus <- (j - i + ee) / 2
    if (plus != round(plus) || plus < 0 || plus > ee) 0 else stats::dbinom(plus, ee, 0.5)
  }, numeric(1)))
}
kernel <- function(parent, child, beta) prod(mapply(pij, parent, child, beta))

n_chr <- 4L
targets <- data.frame(founder_fitness = 0.5, one_step_sd = 0.05, one_step_abs = 0.04)
flat <- rv_landscape_flat(targets, n_chr)
parent <- c(2L, 3L, 1L, 2L)
plabel <- paste(parent, collapse = ".")
one_step <- function(simulator, beta, n, seed, beta_chr = NULL, landscape = flat, dt = 1) {
  abm <- rv_abm_settings(delta_t = dt, max_pop = 0, karst_min_cn = 0L, karst_max_cn = 20L)
  rv_sim_run(simulator, landscape, stats::setNames(n, plabel), beta = beta, seed = seed,
             record_days = dt, beta_chr = beta_chr, abm = abm)$snapshots[[1L]]
}

for (sim in c("abm_alfak", "abm_karst")) {
  # 1. kernel, uniform and per chromosome (fitness 0.5, dt 1: half divide)
  for (case in c("uniform", "per_chromosome")) {
    bvec <- if (case == "uniform") rep(0.01, n_chr) else c(0.02, 0.005, 0.01, 0.03)
    n <- if (sim == "abm_alfak") 4e6 else 2e7
    after <- one_step(sim, beta = 0.01, n = n, seed = 11, beta_chr = if (case == "uniform") NULL else bvec)
    kids <- setdiff(names(after), plabel)
    km <- rv_parse_karyotypes(kids)
    keep <- apply(km, 1, function(x) all(x >= 1))
    km <- km[keep, , drop = FALSE]
    divisions <- 0.5 * n
    expected <- 2 * divisions * apply(km, 1, function(x) kernel(parent, x, bvec))
    big <- expected >= 50
    z <- (after[rownames(km)][big] - expected[big]) / sqrt(expected[big])
    record(sim, paste0("kernel_", case), max(abs(z)) < 4.5 && abs(mean(z)) < 4.5 / sqrt(sum(big)),
           sprintf("%d daughter types with expected >= 50; max |z| %.2f, mean z %.3f", sum(big), max(abs(z)), mean(z)))
  }
  # 2. growth over 50 steps of 0.1 day without passaging
  beta <- if (sim == "abm_alfak") 0.01 else 0
  grown <- rv_sim_run(sim, rv_landscape_flat(targets, 1L), c(`3` = 1e6), beta = beta, seed = 13,
                      record_days = 5, abm = rv_abm_settings(delta_t = 0.1, max_pop = 0, karst_min_cn = 0L,
                                                             karst_max_cn = 20L))$snapshots[[1L]]
  f <- 0.5
  if (sim == "abm_karst") {
    want <- (1 + f * 0.1)^50
    record(sim, "growth", abs(sum(grown) / 1e6 / want - 1) < 5e-3,
           sprintf("growth factor %.4f, expected (1 + f dt)^50 = %.4f", sum(grown) / 1e6, want))
  } else {
    # one chromosome with 3 copies, beta 0.01: daughters with a zero copy die;
    # survival per division ~ 1 - P(child 0 copies); with the extra loss
    surv <- pij(3, 3, beta) + sum(vapply(c(1, 2, 4, 5, 6), function(j) pij(3, j, beta), numeric(1)))
    want_extra <- (1 + f * 0.1 * (2 * surv - 1) - f * 0.1 * beta)^50
    want_plain <- (1 + f * 0.1 * (2 * surv - 1))^50
    got <- sum(grown) / 1e6
    record(sim, "growth_with_extra_loss", abs(got / want_extra - 1) < 5e-3,
           sprintf("growth factor %.5f; with the extra loss %.5f, without %.5f", got, want_extra, want_plain))
  }
  # 3. viability with family D's lethal monosomies
  dl <- rv_landscape_empty("D", n_chr)
  dl$f0 <- 0.5
  dl$scale <- 0.1
  dl$min_cn <- c(2L, 1L, 1L, 1L)
  after <- one_step(sim, beta = 0.05, n = 2e6, seed = 17, landscape = dl, dt = 1)
  km <- rv_parse_karyotypes(names(after))
  record(sim, "viability_min_cn", all(km[, 1] >= 2) && all(km >= 1),
         sprintf("chromosome 1 range %d..%d (min_cn 2), overall min %d", min(km[, 1]), max(km[, 1]), min(km)))
  # 5. passages
  run <- rv_sim_run(sim, rv_landscape_flat(targets, n_chr), stats::setNames(5e4, "2.2.2.2"), beta = 5e-5, seed = 19,
                    record_days = 30, passages_until = 30, abm = rv_abm_settings(max_pop = 2e6))
  p <- run$passages
  pre <- vapply(run$passage_snapshots, sum, numeric(1))
  record(sim, "passages", nrow(p) >= 2 && all(p$total_before > 2e6) && all(abs(p$total_after / p$total_before - 0.01) < 0.002) &&
           isTRUE(all.equal(unname(pre), p$total_before[seq_along(pre)])),
         sprintf("%d passages; after/before %.4f-%.4f; records = totals before thinning: %s", nrow(p),
                 min(p$total_after / p$total_before), max(p$total_after / p$total_before),
                 isTRUE(all.equal(unname(pre), p$total_before[seq_along(pre)]))))
}

# 4. families against independent R formulas
set.seed(3)
targets22 <- data.frame(founder_fitness = 0.55, one_step_sd = 0.06, one_step_abs = 0.045)
K <- matrix(sample(1:5, 22 * 300, replace = TRUE), ncol = 22)
r_fitness <- function(x, k) {
  switch(x$family,
         G = rv_grf_fitness_r(k, x$centroids, x$lambda),
         A = x$f0 - x$scale * as.vector(((t(k) - x$optimum)^2 * x$weight) |> colSums()),
         E = x$f0 - x$scale * as.vector(((t(k) - x$optimum)^2 * x$weight) |> colSums()) +
           as.vector((k[, x$pair_i, drop = FALSE] - 2) * (k[, x$pair_j, drop = FALSE] - 2)) |>
           matrix(nrow = nrow(k)) |> sweep(2, x$pair_b, "*") |> rowSums(),
         D = {
           p <- as.vector(k %*% x$weight) / sum(x$weight)
           rel <- k / p - 1
           x$f0 - x$scale * as.vector(rel^2 %*% x$weight) + as.vector(rel %*% x$bonus)
         },
         N = rep(x$f0, nrow(k)))
}
fams <- list(G = rv_landscape_grf(31L, 0.8), A = rv_landscape_additive(32L, 8L, targets22),
             E = rv_landscape_epistatic(33L, 40L, targets22), D = rv_landscape_dosage(34L, "strong", targets22),
             N = rv_landscape_flat(targets22))
for (nm in names(fams)) {
  d <- max(abs(rv_fitness(fams[[nm]], K) - r_fitness(fams[[nm]], K)))
  record("landscape", paste0("family_", nm), d < 1e-10, sprintf("max |C++ - R| = %.2e over 300 karyotypes", d))
}
founder <- matrix(rep(2L, 22), nrow = 1L)
for (nm in c("A", "E", "D")) {
  x <- fams[[nm]]
  record("landscape", paste0("scale_", nm),
         abs(rv_fitness(x, founder) - targets22$founder_fitness) < 1e-12 &&
           (nm == "D" || abs(rv_one_step_sd(x) - targets22$one_step_sd) < 1e-12),
         sprintf("founder %.4f (target %.4f), one-step sd %.4f (target %.4f)", rv_fitness(x, founder),
                 targets22$founder_fitness, rv_one_step_sd(x), targets22$one_step_sd))
}

res <- do.call(rbind, checks)
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
utils::write.table(res, file.path(out_dir, "g3_closed_form.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
bad <- res$passed != res$expected
cat(if (any(bad)) "G3 FAIL\n" else "G3 PASS\n")
if (any(bad)) quit(status = 1L)
