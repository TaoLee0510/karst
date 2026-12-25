# Step 12.1 (local): independent recheck of the delivered numbers from the raw
# outputs (results/), with code separate from the producing scripts.
#   Rscript scripts/s12_recheck.R      (after s12_recheck_red.R has been pulled to results/recheck/)
# Output manifest/recheck.tsv
rows <- list(); add <- function(part, item, recomputed, delivered, tol, file) rows[[length(rows) + 1L]] <<- data.frame(part = part, item = item,
  recomputed = recomputed, delivered = delivered, tolerance = tol, pass = isTRUE(abs(recomputed - delivered) <= tol), table = file)
hm <- function(d, v) { d <- d[is.finite(d[[v]]), ]; t <- tapply(d[[v]], paste(d$source, d$target_uid), mean)
  s <- tapply(t, sub(" .*$", "", names(t)), mean); mean(s) }
## P1 Salehi: one target's four arms (panel), from the RED dense recomputation
rr <- readRDS("results/recheck/recheck_red.rds")
ps <- utils::read.delim("p1_alfak/paired_scores.tsv", stringsAsFactors = FALSE)
p <- rr$panel; d <- ps[ps$key == p$key, ]
for (m in c("K", "N", "A", "P")) add("P1 panel", paste0("dense S_", m, " ", p$key), p[[paste0("S_", m)]], d[[paste0("S_", m)]], 1e-10, "p1_alfak/paired_scores.tsv")
add("P1 panel", "dense K-ALFAK", p$KA, d$S_K - d$S_A, 1e-10, "p1_alfak/paired_scores.tsv")
add("P1 panel", "dense N-P", p$NP, d$S_N - d$S_P, 1e-10, "p1_alfak/paired_scores.tsv")
add("P1 panel", "dense sum of Q (K)", p$sumQ_K, 1, 1e-10, "-")
## P1 Salehi: group contributions per source equal each source's total difference
tb <- utils::read.delim("p1_salehi/tv_by_task.tsv", stringsAsFactors = FALSE)
gc <- utils::read.delim("p1_salehi/group_contributions.tsv", stringsAsFactors = FALSE)
for (cmp in c("K-N", "N-P", "A-K")) { g <- gc[gc$comparison == cmp & gc$main_pair & gc$stratum != ">60", ]
  a <- strsplit(cmp, "-")[[1]]; t <- tb[tb$main_pair & tb$window == "main", ]
  t$d <- t[[paste0("S_", a[1])]] - t[[paste0("S_", a[2])]]
  g$sum4 <- g$g1_major + g$g2_C_seen + g$g3_not_in_C + g$g4_OTHER
  for (s in sort(unique(t$source))) add("P1 groups", paste(cmp, "source", s, ": sum of 4 groups vs score difference"),
    hm(g[g$source == s, ], "sum4"), hm(t[t$source == s, ], "d"), 1e-10, "p1_salehi/group_contributions.tsv") }
