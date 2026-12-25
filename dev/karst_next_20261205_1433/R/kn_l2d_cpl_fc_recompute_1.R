# L2D_C.F11: independent recompute -- library 1: seeds, bootstrap, unit preparation.
# Written from design/D2d_COUPLING_FC_r4.md (sections 5, 6) and the documents it points to; no scorer code was read.
suppressPackageStartupMessages(library(digest))
KR <- new.env()
KR$IN <- "results_local/l2d_cpl_fc_recompute/input"
KR$B <- 10000L

km_seed <- function(key) {
  h <- digest::digest(paste0("karst_next|", key), algo = "sha256", serialize = FALSE)
  (strtoi(substr(h, 1, 4), 16L) * 65536 + strtoi(substr(h, 5, 8), 16L)) %% (2^31 - 1)
}
# run expr with the seed set (MT, Inversion, Rejection); restore the caller's state
with_seed <- function(seed, expr) {
  had <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  if (had) old <- get(".Random.seed", envir = globalenv())
  on.exit({ if (had) assign(".Random.seed", old, envir = globalenv()) else if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) rm(".Random.seed", envir = globalenv()) })
  set.seed(seed, kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
  expr
}
# index matrix: B rows, n columns, filled by column from one sample.int call
boot_idx <- function(n, seed, B = KR$B) with_seed(seed, matrix(sample.int(n, n * B, replace = TRUE), nrow = B))
rowmed <- function(M) matrixStats::rowMedians(M)
q95 <- function(x) unname(stats::quantile(x, c(0.025, 0.975), type = 7))

# named per-base vector (names = base id) -> sorted by radix order, non-finite dropped
sort_bases <- function(v) { v <- v[is.finite(v)]; if (!length(v)) return(v); v[order(names(v), method = "radix")] }

# D and Gamma of one cell. dv, gv: named per-base means (same bases). returns list
dg_cell <- function(dv, gv, key, B = KR$B) {
  dv <- sort_bases(dv); gv <- gv[names(dv)]
  n <- length(dv)
  out <- list(n_base = n, D = NA_real_, D_low = NA_real_, D_high = NA_real_, gamma = NA_real_, gamma_low = NA_real_, gamma_high = NA_real_,
              ratio = NA_real_, ratio_low = NA_real_, ratio_high = NA_real_, n_boot_gamma_nonpos = NA_integer_, seed = NA_real_)
  if (n < 1) return(out)
  seed <- km_seed(key); out$seed <- seed
  out$D <- stats::median(dv); out$gamma <- stats::median(gv)
  idx <- boot_idx(n, seed, B)
  Ds <- rowmed(matrix(dv[idx], nrow = B)); Gs <- rowmed(matrix(gv[idx], nrow = B))
  qd <- q95(Ds); qg <- q95(Gs)
  out$D_low <- qd[1]; out$D_high <- qd[2]; out$gamma_low <- qg[1]; out$gamma_high <- qg[2]
  ok <- Gs > 0
  out$n_boot_gamma_nonpos <- sum(!ok)
  if (is.finite(out$gamma) && out$gamma > 0) out$ratio <- out$D / out$gamma
  if (any(ok)) { qr <- q95(Ds[ok] / Gs[ok]); out$ratio_low <- qr[1]; out$ratio_high <- qr[2] }
  out
}
# one-sample median interval (D_wide, D_all)
med_cell <- function(v, key, B = KR$B) {
  v <- sort_bases(v); n <- length(v)
  if (n < 1) return(c(est = NA_real_, low = NA_real_, high = NA_real_, n = 0))
  idx <- boot_idx(n, km_seed(key), B); Ds <- rowmed(matrix(v[idx], nrow = B)); q <- q95(Ds)
  c(est = stats::median(v), low = q[1], high = q[2], n = n)
}

rd_tsv <- function(f, ...) utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", ...)
