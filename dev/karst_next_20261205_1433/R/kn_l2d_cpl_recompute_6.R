# Independent re-computation: comparison helpers and package D cells (L2D_C.14).
rc_num_diff <- function(a, b) { d <- abs(a - b); d[is.na(a) & is.na(b)] <- 0; d[xor(is.na(a), is.na(b))] <- Inf; d }
# compare my table x with the stored table y on key columns; returns list(summary, bad rows)
rc_compare <- function(x, y, keycols, numcols = character(), exactcols = character(), tol = 1e-10, label = "") {
  setkeyv(x, keycols); setkeyv(y, keycols)
  m <- merge(x, y, by = keycols, suffixes = c(".mine", ".stored"))
  bad <- list()
  for (cc in numcols) { d <- rc_num_diff(m[[paste0(cc, ".mine")]], m[[paste0(cc, ".stored")]]); i <- which(d > tol)
    if (length(i)) bad[[cc]] <- cbind(m[i, keycols, with = FALSE], column = cc, mine = m[[paste0(cc, ".mine")]][i], stored = m[[paste0(cc, ".stored")]][i], diff = d[i]) }
  for (cc in exactcols) { a <- as.character(m[[paste0(cc, ".mine")]]); b <- as.character(m[[paste0(cc, ".stored")]]); i <- which(!(a == b | (is.na(a) & is.na(b))))
    if (length(i)) bad[[cc]] <- cbind(m[i, keycols, with = FALSE], column = cc, mine = a[i], stored = b[i], diff = NA_real_) }
  ky <- function(d) do.call(paste, c(d[, keycols, with = FALSE], sep = "|"))
  kx <- ky(x); kyy <- ky(y)
  list(label = label, n_mine = nrow(x), n_stored = nrow(y), n_matched = nrow(m), only_mine = sum(!(kx %in% kyy)), only_stored = sum(!(kyy %in% kx)),
       n_cmp = nrow(m) * (length(numcols) + length(exactcols)), n_bad = if (length(bad)) sum(vapply(bad, nrow, 1L)) else 0L, bad = if (length(bad)) rbindlist(bad, fill = TRUE) else data.table(),
       only_mine_keys = head(kx[!(kx %in% kyy)], 5), only_stored_keys = head(kyy[!(kyy %in% kx)], 5))
}
