# Step 05 (HPC part): per trajectory, everything the scores and the
# reliability tables need from its forecasts, on the report space E_AC + OTHER.
#   Rscript scripts/s05_collect.R TASK_FILE ID      (task column: traj_id)
# E_AC = align_list() of the two input time points (A, C), as the OLD run.
# For each target -- future D (main and long windows) from C, hidden B from A --
# and each forecast available (future: K, N from the OLD run; S0.10, S0.25,
# S0.50 and the multi-time-point arms from this run; interp: K, N, S...), and
# each seed block (all = 1-10, b1 = 1-5, b2 = 6-10; NULL unless every seed of
# the block is valid at that day), the seed-averaged probability (each seed
# normalised first, labels merged, zeros filled):
#   q      at the target's karyotypes inside E_AC
#   u      total mass outside E_AC (0 for two-point forecasts on E_AC)
#   q_low, q_high   mass of E_AC karyotypes with mean autosomal copy number < 2.5 / >= 2.5
#   q_major         at the input's major karyotypes (karst's major rule on A and C)
# P (C's frequencies), hold-A (A's) and the linear mix (1 - r) p_A + r p_C are
# exact. Target counts are read here only (scoring side).
# Output RUN_RESULTS/p1/collect/<traj_id>.rds
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_paper_helpers()
args <- commandArgs(TRUE)
task <- task_row(args[[1]], args[[2]])
id <- task$traj_id
out_file <- file.path(run_results, "p1", "collect", paste0(id, ".rds"))
inv <- file.path(run_results, "p1", "inventory")
inp <- readRDS(file.path(inv, "inputs_two_point.rds"))[[id]]
tc <- readRDS(file.path(inv, "targets.rds"))
ft <- utils::read.delim(file.path(inv, "future_targets.tsv"), stringsAsFactors = FALSE)
ft <- ft[ft$traj_id == id & ft$target_status == "ok" & ft$window %in% c("main", "long"), ]
ft <- ft[!duplicated(ft$target_uid), ]
ht <- utils::read.delim(file.path(inv, "hidden_targets.tsv"), stringsAsFactors = FALSE)
ht <- ht[ht$traj_id == id & ht$B_status == "ok", ]
x <- as.matrix(inp$x); storage.mode(x) <- "double"
E <- align_list(x)$E
nE <- length(E)
pA <- canon_counts(x[, 1], rownames(x)); pA <- pA / sum(pA)
pC <- canon_counts(x[, ncol(x)], rownames(x)); pC <- pC / sum(pC)
# the input's majors: karst's rule on A and C (canonical labels)
lab_AC <- sort(union(names(pA), names(pC)))
cnt <- cbind(canon_counts(x[, 1], rownames(x))[lab_AC], canon_counts(x[, ncol(x)], rownames(x))[lab_AC])
cnt[is.na(cnt)] <- 0; rownames(cnt) <- lab_AC
max_cn <- max(karst:::parse_karyotypes(lab_AC)) + 1L
majors <- karst:::sparse_joint_major(cnt, 0.01, 3, 5000, 0L, as.integer(max_cn))
# ploidy (mean autosomal copy number) with a cache
ploidy_env <- new.env(hash = TRUE)
low_of <- function(labels) {
  todo <- labels[!vapply(labels, exists, logical(1), envir = ploidy_env, inherits = FALSE)]
  if (length(todo)) {
    m <- rowMeans(karst:::parse_karyotypes(todo))
    for (i in seq_along(todo)) assign(todo[i], m[i] < 2.5, envir = ploidy_env)
  }
  vapply(labels, get, logical(1), envir = ploidy_env, inherits = FALSE)
}
inE_env <- new.env(hash = TRUE); for (k in E) assign(k, TRUE, envir = inE_env)
in_E <- function(labels) vapply(labels, exists, logical(1), envir = inE_env, inherits = FALSE)

