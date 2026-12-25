# W3.4c: the verdict by NOTE_P0 section 6 (fix F3) with the main session's rulings of 2026-12-06 06:33.
source("/Users/4482173/Documents/GitHub/karst/dev/beyond_prior_20261205_0433/step3/mcmc/code/common.R")
tab <- function(n) utils::read.delim(file.path(MC, "tables", n), stringsAsFactors = FALSE)
p1 <- tab("part1_summary.tsv"); p2 <- tab("part2_summary.tsv"); sc <- tab("part2_scales.tsv")
get <- function(d, id, m) d[d$dataset_id == id & d$model == m, , drop = FALSE]

rows <- list()
for (id in DATASETS$dataset_id) {
  a <- get(p1, id, "default"); b <- get(p1, id, "K0a"); a2 <- get(p2, id, "default"); b2 <- get(p2, id, "K0a")
  sa <- get(sc, id, "default"); sb <- get(sc, id, "K0a")
  stopifnot(nrow(a) == 1, nrow(b) == 1, nrow(a2) == 1, nrow(b2) == 1, nrow(sa) == 3, nrow(sb) == 3)
  ev_def <- a$evaluable && a2$evaluable; ev_k <- b$evaluable && b2$evaluable
  # K0a per threshold: meets it where the default meets it; where the default misses it, not worse than the default
  t1 <- if (a$pass_T1) b$pass_T1 else b$share_d_le_0.5 >= a$share_d_le_0.5
  t2 <- if (a$pass_T2) b$pass_T2 else b$d_largest <= a$d_largest
  t3 <- if (a$pass_T3) b$pass_T3 else b$share_r_in >= a$share_r_in
  da <- abs(sa$difference); db <- abs(sb$difference)
  s_ok <- ifelse(da <= 0.25, db <= 0.25, db <= da)
  rows[[id]] <- data.frame(
    dataset_id = id, cell = DATASETS$cell[DATASETS$dataset_id == id],
    def_p1_evaluable = a$evaluable, def_p2_evaluable = a2$evaluable, k0a_p1_evaluable = b$evaluable, k0a_p2_evaluable = b2$evaluable,
    def_evaluable = ev_def, k0a_evaluable = ev_k, judged = ev_def && ev_k,
    def_part1_pass = a$pass, def_part2_pass = a2$pass, k0a_part1_pass_strict = b$pass, k0a_part2_pass_strict = b2$pass,
    k0a_T1 = t1, k0a_T2 = t2, k0a_T3 = t3, k0a_part1 = t1 && t2 && t3,
    k0a_scales_ok = paste(ifelse(s_ok, "y", "n"), collapse = ""), k0a_part2 = all(s_ok),
    k0a_both = t1 && t2 && t3 && all(s_ok),
    def_p1_all_param_evaluable = a$evaluable_all_parameters, k0a_p1_all_param_evaluable = b$evaluable_all_parameters,
    def_p2_all_param_evaluable = a2$evaluable_all_parameters, k0a_p2_all_param_evaluable = b2$evaluable_all_parameters,
    stringsAsFactors = FALSE)
}
v <- do.call(rbind, rows)
utils::write.table(v, file.path(MC, "tables", "verdict_by_dataset.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
judged <- v[v$judged, ]
n <- nrow(judged); fails <- sum(!judged$k0a_both)
verdict <- if (n < 5) sprintf("NOT RUNNABLE on this model: %d data sets evaluable for both models (< 5); K0a stays eligible", n) else
  if (fails <= 1) sprintf("ADEQUATE: K0a passes both parts on %d of %d data sets evaluable for both models", n - fails, n) else
  sprintf("NOT ADEQUATE: K0a fails on %d of %d data sets evaluable for both models; K0a not eligible under 8.2", fails, n)
options(width = 250)
print(v)
cat("\nEvaluable for the default:", sum(v$def_evaluable), " for K0a:", sum(v$k0a_evaluable), " for both:", n, "\n")
cat("VERDICT:", verdict, "\n")
writeLines(c(verdict, sprintf("judged %d; K0a failures among them %d", n, fails)), file.path(MC, "tables", "verdict.txt"))
