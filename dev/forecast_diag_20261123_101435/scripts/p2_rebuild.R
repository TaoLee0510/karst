# Step 09.1 (local): rebuild the OLD P2 confirmation's dataset -> landscape -> lambda
# table from its per-dataset evaluation records (read only) with p2_stat.R, and
# regress the published numbers. The subset passing the package's scale check
# (convergence 0) is rebuilt from its own raw nodes and edges.
#   Rscript scripts/p2_rebuild.R
# Output p2_design/old_landscapes.tsv, p2_design/old_regression.tsv
source("scripts/p2_stat.R")
old <- "../p1_p2_20261121_2328/p2/confirm"
man <- utils::read.delim(file.path(old, "dataset_manifest.tsv"), stringsAsFactors = FALSE)
ev <- lapply(list.files(file.path(old, "eval"), pattern = "\\.rds$", full.names = TRUE), readRDS)
names(ev) <- vapply(ev, function(e) e$dataset_id, character(1))
fs <- lapply(list.files(file.path(old, "fit_status"), pattern = "\\.rds$", full.names = TRUE), readRDS)
conv <- stats::setNames(lapply(fs, function(s) as.integer(s$convergence)), vapply(fs, function(s) s$dataset_id, ""))
v <- jsonlite::fromJSON(file.path(old, "verdict.json"))
LA <- p2_landscape_table(ev, man); LA$subset <- "all scorable"
LC <- p2_landscape_table(ev, man, conv, subset_conv0 = TRUE); LC$subset <- "passed the scale check (convergence 0)"
lm_ <- function(x, col) mean(tapply(x[[col]], x$lambda, mean, na.rm = TRUE), na.rm = TRUE)
stat5 <- function(L) c(ratio = sqrt(lm_(L, "mse_C")) / sqrt(lm_(L, "mse_B")), dir_C_minus_B = lm_(L, "dir_C") - lm_(L, "dir_B"),
                       dir_T_minus_B = { L$d <- L$dir_T - L$dir_B; lm_(L, "d") }, dir_T = lm_(L, "dir_T"), dir_B = lm_(L, "dir_B"))
sA <- stat5(LA); sC <- stat5(LC)
vA <- p2_verdict(LA, n = 20L, B = 2000L, seed = 51122L)
tA <- attr(LA, "totals"); tC <- attr(LC, "totals")
core_ids <- man$dataset_id[man$role == "core"]
reg <- data.frame(
  item = c("landscapes", "lambda classes", "core datasets", "stress datasets", "core scorable", "core convergence 0", "core convergence 1",
           "native D nodes", "scorable edges", "C1/B RMSE ratio, 5 lambdas", "C1-B direction, 5 lambdas", "T direction", "B direction",
           "T-B direction (H1 statistic)", "C1/B ratio lambda 1.2 + 1.6 (H2 statistic)",
           "subset conv 0: core datasets", "subset conv 0: native D nodes", "subset conv 0: edges", "subset conv 0: C1/B ratio",
           "subset conv 0: C1-B direction", "subset conv 0: fallback D nodes"),
  expected = c(100, 5, 800, 200, 800, 583, 217, 33085, 34984, 0.999261, v$point$diff, v$direction$s_T, v$direction$s_B, 0.17107, 0.85008,
               583, 17854, 18704, 1.00025, 0.0397, NA),
  observed = c(nrow(LA), length(unique(LA$lambda)), tA$core, sum(man$role == "stress"), tA$core_ok,
               sum(unlist(conv[core_ids]) == 0L), sum(unlist(conv[core_ids]) == 1L), tA$native_D, tA$edges, sA[["ratio"]],
               sA[["dir_C_minus_B"]], sA[["dir_T"]], sA[["dir_B"]], vA$H1, vA$H2,
               tC$core_ok, tC$native_D, tC$edges, sC[["ratio"]], sC[["dir_C_minus_B"]], sum(LC$fallback_D)),
  tolerance = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 5e-7, 1e-6, 1e-6, 1e-6, 5e-6, 5e-6, 0, 0, 0, 5e-6, 5e-5, NA))
reg$difference <- abs(reg$observed - reg$expected)
reg$pass <- ifelse(is.na(reg$tolerance), NA, reg$difference <= reg$tolerance)
dir.create("p2_design", showWarnings = FALSE)
utils::write.table(rbind(LA, LC), "p2_design/old_landscapes.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(reg, "p2_design/old_regression.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
print(reg, row.names = FALSE)
cat("OLD-set verdict function (n = 20): H1", vA$H1, "[", vA$H1_lower, vA$H1_upper, "] pass", vA$H1_pass,
    "; H2", vA$H2, "[", vA$H2_lower, vA$H2_upper, "] pass", vA$H2_pass, "\n")
