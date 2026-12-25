#!/usr/bin/env Rscript
# Phase 3, R8(b): cross-family conformal calibration (dev/PLAN.md, clarification 5).
# Base fits' scored nodes come from the R2(i) runs (phase1/r2/<kind>/), which
# hold the base fit's prediction and model sd. Families: GRF (dev + heldout),
# RMF, NK.
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
read_kind <- function(kind) {
  files <- list.files(file.path(dev_results, "phase1", "r2", kind), full.names = TRUE)
  do.call(rbind, lapply(files, function(f) {
    x <- readRDS(f)
    if (!identical(x$status, "ok")) return(NULL)
    n <- x$nodes[x$nodes$distance <= 2 & is.finite(x$nodes$model_sd) & x$nodes$model_sd > 0, ]
    data.frame(kind = kind, dataset_id = x$dataset_id,
               cell = paste(x$meta$scenario, if (is.null(x$meta$wavelength_class)) "" else x$meta$wavelength_class),
               distance = n$distance, count = n$count_t0 + n$count_t1, relative = n$relative, shell = n$shell,
               error = n$pred_relative - n$truth_relative, model_sd = n$model_sd, stringsAsFactors = FALSE)
  }))
}
nodes <- do.call(rbind, lapply(c("dev", "heldout", "rmf", "nk"), read_kind))
nodes$family <- ifelse(nodes$kind %in% c("dev", "heldout"), "GRF", toupper(nodes$kind))
nodes$class <- ifelse(nodes$distance == 0L, ifelse(nodes$count >= 5, "obs5+", "obs<5"), paste0("unobs_d", nodes$distance))
nodes$s <- abs(nodes$error) / nodes$model_sd
stress <- {
  ids <- unlist(lapply(c("dev", "heldout"), function(s) {
    x <- utils::read.csv(file.path(dev_inputs, "devbench", sprintf("dataset_index_%s.csv", s)), stringsAsFactors = FALSE)
    x$dataset_id[x$role == "stress"]
  }))
  nodes$dataset_id %in% ids
}
nodes$stress <- stress
cat("datasets per family:\n"); print(tapply(nodes$dataset_id, nodes$family, function(v) length(unique(v))))

# weighted 95% quantile, every dataset equal weight within a class
wq <- function(s, ds, p = 0.95) {
  w <- 1 / as.numeric(table(ds)[ds])
  o <- order(s)
  cw <- cumsum(w[o]) / sum(w)
  s[o][which(cw >= p)[1]]
}
current_sd <- function(x) {
  deficit <- ifelse(x$distance == 0L, 0.6, 1.1)
  sqrt(x$model_sd^2 + (deficit * x$relative)^2 + (0.009 * (1 + x$shell))^2)
}
results <- list()
for (held in c("GRF", "RMF", "NK")) {
  cal <- nodes[nodes$family != held, ]
  q <- sapply(sort(unique(nodes$class)), function(cl) {
    max(vapply(setdiff(c("GRF", "RMF", "NK"), held), function(fam) {
      x <- cal[cal$family == fam & cal$class == cl, ]
      if (!nrow(x)) return(NA_real_)
      wq(x$s, x$dataset_id)
    }, numeric(1)), na.rm = TRUE)
  })
  test <- nodes[nodes$family == held, ]
  test$q <- q[test$class]
  test$covered <- test$s <= test$q
  test$width <- 2 * test$q * test$model_sd
  per <- stats::aggregate(cbind(covered, width) ~ dataset_id + cell + class + stress, test, mean)
  cells <- stats::aggregate(covered ~ cell + class + stress, per, mean)
  pooled <- stats::aggregate(covered ~ class, per, mean)
  per_ds <- stats::aggregate(covered ~ dataset_id, per, mean)
  width <- stats::median(test$width)
  width_now <- stats::median(2 * stats::qnorm(0.975) * current_sd(test))
  ok <- c(cells = all(cells$covered[!cells$stress] >= 0.90),
          pooled = all(pooled$covered >= 0.93 & pooled$covered <= 0.97),
          datasets = mean(per_ds$covered >= 0.85) >= 0.90,
          width = width <= 1.25 * width_now)
  cat(sprintf("\n== held out: %s == q by class: %s\n", held, paste(sprintf("%s %.2f", names(q), q), collapse = ", ")))
  print(pooled, digits = 3, row.names = FALSE)
  cat(sprintf("worst non-stress cell %.3f (%d of %d >= 0.90); datasets >= 0.85: %.2f; width %.4f vs current %.4f\n",
              min(cells$covered[!cells$stress]), sum(cells$covered[!cells$stress] >= 0.90), sum(!cells$stress),
              mean(per_ds$covered >= 0.85), width, width_now))
  cat("checks:", paste(names(ok), ok, collapse = ", "), "\n")
  results[[held]] <- list(q = q, pooled = pooled, ok = ok, width = width, width_now = width_now)
}
pass <- all(vapply(results, function(r) all(r$ok), logical(1)))
cat("\nVERDICT R8(b):", if (pass) "PASSES" else "FAILS", "\n")
dev_save_rds(c(results, list(pass = pass)), file.path(dev_results, "phase3", "r8b_evaluation.rds"))
