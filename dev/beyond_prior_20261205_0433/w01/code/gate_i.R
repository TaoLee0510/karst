# W0.1: gate part (i) robustness: landscape-paired timing (a) - (b) major-level recovery (driver known),
# and inflation in timing (a), with landscape bootstrap (10,000 draws, seed 20261205).
mj <- read.delim("/Users/4482173/Documents/GitHub/karst/dev/beyond_prior_20261205_0433/w01/tables/t3_per_dataset.tsv")
mj$infl_dom <- log((mj$expected_fav_dom_t0 + .5) / (mj$counted_fav_dom_t0 + .5))
boot <- function(x, fun = median) { set.seed(20261205); x <- x[is.finite(x)]
  b <- replicate(10000, fun(sample(x, replace = TRUE))); c(est = fun(x), lo = unname(quantile(b, .025)), hi = unname(quantile(b, .975)), n = length(x)) }
out <- list()
for (m in c("karst_default", "karst_known")) for (arm in c("A1", "A2", "A3")) {
  s <- mj[mj$method == m & mj$arm == arm, ]
  pl <- aggregate(cbind(rec_tot, infl_dom) ~ landscape_id + timing, s, mean)
  a <- pl[pl$timing == "a", ]; b <- pl[pl$timing == "b", ]
  ab <- merge(a, b, by = "landscape_id", suffixes = c("_a", "_b"))
  r1 <- boot(ab$rec_tot_a - ab$rec_tot_b); r2 <- boot(a$infl_dom)
  out[[length(out) + 1]] <- data.frame(method = m, arm = arm, n_paired = nrow(ab),
    diff_rec_a_minus_b = r1[1], lo = r1[2], hi = r1[3],
    infl_a = r2[1], infl_lo = r2[2], infl_hi = r2[3], share_land_infl_pos = mean(a$infl_dom > 0),
    share_ds_infl_pos_a = mean(s$infl_dom[s$timing == "a"] > 0))
}
o <- do.call(rbind, out); rownames(o) <- NULL
write.table(o, "/Users/4482173/Documents/GitHub/karst/dev/beyond_prior_20261205_0433/w01/tables/gate_i.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
print(format(o, digits = 3))
