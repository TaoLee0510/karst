# Step 09 (RED, one job after the last lock and the collect): independent rechecks.
#   Rscript scripts/s09_recheck.R ORIGIN_A ORIGIN_B SMAX
# 1. Complete target, two propagators: ORIGIN_A is rerun from its frozen input with AB seeds 1..SMAX
#    and DA, for K and N. The reruns must equal the locked files; AB seeds 1-3 are also run with the
#    image's alfakR::run_karyotype_abm. Each target row is then scored by a separate scorer written
#    here (full Q vector over E plus OTHER, counts read straight from the TTR targets.rds); the
#    local step compares these values with scores/paired_rows.tsv.
# 2. One bottleneck event: the FB seed-1 K dump of ORIGIN_A (state before the first common
#    dilution) is thinned 2000 times with rbinom; per expected-survivor bin, the simulated mean
#    number of lost types must match sum((1 - r)^n), and the event logged by the run must lie inside
#    the simulated distribution.
# 3. Another source: ORIGIN_B is rerun with FL seed 2 and AB seed 2 (K and N) and DF, and compared
#    with the locked files.
# 4. Frozen inputs of every main origin are rehashed from the OLD fitness files (read-only root).
# Output RUN_RESULTS/qa/recheck.rds
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_kernels()
cfg <- jsonlite::fromJSON(file.path(run_code, "manifest", "config.json"))
args <- commandArgs(TRUE); A <- args[[1]]; B <- args[[2]]; SMAX <- as.integer(args[[3]])
a <- cfg$abm
ld <- function(id) readRDS(file.path(run_results, "inventory", "frozen", "main", paste0(id, ".rds")))
locked <- function(arm, id, me, s) readRDS(file.path(run_results, "predictions", arm, "main", id, me, sprintf("seed_%02d.rds", s)))
locked_det <- function(id) readRDS(file.path(run_results, "predictions", "det", "main", paste0(id, ".rds")))
run_rand <- function(z, me, arm, s, sched = NULL) {
  rates <- if (me == "K") z$rates_K else rep(z$N_const, length(z$E)); fmap <- stats::setNames(as.list(rates), z$E)
  rec <- as.integer(round(z$days / a$dt)); spec <- list(AB = c(0, 0), FB = c(1, 0), FL = c(1, 1))[[arm]]
  fs <- if (spec[1] == 1) as.integer(sched$step) else integer(0); fr <- if (spec[1] == 1) as.numeric(sched$r) else numeric(0)
  o <- fp_run_abm(z$init_list, fmap, a$beta, a$dt, as.integer(max(rec)), a$max_pop, a$cull, as.integer(a$record_interval), s,
                  matrix(numeric(0), 0, 0), NA_real_, as.integer(spec[1]), fs, fr, as.integer(spec[2]),
                  as.integer(cfg$seeds$lowvar_offset + s), TRUE, -1L, cfg$tech_cap)
  freq <- lapply(as.character(rec), function(st) { v <- o$records[[st]]; if (is.null(v) || !length(v) || sum(v) <= 0) numeric(0) else v / sum(v) })
  list(freq = stats::setNames(freq, z$days), events = o$events, tech_cap_hit = o$tech_cap_hit, fmap = fmap, rec = rec)
}
run_det <- function(z, me, mode, sched = NULL) {
  rates <- if (me == "K") z$rates_K else rep(z$N_const, length(z$E)); rec <- as.integer(round(z$days / a$dt))
  o <- fp_det_run(z$E, rates, as.numeric(z$init_vec), a$beta, a$dt, as.integer(max(rec)), rec, mode, a$max_pop, a$cull,
                  if (mode == 1L) as.integer(sched$step) else integer(0), if (mode == 1L) as.numeric(sched$r) else numeric(0), 0L, 1L)
  lapply(o$freq, function(v) { k <- which(v >= 1e-16); stats::setNames(v[k], z$E[k]) })
}
same_freq <- function(x, y) { if (length(x) != length(y)) return(FALSE)
  all(vapply(seq_along(x), function(i) { p <- x[[i]]; q <- y[[i]]; k <- union(names(p), names(q)); if (!length(k)) return(TRUE)
    p <- p[k]; q <- q[k]; p[is.na(p)] <- 0; q[is.na(q)] <- 0; max(abs(p - q)) <= 1e-12 }, TRUE)) }
