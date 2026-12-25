# part 13: U4's share table (flags, displacement, R, thirds, G)
source("R/kn_l2d_s6_recompute_lib.R")
fits <- rc_read("l2d_s6_fits.tsv"); ss <- rc_read("l2d_s6_share.tsv"); m4 <- readRDS(file.path(RC_OUT, "parts", "myu4fits.rds"))
u4 <- fits[form == "U4"]; u4 <- cbind(u4[, .(dataset_id, base_id, arm, rate_id, status, in_avg, in_avg_core, in_evt, in_bkg, n_both, form_key)], m4[, .(flag, kind, pi_ref, pi_ref_in, share, displacement, displacement_in)])
frames <- unique(ss[, .(stratum_set, arm, rate_set)])
out <- list()
add <- function(f, saddle, item, setting, level, value, lo = NA_real_, hi = NA_real_, n_base = NA_integer_) {
  out[[length(out) + 1L]] <<- data.table(f, saddle = saddle, item = item, setting = setting, level = level, value = value, lo = lo, hi = hi, n_base = n_base)
}
bootcell <- function(v, ids, key) { b <- rc_boot(v, ids, key); list(value = b$median, lo = b$lo, hi = b$hi, n = b$n) }
for (fi in seq_len(nrow(frames))) {
  f <- frames[fi]
  k <- u4[[RC_STRAT[[f$stratum_set]]]] & u4$arm == f$arm & u4$status == "ok"
  if (f$rate_set != "lit1-3") k <- k & u4$rate_id == f$rate_set
  x <- u4[k]
  # n_fits per setting and flag:kind
  for (st in c("U4a", "U4b")) {
    y <- x[form_key == st]
    lv <- paste0(y$flag, ":", ifelse(is.na(y$kind), "NA", y$kind))
    tb <- table(lv); for (l in sort(names(tb))) add(f, "all", "n_fits", st, l, as.numeric(tb[[l]]))
    nu <- sum(y$flag == "upper"); nl <- sum(y$flag == "lower")
    add(f, "all", "share_upper_among_branch", st, "all", if (nu + nl > 0) nu / (nu + nl) else NA_real_)
  }
  a <- x[form_key == "U4a"]; b <- x[form_key == "U4b"]
  d <- merge(a, b, by = c("dataset_id", "arm"), suffixes = c(".a", ".b"))
  if (nrow(d) == 0) next
  # plain gap G
  pb <- d[, .(ma = median(share.a), mb = median(share.b)), by = base_id.a]
  gap <- pb$ma - pb$mb; nbg <- sum(is.finite(gap))
  gg <- if (nbg > 0) median(gap[is.finite(gap)]) else NA_real_
  add(f, "all", "plain_gap_G", "U4a-U4b", "all", gg, n_base = nbg); add(f, "all", "plain_gap_G_over_0.4", "U4a-U4b", "all", gg / 0.4, n_base = nbg)
  for (sd in c("out", "in")) {
    isb <- d$flag.a == "bound" | d$flag.b == "bound"
    ist <- !isb & ((d$flag.a == "edge" & d$kind.a %in% "threshold") | (d$flag.b == "edge" & d$kind.b %in% "threshold"))
    iss <- !isb & !ist & ((d$flag.a == "edge" & d$kind.a %in% "saddle") | (d$flag.b == "edge" & d$kind.b %in% "saddle"))
    left <- if (sd == "out") iss else rep(FALSE, nrow(d))
    used <- d[!isb & !ist & !left]
    pa <- if (sd == "out") used$pi_ref.a else used$pi_ref_in.a; pbv <- if (sd == "out") used$pi_ref.b else used$pi_ref_in.b
    used[, `:=`(g = share.a - share.b, g0 = pa - pbv)]
    key0 <- function(level, form, measure) paste("d1|table|l2d_s6|cell", f$stratum_set, f$arm, f$rate_set, "datasets", paste0("saddle_", sd), level, form, measure, sep = "|")
    Rof <- function(z, key) {
      pbs <- z[, .(n = .N, sg = sum(g), sg0 = sum(g0), mg0 = mean(g0)), by = base_id.a][n >= 3 & mg0 >= 0.1]
      pbs[, R := sg / sg0]
      b <- rc_boot(pbs$R, pbs$base_id.a, key); list(value = b$median, lo = b$lo, hi = b$hi, n = b$n)
    }
    r <- Rof(used, key0("all", "U4", "R")); add(f, sd, "R", "U4a-U4b", "all", r$value, r$lo, r$hi, r$n)
    add(f, sd, "datasets_bound", "U4a-U4b", "all", sum(isb)); add(f, sd, "datasets_edge_threshold", "U4a-U4b", "all", sum(ist))
    add(f, sd, "datasets_saddle_left_out", "U4a-U4b", "all", sum(left)); add(f, sd, "datasets_used", "U4a-U4b", "all", nrow(used))
    for (fl in c("one", "upper", "lower")) { r <- Rof(used[flag.a == fl], key0(paste0("U4a_", fl), "U4", "R")); add(f, sd, "R_within_flag_of_U4a", "U4a-U4b", fl, r$value, r$lo, r$hi, r$n) }
    cut <- quantile(d$n_both.a, c(1, 2) / 3, type = 7, names = FALSE, na.rm = TRUE)  # thirds over all data sets of the frame with both fits ok
    th <- ifelse(is.na(used$n_both.a), NA_character_, ifelse(used$n_both.a <= cut[1], "low", ifelse(used$n_both.a <= cut[2], "middle", "high")))
    for (l in c("low", "middle", "high")) { r <- Rof(used[which(th == l)], key0(paste0("n_both_", l), "U4", "R")); add(f, sd, "R_in_thirds_of_n_both", "U4a-U4b", l, r$value, r$lo, r$hi, r$n) }
    # displacement per setting: the setting's own fits (status ok) with a displacement; thirds of n_both cut over the frame's data sets
    for (st in c("U4a", "U4b")) {
      y <- x[form_key == st]
      dv <- if (sd == "out") y$displacement else y$displacement_in
      thy <- ifelse(is.na(y$n_both), NA_character_, ifelse(y$n_both <= cut[1], "low", ifelse(y$n_both <= cut[2], "middle", "high")))
      z <- data.table(base_id = y$base_id, dv = dv, th = thy)
      pbd <- function(zz) zz[is.finite(dv), .(v = median(dv), n = .N), by = base_id]
      p0 <- pbd(z); r <- bootcell(p0$v, p0$base_id, key0("all", st, "displacement")); add(f, sd, "displacement_median", st, "all", r$value, r$lo, r$hi, r$n)
      for (l in c("low", "middle", "high")) { p1 <- pbd(z[which(th == l)]); r <- bootcell(p1$v, p1$base_id, key0(paste0("n_both_", l), st, "displacement")); add(f, sd, "displacement_median_in_thirds_of_n_both", st, l, r$value, r$lo, r$hi, r$n) }
    }
  }
}
my <- rbindlist(out)
saveRDS(my, file.path(RC_OUT, "parts", "myshare.rds"))
K <- c("stratum_set", "arm", "rate_set", "saddle", "item", "setting", "level")
m <- merge(my, ss, by = K, suffixes = c(".m", ".s"), all = TRUE)
cat("rows mine/stored/merged:", nrow(my), nrow(ss), nrow(m), "\n")
cn_ <- function(a, b) (is.na(a) != is.na(b)) | (!is.na(a) & !is.na(b) & abs(a - b) > 1e-10)
res <- m[, .(n = .N, only_mine = sum(is.na(value.s) & !is.na(value.m)), only_stored = sum(is.na(value.m) & !is.na(value.s)),
             value = sum(cn_(value.m, value.s)), lo = sum(cn_(lo.m, lo.s)), hi = sum(cn_(hi.m, hi.s)), n_base = sum(cn_(n_base.m, n_base.s))), by = item]
print(res); fwrite(res, file.path(RC_OUT, "parts", "share_compare_summary.tsv"), sep = "\t")
saveRDS(m, file.path(RC_OUT, "parts", "share_merged.rds"))
