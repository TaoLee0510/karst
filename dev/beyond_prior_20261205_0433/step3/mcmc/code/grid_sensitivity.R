# W3.4c, labelled SENSITIVITY after the recorded verdict (decides nothing): is the 17-point grid's median limited by
# its step (0.53)? (1) the same 17^3 weights read with the mass of each grid point spread evenly over its own cell
# (+- half a step, clipped to the box) instead of "at and below the point"; (2) for drv_L12_b_A2_T50_main, a grid with
# the dosage axis refined to a step of 0.133 over [-5.5, -1.5] (curvature and residual on the same 17 points).
source("/Users/4482173/Documents/GitHub/karst/dev/beyond_prior_20261205_0433/step3/mcmc/code/common.R")
source(file.path(MC, "code", "analyse.R"))
cell_median <- function(axis, mass) {
  h <- diff(axis)[1]; lo <- pmax(axis - h / 2, BOX[["lower"]]); hi <- pmin(axis + h / 2, BOX[["upper"]])
  cw <- c(0, cumsum(mass) / sum(mass)); k <- which(cw[-1] >= 0.5)[1]
  lo[k] + (0.5 - cw[k]) / (cw[k + 1] - cw[k]) * (hi[k] - lo[k])
}
sc <- utils::read.delim(file.path(MC, "tables", "part2_scales.tsv"))
rows <- list()
for (i in seq_len(nrow(sc))) {
  g <- readRDS(file.path(MC, "draws", sprintf("grid__%s__%s.rds", sc$model[i], sc$dataset_id[i]))); G <- g$grid
  wt <- ifelse(is.finite(G$objective), exp(-(G$objective - min(G$objective[is.finite(G$objective)]))), 0)
  mass <- vapply(g$axis, function(a) sum(wt[abs(G[[sc$scale[i]]] - a) < 1e-9]), 0)
  rows[[i]] <- data.frame(sc[i, c("dataset_id", "model", "scale", "mcmc_median", "rhat", "ess_bulk")],
                          grid_median = sc$grid_median[i], diff_as_written = sc$difference[i],
                          grid_median_cell = cell_median(g$axis, mass), max_point_mass = max(mass) / sum(mass))
}
x <- do.call(rbind, rows); x$diff_cell <- x$grid_median_cell - x$mcmc_median
utils::write.table(x, file.path(MC, "tables", "grid_sensitivity_cell.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
options(width = 200); print(x, digits = 3)
if ("fine" %in% commandArgs(TRUE)) {
  id <- "drv_L12_b_A2_T50_main"; out <- list()
  for (m in names(MODELS)) {
    fit <- readRDS(fit_path(id, m))$fit; b <- build_objective(fit, "free"); karst:::sparse_joint_fix_inner_start(b$obj$env)
    coarse <- seq(BOX[["lower"]], BOX[["upper"]], length.out = 17)
    fine <- seq(-5.5, -1.5, by = (BOX[["upper"]] - BOX[["lower"]]) / 64)
    G <- expand.grid(dosage = fine, curvature = coarse, residual = coarse)
    t0 <- Sys.time()
    G$objective <- vapply(seq_len(nrow(G)), function(k) tryCatch(suppressWarnings(as.numeric(b$obj$fn(unlist(G[k, 1:3])))), error = function(e) NA_real_), 0)
    wt <- ifelse(is.finite(G$objective), exp(-(G$objective - min(G$objective, na.rm = TRUE))), 0)
    mass <- vapply(fine, function(a) sum(wt[abs(G$dosage - a) < 1e-9]), 0)
    out[[m]] <- data.frame(dataset_id = id, model = m, scale = "dosage", points = nrow(G), nonfinite = sum(!is.finite(G$objective)),
                           step = diff(fine)[1], median_as_written = grid_median(fine, mass), median_cell = cell_median(fine, mass),
                           mcmc_median = sc$mcmc_median[sc$dataset_id == id & sc$model == m & sc$scale == "dosage"],
                           minutes = as.numeric(difftime(Sys.time(), t0, units = "mins")))
    saveRDS(G, file.path(MC, "draws", sprintf("grid_fine_dosage__%s__%s.rds", m, id)))
    print(out[[m]])
  }
  utils::write.table(do.call(rbind, out), file.path(MC, "tables", "grid_sensitivity_fine_dosage.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
}
