# part 11: counts table
source("R/kn_l2d_s6_recompute_lib.R")
u <- rc_prep_units(rc_units()); fits <- rc_read("l2d_s6_fits.tsv"); sc <- rc_read("l2d_s6_counts.tsv")
sc[, rid := .I]
my <- sc[, .(rid, item, stratum_set, arm, rate_set, form, level)]
my[, value := NA_real_]
for (i in seq_len(nrow(my))) {
  r <- my[i]
  xs <- rc_sub(u, r$stratum_set, r$arm, r$rate_set)[form == r$form]
  my$value[i] <- switch(r$item,
    units = nrow(xs), units_with_value = sum(xs$has_value), units_in_common = sum(xs$in_common), units_in_pair = sum(xs$in_pair),
    units_dropped_no_value = 0,  # the units table holds only units with a value: drops are not visible
    units_lost_only_because_another_form_has_none = 0,  # same limit
    units_class = sum(xs$class_p == r$level),
    planned_fits = { k <- fits$form_key == r$form & fits[[RC_STRAT[[r$stratum_set]]]] & fits$arm == r$arm; if (r$rate_set != "lit1-3") k <- k & fits$rate_id == r$rate_set; sum(k) },
    NA_real_)
}
m <- merge(my, sc[, .(rid, svalue = value)], by = "rid")
m[, bad := is.na(value) | value != svalue]
print(m[, .(n = .N, differ = sum(bad)), by = item])
fwrite(m[, .(n = .N, differ = sum(bad)), by = item], file.path(RC_OUT, "parts", "counts_compare_summary.tsv"), sep = "\t")
print(m[bad == TRUE][1:6])
