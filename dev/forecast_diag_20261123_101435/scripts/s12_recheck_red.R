# Step 12.1 (RED, one job): independent recomputation from the raw outputs, with
# dense vectors and code that does not call the collectors.
#  (a) one alfak-panel main target: K, N, ALFAK seed files averaged (each seed
#      normalised), P from the rebuilt input; Q on the full E + OTHER with the fold pi;
#      per-arm scores and K-ALFAK, N-ALFAK, K-N, N-P.
#  (b) one development landscape (dev_L10, lambda 1.6), both templates, 30 days:
#      Oracle and N seed files, pi recomputed leave-one-landscape-out from every unit's
#      sampled D, scores on the sampled D, Oracle - N per template and the landscape mean.
#   Rscript scripts/s12_recheck_red.R
# Output RUN_RESULTS/recheck/recheck_red.rds
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_paper_helpers()
out <- list()
## (a)
panel <- utils::read.delim(file.path(run_code, "tasks", "p1a_collect.tsv"), stringsAsFactors = FALSE)$traj_id
ft <- utils::read.delim(file.path(ttr_results, "p1", "inventory", "future_targets.tsv"), stringsAsFactors = FALSE)
tc <- readRDS(file.path(ttr_results, "p1", "inventory", "targets.rds"))
folds <- utils::read.delim(file.path(run_code, "inputs", "ttr_folds.tsv"), stringsAsFactors = FALSE)
seedvec <- function(dir, day) {
  fs <- file.path(dir, sprintf("seed_%02d.rds", 1:10)); if (!all(file.exists(fs))) return(NULL)
  rs <- lapply(fs, readRDS); if (!all(vapply(rs, function(r) identical(r$status, "ok"), TRUE))) return(NULL)
  vs <- lapply(rs, function(r) { v <- r$freq[[match(day, r$days)]]; v / sum(v) }); vs
}
for (id in panel) {
  r <- ft[ft$traj_id == id & ft$window == "main" & ft$target_status == "ok", ][1, ]
  base <- file.path(run_results, "p1_alfak", "forecasts")
  sv <- lapply(c(K = "K", N = "N", ALFAK = "ALFAK"), function(m) seedvec(file.path(base, m, id), r$horizon_days))
  if (any(vapply(sv, is.null, TRUE))) next
  inp <- readRDS(file.path(run_results, "p1_alfak", "inputs", paste0(id, ".rds")))
  E <- inp$E; nE <- length(E); pi <- folds$pi[folds$source == r$source]
  dense <- function(vs) { M <- vapply(vs, function(v) { d <- numeric(nE + 1L); m <- match(names(v), E)
    d[m[!is.na(m)]] <- v[!is.na(m)]; d[nE + 1L] <- sum(v[is.na(m)]); d }, numeric(nE + 1L)); rowMeans(M) }
  dv <- lapply(sv, dense)
  x <- inp$x; cc <- tapply(x[, 2], canon(rownames(x)), sum); cc <- cc[cc > 0]
  dP <- numeric(nE + 1L); dP[match(names(cc), E)] <- cc / sum(cc); dv$P <- dP
  y <- tc[[as.character(r$target_uid)]]$counts; my <- match(names(y), E)
  yd <- numeric(nE + 1L); yd[my[!is.na(my)]] <- y[!is.na(my)]; yd[nE + 1L] <- sum(y[is.na(my)])
  Q <- function(d) c((1 - pi) * (0.99 * d[seq_len(nE)] + 0.01 / nE), pi + (1 - pi) * 0.99 * d[nE + 1L])
  S <- vapply(dv, function(d) { q <- Q(d); sum(yd[yd > 0] * log(q[yd > 0])) / sum(yd) }, 0)
  out$panel <- data.frame(key = paste(id, r$target_uid, sep = "|"), source = r$source, pi = pi, nE = nE,
    S_K = S[["K"]], S_N = S[["N"]], S_A = S[["ALFAK"]], S_P = S[["P"]], KA = S[["K"]] - S[["ALFAK"]], NA_ = S[["N"]] - S[["ALFAK"]],
    KN = S[["K"]] - S[["N"]], NP = S[["N"]] - S[["P"]], sumQ_K = sum(Q(dv$K)), sumQ_A = sum(Q(dv$ALFAK)))
  break
}
## (b)
D <- readRDS(file.path(run_code, "inputs", "oracle_design.rds"))
Ecache <- list(); yo <- list()
for (u in D$unit) { a <- D$alias[D$unit == u]
  b <- readRDS(file.path(run_results, "p1_oracle", "blind", paste0(a, ".rds"))); x <- as.matrix(b$counts); storage.mode(x) <- "double"
  Ecache[[u]] <- align_list(x)$E
  tr <- readRDS(file.path(run_results, "p1_oracle", "truth_units", paste0(u, ".rds")))
  yo[[u]] <- tr$D_obs; attr(yo[[u]], "C") <- { v <- x[, 2]; v <- tapply(v, canon(rownames(x)), sum); v[v > 0] / sum(v) } }
r_of <- vapply(D$unit, function(u) mean(vapply(c("15", "30", "60"), function(h) { y <- yo[[u]][[h]]; sum(y[!(names(y) %in% Ecache[[u]])]) / sum(y) }, 0)), 0)
land_r <- tapply(r_of, D$landscape_id, mean)
res <- list()
for (u in D$unit[D$landscape_id == "dev_L10"]) {
  L <- "dev_L10"; pi <- min(max(mean(land_r[names(land_r) != L]), 0.001), 0.999)
  E <- Ecache[[u]]; nE <- length(E); y <- yo[[u]][["30"]]
  sc <- function(arm) { f <- readRDS(file.path(run_results, "p1_oracle", "forecasts", arm, paste0(u, ".rds")))
    vs <- lapply(f$freq, function(r) { v <- r[["30"]]; v / sum(v) })
    keys <- unique(unlist(lapply(vs, names))); acc <- stats::setNames(numeric(length(keys)), keys)
    for (v in vs) acc[names(v)] <- acc[names(v)] + v; p <- acc / length(vs)
    lab <- names(y)[names(y) %in% E]; q <- p[lab]; q[is.na(q)] <- 0
    qo <- sum(p[!(names(p) %in% E)])
    (sum(y[lab] * log((1 - pi) * (0.99 * q + 0.01 / nE))) + sum(y[!(names(y) %in% E)]) * log(pi + (1 - pi) * 0.99 * qo)) / sum(y) }
  res[[u]] <- data.frame(unit = u, pi = pi, S_Oracle = sc("Oracle"), S_N = sc("N"))
}
ob <- do.call(rbind, res); ob$diff <- ob$S_Oracle - ob$S_N
out$oracle <- ob; out$oracle_landscape_mean <- mean(ob$diff)
run_save_rds(out, file.path(run_results, "recheck", "recheck_red.rds"))
print(out)
