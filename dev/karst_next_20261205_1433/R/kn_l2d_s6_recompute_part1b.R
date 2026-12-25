# part 1b: compare my per-base table with the stored one
source("R/kn_l2d_s6_recompute_lib.R")
mine <- readRDS(file.path(RC_OUT, "parts", "mybase.rds"))
sb <- rc_read("l2d_s6_base.tsv.gz"); sb <- sb[unit_set != "evt_units"]
K <- c("stratum_set", "arm", "rate_set", "unit_set", "split_by", "level", "form", "measure", "base_id")
mine[, base_id := as.integer(base_id)]
m <- merge(mine[, c(K, "value", "n_sides", "n_units", "n_datasets"), with = FALSE], sb[, c(K, "value", "n_sides", "n_units", "n_datasets"), with = FALSE],
           by = K, all = TRUE, suffixes = c(".m", ".s"))
m[, fam := fifelse(grepl("^D:|^G:|^R_d", measure), "D", fifelse(grepl("^m[23]_", measure), "M2M3", fifelse(grepl("^(Cu|Ci|E_)", measure), "CuCi", "M4")))]
m[, only_mine := is.na(value.s) & !is.na(value.m)]; m[, only_st := is.na(value.m) & !is.na(value.s)]
m[, dv := abs(value.m - value.s)]
sm <- m[, .(n_all = .N, n_both = sum(!is.na(value.m) & !is.na(value.s)), only_mine = sum(only_mine), only_stored = sum(only_st),
            value_differs = sum(dv > 1e-10, na.rm = TRUE), max_abs_diff = max(dv, na.rm = TRUE),
            n_sides_differs = sum(n_sides.m != n_sides.s | (is.na(n_sides.m) != is.na(n_sides.s)), na.rm = TRUE) ,
            n_units_differs = sum(n_units.m != n_units.s | (is.na(n_units.m) != is.na(n_units.s)), na.rm = TRUE),
            n_datasets_differs = sum(n_datasets.m != n_datasets.s | (is.na(n_datasets.m) != is.na(n_datasets.s)), na.rm = TRUE)), by = fam]
print(sm)
fwrite(sm, file.path(RC_OUT, "parts", "base_compare_summary.tsv"), sep = "\t")
bad <- m[only_mine | only_st | dv > 1e-10]
fwrite(bad[1:min(.N, 5000)], file.path(RC_OUT, "parts", "base_disagreements.tsv"), sep = "\t")
print(bad[, .N, by = .(fam, measure)][order(-N)][1:15])
