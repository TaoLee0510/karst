# P1 step 4: per instance, what every score needs from its forecasts.
#   Rscript scripts/p1_collect.R TASK_FILE ID      (task column: instance_id)
# For each target (main and long windows, scorable counts): the target counts
# on E (yE) and outside E (y_other), the category of each observed target
# karyotype (domain / observed_level / trend from the KARST fit), and for each
# forecast (K, N, A at F 1; K, N at F 16) and seed block (all = 1-10,
# b1 = 1-5, b2 = 6-10) the seed-averaged probability on E (each seed
# normalised first) at the target's karyotypes. A block is NA unless every
# seed of it is valid. P (parent persistence) is the last input's frequency.
# Also: the AUC of appearance (E karyotypes absent from the last input; label:
# observed at the target) for N, K, A, P and W on the w grid (F 1, all
# seeds), and the extend score ll_E (eps 1e-2, seeds 1-5) for the history check.
# Output RUN_RESULTS/p1/collect/<instance>.rds
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_paper_helpers()
paths <- bench_paths()
args <- commandArgs(TRUE)
task <- task_row(args[[1]], args[[2]])
id <- task$instance_id
out_file <- file.path(run_results, "p1", "collect", paste0(id, ".rds"))
inv <- file.path(run_results, "p1", "inventory")
ot <- utils::read.delim(file.path(inv, "origins_targets.tsv"), stringsAsFactors = FALSE)
ot <- ot[ot$instance_id == id & ot$target_status == "ok" & ot$window %in% c("main", "long"), ]
ot <- ot[!duplicated(ot$target_uid), ]
tc <- readRDS(file.path(inv, "target_counts.rds"))
fit_dir <- file.path(run_results, "p1", "fits", id)
st_K <- tryCatch(readRDS(file.path(fit_dir, "status.rds"))$status, error = function(e) "missing")
st_A <- tryCatch(readRDS(file.path(fit_dir, "status_A.rds"))$status, error = function(e) "missing")
fK <- if (identical(st_K, "ok")) readRDS(file.path(fit_dir, "fitness_K.rds")) else NULL
fA <- if (identical(st_A, "ok")) readRDS(file.path(fit_dir, "fitness_A.rds")) else NULL
yi <- salehi_input(id, ends = TRUE, paths)
x <- as.matrix(yi$x); storage.mode(x) <- "double"
E <- align_list(x)$E
if (!is.null(fK)) stopifnot(identical(fK$E, E))
if (!is.null(fA)) stopifnot(identical(fA$E, E))
nE <- length(E)
x1 <- canon_counts(x[, ncol(x)], rownames(x))
x0 <- x1 / sum(x1)
category <- if (!is.null(fK)) fK$category else rep(NA_character_, nE)
parent_in_E <- E %in% names(x1)
eps <- 1e-2
w_grid <- seq(0, 1, by = 0.05)
blocks <- list(all = 1:10, b1 = 1:5, b2 = 6:10)
forecasts <- c("K_F1", "N_F1", "A_F1", "K_F16", "N_F16")
available <- c(K_F1 = !is.null(fK), N_F1 = !is.null(fK), A_F1 = !is.null(fA), K_F16 = !is.null(fK), N_F16 = !is.null(fK))

read_seeds <- function(tag) {
  lapply(1:10, function(s) {
    f <- file.path(run_results, "p1", "forecasts", tag, id, sprintf("seed_%02d.rds", s))
    if (!file.exists(f)) return(NULL)
    r <- readRDS(f)
    if (!identical(r$status, "ok")) return(list(status = r$status))
    r
  })
}
seeds <- lapply(stats::setNames(forecasts, forecasts), function(tag) if (available[[tag]]) read_seeds(tag) else NULL)
seed_status <- lapply(seeds, function(s) if (is.null(s)) rep("unavailable", 10) else
  vapply(s, function(r) if (is.null(r)) "missing" else r$status, character(1)))

