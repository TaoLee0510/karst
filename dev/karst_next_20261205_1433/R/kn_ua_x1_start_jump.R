# kn_ua_x1_start_jump.R -- line UA, exploratory reading X1, asked by main on 2026-12-26 AFTER the results of stage 2A-1 were seen. Not in the spec; it decides nothing.
# Question: the forecast of KARST's stored map starts without the starting cells whose karyotypes are not on the map. How much of its predicted distance (the input of Fig. 2d) is there at day 0
# already, and what is the selection signal when the distance is taken from the forecast's own start?
#   jump(data set)    = W1(P0, x0)         P0 = all starting cells, x0 = the start of the forecast on the stored map (K0 and K0m have the same)
#   own(data set, day) = W1(x0, q_day)     q = forecast of K0m, 5 runs
#   pred0 (stored)     = W1(P0, q_day)     d_base (stored) = W1(P0, true draw)
# For the forms F1a, F1b, F1c the start is P0 itself, so their stored pred0 is their own distance.
#   Rscript R/kn_ua_x1_start_jump.R part I OF       distances of every OF-th data set, seconds to minutes each
#   Rscript R/kn_ua_x1_start_jump.R read            rank correlations per set and day, differences with intervals (base landscapes resampled, 10,000 times)
a <- commandArgs(trailingOnly = TRUE)
source("R/kn_measures.R"); source("R/kn_forecast_measures.R")
R <- "results_hpc/ua/ua_s2a_20261225"; out <- file.path(R, "x1_start_jump")
dir.create(out, showWarnings = FALSE)
files <- sort(list.files(file.path(R, "units_u1"), "__ua_s2a_units[.]rds$", recursive = TRUE, full.names = TRUE), method = "radix")
stopifnot(length(files) == 338L)
w1 <- function(p, q) {
  p <- p[p > 0] / sum(p); q <- q[q > 0] / sum(q)
  ks <- sort(unique(c(names(p), names(q))))
  fm_w1(fm_cn(ks), fm_on(p, ks), fm_on(q, ks))
}
if (a[1] == "part") {
  i <- as.integer(a[2]); of <- as.integer(a[3])
  f <- file.path(out, sprintf("part_%d_of_%d.tsv", i, of)); if (file.exists(f)) stop("refused: ", f, " exists")
  res <- do.call(rbind, lapply(files[seq(i, length(files), by = of)], function(u) {
    x <- readRDS(u); id <- x$dataset_id
    b <- readRDS(file.path(R, "maps", x$rate_id, paste0(id, "__ua__bundle.rds")))
    y <- readRDS(file.path(R, "forecasts/K0m", x$rate_id, paste0(id, "__fc__ua__K0m__abm5.rds")))
    stopifnot(identical(b$dataset_id, id), identical(y$dataset_id, id), identical(y$run_status, "ok"))
    set.seed(20261226L)   # the rounding step of transport::wasserstein draws at random
    jump <- w1(b$parent, y$x0)
    m <- x$members[x$members$engine == "abm5" & x$members$arm == "K0m", ]
    data.frame(dataset_id = id, set = x$pilot_set, base = as.character(x$base_seed), rate_id = x$rate_id, design_id = x$design_id, horizon = m$horizon, jump = jump,
               own = vapply(as.character(m$horizon), function(h) w1(y$x0, y$q[[h]]), 0), pred0_again = vapply(as.character(m$horizon), function(h) w1(b$parent, y$q[[h]]), 0),
               pred0 = m$pred0, start_share = m$start_share, row.names = NULL, stringsAsFactors = FALSE)
  }))
  write.table(res, f, sep = "\t", quote = FALSE, row.names = FALSE)
  cat("data sets", length(unique(res$dataset_id)), "largest difference of pred0 made again:", max(abs(res$pred0 - res$pred0_again)), "\n")
} else if (a[1] == "read") {
  p <- list.files(out, "^part_", full.names = TRUE)
  D <- do.call(rbind, lapply(p, read.delim, stringsAsFactors = FALSE)); stopifnot(length(unique(D$dataset_id)) == 338L, !anyDuplicated(D[c("dataset_id", "horizon")]))
  bad <- read.delim("results/qualification/truth_invalid_cells.tsv", stringsAsFactors = FALSE)
  M <- do.call(rbind, lapply(files, function(u) {
    x <- readRDS(u); m <- x$members[x$members$engine == "abm5", ]
    ok <- m$scored & m$status == "ok" & is.finite(m$log_score) & !(m$fm_ok %in% FALSE)
    if (!is.null(x$truth_valid)) ok <- ok & x$truth_valid[as.character(m$horizon)]
    data.frame(dataset_id = x$dataset_id, horizon = m$horizon, arm = m$arm, ok = ok, d_base = m$d_base, pred0 = m$pred0, no_flag = is.null(x$truth_valid), stringsAsFactors = FALSE)
  }))
  cat("columns of the invalid cells:", names(bad), "\n")
  key <- function(z) paste(z$dataset_id, z$horizon)
  pick <- function(arm, col) M[M$arm == arm, col][match(key(D), key(M[M$arm == arm, ]))]
  D$d_base <- pick("K0m", "d_base")
  D$use <- pick("K0", "ok") & pick("N", "ok") & pick("T", "ok") & pick("K0m", "ok")
  if (all(c("dataset_id", "horizon") %in% names(bad))) D$use <- D$use & !(key(D) %in% key(bad))
  for (arm in c("K0", "N", "T", "F1a-m", "F1b-m", "F1c-m")) D[[arm]] <- pick(arm, "pred0")
  D <- D[D$use, ]
  S <- do.call(rbind, lapply(split(D, D$set), function(d) do.call(rbind, lapply(split(d, d$horizon), function(z)
    data.frame(set = z$set[1], horizon = z$horizon[1], n = nrow(z), jump_alone = fm_spearman(z$d_base, z$jump), K0 = fm_spearman(z$d_base, z$K0), K0m = fm_spearman(z$d_base, z$pred0),
               K0m_own_start = fm_spearman(z$d_base, z$own), F1a_m = fm_spearman(z$d_base, z[["F1a-m"]]), F1b_m = fm_spearman(z$d_base, z[["F1b-m"]]), F1c_m = fm_spearman(z$d_base, z[["F1c-m"]]),
               N = fm_spearman(z$d_base, z$N), T = fm_spearman(z$d_base, z$T), median_jump = median(z$jump), median_own = median(z$own), median_d_base = median(z$d_base))))))
  write.table(S, file.path(out, "x1_by_day.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  D$pred0_K0m <- D$pred0
  pairs <- list(c("jump", "K0"), c("own", "K0"), c("own", "N"), c("F1a-m", "own"), c("F1b-m", "own"), c("F1c-m", "own"), c("F1b-m", "jump"), c("pred0_K0m", "K0"), c("F1b-m", "K0"))
  B <- do.call(rbind, lapply(split(D, D$set), function(d) do.call(rbind, lapply(pairs, function(p) {
    u <- data.frame(unit_id = key(d), base_id = d$base, horizon = d$horizon, base = d$d_base, pred0_a = d[[p[1]]], pred0_b = d[[p[2]]], stringsAsFactors = FALSE)
    cbind(set = d$set[1], a = p[1], b = p[2], fm_stat_rho(u, paste("UA|2A|X1", d$set[1], p[1], p[2], sep = "|"))[, c("n_units", "n_base", "estimate", "ci_low", "ci_high", "status")])
  }))))
  write.table(B, file.path(out, "x1_diff.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  options(width = 220); print(S, digits = 3, row.names = FALSE); print(B, digits = 3, row.names = FALSE)
} else stop("part or read")
