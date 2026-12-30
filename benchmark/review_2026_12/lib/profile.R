# Data characteristics of a count matrix (WP4a), the same function for every
# data set: simulated inputs of both simulators, Salehi, the patient cohorts,
# Curtis.
#
# rv_profile(counts, depth = NULL, seed = 1) -> one row:
#   n_timepoints, span (last minus first column name), cells_first, cells_last,
#   n_karyotypes                    karyotypes seen at any time point
#   top1_last, top5_last, top10_last  share of the last time point's cells on its
#                                   1, 5, 10 most abundant karyotypes
#   singleton_kary_last, singleton_cells_last  karyotypes seen in exactly one
#                                   cell at the last time point: share of its
#                                   karyotypes and of its cells
#   shared_frac                     karyotypes seen at both the first and the last
#                                   time point, over all karyotypes of the two
#   last_on_first                   share of the last time point's cells on
#                                   karyotypes seen at the first
#   tv_first_last                   total-variation distance
#   new_kary_last, new_cells_last   karyotypes of the last time point never seen
#                                   before it: share of its karyotypes and cells
#   new_mean_count                  their mean cell count
#   new_dist_prev_median            median copy-number distance (sum of absolute
#                                   differences) of those new karyotypes to the
#                                   nearest karyotype seen before
#   new_dist_major_median           ... to the nearest KARST major (>= 1% at the
#                                   first or last time point, >= 3 cells there)
#   domain_first, domain_last       share of cells in KARST's end-point domain
#                                   (majors and their one-step neighbours)
#   successive_tv_mean, successive_new_cells_mean  the same over consecutive
#                                   time points (NA with two)
# `depth`: each time point subsampled without replacement to that many cells
# first (all cells when fewer; `depth_short` counts such time points), so
# that data sets are compared at the same depth.

rv_kmat <- function(labels) {
  m <- do.call(rbind, strsplit(labels, ".", fixed = TRUE))
  storage.mode(m) <- "integer"
  m
}

rv_min_l1 <- function(from, to) {
  if (!nrow(from) || !nrow(to)) return(rep(NA_real_, nrow(from)))
  vapply(seq_len(nrow(from)), function(i) min(rowSums(abs(sweep(to, 2L, from[i, ], "-")))), numeric(1))
}

rv_subsample <- function(counts, depth, seed) {
  set.seed(seed)
  short <- 0L
  for (j in seq_len(ncol(counts))) {
    n <- sum(counts[, j])
    if (n <= depth) { short <- short + 1L; next }
    idx <- rep.int(seq_len(nrow(counts)), counts[, j])
    counts[, j] <- tabulate(idx[sample.int(length(idx), depth)], nrow(counts))
  }
  attr(counts, "depth_short") <- short
  counts
}

rv_profile <- function(counts, depth = NULL, seed = 1L) {
  counts <- as.matrix(counts)
  storage.mode(counts) <- "double"
  counts <- counts[rowSums(counts) > 0, , drop = FALSE]
  short <- NA_integer_
  if (!is.null(depth)) {
    counts <- rv_subsample(counts, depth, seed)
    short <- attr(counts, "depth_short")
    counts <- counts[rowSums(counts) > 0, , drop = FALSE]
  }
  nt <- ncol(counts)
  first <- counts[, 1L]; last <- counts[, nt]
  p_first <- first / sum(first); p_last <- last / sum(last)
  k <- rownames(counts)
  km <- rv_kmat(k)
  seen_before <- if (nt > 1L) rowSums(counts[, -nt, drop = FALSE]) > 0 else rep(FALSE, length(k))
  new <- last > 0 & !seen_before
  ends <- counts[, c(1L, nt), drop = FALSE]
  share <- sweep(ends, 2L, colSums(ends), "/")
  majors <- apply(share >= 0.01, 1L, any) & rowSums(ends) >= 3
  if (!any(majors)) majors <- rowSums(ends) == max(rowSums(ends))
  d_major <- rv_min_l1(km, km[majors, , drop = FALSE])
  in_domain <- d_major <= 1
  sorted_last <- sort(last[last > 0], decreasing = TRUE) / sum(last)
  succ <- if (nt > 2L) lapply(2:nt, function(j) {
    a <- counts[, j - 1L] / sum(counts[, j - 1L]); b <- counts[, j] / sum(counts[, j])
    before <- rowSums(counts[, seq_len(j - 1L), drop = FALSE]) > 0
    c(tv = 0.5 * sum(abs(b - a)), new_cells = sum(b[!before]))
  }) else NULL
  new_idx <- which(new)
  prev_idx <- which(seen_before)
  data.frame(
    n_timepoints = nt, span = diff(range(as.numeric(colnames(counts)))),
    cells_first = sum(first), cells_last = sum(last), depth = if (is.null(depth)) NA else depth, depth_short = short,
    n_karyotypes = length(k),
    top1_last = sorted_last[1L], top5_last = sum(utils::head(sorted_last, 5L)), top10_last = sum(utils::head(sorted_last, 10L)),
    singleton_kary_last = mean(last[last > 0] == 1), singleton_cells_last = sum(last[last == 1]) / sum(last),
    shared_frac = mean(first > 0 & last > 0), last_on_first = sum(p_last[first > 0]),
    tv_first_last = 0.5 * sum(abs(p_last - p_first)),
    new_kary_last = mean(new[last > 0]), new_cells_last = sum(p_last[new]),
    new_mean_count = if (length(new_idx)) mean(last[new_idx]) else NA_real_,
    new_dist_prev_median = if (length(new_idx) && length(prev_idx))
      stats::median(rv_min_l1(km[new_idx, , drop = FALSE], km[prev_idx, , drop = FALSE])) else NA_real_,
    new_dist_major_median = if (length(new_idx)) stats::median(d_major[new_idx]) else NA_real_,
    domain_first = sum(p_first[in_domain]), domain_last = sum(p_last[in_domain]),
    successive_tv_mean = if (is.null(succ)) NA_real_ else mean(vapply(succ, `[[`, 0, "tv")),
    successive_new_cells_mean = if (is.null(succ)) NA_real_ else mean(vapply(succ, `[[`, 0, "new_cells")))
}

# A calling-error layer (WP4a): each cell's copy number of each chromosome is
# moved one up or down with probability `rate` (a copy number of 1 only up),
# so that one can see which characteristics miscalls alone can produce.
rv_add_calling_error <- function(counts, rate, seed = 1L) {
  set.seed(seed)
  km <- rv_kmat(rownames(counts))
  out <- list()
  for (j in seq_len(ncol(counts))) {
    idx <- rep.int(seq_len(nrow(km)), counts[, j])
    cells <- km[idx, , drop = FALSE]
    flip <- matrix(stats::runif(length(cells)) < rate, nrow = nrow(cells))
    step <- matrix(sample(c(-1L, 1L), length(cells), replace = TRUE), nrow = nrow(cells))
    step[cells <= 1L & step < 0L] <- 1L
    cells <- cells + flip * step
    out[[j]] <- table(factor(do.call(paste, c(as.data.frame(cells), sep = "."))))
  }
  labels <- unique(unlist(lapply(out, names)))
  m <- vapply(out, function(t) { x <- stats::setNames(numeric(length(labels)), labels); x[names(t)] <- as.numeric(t); x },
              numeric(length(labels)))
  m <- matrix(m, nrow = length(labels), dimnames = list(labels, colnames(counts)))
  m[rowSums(m) > 0, , drop = FALSE]
}
