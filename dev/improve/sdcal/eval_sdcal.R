#!/usr/bin/env Rscript
# dev/improve/sdcal/PLAN.md, local.
#   Rscript dev/improve/sdcal/eval_sdcal.R v7   # step 0 (diagnosis, gate 0) and step 1 (candidates, choice)
#   Rscript dev/improve/sdcal/eval_sdcal.R v9   # the frozen choice judged once on v9
# Criteria (true x1, KARST's reference; class e = e1 + e2, class c2; e3 neutral):
#   1  inner miss <= 2.5% in every wavelength x class cell, <= 5% in every wavelength x design x distance cell
#   2  e3: share of nodes whose interval excludes 0 <= 5%
#   3  calls (interval excludes 0): wrong share <= 5% in every wavelength x class cell with >= 500 calls
#   4  coverage in every wavelength x design x distance cell >= current - 0.01 (inner miss rises <= 0.01)
#   5  power at x1 (e, c2 each) >= 0.8 x Z' baseline
# Inner side: sqrt(model sd^2 + (d * relative)^2 + (f * birth rate * (1 + shell))^2), with d for observed
# (distance 0) and unobserved (distances 1, 2) karyotypes and one f; the outer side is the reported sd.
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "improve", "common_improve.R"))
stage <- commandArgs(TRUE)[1]
p <- function(...) file.path(dev_results, "improve", "sdcal", ...)
observables <- c("obs_snr", "obs_spread", "trend_resid", "S_B")
min_nodes_class <- 2000L   # per-class search of candidate B: smaller cells are not checked

load_collect <- function(set) {
  C <- readRDS(p(sprintf("collect_%s_x01.rds", set)))
  ids <- dimnames(C$hist)[[1]]
  M <- C$meta[match(ids, C$meta$dataset_id), ]
  M$class <- ifelse(M$design == "e3", "e3", ifelse(M$family == "c2", "c2", "e"))
  D <- C$dist[C$dist$dataset_id %in% ids, ]
  N <- array(0, c(length(ids), 3L, 6L), dimnames = list(ids, 0:2, c("nodes", "effect", "inner_cur", "outer_cur", "zp_hit", "zp_calls")))
  for (v in dimnames(N)[[3]]) N[cbind(match(D$dataset_id, ids), D$distance + 1L, match(v, dimnames(N)[[3]]))] <- D[[v]]
  C$M <- M; C$N <- N; C$D <- D
  C
}
auc <- function(score, positive) {
  ok <- is.finite(score) & !is.na(positive); s <- score[ok]; y <- positive[ok]
  n1 <- sum(y); n0 <- sum(!y); if (!n1 || !n0) return(NA_real_)
  (sum(rank(s)[y]) - n1 * (n1 + 1) / 2) / (n1 * n0)
}
sum_by <- function(A, g) {   # A [ds, ...] summed over datasets within groups g
  lv <- sort(unique(g)); out <- lapply(lv, function(l) colSums(A[g == l, , , , , drop = FALSE], dims = 1)); names(out) <- lv; out
}
sumN_by <- function(N, g) { lv <- sort(unique(g)); out <- lapply(lv, function(l) colSums(N[g == l, , , drop = FALSE], dims = 1)); names(out) <- lv; out }