out <- list(origin_A = A, origin_B = B, seeds = SMAX)
## ---- 1. complete target under AB and DA ----
zA <- ld(A); dA <- locked_det(A)
ab <- list(); da <- list(); cmpA <- list()
for (me in c("K", "N")) {
  ab[[me]] <- lapply(seq_len(SMAX), function(s) run_rand(zA, me, "AB", s))
  cmpA[[length(cmpA) + 1L]] <- data.frame(part = "1", origin = A, method = me, arm = "AB", seeds = SMAX,
    identical_to_locked = all(vapply(seq_len(SMAX), function(s) same_freq(ab[[me]][[s]]$freq, locked("AB", A, me, s)$freq), TRUE)),
    native_alfakR_seeds_1_3 = all(vapply(seq_len(min(3L, SMAX)), function(s) { r <- ab[[me]][[s]]
      nat <- alfakR:::run_karyotype_abm(zA$init_list, r$fmap, a$beta, a$dt, as.integer(max(r$rec)), a$max_pop, a$cull, as.integer(a$record_interval),
                                         s, matrix(numeric(0), 0, 0), NA_real_)
      same_freq(lapply(as.character(r$rec), function(st) { v <- nat[[st]]; v / sum(v) }), unname(r$freq)) }, TRUE)))
  da[[me]] <- run_det(zA, me, 0L)
  lf <- dA$runs$DA[[me]]$freq; lf <- lapply(lf, function(v) v / sum(v)); nf <- lapply(da[[me]], function(v) v / sum(v))
  cmpA[[length(cmpA) + 1L]] <- data.frame(part = "1", origin = A, method = me, arm = "DA", seeds = NA, identical_to_locked = same_freq(unname(nf), unname(lf)),
                                          native_alfakR_seeds_1_3 = NA)
}
# separate scorer: full Q over E and OTHER
tc <- readRDS(file.path(ttr_results, "p1", "inventory", "targets.rds"))
tg <- readRDS(file.path(run_results, "inventory", "targets.rds")); tg <- tg[tg$set == "main" & tg$traj_id == A, ]
folds <- utils::read.delim(file.path(run_code, "inputs", "ttr_folds.tsv"), stringsAsFactors = FALSE); piA <- folds$pi[folds$source == zA$source]
nE <- length(zA$E)
score_full <- function(p, y) {   # p: named forecast over any labels (sum 1); y: named observed counts
  pE <- numeric(nE); names(pE) <- zA$E; inE <- intersect(names(p), zA$E); pE[inE] <- p[inE]; u <- 1 - sum(pE)
  QE <- (1 - piA) * (0.99 * pE + 0.01 / nE); QO <- piA + (1 - piA) * 0.99 * max(u, 0)
  stopifnot(abs(sum(QE) + QO - 1) < 1e-9)
  yin <- y[names(y) %in% zA$E]; yo <- sum(y) - sum(yin)
  (sum(yin * log(QE[names(yin)])) + (if (yo > 0) yo * log(QO) else 0)) / sum(y)
}
mixture <- function(runs, day) { v <- lapply(runs, function(r) r$freq[[as.character(day)]]); k <- unique(unlist(lapply(v, names)))
  acc <- stats::setNames(numeric(length(k)), k); for (x in v) acc[names(x)] <- acc[names(x)] + x; acc / length(v) }
