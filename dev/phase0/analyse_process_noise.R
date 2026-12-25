#!/usr/bin/env Rscript
# Phase 0, D6 + D4 analysis (dev/PLAN.md): the passage constant c (rule G0),
# the count dispersion of rare karyotypes (G1) and their excess over drift
# (G2). Writes dev/results/phase0/process_noise_summary.rds and prints the
# tables for dev/phase0/report.md.
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
root <- file.path(dev_results, "phase0", "process_noise")
read_all <- function(kind) lapply(list.files(file.path(root, kind), full.names = TRUE), readRDS)

# ---- D6: neutral populations -------------------------------------------------
neutral <- read_all("neutral")
nt <- do.call(rbind, lapply(neutral, function(r) {
  data.frame(bottleneck = r$task$bottleneck, days = r$task$days, replicate = r$task$replicate,
             label = names(r$frequency), p = unname(r$frequency),
             passages = nrow(r$passages), survivors = mean(r$passages$after), stringsAsFactors = FALSE)
}))
p0 <- 0.1
d6 <- do.call(rbind, lapply(split(nt, list(nt$bottleneck, nt$days), drop = TRUE), function(x) {
  per_label <- tapply(x$p, x$label, stats::var)
  f <- mean(per_label) / (p0 * (1 - p0))
  n <- stats::median(x$passages)
  s <- mean(x$survivors)
  data.frame(bottleneck = x$bottleneck[[1]], days = x$days[[1]], passages = n, survivors = s,
             F = f, c_B = s * (1 - (1 - f)^(1 / n)),
             # spread of F over the 10 labels (each label is an independent estimate)
             F_label_sd = stats::sd(per_label / (p0 * (1 - p0))))
}))
d6 <- d6[order(d6$bottleneck, d6$days), ]
c_by_B <- tapply(d6$c_B, d6$bottleneck, stats::median)
c_drift <- stats::median(c_by_B)
cat("\n== D6: neutral drift per passage ==\n"); print(d6, digits = 3, row.names = FALSE)
cat("c_B by bottleneck:", format(c_by_B, digits = 3), "\nc =", format(c_drift, digits = 4), "\n")
G0 <- c_drift >= 0.5 && c_drift <= 4
cat("G0 (c in [0.5, 4]):", G0, "\n")

# ---- D4: replicate e1 windows ------------------------------------------------
reps <- read_all("reps")
by_window <- split(reps, vapply(reps, function(r) r$task$dataset_id, ""))
drift_F <- function(survivors, c) if (!length(survivors)) 0 else 1 - prod(1 - pmin(c / survivors, 1))
d4 <- do.call(rbind, lapply(names(by_window), function(w) {
  rr <- by_window[[w]]
  task <- rr[[1]]$task
  do.call(rbind, lapply(1:2, function(j) {
    day <- rr[[1]]$times[[j]]
    pops <- lapply(rr, function(r) { p <- r$populations[[j]]; p / sum(p) })
    labels <- unique(unlist(lapply(pops, names)))
    mat <- vapply(pops, function(p) { out <- stats::setNames(numeric(length(labels)), labels); out[names(p)] <- p; out },
                  numeric(length(labels)))
    m <- rowMeans(mat); v <- apply(mat, 1, stats::var)
    # predicted drift: passages up to this day, mean survivors per passage index
    surv <- lapply(rr, function(r) r$passages$after[r$passages$day > 0 & r$passages$day <= day + 1e-9])
    k <- min(lengths(surv))
    survivors <- if (k) rowMeans(vapply(surv, function(s) s[seq_len(k)], numeric(k)), dims = 1) else numeric()
    if (k == 1) survivors <- mean(vapply(surv, function(s) s[1], 1))
    f_pred <- drift_F(survivors, c_drift)
    data.frame(window = w, bottleneck = task$bottleneck, spacing = as.numeric(sub(".*_s([0-9]+)_.*", "\\1", w)),
               time_index = c(4L, 8L)[j], day = day, passages = k, F_pred = f_pred,
               karyotype = labels, m = m, v = v, F_k = v / (m * (1 - m)), stringsAsFactors = FALSE)
  }))
}))
d4$rare <- d4$m < 0.01 & 1000 * d4$m >= 0.5
d4$major <- d4$m >= 0.01
d4$D1000 <- 1 + 999 * d4$F_k
d4$D200 <- 1 + 199 * d4$F_k
d4$excess <- d4$F_k / d4$F_pred
summ <- function(x) {
  data.frame(n = nrow(x), median_F = stats::median(x$F_k), median_F_pred = stats::median(x$F_pred),
             median_excess = stats::median(x$excess), median_D1000 = stats::median(x$D1000),
             median_D200 = stats::median(1 + 199 * x$F_k[200 * x$m >= 0.5]))
}
tab <- do.call(rbind, lapply(split(d4, list(d4$bottleneck, d4$spacing, ifelse(d4$major, "major", ifelse(d4$rare, "rare", "tiny"))),
                                   drop = TRUE), function(x) {
  cbind(data.frame(bottleneck = x$bottleneck[[1]], spacing = x$spacing[[1]],
                   class = ifelse(x$major[[1]], "major", ifelse(x$rare[[1]], "rare", "tiny"))), summ(x))
}))
tab <- tab[tab$class != "tiny", ]
tab <- tab[order(tab$class, tab$bottleneck, tab$spacing), ]
cat("\n== D4: process noise of e1 windows (30 replicates; time points 4 and 8 pooled) ==\n")
print(tab, digits = 3, row.names = FALSE)
rare200 <- d4[d4$rare & d4$bottleneck == 200, ]
G1_value <- stats::median(rare200$D1000)
G1 <- G1_value >= 1.5
G2_value <- stats::median(d4$excess[d4$rare & is.finite(d4$excess)])
G2 <- G2_value > 2
cat(sprintf("\nG1: median D (n1 = 1000) of rare karyotypes at bottleneck 200 = %.2f -> %s\n", G1_value,
            if (G1) "R1 enters phase 1" else "R1 skipped"))
cat(sprintf("G2: median F_k / F_pred of rare karyotypes = %.2f -> %s\n", G2_value,
            if (G2) "jackpot excess flagged: R5 allowed as fallback" else "no jackpot flag"))
dev_save_rds(list(d6 = d6, c_by_B = c_by_B, c_drift = c_drift, G0 = G0, d4_table = tab, G1 = G1,
                  G1_value = G1_value, G2 = G2, G2_value = G2_value),
             file.path(dev_results, "phase0", "process_noise_summary.rds"))
