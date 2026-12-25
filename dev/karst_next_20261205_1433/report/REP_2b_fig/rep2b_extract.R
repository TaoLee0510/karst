# REP-2b extraction: reads the G-B1 tables (and the stage-2 O-L1 rows beside) and writes plain-text
# extracts with file line numbers. No new statistic except per-fit medians and counts of stats.tsv.
source("/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433/report/REP_2b_fig/rep2b_read.R")
options(width = 260, digits = 4)
OUT <- file.path(STUDY, "report/REP_2b_fig")
sink_to <- function(f) sink(file.path(OUT, f))
grp3 <- c("chr", "ctx", "iso"); rs <- c("lit1-3", "lit1", "lit2", "lit3", "r1")

## 01 cells (gb1_cells.tsv; line = row + 1)
cl <- rd(file.path(G, "gb1_cells.tsv")); cl$line <- seq_len(nrow(cl)) + 1L
sink_to("01_cells.out")
print(cl[, c("line","group","item","rate_set","variant_a","variant_b","n_pairs_planned","n_datasets","n_base","median","ci_low","ci_high","few","n_not_evaluable","n_error","n_missing","n_a_not_acting","threshold","status","decides")], row.names = FALSE)
sink()

## 02 ceiling: O-L1b (gb1_ceiling.tsv) beside O-L1 (stage 2 ceiling.tsv), groups chr ctx iso
ms <- c("r_large_all","r_large_obs","r_large_unobs","rmse_d0","rmse_d1","rmse_d2","spearman_d0","spearman_d1","spearman_d2","coverage95_d0","coverage95_d1","coverage95_d2")
cb <- rd(file.path(G, "gb1_ceiling.tsv")); cb$line <- seq_len(nrow(cb)) + 1L
c2 <- rd(file.path(S2, "ceiling.tsv")); c2$line <- seq_len(nrow(c2)) + 1L
c2 <- c2[c2$level == "L1" & c2$variant_a %in% c("O-L1", "O-L1+B7b") & c2$group %in% grp3, ]
cols <- c("line","group","rate_set","comparison","variant_a","variant_b","measure","type","n_pairs_planned","n_datasets","n_base","median","ci_low","ci_high","few","n_a_not_acting")
sink_to("02_ceiling.out")
cat("## O-L1b, gb1_ceiling.tsv (line = file line)\n")
x <- cb[cb$measure %in% ms, cols]; x <- x[order(x$comparison, x$group, match(x$rate_set, rs), match(x$measure, ms)), ]
print(x, row.names = FALSE)
cat("\n## O-L1 (stage 2), d4_tables/main_1/ceiling.tsv (line = file line)\n")
y <- c2[c2$measure %in% ms, cols]; y <- y[order(y$comparison, y$group, match(y$rate_set, rs), match(y$measure, ms)), ]
print(y, row.names = FALSE)
sink()
saveRDS(list(b = x, o = y), file.path(OUT, "02_ceiling.rds"))

## 03 fit health by group x rate x variant (stats.tsv, one row per fit; through kn_dev_rows)
st <- rd(file.path(G, "stats.tsv"))
st$grp <- st$group
sink_to("03_health.out")
cat("group column values:", paste(sort(unique(st$group)), collapse = " "), "\n")
h <- aggregate(cbind(n = 1, n_error = st$status != "ok", conv1 = st$status == "ok" & st$convergence %in% 1) ~ grp + rate_id + variant, data = st, FUN = sum)
h$share_error <- round(h$n_error / h$n, 4)
h <- h[order(h$variant, h$grp, match(h$rate_id, rs)), ]; print(h, row.names = FALSE)
cat("\nlit1-3 pooled, by group x variant\n")
s3 <- st[st$rate_id %in% c("lit1","lit2","lit3"), ]
h3 <- aggregate(cbind(n = 1, n_error = s3$status != "ok") ~ grp + variant, data = s3, FUN = sum); h3$share <- round(h3$n_error / h3$n, 4); print(h3, row.names = FALSE)
cat("\nfit_message of recorded errors (first 60 chars), by variant x rate\n")
e <- st[st$status != "ok", ]
print(table(substr(gsub("[0-9.e+-]+", "#", e$fit_message), 1, 60), paste(e$variant, e$rate_id)))
cat("\nstatus values:\n"); print(table(st$status, st$variant))
cat("\nlit3 errors: data sets with an error in default, O-L1b, B7b, O-L1b+B7b\n")
ed <- tapply(st$status != "ok", list(st$dataset_id, st$variant), any)
ed3 <- ed[rownames(ed) %in% st$dataset_id[st$rate_id == "lit3"], ]
print(table(default = ed3[, "default"], OL1b = ed3[, "O-L1b"])); print(table(B7b = ed3[, "B7b"], OL1bB7b = ed3[, "O-L1b+B7b"]))
cat("\nall rates: O-L1b+B7b error where B7b ok; acting?\n")
w <- st[st$variant == "O-L1b+B7b" & st$status != "ok", ]
okb <- !ed[w$dataset_id, "B7b"]
print(table(rate = w$rate_id, B7b_ok = okb, acts = w$acts_O_L1b))
sink()

