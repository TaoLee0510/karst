# fc part 5: map facts, counts, identity counts
source("R/kn_l2d_s6_recompute_fc_lib.R")
u <- fc_read("l2d_s6_fc_units.tsv.gz"); pr <- fc_read("l2d_s6_fc_pairs.tsv.gz"); fa <- fc_read("l2d_s6_fc_facts.tsv.gz")
sm <- fc_read("l2d_s6_fc_mapfacts.tsv"); sc <- fc_read("l2d_s6_fc_counts.tsv"); si <- fc_read("l2d_s6_fc_identity.tsv")
cmp <- function(a, b, tol = 1e-9) { if (is.character(a) || is.character(b)) !((is.na(a) & is.na(b)) | (!is.na(a) & !is.na(b) & a == b)) else { a <- as.numeric(a); b <- as.numeric(b); (is.na(a) != is.na(b)) | (!is.na(a) & !is.na(b) & abs(a - b) > tol * pmax(1, abs(b))) } }
# ---- map facts: member versus default from the pairs table; versus U2 / fit from the facts table
fa2 <- copy(fa); pr2 <- copy(pr); pr2[, versus := "default"]
cols <- c("dataset_id", "arm", "rate_id", "strata", "member", "versus", "n_map", "same_keys", "n_in", "share_diff_in", "max_abs_in", "max_rel_in", "n_out_in", "share_diff_out_in", "max_abs_out_in", "max_rel_out_in",
          "n_out_out", "share_diff_out_out", "max_abs_out_out", "max_rel_out_out", "n_out", "share_diff_out", "max_abs_out", "max_rel_out")