# full seed-averaged probability on E at one day (sparse: named, nonzero)
avg_sparse <- function(tag, day, which) {
  s <- seeds[[tag]]
  if (is.null(s)) return(NULL)
  vs <- lapply(s[which], function(r) {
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
at <- function(q, labels) { if (is.null(q)) return(NULL); v <- q[labels]; v[is.na(v)] <- 0; unname(v) }
# Mann-Whitney AUC of a score over E (sparse named vector, others 0) for the
# E karyotypes absent from the last input
auc_of <- function(q, pos) {
  cand <- !parent_in_E
  sc <- numeric(nE); if (length(q)) { m <- match(names(q), E); sc[m] <- q }
  sc <- sc[cand]; lab <- pos[cand]
  n1 <- sum(lab); n0 <- sum(!lab)
  if (n1 == 0 || n0 == 0) return(NA_real_)
  r <- rank(sc)
  (sum(r[lab]) - n1 * (n1 + 1) / 2) / (n1 * n0)
}

targets <- lapply(seq_len(nrow(ot)), function(i) {
  uid <- ot$target_uid[i]; day <- ot$horizon_days[i]
  y <- tc[[as.character(uid)]]
  inE <- names(y) %in% E
  yE <- y[inE]
  lab <- names(yE)
  idx <- match(lab, E)
  q <- list(); valid <- list()
  for (tag in forecasts) {
    q[[tag]] <- lapply(blocks, function(b) at(avg_sparse(tag, day, b), lab))
  }
  qP <- unname(x0[lab]); qP[is.na(qP)] <- 0
  # AUC (F 1, all seeds)
  pos <- E %in% lab
  qK <- avg_sparse("K_F1", day, 1:10); qN <- avg_sparse("N_F1", day, 1:10); qA <- avg_sparse("A_F1", day, 1:10)
  auc <- c(K = if (!is.null(qK)) auc_of(qK, pos) else NA, N = if (!is.null(qN)) auc_of(qN, pos) else NA,
           A = if (!is.null(qA)) auc_of(qA, pos) else NA, P = auc_of(numeric(0), pos))
  auc_W <- if (!is.null(qK) && !is.null(qN)) {
    keys <- union(names(qK), names(qN))
    vk <- stats::setNames(numeric(length(keys)), keys); vk[names(qK)] <- qK
    vn <- stats::setNames(numeric(length(keys)), keys); vn[names(qN)] <- qN
    vapply(w_grid, function(w) auc_of((1 - w) * vn + w * vk, pos), numeric(1))
  } else rep(NA_real_, length(w_grid))
  # extend score, seeds 1-5 (history check)
  hist <- list()
  for (tag in forecasts) {
    q5 <- avg_sparse(tag, day, 1:5)
    if (is.null(q5)) next
    own_orig <- if (startsWith(tag, "A")) fA$orig_k else fK$orig_k
    qq <- at(q5, lab)
    contrib <- yE * log((1 - eps) * qq + eps / nE)
    op <- lab %in% own_orig
    hist[[tag]] <- c(ll_E = sum(contrib) / sum(yE), ll_E_orig_part = sum(contrib[op]) / sum(yE),
                     ll_E_new_part = sum(contrib[!op]) / sum(yE), cov_E = sum(yE) / sum(y),
                     mass_new = sum(q5[!(names(q5) %in% own_orig)]))
  }
  list(target_uid = uid, days = day, window = ot$window[i], depth = ot$depth[i], source = ot$source[i],
       cells = sum(y), y_other = sum(y[!inE]), yE = unname(yE), labels = lab,
       category = category[idx], new_karyotype = !parent_in_E[idx], nE = nE, q = q, qP = qP,
       auc = auc, auc_W = auc_W, hist = hist)
})
save_rds_atomic(list(instance_id = id, status_K = st_K, status_A = st_A, nE = nE, seed_status = seed_status,
                     w_grid = w_grid, targets = targets), out_file)
cat(id, length(targets), "targets\n")
