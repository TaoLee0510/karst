# L2D_C.F11 part 2, library 1: note 5.6 tables from the unit records
source("R/kn_l2d_cpl_fc_recompute_p2_0.R"); source("R/kn_l2d_cpl_fc_recompute_1.R"); source("R/kn_l2d_cpl_fc_recompute_4.R")
KR$sets_all <- c("str", "m0p50", "m0p25", "p0p00", "p0p25", "str_chr", "m0p50_chr", "m0p25_chr", "p0p00_chr", "p0p25_chr", "hng")
stake_cells <- function() { do.call(rbind, lapply(KR$sets_all, function(s) rbind(data.frame(set = s, split_by = "none", at = "all"), data.frame(set = s, split_by = "horizon", at = c("11", "26", "70"))))) }
cell_sel <- function(x, sb, at) if (sb == "none") rep(TRUE, nrow(x)) else x$horizon == as.numeric(at)

stake_value_cols <- function(M) {
  M$p_all <- M$p_good + M$p_poor; M$q_all <- M$q_good + M$q_poor
  M$little_all <- M$little_good + M$little_poor; M$much_all <- M$much_good + M$much_poor
  M$total_good <- M$little_good + M$much_good; M$total_poor <- M$little_poor + M$much_poor; M$total_all <- M$total_good + M$total_poor
  M
}
# one row of the 5.6 member table: median over bases of the per-base mean; interval by km_seed(key)
stake_stat <- function(base, v, key) {
  ok <- is.finite(v); base <- base[ok]; v <- v[ok]
  pb <- tapply(v, base, mean); n <- length(pb)
  seed <- km_seed(key)
  if (n < 6) return(list(n_units = length(v), n_base = n, median = NA_real_, low = NA_real_, high = NA_real_, seed = seed))
  m <- med_cell(pb, key); list(n_units = length(v), n_base = n, median = m[["est"]], low = m[["low"]], high = m[["high"]], seed = seed)
}
build_missing <- function(M) {
  M <- stake_value_cols(M); out <- list()
  memmap <- c(truth = "truth", NC = "NC", default = "U0", `F-L2d-U2` = "U2", `F-L2d-U3` = "U3", `F-L2d-U4a` = "U4a", `F-L2d-U4b` = "U4b", T = "T")
  cc <- stake_cells()
  for (i in seq_len(nrow(cc))) { s <- cc$set[i]; sb <- cc$split_by[i]; at <- cc$at[i]
    x <- M[M$set == s & cell_sel(M, sb, at), ]
    for (mm in names(memmap)) { y <- x[x$member == mm, ]; mem <- memmap[[mm]]
      spec <- if (mm == "truth") list(p = c("good", "poor", "all", "good_nomap", "poor_nomap")) else list(p = c("good", "poor", "all", "good_nomap", "poor_nomap"), q = c("good", "poor", "all"), little = c("good", "poor", "all"), much = c("good", "poor", "all"), total = c("good", "poor", "all"))
      if (mm == "truth") spec <- list(p = c("good", "poor", "all", "good_nomap", "poor_nomap"))
      for (q in names(spec)) for (g in spec[[q]]) {
        col <- switch(paste(q, g), "p good_nomap" = "p_nomap_good", "p poor_nomap" = "p_nomap_poor", paste0(q, "_", g))
        key <- sprintf("L2F|stake|%s|l2d_cpl|%s|oracle|%s|%s|%s|%s", mem, s, sb, at, g, q)
        r <- stake_stat(y$base_id, y[[col]], key)
        out[[length(out) + 1]] <- data.frame(set = s, split_by = sb, at = at, member = mem, group = g, quantity = q, n_units = r$n_units, n_base = r$n_base, median = r$median, low = r$low, high = r$high, key = key, seed = as.character(r$seed), stringsAsFactors = FALSE) } } }
  do.call(rbind, out)
}
build_beside <- function(M) {
  M <- stake_value_cols(M); out <- list(); cc <- stake_cells()
  for (i in seq_len(nrow(cc))) { s <- cc$set[i]; sb <- cc$split_by[i]; at <- cc$at[i]
    x <- M[M$set == s & cell_sel(M, sb, at), ]; d <- x[x$member == "default", ]
    for (mm in c("F-L2d-U2", "F-L2d-U3", "F-L2d-U4a", "F-L2d-U4b", "T")) { y <- x[x$member == mm, ]; f <- sub("F-L2d-", "", mm)
      j <- match(paste(y$dataset_id, y$horizon), paste(d$dataset_id, d$horizon)); ok <- !is.na(j)
      y <- y[ok, ]; dd <- d[j[ok], ]
      for (sp in list(c("good", "little"), c("all", "much"), c("all", "total"), c("good", "total"), c("poor", "total"))) {
        col <- paste0(sp[2], "_", sp[1]); v <- y[[col]] - dd[[col]]; pair <- paste0(f, "-U0")
        key <- sprintf("L2F|stake|%s|l2d_cpl|%s|oracle|%s|%s|%s|%s", pair, s, sb, at, sp[1], sp[2])
        r <- stake_stat(y$base_id, v, key)
        sw <- if (!(sp[1] == "all" && sp[2] == "total")) NA_character_ else if (r$n_base < 6) "too little to tell" else if (r$high < 0) "lower" else if (r$low > 0) "higher" else "no difference shown"
        out[[length(out) + 1]] <- data.frame(set = s, split_by = sb, at = at, pair = pair, group = sp[1], quantity = sp[2], n_units = r$n_units, n_base = r$n_base, median = r$median, low = r$low, high = r$high, sign_word = sw, key = key, seed = as.character(r$seed), stringsAsFactors = FALSE) } } }
  do.call(rbind, out)
}
build_parts <- function(L) {
  P <- do.call(rbind, lapply(L, function(z) if (is.null(z$parts)) NULL else cbind(z$parts, dataset_id = z$id$dataset_id, base_id = z$id$base_id, set = z$id$set_id)))
  out <- list(); cc <- stake_cells()
  for (i in seq_len(nrow(cc))) { s <- cc$set[i]; sb <- cc$split_by[i]; at <- cc$at[i]
    x <- P[P$set == s & cell_sel(P, sb, at), ]
    for (mm in c("F-L2d-U2", "F-L2d-U3", "F-L2d-U4a", "F-L2d-U4b", "T")) { y <- x[x$member == mm, ]; pair <- paste0(sub("F-L2d-", "", mm), "-U0")
      for (pt in c("seen", "missing", "side", "far", "out", "d")) { key <- sprintf("L2F|stake|%s|l2d_cpl|%s|oracle|%s|%s|%s|d", pair, s, sb, at, pt)
        r <- stake_stat(y$base_id, y[[pt]], key)
        out[[length(out) + 1]] <- data.frame(set = s, split_by = sb, at = at, pair = pair, part = pt, n_units = r$n_units, n_base = r$n_base, median = r$median, low = r$low, high = r$high, key = key, seed = as.character(r$seed), stringsAsFactors = FALSE) } } }
  list(table = do.call(rbind, out), sumdiff = max(abs(P$seen + P$missing + P$side + P$far + P$out - P$d), na.rm = TRUE), n_units_checked = sum(is.finite(P$d)))
}
