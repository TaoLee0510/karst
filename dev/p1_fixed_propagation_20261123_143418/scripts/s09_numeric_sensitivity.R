# Step 09 (local): point values of delta, R, U, G_DA without the origins whose deterministic
# forecasts are numerically uncertain (m 2 vs m 1 TV > 1e-3) or were not checked (|E| > 200000),
# on the main row set and on all 117 rows; plus the closure-1 versions. MC SE is not recomputed.
#   Rscript scripts/s09_numeric_sensitivity.R   -> attribution/numeric_sensitivity.tsv
P <- utils::read.delim("scores/paired_rows.tsv", stringsAsFactors = FALSE); P <- P[P$main_pair, ]
dr <- utils::read.delim("qa/det_runs.tsv", stringsAsFactors = FALSE); dr <- dr[dr$set == "main", ]
O <- readRDS("results/inventory/origins.rds"); O <- O[O$set == "main" & O$frozen_status == "ok", ]
bad <- unique(dr$traj_id[dr$variant %in% c("DA_m2", "DF_m2") & dr$max_tv_to_main_variant > 1e-3]); unchk <- O$traj_id[O$nE > 2e5]
hm <- function(d, v) { d <- d[is.finite(d[[v]]), , drop = FALSE]; t <- tapply(d[[v]], paste(d$source, d$target_uid), mean)
  s <- tapply(t, sub(" .*$", "", names(t)), mean); c(value = mean(s), rows = nrow(d), sources = length(s)) }
G <- function(D, a) D[[paste0("L_K_", a)]] - D[[paste0("L_N_", a)]]
six <- c("AB", "DA", "FB", "FL", "AL", "DF"); ok6 <- Reduce(`&`, lapply(six, function(a) is.finite(G(P, a))))
sets <- list(main = ok6, main_without_flagged = ok6 & !P$traj_id %in% bad, main_checked_ok_only = ok6 & !P$traj_id %in% c(bad, unchk),
             all117 = rep(TRUE, nrow(P)), all117_without_flagged = !P$traj_id %in% bad, all117_checked_ok_only = !P$traj_id %in% c(bad, unchk))
out <- list()
for (nm in names(sets)) { D <- P[sets[[nm]], ]
  st <- list(G_AB = G(D, "AB"), G_DA = G(D, "DA"), delta = G(D, "DA") - G(D, "AB"), U = G(D, "DA") - G(D, "DF"),
             R = G(D, "DF") - G(D, "FL"), delta_closure1 = G(D, "DA_c1") - G(D, "AB"), R_closure1 = G(D, "DF_c1") - G(D, "FL"))
  for (s in names(st)) { D$v <- st[[s]]; h <- hm(D, "v"); out[[length(out) + 1L]] <- data.frame(row_set = nm, statistic = s, value = h[["value"]], rows = h[["rows"]], sources = h[["sources"]]) } }
o <- do.call(rbind, out); utils::write.table(o, "attribution/numeric_sensitivity.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
cat("flagged (m2 TV > 1e-3):", paste(bad, collapse = ", "), "\nnot checked (|E| > 200000):", length(unchk), "\n")
print(reshape(o[, c("row_set", "statistic", "value")], idvar = "statistic", timevar = "row_set", direction = "wide"), digits = 3, row.names = FALSE)
print(unique(o[, c("row_set", "rows", "sources")][o$statistic %in% c("G_DA", "R"), ]), row.names = FALSE)
