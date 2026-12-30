process_intrinsic_rates <- function(data, nodes, stt) {
  defaults <- process_defaults
  landscape <- data$landscape
  copies <- stt$stt_parse_karyotypes(nodes$karyotype)
  founder <- rep(defaults$founder_copies, defaults$chromosomes)
  selection <- data$tissue$selection
  birth <- rep(defaults$birth_per_day, nrow(copies))
  if (selection > 0) {
    evaluate <- switch(as.character(landscape$family),
      "0" = function(k) rv_grf_fitness_r(k, landscape$centroids, landscape$lambda),
      "1" = function(k) -landscape$scale *
        as.vector(sweep(k, 2L, landscape$optimum, "-")^2 %*% landscape$weight)
    )
    stopifnot(is.function(evaluate))
    reference <- evaluate(matrix(founder, nrow = 1L))
    spread <- stats::sd(evaluate(rv_one_step(founder)) - reference)
    stopifnot(is.finite(spread), spread > 0)
    birth <- birth * exp(selection * (evaluate(copies) - reference) / spread)
  }
  death <- rep(defaults$death_per_day, nrow(copies))
  result <- data.frame(karyotype = nodes$karyotype, birth, death, net = birth - death,
                       causal_effect = birth - defaults$birth_per_day)
  if (data$tissue$experiment == "X4") {
    intervention <- data$intervention
    resistant <- copies[, intervention$resistant_gain] > defaults$founder_copies |
      copies[, intervention$resistant_loss] < defaults$founder_copies
    result$treated_death <- ifelse(resistant, death, intervention$death_multiplier * death)
    result$treated_net <- birth - result$treated_death
  }
  # Compare the reconstructed karyotype rates with the engine's observations
  # where neither driver nor epigenetic state modifies the current birth rate.
  if (data$tissue$experiment %in% c("X1", "X3", "X4")) {
    for (record in data$records) {
      current <- record$truth
      index <- match(chartr(",", ".", current$karyotype), result$karyotype)
      use <- !is.na(index)
      post <- data$tissue$experiment == "X4" && record$day > data$intervention$day
      expected_death <- if (post) result$treated_death else result$death
      stopifnot(all(abs(current$birth_rate[use] - result$birth[index[use]]) < 1e-10),
                all(abs(current$death_rate[use] - expected_death[index[use]]) < 1e-10))
    }
  }
  result
}

process_realized_rates <- function(records) {
  counts <- c("divisions", "deaths", "missegregation_outflow", "nonviable", "cell_days")
  intervals <- lapply(records, function(record) {
    events <- record$event_counts
    totals <- rowsum(events[counts], chartr(",", ".", events$karyotype))
    rates <- as.data.frame(totals)
    net <- with(rates, (divisions - deaths - missegregation_outflow) /
                  ifelse(cell_days > 0, cell_days, NA_real_))
    data.frame(karyotype = rownames(totals), rates, realized_net = net, row.names = NULL)
  })
  stats::setNames(intervals, vapply(records, `[[`, character(1), "name"))
}

process_null_edges <- function(stt, nodes, map, draws) {
  labels <- as.character(map$k)
  stopifnot(nrow(draws) == length(labels), ncol(draws) > 1L, !anyDuplicated(labels))
  if (!is.null(rownames(draws)) && all(labels %in% rownames(draws))) {
    draws <- draws[match(labels, rownames(draws)), , drop = FALSE]
  }
  common <- nodes$karyotype
  copies <- stt$stt_parse_karyotypes(common)
  indices <- match(common, labels)
  edges <- lapply(seq_len(ncol(copies)), function(chromosome) {
    neighbors <- copies
    neighbors[, chromosome] <- neighbors[, chromosome] + 1L
    match(stt$stt_format_karyotypes(neighbors), common)
  })
  n_edges <- sum(!is.na(unlist(edges)))
  results <- lapply(edges, function(to) {
    from <- which(!is.na(to) & !is.na(indices) & !is.na(indices[to]))
    vapply(from, function(i) {
      difference <- draws[indices[to[i]], ] - draws[indices[i], ]
      if (!all(is.finite(difference))) return(NA)
      interval <- stats::quantile(difference, c(0.025, 0.975), names = FALSE)
      interval[[1L]] > 0 || interval[[2L]] < 0
    }, logical(1))
  })
  intervals <- unlist(results)
  data.frame(n_edges, n_eval = sum(!is.na(intervals)), n_false = sum(intervals, na.rm = TRUE),
             fraction = if (any(!is.na(intervals))) mean(intervals, na.rm = TRUE) else NA_real_,
             n_draws = ncol(draws))
}