# Feasible combinations (fi, j0, j12) of one set of datasets and the best by power.
search <- function(C, sel, min_nodes = 0L) {
  H <- C$hist[sel, , , , , drop = FALSE]; N <- C$N[sel, , , drop = FALSE]; M <- C$M[sel, ]
  nn <- M$class != "e3"
  fine <- paste(M$wavelength, M$design)[nn]; coarse <- paste(M$wavelength, M$class)[nn]
  Hf <- sum_by(H[nn, , , , , drop = FALSE], fine); Nf <- sumN_by(N[nn, , , drop = FALSE], fine)
  Hc <- sum_by(H[nn, , , , , drop = FALSE], coarse); Nc <- sumN_by(N[nn, , , drop = FALSE], coarse)
  He3 <- if (any(!nn)) colSums(H[!nn, , , , , drop = FALSE], dims = 1) else NULL
  Ne3 <- if (any(!nn)) colSums(N[!nn, , , drop = FALSE], dims = 1) else NULL
  fam <- M$class[nn]
  Hp <- sum_by(H[nn, , , , , drop = FALSE], fam); Np <- sumN_by(N[nn, , , drop = FALSE], fam)
  nG <- length(C$grid); best <- NULL
  for (fi in seq_along(C$floors)) {
    ok0 <- rep(TRUE, nG); ok12 <- rep(TRUE, nG)
    for (cl in names(Hf)) for (d in 0:2) {
      nodes <- Nf[[cl]][d + 1L, "nodes"]; if (nodes < max(1, min_nodes)) next
      miss <- Hf[[cl]][d + 1L, fi, , "miss"]; cur <- Nf[[cl]][d + 1L, "inner_cur"]
      good <- miss <= 0.05 * nodes & (miss - cur) <= 0.01 * nodes
      if (d == 0L) ok0 <- ok0 & good else ok12 <- ok12 & good
    }
    feas <- outer(ok0, ok12, "&")
    for (cl in names(Hc)) {
      nodes <- sum(Nc[[cl]][, "nodes"]); if (nodes < max(1, min_nodes)) next
      miss <- outer(Hc[[cl]][1, fi, , "miss"], colSums(Hc[[cl]][2:3, fi, , "miss"]), "+")
      calls <- outer(Hc[[cl]][1, fi, , "calls"], colSums(Hc[[cl]][2:3, fi, , "calls"]), "+")
      wrong <- outer(Hc[[cl]][1, fi, , "wrong"], colSums(Hc[[cl]][2:3, fi, , "wrong"]), "+")
      feas <- feas & miss <= 0.025 * nodes & (calls < 500 | wrong <= 0.05 * calls)
    }
    if (!is.null(He3)) {
      calls <- outer(He3[1, fi, , "calls"], colSums(He3[2:3, fi, , "calls"]), "+")
      feas <- feas & calls <= 0.05 * sum(Ne3[, "nodes"])
    }
    hits <- Reduce(`+`, lapply(names(Hp), function(f) outer(Hp[[f]][1, fi, , "hit"], colSums(Hp[[f]][2:3, fi, , "hit"]), "+")))
    eff <- sum(vapply(Np, function(x) sum(x[, "effect"]), numeric(1)))
    power <- hits / eff
    if (any(feas)) {
      k <- which(feas & power == max(power[feas]), arr.ind = TRUE)[1, ]
      cand <- list(fi = fi, j0 = unname(k[1]), j12 = unname(k[2]), power = power[k[1], k[2]], n_feasible = sum(feas))
      if (is.null(best) || cand$power > best$power) best <- cand
    }
  }
  if (!is.null(best)) best$constants <- c(f = C$floors[best$fi], d_obs = C$grid[best$j0], d_unobs = C$grid[best$j12])
  best
}

