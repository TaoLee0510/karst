# Part E, step E2 (first half): family qualification from the true landscapes
# only, before any population or fit (PLAN_E.md, E2). Per landscape and
# generator:
#   founder fitness; the founder's 44 one-step effects (sd, quantiles, share
#   > 0, share exactly 0 = plateau); viable shares and shares with f <= 0 among
#   the one- and two-step neighbours; whether the founder is a local peak;
#   fitness correlation by karyotype distance d = 1..6 (pairs x, y with y
#   d single-copy changes on distinct chromosomes from x; x a random walk of
#   0-4 steps from the founder; 400 pairs per d, viable pairs only); the
#   share of local peaks and of zero-effect steps among the walk points.
# Generators differ in their copy-number caps: ABM-Karst 1-8, ABM-alfak 0
# lethal and no upper cap; both also apply the landscape's own viability
# (min_cn, max_cn of D, K, S). GRF's last floating-point digit follows the
# generator (rv_grf_style).
#
#   Rscript expansion/qualify/10_landscape_metrics.R [CONDITION_ID ...]   (cwd ROUND_HOME)
#
# Reads  BENCH_HOME/Results/expansion/design/{landscapes.tsv, landscapes/<id>.rds}
#        (each object's landscape_id, landscape_seed and design_sha256 are checked)
# Writes BENCH_HOME/Results/expansion/qualify/landscape/<condition_id>.tsv (+ .prov.tsv)
# cor_note says why a distance correlation is NA (constant fitness, e.g. N
# flat; or fewer than 20 viable pairs).
# Sampling is seeded per landscape and generator from its identity
# (rc_seed_of("expansion_qualify|<landscape_id>|<simulator>")), so results do
# not depend on how conditions are grouped into jobs.
# Exploration replicates only: the sealed landscapes are not inspected before
# the sealed split is opened (PLAN_E.md, E11).
args <- commandArgs(trailingOnly = TRUE)
source(file.path(Sys.getenv("BENCH_HOME"), "Code", "expansion", "lib", "ex_lib.R"))
P <- ex_paths()
home <- P$home
design <- P$design
out <- file.path(P$qualify, "landscape")
if (!exists("rc_seed_of", mode = "function")) stop("rc_seed_of() missing: run through round_rscript", call. = FALSE)
ex_require_rvsim()
source(file.path(home, "sim", "sim_api.R"))
rv_load_simulators()
design_file <- file.path(design, "landscapes.tsv")
design_sha <- unname(ex_sha256(design_file))
land <- utils::read.delim(design_file, stringsAsFactors = FALSE,
                          colClasses = c(level = "character", strength = "character"))
conditions <- if (length(args)) args else unique(land$condition_id)
if (!all(conditions %in% land$condition_id))
  stop("Unknown condition: ", paste(setdiff(conditions, land$condition_id), collapse = ", "), call. = FALSE)
dir.create(out, recursive = TRUE, showWarnings = FALSE)

