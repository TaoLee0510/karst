#!/usr/bin/env Rscript
# Report-only, local (user's questions of 2026-11-21): numeric agreement of the
# estimates between Salehi parallel lineages (the pairs of eval_t2c.R: same line
# and treatments, no shared sample), on karyotypes called in both lineages, for
# Zp (c_0 = frozen t2b value) and Z196 (1.96), baseline (x1) and robust (x1 and x4).
# Each lineage's relative fitness is against its own reference, so each pair's
# offset (median difference over all shared karyotypes) is removed first.
# Also: how much the called values move between the x1, x4 and x16 fits.
#   Rscript dev/improve/t2c/extra_salehi.R
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "improve", "common_improve.R"))
th <- readRDS(file.path(dev_results, "improve", "t2b", "thresholds.rds"))
R <- readRDS(file.path(dev_results, "improve", "collect", "real.rds"))
calls <- R$salehi_calls
c0 <- unname(th$c["0"])
flag <- function(x, thr) {
  z1 <- abs(x$pred1) / x$sd1; z4 <- abs(x$pred4) / x$sd4
  b <- is.finite(z1) & x$sd1 > 0 & z1 >= thr
  r <- b & is.finite(z4) & x$sd4 > 0 & z4 >= thr & sign(x$pred4) == sign(x$pred1)
  b[is.na(b)] <- FALSE; r[is.na(r)] <- FALSE
  list(base = b, robust = r)
}
for (id in names(calls)) {
  x <- calls[[id]]; zp <- flag(x, c0); z196 <- flag(x, 1.96)
  x$Zp_base <- zp$base; x$Zp_robust <- zp$robust; x$Z196_base <- z196$base; x$Z196_robust <- z196$robust
  calls[[id]] <- x
}
# Check against t2c/salehi.rds (the Zp flags used in the report).
old <- readRDS(file.path(dev_results, "improve", "t2c", "salehi.rds"))
chk <- vapply(names(old), function(id) identical(old[[id]]$Zp_base, calls[[id]]$Zp_base) &&
                identical(old[[id]]$Zp_rob, calls[[id]]$Zp_robust), logical(1))
cat("Zp flags identical to t2c/salehi.rds:", sum(chk), "of", length(chk), "\n")

sa <- readRDS(file.path(dev_results, "realdata", "A", "salehi.rds")); sa <- sa[sa$id %in% names(calls), ]
groups <- split(sa, list(sa$line, sa$treat_first, sa$treat_last), drop = TRUE)
pairs <- do.call(rbind, lapply(groups, function(g) {
  if (nrow(g) < 2) return(NULL)
  cmb <- utils::combn(nrow(g), 2)
  do.call(rbind, lapply(seq_len(ncol(cmb)), function(j) {
    a <- g[cmb[1, j], ]; b <- g[cmb[2, j], ]
    if (length(intersect(c(a$first_uid, a$last_uid), c(b$first_uid, b$last_uid)))) return(NULL)
    data.frame(line = a$line, a = a$id, b = b$id, stringsAsFactors = FALSE)
  }))
}))
sets <- c("all", "Zp_base", "Zp_robust", "Z196_base", "Z196_robust")
rows <- do.call(rbind, lapply(seq_len(nrow(pairs)), function(i) {
  ta <- calls[[pairs$a[i]]]; tb <- calls[[pairs$b[i]]]; k <- intersect(ta$karyotype, tb$karyotype)
  if (!length(k)) return(NULL)
  xa <- ta[match(k, ta$karyotype), ]; xb <- tb[match(k, tb$karyotype), ]
  ok <- is.finite(xa$pred1) & is.finite(xb$pred1)
  if (!any(ok)) return(NULL)
  offset <- stats::median(xa$pred1[ok] - xb$pred1[ok])
  do.call(rbind, lapply(sets, function(s) {
    sel <- if (s == "all") ok else ok & xa[[s]] & xb[[s]]
    if (!any(sel)) return(NULL)
    data.frame(pair = i, line = pairs$line[i], set = s, pa = xa$pred1[sel], pb = xb$pred1[sel] + offset,
               raw_agree = sign(xa$pred1[sel]) == sign(xb$pred1[sel]), stringsAsFactors = FALSE)
  }))
}))
summ <- do.call(rbind, lapply(sets, function(s) {
  y <- rows[rows$set == s, ]; d <- abs(y$pa - y$pb); m <- (abs(y$pa) + abs(y$pb)) / 2
  data.frame(set = s, pairs = length(unique(y$pair)), karyotypes = nrow(y), sign_agree = mean(y$raw_agree),
             pearson = stats::cor(y$pa, y$pb), spearman = stats::cor(y$pa, y$pb, method = "spearman"),
             median_abs_diff = stats::median(d), mean_abs_diff = mean(d), median_size = stats::median(m),
             median_rel_diff = stats::median(d / m))
}))
cat("\nSalehi parallel lineages, karyotypes called in both lineages (x1 values, pair offset removed):\n")
print(summ, digits = 3, row.names = FALSE)

# How far the called values move with beta (x1 -> x4, x1 -> x16), per karyotype and trajectory.
mv <- do.call(rbind, lapply(names(calls), function(id) {
  x <- calls[[id]]
  do.call(rbind, lapply(c("all", "Zp_base", "Zp_robust", "Z196_base", "Z196_robust"), function(s) {
    sel <- (if (s == "all") rep(TRUE, nrow(x)) else x[[s]]) & is.finite(x$pred1) & is.finite(x$pred4) & is.finite(x$pred16) & abs(x$pred1) > 0
    if (!any(sel)) return(NULL)
    data.frame(set = s, r4 = x$pred4[sel] / x$pred1[sel], r16 = x$pred16[sel] / x$pred1[sel],
               dz4 = abs(x$pred4[sel] - x$pred1[sel]) / x$sd1[sel])
  }))
}))
mvs <- do.call(rbind, lapply(split(mv, mv$set), function(y) data.frame(set = y$set[1], karyotypes = nrow(y),
  ratio_x4_median = stats::median(y$r4), ratio_x16_median = stats::median(y$r16),
  shift_x4_in_sd_median = stats::median(y$dz4))))
cat("\nSalehi: called values at x4 and x16 relative to x1 (per trajectory and karyotype):\n")
print(mvs, digits = 3, row.names = FALSE)
dev_save_rds(list(summary = summ, move = mvs, rows = rows), file.path(dev_results, "improve", "t2c", "extra_salehi.rds"))
