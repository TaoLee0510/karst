# Numbers for the note design/D_UA_INIT0.md (line UA, pre-diagnostic P2).
#
# Mathematics only: made-up counts, no record of the study is read. One risen
# major (no cell at the first time point, y1 cells at the second), one parent
# (an observed major, half of the population at both time points), a landscape
# prior on the difference of net rates, and the count model of
# src/sparse_joint_model.h restricted to these two states.
#
# Usage: Rscript R/kn_ua_init0_numbers.R <output directory>

arguments <- commandArgs(trailingOnly = TRUE)
if (length(arguments) != 1L) stop("Give the output directory.")
out_dir <- arguments[[1L]]
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
write_table <- function(x, name) {
  file <- file.path(out_dir, name)
  if (file.exists(file)) stop("Refusing to overwrite ", file)
  utils::write.table(x, file, sep = "\t", quote = FALSE, row.names = FALSE)
}

# Principal branch of Lambert's W for x >= 0.
lambert_w <- function(x) {
  w <- log1p(x)
  for (i in 1:100) w <- w - (w * exp(w) - x) / (exp(w) * (w + 1))
  w
}
stopifnot(abs(lambert_w(exp(1)) - 1) < 1e-12)

# Mode of log expected first count z under N(m, s^2) and a zero count:
# (z - m) / s^2 + exp(z) = 0, so exp(z) = W(s^2 exp(m)) / s^2.
mode_zero <- function(m, s = 3) log(lambert_w(s^2 * exp(m)) / s^2)

depth0 <- 500
depth1 <- 700
log_centre <- function(form, y1) {
  scaled <- log(y1 * depth0 / depth1)
  switch(form, default = scaled, a_i = log(depth0) + log(1e-5), a_ii = pmin(scaled, log(3)))
}

# Table 1: the zero count alone.
one <- do.call(rbind, lapply(c(7, 10, 14, 50), function(y1) do.call(rbind, lapply(c("default", "a_i", "a_ii"), function(form) {
  m <- log_centre(form, y1)
  data.frame(y1 = y1, form = form, centre_cells = exp(m), mode_cells = exp(mode_zero(m)),
             log_shift_from_default = mode_zero(m) - mode_zero(log_centre("default", y1)))
}))))
write_table(one, "ua_init0_zero_count.tsv")

# Production of the risen major from the parent, relative to the parent:
# log of integral_0^T exp(delta u) du.
log_growth_integral <- function(delta, time) {
  x <- delta * time
  log(time) + ifelse(abs(x) < 1e-6, x / 2, ifelse(x > 0, x + log1p(-exp(-x)), log1p(-exp(x))) - log(abs(x)))
}

# Mutational flux per cell and unit time, 2 P b, for one copy gained by a
# chromosome with `copies` copies (the other chromosomes' stay term, within a
# few per cent of 1 at these rates, is left out).
flux <- function(beta, copies = 2, birth = 1) {
  gain <- sum(vapply(seq(1, copies, by = 2), function(m)
    choose(copies, m) * beta^m * (1 - beta)^(copies - m) * 0.5^m * choose(m, (m - 1) / 2), numeric(1)))
  2 * gain * birth
}
rates <- c(r1 = 5e-5, lit1 = 0.00011, lit2 = 0.00049, lit3 = 0.0022)
parent_cells <- depth0 / 2

# Table 2: mode of the net-rate difference to the parent. `sigma`: standard
# deviation of the landscape prior on it (mean 0). `start` fixes z.
fit_mode <- function(y1, time, sigma, feed, centre = NULL, sd = 3, start = NULL) {
  objective <- function(par) {
    z <- if (is.null(start)) par[[2L]] else start
    delta <- par[[1L]] / time
    expected <- log(depth1 / depth0) + z + par[[1L]]
    if (feed > 0) {
      production <- log(depth1 / depth0) + log(feed * parent_cells) + log_growth_integral(delta, time)
      expected <- max(expected, production) + log1p(exp(-abs(expected - production)))
    }
    value <- exp(expected) - y1 * expected + exp(z) + 0.5 * (delta / sigma)^2
    if (is.null(start)) value <- value + 0.5 * ((z - centre) / sd)^2
    value
  }
  if (is.null(start)) {
    runs <- lapply(list(c(1, -1), c(4, -4), c(0.1, 0.5)), function(p)
      stats::nlminb(p, objective, control = list(rel.tol = 1e-13, iter.max = 1000, eval.max = 5000)))
    best <- runs[[which.min(vapply(runs, `[[`, numeric(1), "objective"))]]
    c(delta = best$par[[1L]] / time, z = best$par[[2L]])
  } else {
    best <- stats::optimize(objective, c(-10, 40), tol = 1e-10)
    c(delta = best$minimum / time, z = start)
  }
}
settings <- expand.grid(y1 = c(10, 50), time = c(5, 14, 30, 60), sigma = c(0.02, 0.05, 0.2),
                        rate = c("none", "r1", "lit1"), true_cells = c(0.04, 0.5, 2), stringsAsFactors = FALSE)
