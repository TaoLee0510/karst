# P2 confirmation landscape table: seeds 276001-276100, lambda 0.2, 0.4, 0.8,
# 1.2, 1.6 in this order, 20 consecutive seeds each; patient 1.
#   Rscript scripts/make_tasks_p2_confirm.R     (run in the run folder)
lambdas <- c(0.2, 0.4, 0.8, 1.2, 1.6)
seeds <- 276001L + 0:99
tab <- data.frame(landscape_id = sprintf("conf_L%03d", 1:100), split = "confirm",
                  wavelength_class = paste0("w", rep(lambdas, each = 20)), wavelength = rep(lambdas, each = 20),
                  landscape_seed = seeds, stringsAsFactors = FALSE)
utils::write.table(tab, "tasks/p2_confirm_generate.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
cat("confirmation landscapes:", nrow(tab), "\n"); print(table(tab$wavelength_class))
