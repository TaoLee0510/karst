# W3.4c: grid-only summary (resolution): grid median, the fitted log scale, the largest marginal mass on one grid point.
source("/Users/4482173/Documents/GitHub/karst/dev/beyond_prior_20261205_0433/step3/mcmc/code/common.R")
source(file.path(MC, "code", "analyse.R"))   # grid_median()
rows <- list()
for (id in DATASETS$dataset_id) for (m in names(MODELS)) {
  g <- readRDS(file.path(MC, "draws", sprintf("grid__%s__%s.rds", m, id))); G <- g$grid
  fit <- readRDS(fit_path(id, m))$fit
  fin <- is.finite(G$objective); wt <- ifelse(fin, exp(-(G$objective - min(G$objective[fin]))), 0)
  for (s in c("dosage", "curvature", "residual")) {
    mass <- vapply(g$axis, function(a) sum(wt[abs(G[[s]] - a) < 1e-9]), 0); mass <- mass / sum(mass)
    rows[[length(rows) + 1]] <- data.frame(dataset_id = id, model = m, scale = s,
      fitted = log(fit$trend$scales[[s]]), grid_median = grid_median(g$axis, mass),
      grid_mean = sum(g$axis * mass), grid_sd = sqrt(sum((g$axis - sum(g$axis * mass))^2 * mass)),
      max_point_mass = max(mass), points_with_mass_gt_0.01 = sum(mass > 0.01),
      grid_min_minus_fit = min(G$objective[fin]) - fit$diagnostics$objective)
  }
}
x <- do.call(rbind, rows)
utils::write.table(x, file.path(MC, "tables", "grid_summary.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
options(width = 200); print(x, digits = 3)
