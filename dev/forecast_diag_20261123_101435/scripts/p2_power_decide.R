# Step 09.6 (local): the pre-registered sample-size rule. The smallest n per lambda
# for which, under the main alternative (swap, k = 0.5) and under the sensitivity
# alternative, both hypotheses' unconditional pass probabilities are >= 0.80. When a
# deciding estimate lies within 2 Monte-Carlo SE of 0.80 in the 2000-replicate grid,
# the 10000-replicate grid (new fixed seed 310001) decides with the same rule.
#   Rscript scripts/p2_power_decide.R
# Output p2_design/power_decision.tsv
g2 <- utils::read.delim("p2_design/power_grid.tsv", stringsAsFactors = FALSE)
g10f <- "p2_design/power_grid_outer10000.tsv"
rule <- function(g) {
  d <- g[g$scenario %in% c("swap_half", "sensitivity"), ]
  ok <- tapply(d$H1_pass >= 0.8 & d$H2_pass >= 0.8, d$n_per_lambda, all)
  near <- tapply(abs(d$H1_pass - 0.8) < 2 * d$H1_pass_se | abs(d$H2_pass - 0.8) < 2 * d$H2_pass_se, d$n_per_lambda, any)
  list(ok = ok, near = near, n = if (any(ok)) min(as.integer(names(ok)[ok])) else NA_integer_)
}
r2 <- rule(g2)
# candidates up to and including the chosen one with an estimate near the line
near_used <- any(r2$near[as.integer(names(r2$near)) <= ifelse(is.na(r2$n), Inf, r2$n)])
use10 <- near_used && file.exists(g10f)
g <- if (use10) utils::read.delim(g10f, stringsAsFactors = FALSE) else g2
r <- rule(g)
d <- g[g$scenario %in% c("swap_half", "sensitivity"), c("n_per_lambda", "scenario", "H1_pass", "H1_pass_se", "H2_pass", "H2_pass_se", "both_pass")]
d$meets_080 <- d$H1_pass >= 0.8 & d$H2_pass >= 0.8
d$grid <- if (use10) "10000 outer (seed 310001)" else "2000 outer (seed 300001)"
d$near_line_in_2000_grid <- r2$near[as.character(d$n_per_lambda)]
d$chosen <- d$n_per_lambda == r$n
if (near_used && !file.exists(g10f)) stop("an estimate is within 2 MC SE of 0.80; run the 10000-replicate grid first")
utils::write.table(d, "p2_design/power_decision.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
print(d, row.names = FALSE)
cat("chosen n per lambda:", r$n, if (is.na(r$n)) "(no candidate passes: no new landscapes are generated)" else "", "\n")
