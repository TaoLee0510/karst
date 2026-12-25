# L2D_C.F11 library 6: trends (5.4)
source("R/kn_l2d_cpl_fc_recompute_5.R")
KR$min_ds_per_base <- 3L
ls_slope <- function(x, y) { ok <- is.finite(x) & is.finite(y); if (sum(ok) < 2) return(NA_real_); x <- x[ok]; y <- y[ok]; sum((x - mean(x)) * (y - mean(y))) / sum((x - mean(x))^2) }
axis_val <- function(set) KR$axis[[sub("_chr$", "", set)]]

base_level_means <- function(mu_list, min_ds = KR$min_ds_per_base, by = c("dataset_id")) {
  bases <- sort(unique(unlist(lapply(mu_list, `[[`, "base_id"))), method = "radix")
  M <- matrix(NA_real_, length(bases), length(mu_list), dimnames = list(bases, names(mu_list)))
  for (j in seq_along(mu_list)) { m <- mu_list[[j]]; if (!nrow(m)) next
    nds <- tapply(m[[by]], m$base_id, function(z) length(unique(z))); mn <- tapply(m$d, m$base_id, mean)
    keep <- names(nds)[nds >= min_ds]; M[keep, j] <- mn[keep] }
  M
}
slope_cell <- function(M, xs, key, B = KR$B) {
  sl <- apply(M, 1L, function(r) if (sum(is.finite(r)) >= 3) ls_slope(xs, r) else NA_real_)
  names(sl) <- rownames(M); sl <- sl[is.finite(sl)]
  n <- length(sl)
  if (n < 6) return(list(n = n, slope = NA_real_, low = NA_real_, high = NA_real_, seed = km_seed(key), sl = sl))
  m <- med_cell(sl, key, B)
  list(n = n, slope = m[["est"]], low = m[["low"]], high = m[["high"]], seed = km_seed(key), sl = sl)
}
slope_word <- function(lo, hi) if (is.na(lo)) "too little to tell" else if (lo > 0) "in favour of the form" else if (hi < 0) "against the form" else "no trend shown"
word_code <- function(wd) switch(wd, "in favour of the form" = "fav", "against the form" = "against", "no trend shown" = "none", "too little to tell" = "tlt")

# trend 2: slope of D/Gamma on the axis; one draw of bases for all used levels
trend2_cell <- function(mu_list, rowF_main, sets, key, B = KR$B) {
  used <- sets[vapply(sets, function(s) { r <- rowF_main[rowF_main$set == s, ]; r$n_base >= 6 && is.finite(r$gamma_low) && r$gamma_low > 0 }, logical(1))]
  res <- list(n = length(used), slope = NA_real_, low = NA_real_, high = NA_real_, lost_share = NA_real_, lost_by_level = NA_character_, seed = km_seed(key))
  if (length(used) < 3) return(res)
  bases <- sort(unique(unlist(lapply(mu_list[used], `[[`, "base_id"))), method = "radix"); nb <- length(bases)
  Dm <- Gm <- matrix(NA_real_, nb, length(used), dimnames = list(bases, used))
  for (s in used) { m <- mu_list[[s]]; Dm[names(tapply(m$d, m$base_id, mean)), s] <- tapply(m$d, m$base_id, mean); Gm[names(tapply(m$g, m$base_id, mean)), s] <- tapply(m$g, m$base_id, mean) }
  idx <- boot_idx(nb, res$seed, B)
  xs <- vapply(used, axis_val, numeric(1))
  R <- matrix(NA_real_, B, length(used)); lostlev <- integer(length(used)); bad <- rep(FALSE, B)
  for (j in seq_along(used)) {
    Dd <- matrixStats::rowMedians(matrix(Dm[, j][idx], nrow = B), na.rm = TRUE); Gg <- matrixStats::rowMedians(matrix(Gm[, j][idx], nrow = B), na.rm = TRUE)
    lj <- is.na(Dd) | is.na(Gg) | !(Gg > 0); lostlev[j] <- sum(lj); bad <- bad | lj; R[, j] <- Dd / Gg
  }
  res$lost_share <- mean(bad)
  res$lost_by_level <- paste(sprintf("%s=%d", used, lostlev), collapse = ";")
  # the note's set of levels is the five of the group; levels not used do not appear in lost_by_level of the stored table: handled in comparison
  if (res$lost_share > 0.05) return(res)
  Rg <- R[!bad, , drop = FALSE]
  xc <- xs - mean(xs); sl <- as.vector(Rg %*% xc) / sum(xc^2) - 0  # LS slope: sum((x-xbar)*y)/sum((x-xbar)^2)
  res$slope <- ls_slope(xs, vapply(seq_along(used), function(j) {
    D <- stats::median(Dm[, j], na.rm = TRUE); G <- stats::median(Gm[, j], na.rm = TRUE); D / G }, numeric(1)))
  q <- q95(sl); res$low <- q[1]; res$high <- q[2]
  res
}
