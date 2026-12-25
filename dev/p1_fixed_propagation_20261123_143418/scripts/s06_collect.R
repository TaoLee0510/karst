# Step 06 (RED, after the prediction lock): per origin, everything the scores need from the
# locked predictions, joined with the future counts (TTR p1/inventory/targets.rds; read here only).
#   Rscript scripts/s06_collect.R TASK_FILE ID        (task columns: set, traj_id)
# Per target row, arm, method and seed (random arms) or run (deterministic variants):
#   q    probabilities at the target's observed labels inside E (each seed normalised)
#   u    mass outside E; g = masses of the groups major / C-seen non-major / A-only / unseen in E
#   qmaj probabilities at the input's majors (karst rule on A and C, as the FD collector)
# and, on the seed mixtures, TV between K and N, to AB, to the observed composition.
# Output RUN_RESULTS/scores/collect/<set>/<id>.rds
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
task <- task_row(commandArgs(TRUE)[[1]], commandArgs(TRUE)[[2]])
out_file <- file.path(run_results, "scores", "collect", task$set, paste0(task$traj_id, ".rds"))
z <- readRDS(file.path(run_results, "inventory", "frozen", task$set, paste0(task$traj_id, ".rds")))
tg <- readRDS(file.path(run_results, "inventory", "targets.rds")); tg <- tg[tg$set == task$set & tg$traj_id == task$traj_id, ]
tc <- readRDS(Sys.getenv("TARGETS_FILE", file.path(ttr_results, "p1", "inventory", "targets.rds")))   # TARGETS_FILE: synthetic counts for the code test only
folds <- utils::read.delim(file.path(run_code, "inputs", "ttr_folds.tsv"), stringsAsFactors = FALSE)
pi_fold <- folds$pi[folds$source == z$source]
x <- if (task$set == "main") as.matrix(readRDS(file.path(ttr_results, "p1", "inventory", "inputs_two_point.rds"))[[task$traj_id]]$x) else
  as.matrix(readRDS(file.path(fd_results, "p1_alfak", "inputs", paste0(task$traj_id, ".rds")))$x)
storage.mode(x) <- "double"
E <- z$E; nE <- length(E)
cA <- canon_counts(x[, 1], rownames(x)); cC <- canon_counts(x[, ncol(x)], rownames(x))
lab_AC <- sort(union(names(cA), names(cC)))
cnt <- cbind(cA[lab_AC], cC[lab_AC]); cnt[is.na(cnt)] <- 0; rownames(cnt) <- lab_AC
majors <- karst:::sparse_joint_major(cnt, 0.01, 3, 5000, 0L, as.integer(max(karst:::parse_karyotypes(lab_AC)) + 1L))
grp <- rep(4L, nE); grp[E %in% names(cA)[cA > 0]] <- 3L; grp[E %in% names(cC)[cC > 0]] <- 2L; grp[E %in% majors] <- 1L
n_grp <- tabulate(grp, 4L); pC <- cC / sum(cC)
gidx <- stats::setNames(grp, E)
summ <- function(p, lab) {   # p: named frequencies (sum 1)
  inE <- names(p) %in% E; g <- gidx[names(p)[inE]]
  list(q = { v <- p[lab]; v[is.na(v)] <- 0; unname(v) }, u = sum(p[!inE]), g = vapply(1:4, function(k) sum(p[inE][g == k]), 0),
       qmaj = { v <- p[majors]; v[is.na(v)] <- 0; unname(v) })
}
tv <- function(p, q) { k <- union(names(p), names(q)); a <- p[k]; b <- q[k]; a[is.na(a)] <- 0; b[is.na(b)] <- 0; sum(abs(a - b)) / 2 }
mix <- function(lst) { lst <- Filter(function(v) length(v) > 0, lst); if (!length(lst)) return(NULL); k <- unique(unlist(lapply(lst, names)))
  acc <- stats::setNames(numeric(length(k)), k); for (v in lst) acc[names(v)] <- acc[names(v)] + v; acc / length(lst) }