N_CHR <- 22L
founder <- rep(2L, N_CHR)
caps <- list(abm_karst = c(1L, 8L), abm_alfak = c(1L, .Machine$integer.max))
neighbours <- function(k) unique(rv_one_step(k))
viable <- function(x, k, sim) {
  k <- matrix(as.integer(k), ncol = N_CHR)
  in_cap <- apply(k, 1L, function(r) all(r >= caps[[sim]][1L] & r <= caps[[sim]][2L]))
  in_cap & as.logical(rv_viable(x, k))
}
key_of <- function(k) apply(matrix(k, ncol = N_CHR), 1L, paste, collapse = ".")
walk <- function(n) {
  k <- founder
  for (s in seq_len(n)) { c <- sample.int(N_CHR, 1L); k[c] <- k[c] + sample(c(-1L, 1L), 1L) }
  k
}
away <- function(k, d) {
  c <- sample.int(N_CHR, d)
  k[c] <- k[c] + sample(c(-1L, 1L), d, replace = TRUE)
  k
}
metrics <- function(x, sim) {
  style <- rv_grf_style(sim)
  fit <- function(k) rv_fitness(x, matrix(as.integer(k), ncol = N_CHR), style)
  f0 <- fit(founder)
  n1 <- matrix(rv_one_step(founder), ncol = N_CHR)
  v1 <- viable(x, n1, sim); f1 <- fit(n1)
  e1 <- f1 - f0
  n2 <- do.call(rbind, lapply(seq_len(nrow(n1)), function(i) rv_one_step(n1[i, ])))
  n2 <- unique(n2)
  n2 <- n2[!(key_of(n2) %in% c(key_of(founder), key_of(n1))), , drop = FALSE]
  v2 <- viable(x, n2, sim); f2 <- fit(n2)
  set.seed(rc_seed_of(paste("expansion_qualify", x$landscape_id, sim, sep = "|")))
  notes <- character(0)
  cors <- vapply(1:6, function(d) {
    pairs <- replicate(400L, { a <- walk(sample(0:4, 1L)); c(a, away(a, d)) })
    a <- t(pairs[seq_len(N_CHR), , drop = FALSE]); b <- t(pairs[N_CHR + seq_len(N_CHR), , drop = FALSE])
    ok <- viable(x, a, sim) & viable(x, b, sim)
    if (sum(ok) < 20L) { notes <<- c(notes, sprintf("d%d: %d viable pairs", d, sum(ok))); return(NA_real_) }
    fa <- fit(a[ok, , drop = FALSE]); fb <- fit(b[ok, , drop = FALSE])
    if (stats::sd(fa) == 0 || stats::sd(fb) == 0) { notes <<- c(notes, sprintf("d%d: constant fitness", d)); return(NA_real_) }
    stats::cor(fa, fb)
  }, numeric(1))
  pts <- t(replicate(200L, walk(sample(0:4, 1L))))
  pts <- pts[viable(x, pts, sim), , drop = FALSE]
  peak <- zero <- numeric(0)
  for (i in seq_len(nrow(pts))) {
    nb <- matrix(rv_one_step(pts[i, ]), ncol = N_CHR)
    nb <- nb[viable(x, nb, sim), , drop = FALSE]
    fp <- fit(pts[i, ]); fn <- fit(nb)
    peak <- c(peak, all(fn < fp))
    zero <- c(zero, mean(abs(fn - fp) <= 1e-12 * max(1, abs(fp))))
  }
  q <- stats::quantile(e1[v1], c(0.05, 0.25, 0.5, 0.75, 0.95), names = FALSE)
  data.frame(founder_fitness = f0, one_step_sd = stats::sd(e1[v1]),
             one_step_q05 = q[1], one_step_q25 = q[2], one_step_q50 = q[3], one_step_q75 = q[4], one_step_q95 = q[5],
             one_step_share_up = mean(e1[v1] > 0), one_step_share_zero = mean(abs(e1[v1]) <= 1e-12 * max(1, abs(f0))),
             viable_1 = mean(v1), f_le0_1 = mean(f1[v1] <= 0), n_two_step = nrow(n2), viable_2 = mean(v2),
             f_le0_2 = mean(f2[v2] <= 0), founder_local_peak = all(f1[v1] < f0),
             cor_d1 = cors[1], cor_d2 = cors[2], cor_d3 = cors[3], cor_d4 = cors[4], cor_d5 = cors[5], cor_d6 = cors[6],
             cor_note = if (length(notes)) paste(notes, collapse = "; ") else "",
             walk_points = nrow(pts), walk_local_peak = if (length(peak)) mean(peak) else NA_real_,
             walk_zero_steps = if (length(zero)) mean(zero) else NA_real_)
}

for (cd in conditions) {
  ids <- land$landscape_id[land$condition_id == cd & land$split == "explore"]
  stopifnot(length(ids) == 15L)
  rows <- list()
  for (id in ids) {
    x <- readRDS(file.path(design, "landscapes", paste0(id, ".rds")))
    r <- land[land$landscape_id == id, ]
    if (!identical(x$landscape_id, id) || !identical(as.numeric(x$landscape_seed), as.numeric(r$landscape_seed)) ||
        !identical(x$design_sha256, design_sha))
      stop("landscape ", id, " was not built from the current design (id, seed or design sha256 differ)", call. = FALSE)
    for (sim in names(caps)) rows[[length(rows) + 1L]] <- cbind(
      data.frame(condition_id = cd, landscape_id = id, simulator = sim, family = r$family, level = r$level,
                 strength = r$strength, split = r$split, stringsAsFactors = FALSE), metrics(x, sim))
  }
  res <- do.call(rbind, rows)
  file <- file.path(out, paste0(cd, ".tsv"))
  ex_write_tsv(res, file)
  ex_prov(file, design_file)
  cat(sprintf("%s: %d rows\n", cd, nrow(res)))
}
