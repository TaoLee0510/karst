# p02b: the pass rules Q1-Q3 of PLAN.md 7.5 applied to the prototype table of
# p02 (15 prototype landscapes per condition; not the design's landscapes).
#   Rscript landscape/proto/p02b_rules.R     (cwd: the karst repository)
# Writes landscape/proto/out/p02b_q1.tsv, p02b_q2.tsv, p02b_q3.tsv
out <- "dev/karst_next_20261205_1433/landscape/proto/out"
tab <- read.delim(file.path(out, "p02_landscapes.tsv"), stringsAsFactors = FALSE)
ctrl <- tab[grepl("^control", tab$condition), ]
q95 <- function(v) stats::quantile(v, 0.95, names = FALSE, type = 7)
thr <- data.frame(radius = c(2, 4, 8), vb = c(q95(ctrl$vb_r2), q95(ctrl$vb_r4), q95(ctrl$vb_r8)),
                  share = c(q95(ctrl$share_r2), q95(ctrl$share_r4), q95(ctrl$share_r8)))
cat("95th percentile of the 60 single-wavelength control landscapes:\n"); print(thr, digits = 4, row.names = FALSE)
mix <- tab[!grepl("^control", tab$condition), ]
q1 <- do.call(rbind, lapply(split(mix, factor(mix$condition, levels = unique(mix$condition))), function(d) {
  L <- suppressWarnings(as.integer(sub(".*_p([248])(_.*)?$", "\\1", d$condition[1L])))
  one <- function(r) c(mean(d[[paste0("vb_r", r)]] > thr$vb[thr$radius == r]), mean(d[[paste0("share_r", r)]] > thr$share[thr$radius == r]))
  a <- vapply(c(2, 4, 8), one, numeric(2))
  data.frame(condition = d$condition[1L], patch = L, n = nrow(d),
             pass_vb_r2 = a[1, 1], pass_vb_r4 = a[1, 2], pass_vb_r8 = a[1, 3],
             pass_share_r2 = a[2, 1], pass_share_r4 = a[2, 2], pass_share_r8 = a[2, 3],
             pass_vb_matching = if (is.na(L)) NA else a[1, match(L, c(2, 4, 8))],
             pass_share_matching = if (is.na(L)) NA else a[2, match(L, c(2, 4, 8))],
             pass_vb_matching_span_lt4 = if (is.na(L)) NA else { s <- d$wavelength_span < 3.9; if (any(s)) mean(d[[paste0("vb_r", L)]][s] > thr$vb[thr$radius == L]) else NA },
             n_span_lt4 = sum(d$wavelength_span < 3.9))
}))
print(q1, digits = 3, row.names = FALSE)
write.table(format(q1, digits = 4), file.path(out, "p02b_q1.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
ctrl_k <- tapply(ctrl$kurtosis, ctrl$condition, median)
cat("\ncontrol medians of excess kurtosis (W = 16):\n"); print(round(ctrl_k, 3))
cat("control maxima over landscapes:\n"); print(round(tapply(ctrl$kurtosis, ctrl$condition, max), 3))
q2 <- do.call(rbind, lapply(split(mix, factor(mix$condition, levels = unique(mix$condition))), function(d) {
  s <- d$wavelength_span >= 3.9
  data.frame(condition = d$condition[1L], n_span_ge4 = sum(s), median_kurtosis_span_ge4 = if (any(s)) median(d$kurtosis[s]) else NA,
             min_kurtosis_span_ge4 = if (any(s)) min(d$kurtosis[s]) else NA,
             median_kurtosis_w4_span_ge4 = if (any(s)) median(d$kurtosis_w4[s]) else NA,
             median_kurtosis_all = median(d$kurtosis), above_every_control = if (any(s)) median(d$kurtosis[s]) > max(ctrl_k) else NA)
}))
print(q2, digits = 3, row.names = FALSE)
write.table(format(q2, digits = 4), file.path(out, "p02b_q2.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
# the equal-heights control of the note: eta = 0, amplitudes kept ("amponly"); "equal" also has the amplitudes off
main <- mix[mix$condition == "patchy_J3_p4_gradual", ]; eta0 <- mix[mix$condition == "amponly_J3_p4_gradual", ]
eq <- mix[mix$condition == "equal_J3_p4_gradual", ]; ho <- mix[mix$condition == "heightonly_J3_p4_gradual", ]
stopifnot(identical(main$S, eta0$S), identical(main$S, eq$S))
q3 <- data.frame(S = main$S, main = main$peak_sd_distinct, eta0 = eta0$peak_sd_distinct, eta0_no_amplitudes = eq$peak_sd_distinct,
                 height_only = ho$peak_sd_distinct, main_basin = main$peak_sd_basin, eta0_basin = eta0$peak_sd_basin,
                 same_attempt = main$attempt == eta0$attempt)
print(q3, digits = 3, row.names = FALSE)
cat(sprintf("Q3: median %.3f (eta 0.5) against %.3f (eta 0, amplitudes kept); larger in %d of %d paired landscapes; basin-weighted %.3f against %.3f, larger in %d\n",
            median(q3$main), median(q3$eta0), sum(q3$main > q3$eta0), nrow(q3), median(q3$main_basin), median(q3$eta0_basin),
            sum(q3$main_basin > q3$eta0_basin)))
write.table(format(q3, digits = 4), file.path(out, "p02b_q3.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
