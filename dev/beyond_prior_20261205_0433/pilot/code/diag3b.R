r <- read.delim("diag3.tsv", stringsAsFactors = FALSE)
raw <- read.delim("prelim/analysis/main/raw_step.tsv", stringsAsFactors = FALSE)[, c("dataset_id","raw_est","raw_true","visibility_c1")]
r <- merge(r, raw, by = "dataset_id")
r$delta_d <- r$d_fav - r$d_ref
r$rec_d <- r$delta_d / r$raw_true            # fitted major-to-major rate difference / truth
r$rec_g <- r$step_g / r$s_true               # trend step in log birth / log m
r$infl <- log((r$exp_t0_fav + 0.5) / (r$obs_t0_fav + 0.5))   # log inflation of favoured class at t0
r$fit_t1 <- log((r$exp_t1_fav + 0.5) / (r$obs_t1_fav + 0.5))
r$h_ratio <- r$history / r$interval
r$implied <- (log((r$exp_t1_fav+0.5)/(r$exp_t1_ref+0.5)) - log((r$exp_t0_fav+0.5)/(r$exp_t0_ref+0.5))) / r$interval
r$rawfit <- r$implied / r$raw_true
p <- r[r$depth == "main" & r$tp %in% c("T15","T50","T85") & r$visibility_c1 == "visible", ]
med <- function(x) round(median(x, na.rm = TRUE), 2)
cat("== primary, main depth, visible; medians over data sets\n")
a <- aggregate(cbind(rec_d, rec_g, infl, fit_t1, h_ratio, history, interval, obs_t0_fav, exp_t0_fav, rawfit, n_major1) ~ fit + timing + arm, p, med)
options(width = 220); print(a[order(a$timing, a$arm, a$fit), ])
cat("\n== by tp (default fit)\n")
print(aggregate(cbind(rec_d, infl, h_ratio, obs_t0_fav, exp_t0_fav) ~ timing + tp, p[p$fit == "karst_default", ], med))
cat("\n== history vs interval: share with history > interval, by timing & fit\n")
print(aggregate(I(history > interval + 1e-9) ~ fit + timing, p, mean))
cat("\n== recovery (rec_d) by history ratio class (default, timing a)\n")
q <- p[p$fit == "karst_default", ]; q$hc <- cut(q$h_ratio, c(0, 1.001, 3, 10, 30, Inf))
print(aggregate(cbind(rec_d, infl) ~ timing + hc, q, med)); print(table(q$timing, q$hc))
cat("\n== Spearman(rec_d, infl) default by timing:\n"); for (t in c("a","b")) { z <- q[q$timing == t, ]; cat(t, round(cor(z$rec_d, z$infl, method = "spearman", use = "complete"), 2), " n", nrow(z), "\n") }
cat("\n== zero count at t0 for favoured class: share of data sets\n"); print(aggregate(I(obs_t0_fav == 0) ~ timing + arm, q, mean))
