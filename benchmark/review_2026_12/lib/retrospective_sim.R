# T2: use the same training-time support to compare fit-to-observed and
# fit-to-true composition. This distinguishes agreement with captured cells
# from agreement with the simulated population.
rv_retro_sim <- function(dataset, fits_by_method, metadata) {
  if (!length(fits_by_method)) return(NULL)
  x <- dataset$counts
  n <- ncol(x)
  input_day <- as.numeric(colnames(x))
  true_pop <- dataset$truth$populations
  stopifnot(length(true_pop) == n, length(input_day) == n)
  eligible <- lapply(fits_by_method, function(fit) {
    labels <- colnames(fit$bootstrap$final_frequencies)
    if (!is.null(fit$model)) labels <- intersect(labels, fit$model$summary$karyotype)
    labels
  })
  common <- Reduce(intersect, eligible)
  frequencies <- function(v) if (all(is.finite(v)) && sum(v) > 0) v / sum(v) else rep(NA_real_, length(v))
  place <- function(v, ks) {
    z <- numeric(length(ks)); hit <- match(ks, names(v)); z[!is.na(hit)] <- v[hit[!is.na(hit)]]; z
  }
  project <- function(bootstrap, ks, t) {
    j <- match(ks, colnames(bootstrap$final_frequencies))
    z <- log(bootstrap$final_frequencies[, j, drop = FALSE]) + t * bootstrap$final_fitness[, j, drop = FALSE]
    use <- rowSums(is.finite(z)) > 0L
    if (!any(use)) return(rep(NA_real_, length(ks)))
    z <- z[use, , drop = FALSE]
    z <- exp(z - apply(z, 1L, max))
    frequencies(apply(z / rowSums(z), 2L, stats::median, na.rm = TRUE))
  }
  score <- function(q, y) {
    ps <- frequencies(y)
    if (!all(is.finite(q)) || !all(is.finite(ps))) return(c(log_score = NA_real_, mae = NA_real_, tvd = NA_real_))
    c(log_score = sum(ps * log(0.99 * q + 0.01 / length(ps))), mae = mean(abs(q - ps)), tvd = 0.5 * sum(abs(q - ps)))
  }
  data.table::rbindlist(lapply(seq_along(fits_by_method), function(i) {
    f <- fits_by_method[[i]]
    data.table::rbindlist(lapply(c("common", "own"), function(support) {
      ks <- if (support == "common") common else eligible[[i]]
      if (length(ks) < 2L) return(NULL)
      data.table::rbindlist(lapply(seq_len(n), function(t) {
        observed <- place(x[, t], ks)
        truth <- place(true_pop[[t]], ks)
        if (!is.null(f$model)) {
          expected <- f$model$summary[[paste0("expected_t", t - 1L)]]
          q <- if (is.null(expected)) rep(NA_real_, length(ks)) else
            frequencies(expected[match(ks, f$model$summary$karyotype)])
        } else {
          q <- project(f$bootstrap, ks, input_day[t])
        }
        build <- function(name, counts, total) {
          vals <- score(q, counts)
          cbind(metadata[i, ], data.frame(time_point = t, day = dataset$days[t], support = support, target = name,
                                          n_k = length(ks), cells_scored = sum(counts), cells_all = total),
                as.data.frame(as.list(vals)))
        }
        rbind(build("observed", observed, sum(x[, t])), build("population", truth, sum(true_pop[[t]])))
      }))
    }))
  }))
}
