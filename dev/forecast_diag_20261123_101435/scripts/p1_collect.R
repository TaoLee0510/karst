# Steps 02-03 (and 04.1, 05 inputs), RED part: per trajectory, the full-
# distribution summaries of the OLD run's K, N and A (alfak) seed forecasts
# (OLD results/p1/forecasts/{K,N,A}_F1/<id>/seed_XX.rds, read only) on the
# report space E_AC + OTHER, for every future target (main and long windows)
# of the TTR inventory (read only).
#   Rscript scripts/p1_collect.R TASK_FILE ID        (task column: traj_id)
# Per method and seed block (all = 1-10, b1 = 1-5, b2 = 6-10; NULL unless every
# seed of the block is valid at that day) the seed-averaged distribution p
# (each seed normalised, labels merged), and from it:
#   q at the target's observed labels in E (scoring), q at the input's majors,
#   group masses g1 (majors), g2 (non-major, C > 0), g3a (non-major, C = 0, A > 0),
#   g3b (rest of E), u (outside E); low-ploidy mass in E;
#   TV between methods and blocks on E + OTHER (raw scale);
#   TV to the target's empirical composition on the raw scale and on the
#   scoring scale Q with the TTR fold pi of the trajectory's source.
# Group label counts and the number of low-ploidy labels of E are stored for
# the floor allocation. A dense check (full E vectors) of the sparse TV is run
# on the first target of every trajectory.
# Output RUN_RESULTS/p1_salehi/collect/<traj_id>.rds
# COLLECT_MODE=panel (step 04): the alfak panel instead -- this run's rebuilt input
# (p1_alfak/inputs) and this run's K, N, ALFAK forecasts (p1_alfak/forecasts; ALFAK is
# stored as method "A"); output RUN_RESULTS/p1_alfak/collect/<traj_id>.rds.
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_paper_helpers()
args <- commandArgs(TRUE)
task <- task_row(args[[1]], args[[2]])
id <- task$traj_id
mode <- Sys.getenv("COLLECT_MODE", "old")
stopifnot(mode %in% c("old", "panel"))
out_file <- file.path(run_results, if (mode == "panel") "p1_alfak" else "p1_salehi", "collect", paste0(id, ".rds"))
t_start <- proc.time()[["elapsed"]]
inv <- file.path(ttr_results, "p1", "inventory")
inp <- if (mode == "panel") readRDS(file.path(run_results, "p1_alfak", "inputs", paste0(id, ".rds"))) else readRDS(file.path(inv, "inputs_two_point.rds"))[[id]]
tc <- readRDS(file.path(inv, "targets.rds"))
ft <- utils::read.delim(file.path(inv, "future_targets.tsv"), stringsAsFactors = FALSE)
ft <- ft[ft$traj_id == id & ft$target_status == "ok" & ft$window %in% c("main", "long"), ]
ft <- ft[!duplicated(ft$target_uid), ]
folds <- utils::read.delim(file.path(run_code, "inputs", "ttr_folds.tsv"), stringsAsFactors = FALSE)
src <- ft$source[1]
pi_fold <- folds$pi[folds$source == src]
stopifnot(length(pi_fold) == 1L, is.finite(pi_fold))
x <- as.matrix(inp$x); storage.mode(x) <- "double"
E <- align_list(x)$E
nE <- length(E)
cA <- canon_counts(x[, 1], rownames(x)); cC <- canon_counts(x[, ncol(x)], rownames(x))
pA <- cA / sum(cA); pC <- cC / sum(cC)
lab_AC <- sort(union(names(cA), names(cC)))
cnt <- cbind(cA[lab_AC], cC[lab_AC]); cnt[is.na(cnt)] <- 0; rownames(cnt) <- lab_AC
max_cn <- max(karst:::parse_karyotypes(lab_AC)) + 1L
majors <- karst:::sparse_joint_major(cnt, 0.01, 3, 5000, 0L, as.integer(max_cn))
stopifnot(all(lab_AC %in% E), all(majors %in% E))
# groups of E, fixed from A and C only
grp <- rep(4L, nE)                                   # 4 = g3b (A = C = 0)
grp[E %in% names(cA)[cA > 0]] <- 3L                  # 3 = g3a (A > 0)
grp[E %in% names(cC)[cC > 0]] <- 2L                  # 2 = g2 (C > 0)
grp[E %in% majors] <- 1L                             # 1 = majors
n_grp <- tabulate(grp, 4L)
lowE <- rowMeans(karst:::parse_karyotypes(E)) < 2.5
n_low <- sum(lowE)
shared_AC <- length(intersect(names(cA), names(cC))) > 0
# seeds
read_seeds <- function(method) {
  d <- if (mode == "panel") file.path(run_results, "p1_alfak", "forecasts", if (method == "A") "ALFAK" else method, id) else
    file.path(old_results, "p1", "forecasts", paste0(method, "_F1"), id)
  if (!dir.exists(d)) return(NULL)
  lapply(1:10, function(s) { f <- file.path(d, sprintf("seed_%02d.rds", s)); if (file.exists(f)) readRDS(f) else NULL })
}
methods <- c("K", "N", "A")
seeds <- lapply(stats::setNames(methods, methods), read_seeds)
seed_check <- function(r, day) {
  if (is.null(r)) return("missing")
  if (!identical(r$status, "ok")) return(paste0("status:", r$status))
  j <- match(day, r$days)
  if (is.na(j)) return("day_missing")
  if (!isTRUE(r$valid[j])) return("invalid")
  v <- r$freq[[j]]
  if (!length(v) || any(!is.finite(v)) || any(v < 0)) return("bad_values")
  if (abs(sum(v) - 1) > 1e-10) return("mass")
  "ok"
}
blocks <- list(all = 1:10, b1 = 1:5, b2 = 6:10)
avg_sparse <- function(s, day, which) {
  vs <- lapply(s[which], function(r) { j <- match(day, r$days); v <- r$freq[[j]]; v / sum(v) })
  keys <- unique(unlist(lapply(vs, names)))
  acc <- stats::setNames(numeric(length(keys)), keys)
  for (v in vs) { m <- match(names(v), keys); acc[m] <- acc[m] + v }
  acc / length(vs)
}
# a distribution on E + OTHER: named vector over its E labels plus "OTHER"
on_EO <- function(p) {
  m <- match(names(p), E); inside <- !is.na(m)
  c(p[inside], OTHER = sum(p[!inside]))
}
summ <- function(p, lab) {
  m <- match(names(p), E); inside <- !is.na(m)
  g <- vapply(1:4, function(k) sum(p[inside][grp[m[inside]] == k]), numeric(1))
  at <- function(l) { v <- p[l]; v[is.na(v)] <- 0; unname(v) }
  list(q = at(lab), q_major = at(majors), g = g, u = sum(p[!inside]), q_low = sum(p[inside][lowE[m[inside]]]),
       n_support = sum(inside))
}
tv_obs <- function(pEO, yEO, pi) {  # pEO, yEO on E + OTHER; raw and Q-scale TV
  raw <- tv(pEO, yEO)
  keys <- union(setdiff(names(pEO), "OTHER"), setdiff(names(yEO), "OTHER"))
  a <- pEO[keys]; a[is.na(a)] <- 0; b <- yEO[keys]; b[is.na(b)] <- 0
  f <- 0.01 / nE
  QE <- (1 - pi) * (0.99 * a + f)
  QO <- pi + (1 - pi) * 0.99 * unname(if ("OTHER" %in% names(pEO)) pEO[["OTHER"]] else 0)
  yO <- unname(if ("OTHER" %in% names(yEO)) yEO[["OTHER"]] else 0)
  Q <- (sum(abs(QE - b)) + (nE - length(keys)) * (1 - pi) * f + abs(QO - yO)) / 2
  c(raw = raw, Q = Q)
}
dense_check <- NULL
one_target <- function(i) {
  uid <- ft$target_uid[i]; day <- ft$horizon_days[i]
  y <- tc[[as.character(uid)]]$counts
  m <- match(names(y), E); ie <- !is.na(m)
  lab <- names(y)[ie]
  status <- lapply(seeds, function(s) if (is.null(s)) rep("unavailable", 10) else vapply(s, seed_check, character(1), day = day))
  dist <- lapply(methods, function(me) lapply(blocks, function(b) {
    if (is.null(seeds[[me]]) || !all(status[[me]][b] == "ok")) return(NULL)
    avg_sparse(seeds[[me]], day, b)
  }))
  names(dist) <- methods
  eo <- lapply(dist, function(d) lapply(d, function(p) if (is.null(p)) NULL else on_EO(p)))
  pP <- on_EO(pC)
  yEO <- c(stats::setNames(y[ie], lab) / sum(y), OTHER = sum(y[!ie]) / sum(y))
  T2 <- function(a, b) if (is.null(a) || is.null(b)) NA_real_ else tv(a, b)
  tvs <- c(KN = T2(eo$K$all, eo$N$all), K1K2 = T2(eo$K$b1, eo$K$b2), N1N2 = T2(eo$N$b1, eo$N$b2),
           K1N1 = T2(eo$K$b1, eo$N$b1), K2N2 = T2(eo$K$b2, eo$N$b2), K1N2 = T2(eo$K$b1, eo$N$b2), K2N1 = T2(eo$K$b2, eo$N$b1),
           AK = T2(eo$A$all, eo$K$all), AN = T2(eo$A$all, eo$N$all), A1A2 = T2(eo$A$b1, eo$A$b2),
           A1K1 = T2(eo$A$b1, eo$K$b1), A2K2 = T2(eo$A$b2, eo$K$b2),
           KP = T2(eo$K$all, pP), NP = T2(eo$N$all, pP), AP = T2(eo$A$all, pP))
  obs <- lapply(c(eo$K["all"], eo$N["all"], eo$A["all"], list(P = pP)), function(p) if (is.null(p)) c(raw = NA, Q = NA) else tv_obs(p, yEO, pi_fold))
  names(obs) <- c("K", "N", "A", "P")
  if (is.null(dense_check) && !is.null(eo$K$all) && !is.null(eo$N$all)) {
    dv <- function(p) { v <- numeric(nE + 1L); names(v) <- c(E, "OTHER"); v[names(p)] <- p; v }
    dK <- dv(eo$K$all); dN <- dv(eo$N$all); dy <- dv(yEO)
    QofD <- function(d) c((1 - pi_fold) * (0.99 * d[seq_len(nE)] + 0.01 / nE), pi_fold + (1 - pi_fold) * 0.99 * d[[nE + 1L]])
    dense_check <<- c(target_uid = uid, nE = nE,
                      tv_raw_sparse = tvs[["KN"]], tv_raw_dense = sum(abs(dK - dN)) / 2,
                      tv_Q_dense = sum(abs(QofD(dK) - QofD(dN))) / 2, tv_Q_formula = (1 - pi_fold) * 0.99 * tvs[["KN"]],
                      tvobs_Q_sparse = obs$K[["Q"]], tvobs_Q_dense = sum(abs(QofD(dK) - dy)) / 2,
                      tvobs_raw_sparse = obs$K[["raw"]], tvobs_raw_dense = sum(abs(dK - dy)) / 2,
                      sumQ_dense = sum(QofD(dK)))
  }
  sm <- lapply(dist, function(d) lapply(d, function(p) if (is.null(p)) NULL else summ(p, lab)))
  list(target_uid = uid, days = day, window = ft$window[i], depth = ft$depth[i], cells = sum(y),
       n_unreadable = tc[[as.character(uid)]]$n_unreadable, labels = lab, yE = unname(y[ie]), y_other = sum(y[!ie]),
       y_grp = vapply(1:4, function(k) sum(y[ie][grp[m[ie]] == k]), numeric(1)),
       label_grp = grp[m[ie]], label_low = lowE[m[ie]],
       y_low_E = sum(y[ie][lowE[m[ie]]]), y_major = { v <- y[majors]; v[is.na(v)] <- 0; unname(v) },
       seed_status = status, forecast = sm, P = summ(pC, lab), tv = tvs, tv_obs = obs)
}
targets <- lapply(seq_len(nrow(ft)), one_target)
run_save_rds(list(traj_id = id, mode = mode, source = src, pi_fold = pi_fold, nE = nE, n_grp = n_grp, n_low = n_low,
                  majors = majors, shared_AC = shared_AC, cells_A = sum(cA), cells_C = sum(cC),
                  pA_hash = counts_hash(cA), pC_hash = counts_hash(cC), dense_check = dense_check,
                  targets = targets, seconds = proc.time()[["elapsed"]] - t_start, peak_mb = peak_rss_mb()), out_file)
cat(id, nrow(ft), "targets", round(proc.time()[["elapsed"]] - t_start), "s\n")
