# P2 stress table (read only): the 600 existing stress evaluations of FD (results/p2_confirm/eval), per scenario x lambda,
# frozen definitions (node -> dataset -> landscape; edges with an end in native D, true ties dropped, predicted ties 0.5).
#   Rscript scripts/p2_stress_table.R     (run in the run folder) -> p2_stress/stress_table.tsv
RUN <- "../forecast_diag_20261123_101435"
key <- do.call(rbind, lapply(list.files(file.path(RUN, "results/p2_confirm/key"), full.names = TRUE), readRDS))
ks <- key[key$role == "stress", ]
sc <- function(dp, dt) { dp[abs(dp) < 1e-12] <- 0; ifelse(dp == 0, 0.5, as.numeric(sign(dp) == sign(dt))) }
rows <- lapply(seq_len(nrow(ks)), function(i) { e <- readRDS(file.path(RUN, "results/p2_confirm/eval", paste0(ks$dataset_id[i], ".rds")))
  st <- if (identical(e$status, "ok")) "ok" else e$status
  n <- if (st == "ok") e$nodes[e$nodes$category == "D", ] else NULL
  ed <- if (st == "ok" && !is.null(e$edges)) e$edges[(e$edges$cat_from == "D" | e$edges$cat_to == "D") & e$edges$dt != 0, ] else NULL
  mse <- function(col) if (!is.null(n) && nrow(n)) mean((n[[col]] - n$truth)^2) else NA
  dir <- function(col) if (!is.null(ed) && nrow(ed)) mean(sc(ed[[col]], ed$dt)) else NA
  data.frame(scenario = ks$scenario[i], lambda = as.numeric(sub("^w", "", ks$wavelength_class[i])), landscape = ks$landscape_id[i], status = st,
             nD = if (is.null(n)) 0 else nrow(n), nE = if (is.null(ed)) 0 else nrow(ed),
             mB = mse("B"), mC = mse("C1.00"), mT = mse("T"), mF = mse("Freq"), dB = dir("dp_B"), dC = dir("dp_C1.00"), dT = dir("dp_T"), dF = dir("dp_Freq")) })
X <- do.call(rbind, rows)
cat("status:", table(X$status), "\n")
out <- do.call(rbind, lapply(split(X, list(X$scenario, X$lambda)), function(d) {
  mm <- function(v) if (all(is.na(d[[v]]))) NA else sqrt(mean(d[[v]], na.rm = TRUE))
  dm <- function(v) if (all(is.na(d[[v]]))) NA else mean(d[[v]], na.rm = TRUE)
  data.frame(scenario = d$scenario[1], lambda = d$lambda[1], landscapes = nrow(d), with_D = sum(d$nD > 0), with_edges = sum(d$nE > 0),
             native_D = sum(d$nD), edges = sum(d$nE), rmse_B = mm("mB"), rmse_C1 = mm("mC"), rmse_T = mm("mT"), rmse_Freq = mm("mF"),
             dir_B = dm("dB"), dir_C1 = dm("dC"), dir_T = dm("dT"), dir_Freq = dm("dF"),
             T_minus_B = if (all(is.na(d$dT))) NA else mean(d$dT - d$dB, na.rm = TRUE), C1_over_B = mm("mC") / mm("mB")) }))
out <- out[order(out$scenario, out$lambda), ]
num <- sapply(out, is.numeric); out[num] <- lapply(out[num], function(v) signif(v, 4))
utils::write.table(out, "p2_stress/stress_table.tsv", sep = "\t", quote = FALSE, row.names = FALSE); print(out, row.names = FALSE)