all_ <- rbind(fa2[, ..cols], pr2[, ..cols])
fr <- unique(sm[, .(set, arm, rate_set)]); rows <- list()
for (i in seq_len(nrow(fr))) {
  f <- fr[i]; k <- fc_set_keep(all_, f$set) & all_$arm == f$arm & (if (f$rate_set == "lit1-3") all_$rate_id %in% c("lit1", "lit2", "lit3") else all_$rate_id == f$rate_set)
  x <- all_[k]
  for (m in unique(sm$member)) for (v in unique(sm[member == m]$versus)) {
    y <- x[member == m & versus == v]; wm <- y[!is.na(n_map)]
    r <- data.table(member = m, versus = v, set = f$set, arm = f$arm, rate_set = f$rate_set, n_pairs = nrow(y), n_with_maps = nrow(wm), n_keys_differ = sum(wm$same_keys %in% FALSE))
    for (z in c("in", "out_in", "out_out", "out")) {
      r[[paste0("n_", z)]] <- sum(wm[[paste0("n_", z)]])
      sd <- wm[[paste0("share_diff_", z)]]; r[[paste0("share_pairs_diff_", z)]] <- if (length(sd)) mean(sd > 0) else NA_real_
      r[[paste0("median_share_diff_", z)]] <- if (length(sd)) median(sd) else NA_real_
      ma <- wm[[paste0("max_abs_", z)]]; r[[paste0("median_max_abs_", z)]] <- if (length(ma)) median(ma, na.rm = TRUE) else NA_real_; r[[paste0("max_abs_", z)]] <- if (length(ma)) (if (all(is.na(ma))) NA_real_ else max(ma, na.rm = TRUE)) else NA_real_
      mr <- wm[[paste0("max_rel_", z)]]; r[[paste0("median_max_rel_", z)]] <- if (length(mr)) median(mr, na.rm = TRUE) else NA_real_; r[[paste0("max_rel_", z)]] <- if (length(mr)) (if (all(is.na(mr))) NA_real_ else max(mr, na.rm = TRUE)) else NA_real_
    }
    rows[[length(rows) + 1L]] <- r
  }
}
my <- rbindlist(rows, fill = TRUE); my_mf <- my; K <- c("member", "versus", "set", "arm", "rate_set")
m <- merge(my, sm, by = K, suffixes = c(".m", ".s"), all = TRUE); cat("mapfacts rows mine/stored/merged", nrow(my), nrow(sm), nrow(m), "\n")
res <- rbindlist(lapply(setdiff(names(sm), K), function(cn) data.table(col = cn, n = nrow(m), differ = sum(cmp(m[[paste0(cn, ".m")]], m[[paste0(cn, ".s")]])))))
print(res[differ > 0]); cat("mapfacts columns compared:", nrow(res), " differing:", sum(res$differ > 0), "\n"); fwrite(res, file.path(RC_OUT, "parts", "fc_cmp_mapfacts.tsv"), sep = "\t")
# ---- counts
cls <- function(s) ifelse(s == "ok", "ok", ifelse(s == "missing", "missing", paste0("outcome: ", sub(":.*$", "", s))))
rows <- list()
g <- unique(u[member == "default", .(group, arm, rate_id)])
ds <- unique(u[member == "default", .(dataset_id, group, arm, rate_id)])
a <- ds[, .(n = .N), by = .(group, arm, rate_id)]
rows[[1]] <- a[, .(group, arm, rate_id, member = "(data sets)", horizon = "all", status_class = "planned", n)]
rows[[2]] <- a[, .(group, arm, rate_id, member = "(data sets)", horizon = "all", status_class = "with a unit record", n)]
u[, sc := cls(status)]
rows[[3]] <- u[, .(n = .N), by = .(group, arm, rate_id, member, horizon = as.character(horizon), status_class = sc)]
pp <- copy(pr); pp[, rate_id := rate_id]
pc <- pp[, .(n_pair = .N, n_fail_a = sum(id_a %in% FALSE), n_fail_b = sum(id_b %in% FALSE), n_fail_c = sum(id_c %in% FALSE), n_default_L2d = sum(default_source != "E")), by = .(group, arm, rate_id, member)]
pl <- melt(pc, id.vars = c("group", "arm", "rate_id", "member"), variable.name = "status_class", value.name = "n"); pl[, `:=`(member = paste0("pair:", member), horizon = "all", status_class = as.character(status_class))]
rows[[4]] <- pl[, .(group, arm, rate_id, member, horizon, status_class, n)]
my <- rbindlist(rows); K <- c("group", "arm", "rate_id", "member", "horizon", "status_class")
sc[, horizon := as.character(horizon)]
m <- merge(my, sc, by = K, suffixes = c(".m", ".s"), all = TRUE)
cat("counts rows mine/stored/merged", nrow(my), nrow(sc), nrow(m), "\n")
m[, `:=`(a = fifelse(is.na(n.m), 0L, as.integer(n.m)), b = fifelse(is.na(n.s), 0L, as.integer(n.s)))]
cat("counts: value differs", sum(m$a != m$b), "; only in mine (n>0)", sum(is.na(m$n.s) & m$a > 0), "; only in stored (n>0)", sum(is.na(m$n.m) & m$b > 0), "; only in one table with n = 0", sum((is.na(m$n.m) | is.na(m$n.s)) & m$a == 0 & m$b == 0), "\n")
print(m[a != b][1:10])
fwrite(data.table(rows_mine = nrow(my), rows_stored = nrow(sc), differ = sum(m$a != m$b)), file.path(RC_OUT, "parts", "fc_cmp_counts.tsv"), sep = "\t")
cat("identity table: items", paste(unique(si$item), collapse = ","), " rows", nrow(si), "\n"); print(si[, .(n = .N, compared = sum(compared), equal = sum(equal), pass = sum(pass)), by = item])
mm <- merge(my_mf, sm, by = c("member", "versus", "set", "arm", "rate_set"), suffixes = c(".m", ".s"))
bad <- mm[cmp(max_abs_out_in.m, max_abs_out_in.s)]
print(bad[, .(member, versus, set, rate_set, n_pairs.m, n_with_maps.m, max_abs_out_in.m, max_abs_out_in.s, max_rel_out_in.m, max_rel_out_in.s, max_abs_out_out.m, max_abs_out_out.s, median_max_abs_out_in.m, median_max_abs_out_in.s)])

pl <- sc[member == "(data sets)"]; cat("planned rows without a unit record (n_not_complete of every reading):", sum(pl[status_class == "planned"]$n) - sum(pl[status_class == "with a unit record"]$n), "\n")