## 04 states widened per fit (O-L1b records; O-L1b and O-L1b+B7b share the frame)
b <- st[st$variant == "O-L1b", ]
b$acts <- as.logical(b$acts_O_L1b)
summ <- function(d) data.frame(
  n_fits = nrow(d), n_acting = sum(d$acts), share_acting = round(mean(d$acts), 3),
  wide_eq_marked = sum(d$l1b_n_wide == d$l1b_n_wide_marked, na.rm = TRUE),
  med_n_wide = median(d$l1b_n_wide), q90_n_wide = unname(quantile(d$l1b_n_wide, .9)), max_n_wide = max(d$l1b_n_wide),
  med_n_wide_act = median(d$l1b_n_wide[d$acts]),
  med_share_wide = round(median(d$l1b_n_wide / d$n_states), 4),
  med_share_wide_act = round(median((d$l1b_n_wide / d$n_states)[d$acts]), 4),
  med_n_states = median(d$n_states),
  med_n_wide_obs = median(d$l1b_n_wide_observed), med_n_wide_obs_act = median(d$l1b_n_wide_observed[d$acts]),
  med_wide_obs_per_d0 = round(median((d$l1b_n_wide_observed / d$n_nodes_d0)[d$acts], na.rm = TRUE), 4),
  med_n_marked = median(d$l1b_n_marked), med_n_odd = median(d$l1b_n_odd_steps),
  n_odd_two_pos = sum(d$l1b_n_odd_two > 0), n_up = sum(d$l1b_n_wide_up), n_down = sum(d$l1b_n_wide_down),
  n_ref_wide = sum(as.logical(d$l1b_reference_wide)))
sink_to("04_wide.out")
cat("O-L1b records of stats.tsv (variant O-L1b; O-L1b+B7b has the same frame, checks.txt line 11)\n")
cat("mark_kind == mark_expected:", sum(b$l1b_mark_kind == b$l1b_mark_expected), "of", nrow(b), "\n")
cat("n_wide == n_wide_marked over all O-L1b and O-L1b+B7b records:", with(st[st$variant %in% c("O-L1b","O-L1b+B7b"), ], sum(l1b_n_wide == l1b_n_wide_marked)), "of", sum(st$variant %in% c("O-L1b","O-L1b+B7b")), "\n\n")
r <- NULL
for (g in grp3) for (q in rs) {
  d <- if (q == "lit1-3") b[b$group == g & b$rate_id %in% c("lit1","lit2","lit3"), ] else b[b$group == g & b$rate_id == q, ]
  r <- rbind(r, cbind(group = g, rate = q, summ(d)))
}
print(r, row.names = FALSE)
saveRDS(r, file.path(OUT, "04_wide.rds"))
## O-L1 beside: stage-2 stats, O-L1 rows of chr ctx iso
s2 <- readRDS(file.path(S2, "stats.rds"))
if ("split" %in% names(s2)) s2 <- kn_dev_rows(s2)
s2 <- s2[s2$variant == "O-L1" & s2$group %in% grp3 & s2$method == "karst", ]
cat("\nO-L1 (stage 2, d4_tables/main_1/stats.rds, variant O-L1, groups chr ctx iso):", nrow(s2), "records\n")
r2 <- NULL
for (g in grp3) for (q in rs) {
  d <- if (q == "lit1-3") s2[s2$group == g & s2$rate_id %in% c("lit1","lit2","lit3"), ] else s2[s2$group == g & s2$rate_id == q, ]
  r2 <- rbind(r2, data.frame(group = g, rate = q, n_fits = nrow(d), share_acting = round(mean(as.logical(d$acts_O_L1)), 3),
    med_n_wide = median(d$n_wide, na.rm = TRUE), med_n_wide_driver = median(d$n_wide_driver, na.rm = TRUE),
    med_share_wide = round(median(d$n_wide / d$n_states, na.rm = TRUE), 4)))
}
print(r2, row.names = FALSE)
saveRDS(r2, file.path(OUT, "04_wide_OL1.rds"))
sink()
