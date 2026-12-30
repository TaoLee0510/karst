# Build event and four-corner contrasts on the available export labels.
rv_contrast_geometry <- function(labels, frequent, domain, viable) {
  cn <- rv_parse_karyotypes(labels)
  anchor <- match(frequent, labels)
  anchor <- anchor[!is.na(anchor) & viable[anchor]]
  if (!length(anchor)) return(list(events = data.frame(), epistasis = data.frame()))
  edits <- expand.grid(chr = seq_len(ncol(cn)), delta = c(-1L, 1L))
  initial <- cn[anchor, , drop = FALSE]
  key <- function(x) do.call(paste, c(as.data.frame(x), sep = "."))
  moved <- lapply(seq_len(nrow(edits)), function(i) {
    x <- initial
    chr <- edits$chr[i]
    x[, chr] <- x[, chr] + edits$delta[i]
    x
  })
  one <- lapply(moved, function(x) match(key(x), labels))
  ok <- function(i) !is.na(i) & viable[i]
  inside <- labels %in% domain
  ev <- data.table::rbindlist(lapply(seq_along(one), function(a) {
    edge <- one[[a]]
    use <- which(ok(edge))
    data.frame(a = anchor[use], b = edge[use], event = rep.int(a, length(use)),
               domain = inside[anchor[use]] & inside[edge[use]])
  }))
  p <- utils::combn(seq_along(one), 2L)
  p <- p[, edits$chr[p[1L, ]] != edits$chr[p[2L, ]], drop = FALSE]
  epi <- data.table::rbindlist(lapply(seq_len(ncol(p)), function(i) {
    a <- p[1L, i]; b <- p[2L, i]
    single_a <- one[[a]]; single_b <- one[[b]]
    use <- which(ok(single_a) & ok(single_b))
    if (!length(use)) return(NULL)
    both <- moved[[a]][use, , drop = FALSE]
    chr <- edits$chr[b]
    both[, chr] <- both[, chr] + edits$delta[b]
    ia <- match(key(both), labels)
    good <- which(ok(ia))
    if (!length(good)) return(NULL)
    use <- use[good]
    a0 <- anchor[use]; a1 <- single_a[use]; a2 <- single_b[use]; a3 <- ia[good]
    data.frame(a = a0, b = a1, c = a2, d = a3, domain = inside[a0] & inside[a1] & inside[a2] & inside[a3])
  }))
  list(events = ev, epistasis = epi)
}

# Every contrast is computed across columns of the same exported draws.
rv_effect_batch <- function(g, draws, truth, epistasis) {
  position <- if (epistasis) c("a", "b", "c", "d") else c("a", "b")
  weights <- if (epistasis) c(1, -1, -1, 1) else c(-1, 1)
  x <- Reduce(`+`, Map(function(col, w) w * draws[g[[col]], , drop = FALSE], position, weights))
  y <- Reduce(`+`, Map(function(col, w) w * truth[g[[col]]], position, weights))
  list(draws = x, truth = y)
}

rv_intervals <- function(g, draws, truth, type) {
  if (!nrow(g)) return(NULL)
  prob <- c(0.025, 0.1, 0.25, 0.5, 0.75, 0.9, 0.975)
  minimum_draws <- max(10L, ceiling(ncol(draws) * 0.8))
  out <- lapply(split(seq_len(nrow(g)), ceiling(seq_len(nrow(g)) / 1024L)), function(ix) {
    rows <- g[ix, ]
    e <- rv_effect_batch(rows, draws, truth, type == "epistasis")
    ok <- is.finite(e$truth) & rowSums(is.finite(e$draws)) >= minimum_draws
    if (!any(ok)) return(NULL)
    selected <- e$draws[ok, , drop = FALSE]
    selected[!is.finite(selected)] <- NA_real_
    q <- matrixStats::rowQuantiles(selected, probs = prob, na.rm = TRUE, drop = FALSE)
    y <- e$truth[ok]
    data.frame(domain = rows$domain[ok], truth = y, median = q[, 4L],
               lo50 = q[, 3L], hi50 = q[, 5L], lo80 = q[, 2L], hi80 = q[, 6L], lo95 = q[, 1L], hi95 = q[, 7L])
  })
  d <- data.table::rbindlist(out)
  if (!nrow(d)) return(NULL)
  d[, near_zero := abs(truth) < 0.005]
  d[, exact_zero := abs(truth) < 1e-12]
  d[, direction := sign(median) == sign(truth)]
  d[, informative := !near_zero]
  data.table::rbindlist(lapply(c(50L, 80L, 95L), function(level) {
    x <- data.table::copy(d)
    x[, lower := get(paste0("lo", level))]
    x[, upper := get(paste0("hi", level))]
    x[, call := lower > 0 | upper < 0]
    x[, right_call := (lower > 0 & truth > 0) | (upper < 0 & truth < 0)]
    x[, .(level = level, contrast = type, evaluated = .N, covered = sum(lower <= truth & truth <= upper),
          exact_zero = sum(exact_zero), false_exact = sum(call & exact_zero), near_zero = sum(near_zero),
          false_near = sum(call & near_zero), informative = sum(informative), direction = sum(direction & informative),
          called = sum(call & informative), right_call = sum(right_call & informative),
          n_ge002 = sum(abs(truth) >= 0.02), called_ge002 = sum(right_call & abs(truth) >= 0.02),
          n_ge005 = sum(abs(truth) >= 0.05), called_ge005 = sum(right_call & abs(truth) >= 0.05),
          n_ge010 = sum(abs(truth) >= 0.10), called_ge010 = sum(right_call & abs(truth) >= 0.10)), by = domain]
  }))
}

rv_sign_reversal <- function(events, draws, truth) {
  if (!nrow(events)) return(NULL)
  x <- rv_effect_batch(events, draws, truth, FALSE)
  y <- x$truth
  groups <- split(seq_len(nrow(events)), events$event)
  pairs <- data.table::rbindlist(lapply(groups, function(g) {
    g <- g[is.finite(y[g])]
    if (length(g) < 2L) return(NULL)
    m <- utils::combn(g, 2L)
    data.frame(a = m[1L, ], b = m[2L, ])
  }))
  if (!nrow(pairs)) return(NULL)
  need <- max(10L, ceiling(ncol(draws) * 0.8))
  reports <- lapply(split(seq_len(nrow(pairs)), ceiling(seq_len(nrow(pairs)) / 1024L)), function(ix) {
    p <- pairs[ix, ]
    a <- x$draws[p$a, , drop = FALSE]; b <- x$draws[p$b, , drop = FALSE]
    available <- is.finite(a) & is.finite(b)
    n <- rowSums(available)
    ok <- which(n >= need)
    if (!length(ok)) return(NULL)
    prob <- rowSums(a * b < 0 & available, na.rm = TRUE) / n
    actual <- y[p$a] * y[p$b] < 0 & abs(y[p$a]) >= 0.005 & abs(y[p$b]) >= 0.005
    data.frame(domain = (events$domain[p$a] & events$domain[p$b])[ok], truth = actual[ok], probability = prob[ok])
  })
  d <- data.table::rbindlist(reports)
  if (!nrow(d)) return(NULL)
  data.table::rbindlist(lapply(c(0.5, 0.8, 0.95), function(a) {
    d[, .(level = 100 * a, contrast = "sign_reversal", evaluated = .N, true_reversal = sum(truth),
          predicted_reversal = sum(probability >= a), detected = sum(probability >= a & truth),
          false_reversal = sum(probability >= a & !truth), brier_sum = sum((probability - truth)^2)), by = domain]
  }))
}
