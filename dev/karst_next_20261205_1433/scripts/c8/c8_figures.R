# c8_figures.R -- figures of the C8 phase-2 tables (base graphics; PDF and PNG). Usage: Rscript scripts/c8/c8_figures.R [DIR = results/qualification]
a <- commandArgs(TRUE); d <- if (length(a)) a[1] else "results/qualification"; fd <- file.path(d, "figures"); dir.create(fd, showWarnings = FALSE)
rd <- function(f) read.delim(file.path(d, f), stringsAsFactors = FALSE)
both <- function(name, w, h, expr) { pdf(file.path(fd, paste0(name, ".pdf")), w, h); expr(); dev.off(); png(file.path(fd, paste0(name, ".png")), w * 150, h * 150, res = 150); expr(); dev.off() }
q4 <- rd("q4.tsv"); q4 <- q4[q4$generator == "abm_karst" & q4$rate_set == "main", ]; q4 <- q4[order(q4$n_informative), ]
both("q4_informative", 6, 10, function() { par(mar = c(4, 9, 3, 1)); barplot(q4$n_informative, names.arg = q4$condition_id, horiz = TRUE, las = 1, cex.names = 0.4, col = ifelse(q4$label == "informative", "#4488aa", "#cc4444"),
  xlab = "informative base landscapes of 15 (rule: at least 8)", main = "Q4, ABM-Karst main"); abline(v = 8, lty = 2) })
q5 <- rd("q5_by_level.tsv"); lv <- sort(unique(q5$level))
m <- sapply(c("abm_karst", "abm_alfak"), function(g) sapply(lv, function(l) q5$share[q5$generator == g & q5$level == l]))
both("q5_by_level", 6, 3.5, function() { barplot(t(m), beside = TRUE, names.arg = lv, legend.text = c("ABM-Karst", "ABM-alfak"), args.legend = list(x = "topright", cex = 0.7), ylab = "share crossing >= 2 patches", main = "Q5 (reported, no pass rule)"); abline(h = 0.2, lty = 3) })
sp <- rd("t0_span.tsv"); sp <- sp[sp$judged, ]
both("t0_span", 7, 4, function() { par(mar = c(4, 10, 4, 1)); n <- nrow(sp); plot(NA, xlim = c(0, 1), ylim = c(0.5, n + 0.5), yaxt = "n", ylab = "", xlab = "value", main = "Span: card q10-q90 (black),\nsim q05-q95 (blue, dot = median)", cex.main = 0.95)
  axis(2, at = seq_len(n), labels = sp$column, las = 1, cex.axis = 0.6)
  for (i in seq_len(n)) { segments(sp$card_q10[i], i + 0.12, sp$card_q90[i], i + 0.12, lwd = 4); segments(sp$sim_q05[i], i - 0.12, sp$sim_q95[i], i - 0.12, lwd = 4, col = "#4488aa"); points(sp$sim_q50[i], i - 0.12, pch = 21, bg = "white", col = "#4488aa") } })