# Full tables of one assignment: a combination per dataset (list of fi, j0, j12 per dataset).
evaluate <- function(C, fi, j0, j12, label) {
  H <- C$hist; N <- C$N; M <- C$M; n <- nrow(M)
  pick <- function(stat) cbind(H[cbind(seq_len(n), 1L, fi, j0, match(stat, dimnames(H)[[5]]))],
                               H[cbind(seq_len(n), 2L, fi, j12, match(stat, dimnames(H)[[5]]))],
                               H[cbind(seq_len(n), 3L, fi, j12, match(stat, dimnames(H)[[5]]))])
  calls <- pick("calls"); wrong <- pick("wrong"); hit <- pick("hit"); miss <- pick("miss")
  nodes <- N[, , "nodes"]; eff <- N[, , "effect"]; cur <- N[, , "inner_cur"]; outer_cur <- N[, , "outer_cur"]
  long <- do.call(rbind, lapply(1:3, function(d) data.frame(M[c("dataset_id", "wavelength", "design", "class", "landscape_id")],
    distance = d - 1L, nodes = nodes[, d], effect = eff[, d], calls = calls[, d], wrong = wrong[, d], hit = hit[, d],
    miss = miss[, d], inner_cur = cur[, d], outer_cur = outer_cur[, d], zp_hit = N[, d, "zp_hit"], zp_calls = N[, d, "zp_calls"])))
  ag <- function(by) do.call(rbind, lapply(split(long, long[by], drop = TRUE), function(y) cbind(y[1, by, drop = FALSE], data.frame(
    nodes = sum(y$nodes), inner = sum(y$miss) / sum(y$nodes), inner_cur = sum(y$inner_cur) / sum(y$nodes),
    cover = 1 - (sum(y$miss) + sum(y$outer_cur)) / sum(y$nodes), cover_cur = 1 - (sum(y$inner_cur) + sum(y$outer_cur)) / sum(y$nodes),
    calls = sum(y$calls), call_rate = sum(y$calls) / sum(y$nodes), wrong = if (sum(y$calls)) sum(y$wrong) / sum(y$calls) else NA_real_,
    power = if (sum(y$effect)) sum(y$hit) / sum(y$effect) else NA_real_,
    zp_power = if (sum(y$effect)) sum(y$zp_hit) / sum(y$effect) else NA_real_))))
  nn <- long[long$class != "e3", ]
  coarse <- ag(c("wavelength", "class")); coarse <- coarse[coarse$class != "e3", ]
  fine <- ag(c("wavelength", "design", "distance")); fine <- fine[fine$design != "e3", ]
  fam <- do.call(rbind, lapply(split(nn, nn$class), function(y) data.frame(class = y$class[1], power = sum(y$hit) / sum(y$effect),
    zp_power = sum(y$zp_hit) / sum(y$effect), calls = sum(y$calls), wrong = sum(y$wrong) / max(1, sum(y$calls)))))
  e3 <- long[long$class == "e3", ]
  crit <- c(
    c1_coarse = all(coarse$inner <= 0.025 + 1e-12), c1_fine = all(fine$inner <= 0.05 + 1e-12),
    c2_e3 = if (nrow(e3)) sum(e3$calls) / sum(e3$nodes) <= 0.05 + 1e-12 else NA,
    c3_wrong = all(is.na(coarse$wrong) | coarse$calls < 500 | coarse$wrong <= 0.05 + 1e-12),
    c4_cover = all(fine$cover >= fine$cover_cur - 0.01 - 1e-12),
    c5_power = all(fam$power >= 0.8 * fam$zp_power - 1e-12))
  list(label = label, coarse = coarse, fine = fine, family = fam, e3_rate = if (nrow(e3)) sum(e3$calls) / sum(e3$nodes) else NA,
       criteria = crit, pass = all(crit, na.rm = TRUE), long = long)
}
show <- function(E) {
  cat("\n==", E$label, "==\n")
  print(E$coarse[, c("wavelength", "class", "nodes", "inner", "inner_cur", "cover", "cover_cur", "calls", "wrong", "power", "zp_power")], digits = 3, row.names = FALSE)
  cat("worst fine cell: inner", round(max(E$fine$inner), 4), " cover drop", round(max(E$fine$cover_cur - E$fine$cover), 4), "\n")
  print(E$family, digits = 3, row.names = FALSE)
  cat("e3 rate", round(E$e3_rate, 4), "\ncriteria:", paste(names(E$criteria), E$criteria), "\n")
}
idx <- function(C, cst) c(fi = match(cst[["f"]], C$floors), j0 = which.min(abs(C$grid - cst[["d_obs"]])), j12 = which.min(abs(C$grid - cst[["d_unobs"]])))

