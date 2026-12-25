# Summaries of the main run (PLAN.md "Per search", "Decision rules").
# Rscript R/analyse.R [results dir] [manifest]   -> report/fits.tsv, report/strata.tsv, report/modes.tsv
args <- commandArgs(trailingOnly = TRUE)
dir <- if (length(args) >= 1L) args[[1L]] else "results"
manifest_file <- if (length(args) >= 2L) args[[2L]] else "manifest.tsv"
manifest <- if (file.exists(manifest_file)) utils::read.delim(manifest_file, stringsAsFactors = FALSE) else NULL
files <- list.files(dir, pattern = "\\.rds$", full.names = TRUE)
same_tol <- 1e-3
flat_eigen <- 1e-6

wilson <- function(x, n, z = 1.959964) {
  if (n == 0) return(c(NA, NA))
  p <- x / n
  centre <- (p + z^2 / (2 * n)) / (1 + z^2 / n)
  half <- z * sqrt(p * (1 - p) / n + z^2 / (4 * n^2)) / (1 + z^2 / n)
  c(centre - half, centre + half)
}

mx <- function(v) if (!length(v) || all(is.na(v))) NA_real_ else max(v, na.rm = TRUE)
fits <- list()
modes <- list()
for (f in files) {
  r <- readRDS(f)
  if (!is.null(r$error)) {
    fits[[length(fits) + 1L]] <- data.frame(id = r$id, error = r$error, stringsAsFactors = FALSE)
    next
  }
  m <- r$modes
  # The reference is the stored mode. Where the stored point is not
  # stationary (the fit's search stopped early) and no mode lies within
  # `same_tol` of it, the reference is the mode nearest to it, and Δ is taken
  # from there: a mode the stored point merely had not reached is not a
  # second peak.
  stationary <- isTRUE(r$stored$grad < 1e-6)
  reference <- "stored"
  if (!is.null(m) && nrow(m) && !stationary && !any(m$dist_latent < same_tol)) {
    k <- which.min(m$dist_latent)
    m$delta_L <- m$delta_L - m$delta_L[k]
    m$delta_J <- m$delta_J - m$delta_J[k]
    if (!is.null(r$mode_u) && !is.null(r$self)) {
      rel <- function(u) { f <- r$self * exp(u[r$g_index]); f - sum(r$weight * f) }
      major <- seq_along(r$self) <= r$n_major
      low <- !major & rowSums(r$cells) <= 2
      for (i in seq_len(nrow(m))) {
        dg <- r$mode_u[[i]][r$g_index] - r$mode_u[[k]][r$g_index]
        drel <- rel(r$mode_u[[i]]) - rel(r$mode_u[[k]])
        m$max_dg_major[i] <- max(abs(dg[major]))
        m$max_dg_nonmajor[i] <- if (any(!major)) max(abs(dg[!major])) else NA
        m$max_drel_major[i] <- max(abs(drel[major]))
        m$max_drel_nonmajor[i] <- if (any(!major)) max(abs(drel[!major])) else NA
        m$n_moved_major[i] <- sum(abs(drel) > 0.01 & major)
        m$n_moved_low[i] <- sum(abs(drel) > 0.01 & low)
        m$n_moved_other[i] <- sum(abs(drel) > 0.01 & !major & !low)
        m$dist_latent[i] <- max(abs(r$mode_u[[i]] - r$mode_u[[k]]))
      }
    } else {
      m$dist_latent[k] <- 0
    }
    reference <- "nearest mode"
  }
  other <- if (is.null(m)) m else m[m$dist_latent >= same_tol, , drop = FALSE]
  st <- r$starts
  near <- if (is.null(m)) 0L else sum(m$hits[m$dist_latent < same_tol])
  class <- if (is.null(other) || !nrow(other)) "single" else if (any(other$delta_L < 0)) "better" else
    if (any(other$delta_L < 3)) "comparable" else "minor"
  relevant <- if (is.null(other)) NULL else other[other$delta_L < 3, , drop = FALSE]
  fits[[length(fits) + 1L]] <- data.frame(
    id = r$id, error = NA_character_, n_latent = r$n_latent, n_states = r$n_states, n_major = r$n_major,
    stored_min_eigen = r$stored$min_eigen, stored_flat = isTRUE(r$stored$min_eigen < flat_eigen),
    self_return = r$stored$self_return, L0_source = r$stored$L0_source,
    stored_grad = r$stored$grad, stored_stationary = stationary, reference = reference,
    starts_failed = sum(!is.finite(st$value)), starts_not_mode = sum(!st$is_mode),
    starts_to_stored = near, other_modes = if (is.null(other)) 0L else nrow(other),
    min_delta_L = if (is.null(other) || !nrow(other)) NA_real_ else min(other$delta_L),
    delta_J_at_min = if (is.null(other) || !nrow(other)) NA_real_ else other$delta_J[which.min(other$delta_L)],
    min_delta_J = if (is.null(other) || !nrow(other)) NA_real_ else min(other$delta_J),
    class = class,
    undetermined = isTRUE(r$stored$min_eigen < flat_eigen) && !is.null(other) && nrow(other) > 0 &&
      any(other$delta_J < 0),
    max_drel_nonmajor = if (is.null(relevant) || !nrow(relevant)) NA_real_ else mx(relevant$max_drel_nonmajor),
    moved_low = if (is.null(relevant) || !nrow(relevant)) NA_real_ else mx(relevant$n_moved_low),
    max_drel_major = if (is.null(relevant) || !nrow(relevant)) NA_real_ else mx(relevant$max_drel_major),
    moved_major = if (is.null(relevant) || !nrow(relevant)) NA_real_ else mx(relevant$n_moved_major),
    moved_other_nonmajor = if (is.null(relevant) || !nrow(relevant)) NA_real_ else mx(relevant$n_moved_other),
    seconds = r$seconds_total, stringsAsFactors = FALSE)
  if (!is.null(other) && nrow(other)) modes[[length(modes) + 1L]] <- cbind(id = r$id, other)
}
bind <- function(rows) {
  columns <- unique(unlist(lapply(rows, names)))
  do.call(rbind, lapply(rows, function(x) { for (n in setdiff(columns, names(x))) x[[n]] <- NA; x[columns] }))
}
fits <- bind(fits)
dir.create("report", showWarnings = FALSE)
utils::write.table(fits, "report/fits.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
if (length(modes)) utils::write.table(bind(modes), "report/modes.tsv", sep = "\t", quote = FALSE, row.names = FALSE)

if (!is.null(manifest)) {
  strata <- c("positive", "flagged", "random_abm", "random_misseg", "random_salehi", "random_own")
  rows <- lapply(strata, function(s) {
    ids <- manifest$id[manifest[[s]]]
    x <- fits[fits$id %in% ids & is.na(fits$error), , drop = FALSE]
    n <- nrow(x)
    hit <- sum(x$class %in% c("better", "comparable"))
    ci <- wilson(hit, n)
    data.frame(stratum = s, tasks = length(ids), done = n, errors = sum(fits$id %in% ids & !is.na(fits$error)),
               comparable_or_better = hit, share = if (n) hit / n else NA, ci_low = ci[1], ci_high = ci[2],
               better = sum(x$class == "better"), minor_only = sum(x$class == "minor"), single = sum(x$class == "single"),
               stored_flat = sum(x$stored_flat), undetermined = sum(x$undetermined), delta_J_negative = sum(is.finite(x$min_delta_J) & x$min_delta_J < 0),
               max_drel_major = suppressWarnings(max(x$max_drel_major, na.rm = TRUE)),
               fits_moving_majors = sum(x$moved_major > 0, na.rm = TRUE),
               fits_moving_other_nonmajor = sum(x$moved_other_nonmajor > 0, na.rm = TRUE),
               stringsAsFactors = FALSE)
  })
  strata_table <- do.call(rbind, rows)
  utils::write.table(strata_table, "report/strata.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
  print(strata_table, digits = 3)
} else {
  print(fits, digits = 3)
}