two <- do.call(rbind, lapply(seq_len(nrow(settings)), function(i) {
  s <- settings[i, ]
  feed <- if (s$rate == "none") 0 else flux(rates[[s$rate]])
  run <- function(form) fit_mode(s$y1, s$time, s$sigma, feed, centre = log_centre(form, s$y1))
  default <- run("default"); a_i <- run("a_i"); a_ii <- run("a_ii")
  known <- fit_mode(s$y1, s$time, s$sigma, feed, start = log(s$true_cells))
  row <- data.frame(s, default = default[["delta"]], a_i = a_i[["delta"]], a_ii = a_ii[["delta"]], known = known[["delta"]],
                    start_default = exp(default[["z"]]), start_a_i = exp(a_i[["z"]]), start_a_ii = exp(a_ii[["z"]]))
  if (feed > 0) {
    c_linear <- fit_mode(s$y1, s$time, s$sigma, feed, centre = log(feed * parent_cells * max(30, s$time)), sd = 1)
    row$c_linear <- c_linear[["delta"]]; row$start_c_linear <- exp(c_linear[["z"]])
  } else { row$c_linear <- NA_real_; row$start_c_linear <- NA_real_ }
  row$share_a_i <- (row$a_i - row$default) / (row$known - row$default)
  row$share_a_ii <- (row$a_ii - row$default) / (row$known - row$default)
  row$share_c_linear <- (row$c_linear - row$default) / (row$known - row$default)
  row
}))
write_table(two, "ua_init0_rate_difference.tsv")

# Table 3: centre of the fed start (M4c), in cells, from a parent of 250 cells:
# the balance formula as it stands and the linear form.
feeds <- expand.grid(rate = names(rates), history = c(30, 100, 300, 1000, 3000), delta = c(0, 0.02, 0.05, 0.1),
                     stringsAsFactors = FALSE)
feeds$cells <- vapply(seq_len(nrow(feeds)), function(i)
  flux(rates[[feeds$rate[i]]]) * parent_cells * exp(log_growth_integral(feeds$delta[i], feeds$history[i])), numeric(1))
write_table(feeds, "ua_init0_fed_centre.tsv")

# Table 4: centre of the start of a never-seen neighbour of a risen major
# alone (M4b): fed by it as now, or the R-side prior once the feed is cut.
cut <- expand.grid(rate = names(rates), risen_cells = c(0.04, 0.34, 2), gap = c(0.02, 0.05, 0.1), stringsAsFactors = FALSE)
cut$fed_centre <- vapply(seq_len(nrow(cut)), function(i)
  flux(rates[[cut$rate[i]]]) * cut$risen_cells[i] / cut$gap[i], numeric(1))
cut$cut_centre <- depth0 * 1e-5
cut$ratio_cut_to_fed <- cut$cut_centre / cut$fed_centre
write_table(cut, "ua_init0_cut_feed.tsv")

# Pattern: the pairs of latent variables that the residual of M4c couples, and
# those the counts at the second time point couple already. Two observed majors
# at lattice distance 2 and a risen major between them, on three chromosomes.
majors <- rbind(a = c(2, 2, 2), b = c(3, 3, 2), risen = c(3, 2, 2), risen2 = c(3, 2, 3))
observed <- c(TRUE, TRUE, FALSE, FALSE)
neighbours <- do.call(rbind, lapply(seq_len(nrow(majors)), function(i) do.call(rbind, lapply(1:3, function(k)
  do.call(rbind, lapply(c(-1, 1), function(d) { x <- majors[i, ]; x[k] <- x[k] + d; x }))))))
states <- unique(rbind(unname(majors), unname(neighbours)))
n <- nrow(states)
distance <- as.matrix(stats::dist(states, method = "manhattan"))
into <- lapply(seq_len(n), function(j) which(distance[, j] == 1))
couple <- function(pattern, index) { pattern[index, index] <- TRUE; pattern }
base <- matrix(FALSE, 2 * n, 2 * n)  # z is 1..n, g is n + 1..2n
held_out <- base
for (j in seq_len(n)) base <- couple(base, c(j, n + j, into[[j]], n + into[[j]]))
for (j in setdiff(seq_len(n), 3:4)) held_out <- couple(held_out, c(j, n + j, into[[j]], n + into[[j]]))
added <- matrix(FALSE, 2 * n, 2 * n)
for (j in 3:4) {
  parents <- intersect(into[[j]], which(observed))
  if (length(parents)) added <- couple(added, c(j, parents, n + parents))
}
pattern <- data.frame(states = n, coupled_by_counts = sum(base), coupled_by_m4c = sum(added),
                      new_with_all_counts = sum(added & !base),
                      new_with_risen_counts_held_out = sum(added & !held_out))
write_table(pattern, "ua_init0_pattern.tsv")
cat("done\n")