srows <- list()
for (i in seq_len(nrow(tg))) {
  uid <- tg$target_uid[i]; day <- tg$horizon_days[i]; y <- tc[[as.character(uid)]]$counts; st <- as.character(round(day / a$dt))
  rr <- data.frame(key = tg$key[i], target_uid = uid, days = day, main_pair = tg$main_pair[i], cells = sum(y))
  for (me in c("K", "N")) {
    rr[[paste0("L_", me, "_AB")]] <- score_full(mixture(ab[[me]], day), y)
    p <- da[[me]][[st]]; rr[[paste0("L_", me, "_DA")]] <- score_full(p / sum(p), y)
  }
  pc <- zA$C_counts / sum(zA$C_counts); rr$L_P <- score_full(pc, y)
  srows[[i]] <- rr
}
out$scores_A <- do.call(rbind, srows)
## ---- 2. one bottleneck event's survival distribution ----
fb <- locked("FB", A, "K", 1L)
if (length(fb$dump) && !is.null(fb$dump$counts)) {
  n <- as.numeric(fb$dump$counts); n <- n[n > 0]; stp <- fb$dump$step; r <- fb$schedule$r[match(stp, fb$schedule$step)]
  ev <- fb$events; j <- which(ev$step == stp)[1]
  bin <- ifelse(n * r < 1, "lt1", ifelse(n * r <= 10, "1_10", "gt10"))
  set.seed(4000001L)
  sim <- t(vapply(1:2000, function(k) { s <- stats::rbinom(length(n), n, r); c(total = sum(s), vapply(c("lt1", "1_10", "gt10"), function(b) sum(s[bin == b] == 0), 0)) }, numeric(4)))
  theo <- vapply(c("lt1", "1_10", "gt10"), function(b) sum((1 - r)^n[bin == b]), 0)
  logged <- c(total = ev$total_after_sampling[j], lt1 = ev$lost_exp_lt1[j], `1_10` = ev$lost_exp_1_10[j], gt10 = ev$lost_exp_gt10[j])
  q <- apply(sim, 2, stats::quantile, c(0.001, 0.999))
  out$survival <- data.frame(origin = A, method = "K", arm = "FB", seed = 1, step = stp, r = r, types = length(n), cells_before = sum(n),
    logged_total_before = ev$total_before[j], logged_types_before = ev$types_before[j],
    item = c("total", "lt1", "1_10", "gt10"), types_in_bin = c(length(n), as.numeric(table(factor(bin, c("lt1", "1_10", "gt10"))))),
    theory_mean = c(r * sum(n), theo), sim_mean = colMeans(sim), sim_sd = apply(sim, 2, stats::sd), sim_q001 = q[1, ], sim_q999 = q[2, ],
    logged = as.numeric(logged), logged_inside = as.numeric(logged) >= q[1, ] & as.numeric(logged) <= q[2, ])
} else out$survival <- data.frame(origin = A, note = "no dump (no common event before the last target day)")
## ---- 3. a trajectory of another source ----
zB <- ld(B); dB <- locked_det(B); cmpB <- list()
for (me in c("K", "N")) {
  fl <- run_rand(zB, me, "FL", 2L, dB$schedule); lb <- locked("FL", B, me, 2L)
  cmpB[[length(cmpB) + 1L]] <- data.frame(part = "3", origin = B, method = me, arm = "FL", seeds = 2, identical_to_locked = same_freq(fl$freq, lb$freq) && identical(fl$tech_cap_hit, lb$tech_cap_hit), native_alfakR_seeds_1_3 = NA)
  ab2 <- run_rand(zB, me, "AB", 2L)
  cmpB[[length(cmpB) + 1L]] <- data.frame(part = "3", origin = B, method = me, arm = "AB", seeds = 2, identical_to_locked = same_freq(ab2$freq, locked("AB", B, me, 2L)$freq), native_alfakR_seeds_1_3 = NA)
  df <- run_det(zB, me, 1L, dB$schedule)
  cmpB[[length(cmpB) + 1L]] <- data.frame(part = "3", origin = B, method = me, arm = "DF", seeds = NA,
    identical_to_locked = same_freq(unname(lapply(df, function(v) v / sum(v))), unname(lapply(dB$runs$DF[[me]]$freq, function(v) v / sum(v)))), native_alfakR_seeds_1_3 = NA)
}
out$reruns <- rbind(do.call(rbind, cmpA), do.call(rbind, cmpB))
## ---- 4. frozen inputs against the OLD fitness files ----
O <- readRDS(file.path(run_results, "inventory", "origins.rds")); O <- O[O$set == "main" & O$frozen_status == "ok", ]
out$frozen_vs_old <- do.call(rbind, lapply(O$traj_id, function(id) { z <- ld(id); f <- readRDS(file.path(old_results, "p1", "fits", id, "fitness_K.rds"))
  data.frame(traj_id = id, E = identical(obj_hash(f$E), z$hashes[["E"]]), K = identical(obj_hash(signif(f$mean, 15)), z$hashes[["K"]]),
             N = identical(obj_hash(signif(f$N_const, 15)), z$hashes[["N"]]), old_mtime = format(file.mtime(file.path(old_results, "p1", "fits", id, "fitness_K.rds")))) }))
run_save_rds(out, file.path(run_results, "qa", "recheck.rds"))
print(out$reruns); print(out$survival); print(colSums(!out$frozen_vs_old[, c("E", "K", "N")]))
