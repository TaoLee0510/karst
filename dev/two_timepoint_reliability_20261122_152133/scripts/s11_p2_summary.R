# Step 11.2: per lambda and arm, scorable edges, true ties dropped, predicted
# ties, fallback share and independent landscape coverage (OLD confirmation,
# frozen definitions; read only).   Rscript scripts/s11_p2_summary.R
old <- "../p1_p2_20261121_2328/p2/confirm"
ev <- lapply(list.files(file.path(old, "eval"), pattern = "\\.rds$", full.names = TRUE), readRDS)
ok <- ev[vapply(ev, function(e) identical(e$status, "ok") && e$role == "core", logical(1))]
lam <- function(w) as.numeric(sub("^w", "", w))
N <- do.call(rbind, lapply(ok, function(e) { n <- e$nodes[e$nodes$category == "D", ]; if (!nrow(n)) return(NULL)
  data.frame(landscape = e$landscape_id, lambda = lam(e$wavelength_class), reason = n$reason) }))
E <- do.call(rbind, lapply(ok, function(e) { x <- e$edges; if (is.null(x)) return(NULL); x <- x[x$cat_from == "D" | x$cat_to == "D", ]
  if (!nrow(x)) return(NULL); data.frame(landscape = e$landscape_id, lambda = lam(e$wavelength_class), dt = x$dt,
    tie_B = abs(x$dp_B) < 1e-12, tie_C1 = abs(x$dp_C1.00) < 1e-12, tie_T = abs(x$dp_T) < 1e-12, tie_F = abs(x$dp_Freq) < 1e-12) }))
out <- do.call(rbind, lapply(c(sort(unique(N$lambda)), Inf), function(l) {
  n <- if (is.finite(l)) N[N$lambda == l, ] else N; e <- if (is.finite(l)) E[E$lambda == l, ] else E
  data.frame(lambda = if (is.finite(l)) l else "all", landscapes = if (is.finite(l)) 20 else 100,
             landscapes_with_D = length(unique(n$landscape)), landscapes_with_edges = length(unique(e$landscape[e$dt != 0])),
             D_nodes = nrow(n), C1_corrected = sum(n$reason %in% c("", NA)), C1_fallback = sum(!(n$reason %in% c("", NA))),
             C1_fallback_share = mean(!(n$reason %in% c("", NA))), edges_all = nrow(e), true_ties_dropped = sum(e$dt == 0),
             scorable_edges = sum(e$dt != 0), predicted_ties_B = sum(e$tie_B & e$dt != 0), predicted_ties_C1 = sum(e$tie_C1 & e$dt != 0),
             predicted_ties_T = sum(e$tie_T & e$dt != 0), predicted_ties_Freq = sum(e$tie_F & e$dt != 0))
}))
utils::write.table(out, "p2_design/historical_summary.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
print(out)