blocks <- list(all = 1:10, b1 = 1:5, b2 = 6:10)
seed_dir <- function(arm, method) {
  if (arm == "future" && method %in% c("K", "N")) file.path(old_results, "p1", "forecasts", paste0(method, "_F1"), id)
  else file.path(run_results, "p1", "forecasts", arm, method, id)
}
read_seeds <- function(arm, method) {
  d <- seed_dir(arm, method)
  if (!dir.exists(d)) return(NULL)
  lapply(1:10, function(s) { f <- file.path(d, sprintf("seed_%02d.rds", s)); if (file.exists(f)) readRDS(f) else NULL })
}
avg_sparse <- function(seeds, day, which) {
  vs <- lapply(seeds[which], function(r) {
    if (is.null(r) || !identical(r$status, "ok")) return(NULL)
    j <- match(day, r$days)
    if (is.na(j) || !isTRUE(r$valid[j])) return(NULL)
    v <- r$freq[[j]]; v / sum(v)
  })
  if (any(vapply(vs, is.null, logical(1)))) return(NULL)
  keys <- unique(unlist(lapply(vs, names)))
  acc <- stats::setNames(numeric(length(keys)), keys)
  for (v in vs) { m <- match(names(v), keys); acc[m] <- acc[m] + v }
  acc / length(vs)
}
summ <- function(q, lab) {
  if (is.null(q)) return(NULL)
  ie <- in_E(names(q)); lo <- low_of(names(q))
  at <- function(l) { v <- q[l]; v[is.na(v)] <- 0; unname(v) }
  list(q = at(lab), u = sum(q[!ie]), q_low = sum(q[ie & lo]), q_high = sum(q[ie & !lo]), q_major = at(majors))
}
exact <- function(p, lab) summ(p, lab)
methods <- list(future = c("K", "N", "S0.10", "S0.25", "S0.50", "multi_anchored", "multi_pairwise", "multi_state_space"),
                interp = c("K", "N", "S0.10", "S0.25", "S0.50"))
seeds <- list(future = lapply(stats::setNames(methods$future, methods$future), function(m)
                if (startsWith(m, "multi_")) read_seeds(m, "K") else read_seeds("future", m)),
              interp = lapply(stats::setNames(methods$interp, methods$interp), function(m) read_seeds("interp", m)))
seed_status <- lapply(seeds, function(g) lapply(g, function(s) if (is.null(s)) rep("unavailable", 10) else
  vapply(s, function(r) if (is.null(r)) "missing" else r$status, character(1))))

one_target <- function(uid, day, kind, extra) {
  y <- tc[[as.character(uid)]]$counts
  ie <- in_E(names(y)); lo <- low_of(names(y))
  lab <- names(y)[ie]
  out <- c(list(kind = kind, target_uid = uid, days = day, cells = sum(y), n_unreadable = tc[[as.character(uid)]]$n_unreadable,
                y_other = sum(y[!ie]), yE = unname(y[ie]), labels = lab,
                obs_low_E = sum(y[ie & lo]), obs_high_E = sum(y[ie & !lo]), obs_low_other = sum(y[!ie & lo]),
                obs_high_other = sum(y[!ie & !lo]), y_major = { v <- y[majors]; v[is.na(v)] <- 0; unname(v) }), extra)
  g <- seeds[[kind]]
  out$forecast <- lapply(g, function(s) if (is.null(s)) NULL else lapply(blocks, function(b) summ(avg_sparse(s, day, b), lab)))
  out$P <- exact(pC, lab)
  if (kind == "interp") {
    out$hold_A <- exact(pA, lab)
    keys <- union(names(pA), names(pC)); va <- pA[keys]; vc <- pC[keys]; va[is.na(va)] <- 0; vc[is.na(vc)] <- 0
    out$linear <- exact(stats::setNames((1 - extra$r) * va + extra$r * vc, keys), lab)
  }
  out
}
targets <- c(
  lapply(seq_len(nrow(ft)), function(i) one_target(ft$target_uid[i], ft$horizon_days[i], "future",
                                                    list(window = ft$window[i], depth = ft$depth[i]))),
  lapply(seq_len(nrow(ht)), function(i) one_target(ht$B_uid[i], ht$days_from_A[i], "interp",
                                                    list(window = "interp", B_position = ht$B_position[i], r = ht$r[i]))))
save_rds_atomic(list(traj_id = id, nE = nE, majors = majors, pA_hash = counts_hash(pA), pC_hash = counts_hash(pC),
                     seed_status = seed_status, targets = targets), out_file)
cat(id, nrow(ft), "future targets,", nrow(ht), "hidden targets\n")