if (stage == "v7") {
  C <- load_collect("v7"); M <- C$M; D <- C$D
  cat("v7 status:\n"); print(table(C$meta$status, C$meta$family))
  cat("checks: max |pred - old fit|", max(C$meta$old_pred_diff, na.rm = TRUE), " datasets compared", sum(is.finite(C$meta$old_pred_diff)),
      "\n        sd mismatches", sum(D$sd_mismatch), " max |reference check|", max(abs(C$meta$ref_check), na.rm = TRUE), "\n")
  cur <- c(f = 0.009, d_obs = 0.6, d_unobs = 1.1); ci <- idx(C, cur); n <- nrow(M)
  E0 <- evaluate(C, rep(ci[["fi"]], n), rep(ci[["j0"]], n), rep(ci[["j12"]], n), "step 0: current interval (inner side = reported sd)")
  cat("check: histogram at the current constants reproduces inner misses:", isTRUE(all.equal(sum(E0$long$miss), sum(E0$long$inner_cur))),
      " and z >= 1.96 calls:", sum(E0$long$calls), "vs", sum(D$z196_calls), "\n")
  show(E0)
  cat("\nstep 0: opposite sign and inner miss by current z (non-neutral):\n")
  zb <- merge(C$zbin, M[c("dataset_id", "class")], by = "dataset_id"); zb <- zb[zb$class != "e3", ]
  zt <- do.call(rbind, lapply(split(zb, zb[c("class", "distance", "bin")], drop = TRUE), function(y) data.frame(class = y$class[1],
    distance = y$distance[1], bin = y$bin[1], nodes = sum(y$nodes), inner = sum(y$inner) / sum(y$nodes),
    opposite = sum(y$opposite) / sum(y$nodes), wrong = sum(y$wrong) / sum(y$nodes))))
  print(zt[order(zt$class, zt$distance, zt$bin), ], digits = 3, row.names = FALSE)
  room <- all(E0$coarse$inner_cur <= 0.01 + 1e-12)
  cat("\nGATE 0: every wavelength x class cell has current inner miss <= 1%:", room, "\n")
  # Observables: label = dataset's current inner miss <= 1% (non-neutral datasets).
  inner_ds <- rowSums(C$N[, , "inner_cur"]) / pmax(1, rowSums(C$N[, , "nodes"]))
  nn <- M$class != "e3"; safe <- inner_ds <= 0.01
  scr <- do.call(rbind, lapply(observables, function(o) {
    v <- M[[o]]; if (o %in% c("S_B", "obs_spread", "trend_resid")) v <- log(pmax(v, 1e-12))
    a <- vapply(c("e", "c2"), function(f) auc(v[nn & M$class == f], safe[nn & M$class == f]), numeric(1))
    data.frame(observable = o, auc_e = a[["e"]], auc_c2 = a[["c2"]], direction = ifelse(mean(a) >= 0.5, "high = safe", "low = safe"),
               auc_e_dir = ifelse(mean(a) >= 0.5, a[["e"]], 1 - a[["e"]]), auc_c2_dir = ifelse(mean(a) >= 0.5, a[["c2"]], 1 - a[["c2"]]))
  }))
  cat("\nobservables (label: dataset inner miss <= 1%; share safe e", round(mean(safe[nn & M$class == "e"]), 3), ", c2",
      round(mean(safe[nn & M$class == "c2"]), 3), "):\n"); print(scr, digits = 3, row.names = FALSE)
  cat("\nstep 1, candidate A (one set of constants):\n")
  A <- search(C, rep(TRUE, n))
  EA <- NULL
  if (is.null(A)) cat("A: no feasible combination on the grid\n") else {
    print(A[c("constants", "power", "n_feasible")])
    EA <- evaluate(C, rep(A$fi, n), rep(A$j0, n), rep(A$j12, n), "candidate A"); show(EA)
  }
  B <- NULL; EB <- NULL
  okB <- scr$auc_e_dir >= 0.8 & scr$auc_c2_dir >= 0.8 & ((scr$auc_e >= 0.5) == (scr$auc_c2 >= 0.5))
  if (room) cat("\ngate 0 passed: candidate A only (plan)\n") else if (!any(okB, na.rm = TRUE)) {
    cat("\ngate 0: no room and no observable with AUC >= 0.8 in e and c2: stop (plan)\n")
  } else {
    o <- scr[which(okB)[which.max(pmin(scr$auc_e_dir, scr$auc_c2_dir)[okB])], ]
    v <- M[[o$observable]]; if (o$observable %in% c("S_B", "obs_spread", "trend_resid")) v <- log(pmax(v, 1e-12))
    sgn <- if (o$direction == "high = safe") 1 else -1
    cuts <- sort(unique(v[nn & is.finite(v)])); y <- safe[nn]; vv <- v[nn]
    J <- vapply(cuts, function(cu) { pr <- sgn * vv >= sgn * cu; mean(pr[y], na.rm = TRUE) - mean(pr[!y], na.rm = TRUE) }, numeric(1))
    cut <- cuts[which.max(J)]
    cls <- ifelse(is.finite(v) & sgn * v >= sgn * cut, "safe", "unsafe")
    cat("\ncandidate B: observable", o$observable, "(", o$direction, "), cut", signif(cut, 4), " Youden", round(max(J), 3), "\n")
    print(table(cls, M$class))
    sB <- lapply(c(safe = "safe", unsafe = "unsafe"), function(k) search(C, cls == k, min_nodes_class))
    for (k in names(sB)) { cat(k, ":\n"); if (is.null(sB[[k]])) cat("  no feasible combination\n") else print(sB[[k]][c("constants", "power", "n_feasible")]) }
    if (!any(vapply(sB, is.null, logical(1)))) {
      fi <- ifelse(cls == "safe", sB$safe$fi, sB$unsafe$fi); j0 <- ifelse(cls == "safe", sB$safe$j0, sB$unsafe$j0)
      j12 <- ifelse(cls == "safe", sB$safe$j12, sB$unsafe$j12)
      EB <- evaluate(C, fi, j0, j12, "candidate B (pooled)"); show(EB)
      B <- list(observable = o$observable, log = o$observable %in% c("S_B", "obs_spread", "trend_resid"), sign = sgn, cut = cut,
                safe = sB$safe$constants, unsafe = sB$unsafe$constants)
    }
  }
  cand <- list()
  route_B <- !room && any(okB, na.rm = TRUE)
  if (!is.null(EA) && EA$pass && (room || route_B)) cand$A <- list(type = "A", constants = A$constants)
  if (!is.null(EB) && EB$pass && !room) cand$B <- c(list(type = "B"), B)
  pooled_power <- function(E) { nn <- E$long[E$long$class != "e3", ]; sum(nn$hit) / sum(nn$effect) }
  if (length(cand)) for (k in names(cand)) cand[[k]]$power <- pooled_power(if (k == "A") EA else EB)
  chosen <- if (!length(cand)) NULL else cand[[which.max(vapply(cand, `[[`, numeric(1), "power"))]]
  verdict <- if (is.null(chosen)) "no candidate met the criteria on v7: stop, no v9" else paste("chosen", chosen$type, "-> v9")
  cat("\nVERDICT (v7):", verdict, "\n")
  dev_save_rds(list(E0 = E0[c("coarse", "fine", "family", "e3_rate", "criteria")], zbin = zt, screen = scr, room = room,
                    A = A, EA = if (is.null(EA)) NULL else EA[c("coarse", "fine", "family", "e3_rate", "criteria", "pass")],
                    B = B, EB = if (is.null(EB)) NULL else EB[c("coarse", "fine", "family", "e3_rate", "criteria", "pass")],
                    chosen = chosen, verdict = verdict), p("eval_v7.rds"))
} else if (stage == "v9") {
  E7 <- readRDS(p("eval_v7.rds")); ch <- E7$chosen
  if (is.null(ch)) stop("no candidate was chosen on v7")
  C <- load_collect("v9"); M <- C$M; n <- nrow(M)
  cat("v9 status:\n"); print(table(C$meta$status, paste(C$meta$family, C$meta$truth_multiple)))
  if (ch$type == "A") {
    k <- idx(C, ch$constants); E <- evaluate(C, rep(k[["fi"]], n), rep(k[["j0"]], n), rep(k[["j12"]], n), "v9, candidate A")
  } else {
    v <- M[[ch$observable]]; if (ch$log) v <- log(pmax(v, 1e-12))
    cls <- ifelse(is.finite(v) & ch$sign * v >= ch$sign * ch$cut, "safe", "unsafe"); print(table(cls, M$class))
    ks <- idx(C, ch$safe); ku <- idx(C, ch$unsafe)
    E <- evaluate(C, ifelse(cls == "safe", ks[["fi"]], ku[["fi"]]), ifelse(cls == "safe", ks[["j0"]], ku[["j0"]]),
                  ifelse(cls == "safe", ks[["j12"]], ku[["j12"]]), "v9, candidate B")
  }
  show(E)
  verdict <- if (E$pass) "sdcal passed on v9" else "sdcal failed on v9"
  cat("\nVERDICT (v9):", verdict, "\n")
  dev_save_rds(list(E = E[c("coarse", "fine", "family", "e3_rate", "criteria", "pass")], long = E$long, chosen = ch, verdict = verdict), p("eval_v9.rds"))
} else stop("stage v7 or v9")
