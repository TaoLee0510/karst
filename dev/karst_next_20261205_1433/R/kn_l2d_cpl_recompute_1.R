# Independent re-computation, helpers (L2D_C.14). Written from the brief's rules only.
suppressPackageStartupMessages({ library(data.table); library(digest) })

rc_seed <- function(key) {
  h <- digest::digest(paste0("karst_next|", key), algo = "sha256", serialize = FALSE)
  v <- strtoi(substr(h, 1, 4), 16L) * 65536 + strtoi(substr(h, 5, 8), 16L)
  as.integer(v %% (2^31 - 1))
}
# the bootstrap of a cell: x = per-base values (named by base id), returns list(n, median, lo, hi)
rc_cell <- function(x, ids, key, B = 10000L, seed = NULL) {
  o <- order(as.character(ids), method = "radix"); x <- x[o]
  x <- x[is.finite(x)]; n <- length(x)
  if (n < 5L) return(list(n = n, median = NA_real_, lo = NA_real_, hi = NA_real_, seed = rc_seed(key)))
  med <- stats::median(x)
  if (n == 5L) return(list(n = n, median = med, lo = min(x), hi = max(x), seed = rc_seed(key)))
  sd <- if (is.null(seed)) rc_seed(key) else seed
  had <- exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)
  if (had) old <- get(".Random.seed", envir = .GlobalEnv)
  set.seed(sd, kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
  idx <- sample.int(n, n * B, replace = TRUE)
  m <- matrix(x[idx], nrow = B)
  mm <- apply(m, 1L, stats::median)
  if (had) assign(".Random.seed", old, envir = .GlobalEnv) else rm(".Random.seed", envir = .GlobalEnv)
  q <- stats::quantile(mm, c(0.025, 0.975), type = 7, names = FALSE)
  list(n = n, median = med, lo = q[1], hi = q[2], seed = sd)
}
