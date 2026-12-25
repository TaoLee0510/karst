#!/usr/bin/env Rscript
# Report only (after the v7 verdict, not a judgment): which cells break the current interval,
# and which criterion makes candidate A infeasible on the grid.
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "improve", "common_improve.R"))
C <- readRDS(file.path(dev_results, "improve", "sdcal", "collect_v7_x01.rds"))
ids <- dimnames(C$hist)[[1]]; M <- C$meta[match(ids, C$meta$dataset_id), ]
M$class <- ifelse(M$design == "e3", "e3", ifelse(M$family == "c2", "c2", "e"))
D <- merge(C$dist, M[c("dataset_id", "wavelength", "design", "class", "depth_t0", "depth_t1", "interval")], by = "dataset_id")
D <- D[D$class != "e3", ]
f <- do.call(rbind, lapply(split(D, D[c("wavelength", "design", "distance")], drop = TRUE), function(y) data.frame(
  wavelength = y$wavelength[1], design = y$design[1], distance = y$distance[1], nodes = sum(y$nodes),
  inner = sum(y$inner_cur) / sum(y$nodes), outer = sum(y$outer_cur) / sum(y$nodes), opposite = sum(y$opposite) / sum(y$nodes))))
cat("fine cells with current inner miss > 2.5%:\n"); print(f[f$inner > 0.025, ], digits = 3, row.names = FALSE)
D$depth <- paste(D$depth_t0, D$depth_t1, sep = "/")
g <- do.call(rbind, lapply(split(D[D$class == "e" & D$wavelength >= 0.8, ], D[D$class == "e" & D$wavelength >= 0.8, c("design", "depth")], drop = TRUE),
  function(y) data.frame(design = y$design[1], depth = y$depth[1], inner = sum(y$inner_cur) / sum(y$nodes), opposite = sum(y$opposite) / sum(y$nodes))))
cat("\ne designs at wavelength >= 0.8, by depth pair:\n"); print(g, digits = 3, row.names = FALSE)
# Candidate A: which criterion alone has feasible combinations?
H <- C$hist; nn <- M$class != "e3"; G <- C$grid; Fv <- C$floors
co <- paste(M$wavelength, M$class)
best_inner <- do.call(rbind, lapply(unique(co[nn]), function(cl) {
  h <- colSums(H[co == cl, , , , , drop = FALSE], dims = 1); n <- sum(C$dist$nodes[C$dist$dataset_id %in% ids[co == cl]])
  w <- length(G); data.frame(cell = cl, inner_at_widest = (h[1, length(Fv), w, "miss"] + sum(h[2:3, length(Fv), w, "miss"])) / n,
    calls_at_widest = h[1, length(Fv), w, "calls"] + sum(h[2:3, length(Fv), w, "calls"]))
}))
cat("\nwidest inner side on the grid (f 0.018, d 2.5 for both): inner miss per wavelength x class\n"); print(best_inner[order(best_inner$cell), ], digits = 3, row.names = FALSE)
fine_lab <- paste(M$wavelength, M$design)
fw <- do.call(rbind, lapply(unique(fine_lab[nn]), function(cl) {
  h <- colSums(H[fine_lab == cl, , , , , drop = FALSE], dims = 1); sel <- C$dist$dataset_id %in% ids[fine_lab == cl]
  do.call(rbind, lapply(0:2, function(d) data.frame(cell = cl, distance = d,
    inner_at_widest = h[d + 1, length(Fv), length(G), "miss"] / sum(C$dist$nodes[sel & C$dist$distance == d]))))
}))
cat("\nfine cells above 5% even at the widest inner side:\n"); print(fw[fw$inner_at_widest > 0.05, ], digits = 3, row.names = FALSE)
cat("max over fine cells:", round(max(fw$inner_at_widest), 4), "\n")