## P1 Salehi: denominators, uniqueness, closure
rw <- utils::read.delim("p1_salehi/rows.tsv", stringsAsFactors = FALSE)
add("P1 denominators", "unique (traj, target) keys among the main rows", length(unique(rw$key)), nrow(rw), 0, "p1_salehi/rows.tsv")
add("P1 denominators", "main-pair rows", sum(rw$main_pair & rw$window == "main"), 328, 0, "p1_salehi/rows.tsv")
gp <- utils::read.delim("p1_salehi/group_probabilities.tsv", stringsAsFactors = FALSE)
add("P1 closure", "max |group Q sum - 1|", max(abs(gp$Q_sum - 1)), 0, 1e-10, "p1_salehi/group_probabilities.tsv")
## Oracle: one landscape's Oracle - N at 30 days (dev_L10)
bl <- utils::read.delim("p1_oracle/by_landscape.tsv", stringsAsFactors = FALSE)
v <- bl$diff[bl$comparison == "Oracle-N" & bl$measure == "score_obs" & bl$horizon == 30 & bl$landscape_id == "dev_L10"]
add("Oracle", "dev_L10 Oracle-N, 30 d, sampled D (dense recheck)", rr$oracle_landscape_mean, v, 1e-10, "p1_oracle/by_landscape.tsv")
## P2: H1 at lambda 1.6 and H2 components at lambda 1.2 from the evaluation records
key <- do.call(rbind, lapply(list.files("results/p2_confirm/key", full.names = TRUE), readRDS))
lt <- utils::read.delim("p2_confirm/landscapes.tsv", stringsAsFactors = FALSE); lt <- lt[lt$subset == "all scorable", ]
lam_of <- function(w) as.numeric(sub("^w", "", w))
one_l <- function(l) {
  ds <- key$dataset_id[key$role == "core" & lam_of(key$wavelength_class) == l]
  per <- lapply(ds, function(id) { e <- readRDS(file.path("results/p2_confirm/eval", paste0(id, ".rds")))
    if (!identical(e$status, "ok")) return(NULL)
    n <- e$nodes[e$nodes$category == "D", ]
    ed <- e$edges; if (!is.null(ed)) ed <- ed[(ed$cat_from == "D" | ed$cat_to == "D") & ed$dt != 0, ]
    sc <- function(dp, dt) { dp[abs(dp) < 1e-12] <- 0; ifelse(dp == 0, 0.5, as.numeric(sign(dp) == sign(dt))) }
    data.frame(landscape = e$landscape_id, mseB = if (nrow(n)) mean((n$B - n$truth)^2) else NA, mseC = if (nrow(n)) mean((n$C1.00 - n$truth)^2) else NA,
               dB = if (!is.null(ed) && nrow(ed)) mean(sc(ed$dp_B, ed$dt)) else NA, dT = if (!is.null(ed) && nrow(ed)) mean(sc(ed$dp_T, ed$dt)) else NA) })
  per <- do.call(rbind, per)
  L <- stats::aggregate(cbind(mseB, mseC, dB, dT) ~ landscape, per, mean, na.action = na.pass, na.rm = TRUE)
  L }
L16 <- one_l(1.6); L12 <- one_l(1.2)
add("P2", "H1 lambda 1.6: mean over landscapes of T - B", mean(L16$dT - L16$dB, na.rm = TRUE), mean(lt$dir_T[lt$lambda == 1.6] - lt$dir_B[lt$lambda == 1.6], na.rm = TRUE), 1e-12, "p2_confirm/landscapes.tsv")
add("P2", "H2 lambda 1.2: mean landscape MSE of B", mean(L12$mseB, na.rm = TRUE), mean(lt$mse_B[lt$lambda == 1.2], na.rm = TRUE), 1e-12, "p2_confirm/landscapes.tsv")
add("P2", "H2 lambda 1.2: mean landscape MSE of C1", mean(L12$mseC, na.rm = TRUE), mean(lt$mse_C[lt$lambda == 1.2], na.rm = TRUE), 1e-12, "p2_confirm/landscapes.tsv")
L16b <- one_l(1.6)
v <- jsonlite::fromJSON("p2_confirm/verdict.json")
h2 <- sqrt(mean(L12$mseC, na.rm = TRUE) + mean(L16$mseC, na.rm = TRUE)) / sqrt(mean(L12$mseB, na.rm = TRUE) + mean(L16$mseB, na.rm = TRUE))
add("P2", "H2 ratio from the two lambdas", h2, v$H2$H2, 1e-12, "p2_confirm/verdict.json")
add("P2", "fit_sha256 lines (locked predictions)", length(readLines("results/p2_confirm/fits_sha256.txt")), 3000, 0, "results/p2_confirm/fits_sha256.txt")
R <- do.call(rbind, rows)
utils::write.table(R, "manifest/recheck.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
print(R[, c("part", "item", "recomputed", "delivered", "pass")], row.names = FALSE)
cat(sum(R$pass), "of", nrow(R), "checks pass\n")
