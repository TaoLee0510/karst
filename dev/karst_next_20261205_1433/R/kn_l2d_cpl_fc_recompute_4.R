# L2D_C.F11 library 4: comparison helper
KR$tol <- 1e-10
KR$diffs <- list()
# compare my table `a` with stored `b` on key columns `by`; value columns `cols` (numeric: tolerance, other: identical as text)
cmp_tables <- function(name, a, b, by, cols = setdiff(intersect(names(a), names(b)), by), tol = KR$tol, verbose = TRUE) {
  ka <- do.call(paste, c(lapply(by, function(x) as.character(a[[x]])), sep = "\r")); kb <- do.call(paste, c(lapply(by, function(x) as.character(b[[x]])), sep = "\r"))
  res <- list(table = name, n_mine = nrow(a), n_stored = nrow(b), only_mine = sum(!(ka %in% kb)), only_stored = sum(!(kb %in% ka)), dup_mine = sum(duplicated(ka)), dup_stored = sum(duplicated(kb)))
  i <- match(kb, ka); ok <- !is.na(i)
  nval <- 0L; nbad <- 0L; maxd <- 0; bad <- list()
  for (cn in cols) {
    x <- a[[cn]][i[ok]]; y <- b[[cn]][ok]
    numy <- is.numeric(y) || (is.logical(y) && all(is.na(y)))
    if (is.numeric(x) && is.numeric(y)) {
      both_na <- is.na(x) & is.na(y); one_na <- xor(is.na(x), is.na(y))
      dd <- abs(x - y); dd[both_na] <- 0
      bad_i <- which(one_na | (!one_na & !both_na & dd > tol))
      maxd <- max(maxd, dd[is.finite(dd)], 0)
    } else {
      xs <- as.character(x); ys <- as.character(y)
      if (is.logical(x) || is.logical(y)) { xs <- toupper(xs); ys <- toupper(ys) }
      bad_i <- which(!(is.na(xs) & is.na(ys)) & (is.na(xs) | is.na(ys) | xs != ys))
    }
    nval <- nval + sum(ok)
    nbad <- nbad + length(bad_i)
    if (length(bad_i)) bad[[cn]] <- data.frame(table = name, key = gsub("\r", "|", kb[ok][bad_i], fixed = TRUE), column = cn, mine = as.character(a[[cn]][i[ok]][bad_i]), stored = as.character(b[[cn]][ok][bad_i]), stringsAsFactors = FALSE)
  }
  res$n_values <- nval; res$n_disagree <- nbad + res$only_mine + res$only_stored; res$max_abs_diff <- maxd
  KR$diffs[[name]] <- if (length(bad)) do.call(rbind, bad) else NULL
  if (verbose) cat(sprintf("%-34s mine %5d stored %5d | only_mine %d only_stored %d | values %7d | disagree %d | max|diff| %.2e\n", name, res$n_mine, res$n_stored, res$only_mine, res$only_stored, nval, res$n_disagree, maxd))
  invisible(res)
}