rand_arms <- c("AB", "FB", "FL", "AL", "FB_early", "FB_late", "FL_rev")
d <- readRDS(file.path(run_results, "predictions", "det", task$set, paste0(task$traj_id, ".rds")))
det_vars <- names(d$runs)
rows <- list()
for (i in seq_len(nrow(tg))) {
  uid <- tg$target_uid[i]; day <- tg$horizon_days[i]; y <- tc[[as.character(uid)]]$counts
  ie <- names(y) %in% E; lab <- names(y)[ie]
  yobs <- c(y[ie] / sum(y), OTHER = sum(y[!ie]) / sum(y))
  out <- list(target_uid = uid, days = day, key = tg$key[i], main_pair = tg$main_pair[i], cells = sum(y), labels = lab, yE = unname(y[ie]),
              y_other = sum(y[!ie]), label_grp = gidx[lab], y_grp = vapply(1:4, function(k) sum(y[ie][gidx[lab] == k]), 0),
              y_major = { v <- y[majors]; v[is.na(v)] <- 0; unname(v) }, P = summ(pC, lab), arms = list(), det = list(), tv = list())
  mixes <- list()
  for (arm in rand_arms) for (me in c("K", "N")) {
    dir <- file.path(run_results, "predictions", arm, task$set, task$traj_id, me)
    fs <- sort(list.files(dir, pattern = "^seed_[0-9]+\\.rds$", full.names = TRUE))
    if (!length(fs)) next
    seeds <- as.integer(sub("^seed_([0-9]+)\\.rds$", "\\1", basename(fs)))
    per <- lapply(fs, function(f) { r <- readRDS(f); j <- match(as.character(day), names(r$freq))
      ok <- identical(r$status, "ok") && !is.na(j) && isTRUE(r$valid[j]); v <- if (ok) r$freq[[j]] else NULL
      list(ok = ok, v = v) })
    okv <- vapply(per, function(p) p$ok, TRUE)
    S <- lapply(per, function(p) if (p$ok) summ(p$v, lab) else NULL)
    out$arms[[arm]][[me]] <- list(seeds = seeds, ok = okv,
      q = do.call(rbind, lapply(S, function(s) if (is.null(s)) rep(NA_real_, length(lab)) else s$q)),
      u = vapply(S, function(s) if (is.null(s)) NA_real_ else s$u, 0),
      g = do.call(rbind, lapply(S, function(s) if (is.null(s)) rep(NA_real_, 4) else s$g)),
      qmaj = do.call(rbind, lapply(S, function(s) if (is.null(s)) rep(NA_real_, length(majors)) else s$qmaj)))
    mixes[[arm]][[me]] <- list(all = mix(lapply(per[okv & seeds <= 20], function(p) p$v)), b1 = mix(lapply(per[okv & seeds <= 10], function(p) p$v)),
                               b2 = mix(lapply(per[okv & seeds > 10 & seeds <= 20], function(p) p$v)))
  }
  for (v in det_vars) for (me in c("K", "N")) {
    f <- d$runs[[v]][[me]]$freq[[as.character(round(day / 0.1))]]
    if (is.null(f)) next
    p <- f / sum(f); out$det[[v]][[me]] <- summ(p, lab); mixes[[v]][[me]] <- list(all = p)
  }
  eo <- function(p) { if (is.null(p)) return(NULL); inE <- names(p) %in% E; c(p[inE], OTHER = sum(p[!inE])) }
  for (arm in names(mixes)) {
    mk <- eo(mixes[[arm]]$K$all); mn <- eo(mixes[[arm]]$N$all)
    out$tv[[arm]] <- c(KN = if (is.null(mk) || is.null(mn)) NA else tv(mk, mn),
                       K_obs = if (is.null(mk)) NA else tv(mk, yobs), N_obs = if (is.null(mn)) NA else tv(mn, yobs),
                       K_vs_AB = if (is.null(mk) || is.null(mixes$AB$K$all)) NA else tv(mk, eo(mixes$AB$K$all)),
                       N_vs_AB = if (is.null(mn) || is.null(mixes$AB$N$all)) NA else tv(mn, eo(mixes$AB$N$all)),
                       K_b1b2 = if (is.null(mixes[[arm]]$K$b1) || is.null(mixes[[arm]]$K$b2)) NA else tv(eo(mixes[[arm]]$K$b1), eo(mixes[[arm]]$K$b2)),
                       N_b1b2 = if (is.null(mixes[[arm]]$N$b1) || is.null(mixes[[arm]]$N$b2)) NA else tv(eo(mixes[[arm]]$N$b1), eo(mixes[[arm]]$N$b2)))
  }
  rows[[i]] <- out
}
run_save_rds(list(set = task$set, traj_id = task$traj_id, source = z$source, pi = pi_fold, nE = nE, n_grp = n_grp, majors = majors,
                  shared_AC = length(intersect(names(cA), names(cC))) > 0, rows = rows, peak_mb = peak_rss_mb()), out_file)
cat(task$set, task$traj_id, nrow(tg), "rows\n")
