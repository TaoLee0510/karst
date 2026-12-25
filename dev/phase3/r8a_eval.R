#!/usr/bin/env Rscript
# R8(a) evaluation (dev/phase3/r8a_spec.md): per-dataset q_c (round 2) applied
# to the base fit's scored nodes of the original dataset (saved by the R2(i)
# runs, phase1/r2/<kind>/), common coverage criterion per family.
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
classes <- function(distance, count) ifelse(distance == 0L, ifelse(!is.na(count) & count >= 5, "obs5+", "obs<5"),
                                            ifelse(distance == 1L, "unobs_d1", "unobs_d2"))
tasks <- utils::read.delim(file.path(dev_repo, "dev", "phase3", "tasks", "r8a.tsv"), stringsAsFactors = FALSE)
rows <- list(); status <- list()
for (i in seq_len(nrow(tasks))) {
  k <- tasks$kind[[i]]; id <- tasks$dataset_id[[i]]
  q_path <- file.path(dev_results, "phase3", "r8a", "round2", k, paste0(id, ".rds"))
  n_path <- file.path(dev_results, "phase1", "r2", k, paste0(id, ".rds"))
  qx <- if (file.exists(q_path)) readRDS(q_path) else NULL
  nx <- if (file.exists(n_path)) readRDS(n_path) else NULL
  ok <- !is.null(qx) && identical(qx$status, "ok") && !is.null(nx) && identical(nx$status, "ok")
  status[[i]] <- data.frame(kind = k, dataset_id = id, evaluable = ok,
                            n_rep_ok = if (!is.null(qx$n_ok)) qx$n_ok else NA)
  if (!ok) next
  n <- nx$nodes[nx$nodes$distance <= 2L, ]
  sigma <- pmax(n$model_sd, 0.009 * (1 + n$shell))
  cl <- classes(n$distance, n$count_t0 + n$count_t1)
  q <- qx$q[cl]
  err <- n$pred_relative - n$truth_relative
  deficit <- ifelse(n$distance == 0L, 0.6, 1.1)
  now_sd <- sqrt(n$model_sd^2 + (deficit * n$relative)^2 + (0.009 * (1 + n$shell))^2)
  keep <- is.finite(sigma) & is.finite(err) & is.finite(q)
  rows[[i]] <- data.frame(kind = k, family = if (k == "dev") "GRF" else "RMF", dataset_id = id,
                          cell = paste(nx$meta$scenario, if (is.null(nx$meta$wavelength_class)) "" else nx$meta$wavelength_class),
                          class = cl[keep], covered = abs(err[keep]) <= q[keep] * sigma[keep],
                          width = 2 * q[keep] * sigma[keep], width_now = 2 * stats::qnorm(0.975) * now_sd[keep],
                          covered_now = abs(err[keep]) <= stats::qnorm(0.975) * now_sd[keep], stringsAsFactors = FALSE)
}
x <- do.call(rbind, rows); st <- do.call(rbind, status)
cat("evaluable datasets:\n"); print(table(st$kind, st$evaluable))
verdicts <- list()
for (fam in c("GRF", "RMF")) {
  y <- x[x$family == fam, ]
  per <- stats::aggregate(cbind(covered, covered_now, width) ~ dataset_id + cell + class, y, mean)
  cells <- stats::aggregate(cbind(covered, covered_now) ~ cell + class, per, mean)
  pooled <- stats::aggregate(cbind(covered, covered_now) ~ class, per, mean)
  per_ds <- stats::aggregate(covered ~ dataset_id, per, mean)
  width <- stats::median(y$width); width_now <- stats::median(y$width_now)
  frac_evaluable <- mean(st$evaluable[st$kind == if (fam == "GRF") "dev" else "rmf"])
  ok <- c(cells = all(cells$covered >= 0.90), pooled = all(pooled$covered >= 0.93 & pooled$covered <= 0.97),
          datasets = mean(per_ds$covered >= 0.85) >= 0.90, width = width <= 1.25 * width_now,
          evaluable = frac_evaluable >= 0.90)
  cat(sprintf("\n== %s == pooled coverage by class (R8a / current constants):\n", fam))
  print(pooled, digits = 3, row.names = FALSE)
  cat(sprintf("cells >= 0.90: %d of %d (worst %.3f); datasets >= 0.85: %.2f; median width %.4f vs current %.4f (ratio %.2f); evaluable %.2f\n",
              sum(cells$covered >= 0.90), nrow(cells), min(cells$covered), mean(per_ds$covered >= 0.85), width,
              width_now, width / width_now, frac_evaluable))
  cat("checks:", paste(names(ok), ok, collapse = ", "), "\n")
  verdicts[[fam]] <- list(ok = ok, pooled = pooled, width = width, width_now = width_now,
                          worst_cell = min(cells$covered), datasets = mean(per_ds$covered >= 0.85))
}
pass <- all(vapply(verdicts, function(v) all(v$ok), logical(1)))
q_all <- do.call(rbind, lapply(seq_len(nrow(tasks)), function(i) {
  p <- file.path(dev_results, "phase3", "r8a", "round2", tasks$kind[[i]], paste0(tasks$dataset_id[[i]], ".rds"))
  if (!file.exists(p)) return(NULL)
  z <- readRDS(p); if (!identical(z$status, "ok")) return(NULL)
  data.frame(kind = tasks$kind[[i]], t(z$q), check.names = FALSE)
}))
cat("\nmedian q_c (round 2) by family:\n"); print(stats::aggregate(. ~ kind, q_all, stats::median), digits = 3)
cat("\nVERDICT R8(a):", if (pass) "通过" else "不通过", "\n")
dev_save_rds(list(verdicts = verdicts, pass = pass, status = st, q = q_all),
             file.path(dev_results, "phase3", "r8a_evaluation.rds"))
