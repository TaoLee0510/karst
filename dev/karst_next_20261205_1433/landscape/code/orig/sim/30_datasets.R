# The datasets of one trajectory (one array task, after sim/20_trajectory.R):
#
#   Rscript sim/30_datasets.R TRAJECTORY_ID [PILOT_OUTPUT_ROOT [TRAJECTORY_ROOT]]
#
# For every row of data/sim/design/datasets.tsv with this trajectory, writes
# data/sim/<simulator>/datasets/<set>/<dataset_id>.rds:
#   counts        karyotype x time point cell counts, columns named by days
#                 since the first time point (what every method receives)
#   days          the time points' days since the founder
#   truth         the populations at the time points and at the forecast days
#                 (named cell counts), and the landscape id
#   dynamics      what the window samples: turnover (total-variation distance
#                 per 30 days), change of mean fitness per day, dominant share,
#                 clones (sim/README.md, "Measured dynamics")
# and appends one row per dataset to data/sim/<simulator>/datasets/index/<trajectory_id>.tsv.
#
# Designs (designs.tsv):
#   P-  the paper's: the last 2, 4 or 8 passage records before day 120 (all,
#       or first and last); forecast targets = every later passage record up
#       to day 300
#   O-  the own benchmark's from day 1,440; the bottleneck design regrows 200
#       survivors of the day-1,440 population for 360 days with the same
#       simulator (forecast days then count from that regrowth)
#   D-, C-  days as listed
# Cells are drawn multinomially from each time point's population with the
# dataset's seed (datasets.tsv), as both original benchmarks do.
args <- commandArgs(trailingOnly = TRUE)
id <- args[[1L]]
home <- Sys.getenv("ROUND_HOME")
source(file.path(home, "sim", "sim_api.R"))
rv_load_simulators()
# The common view's scored karyotypes come from the own benchmark's frozen
# scoring code (rc freeze): observed karyotypes, up to 2,000 one-step and
# 2,000 two-step neighbours with copy numbers 1-8, drawn with the dataset's
# seed. With more than two time points the second count column is the sum of
# the later ones (the reference weights use all cells).
stt <- new.env()
own_code <- file.path(Sys.getenv("RC_HOME", file.path(home, "..", "rc_1.1.4")), "Code", "own", "benchmark", "sparse_two_timepoint")
sys.source(file.path(own_code, "landscape.R"), envir = stt)
sys.source(file.path(own_code, "score.R"), envir = stt)
design_dir <- file.path(home, "data", "sim", "design")
low_rate <- grepl("__r[56]$", id)
tables <- if (low_rate) file.path(design_dir, "low_rate") else design_dir
ds <- utils::read.delim(file.path(tables, "datasets.tsv"), stringsAsFactors = FALSE)
designs <- utils::read.delim(file.path(tables, "designs.tsv"), stringsAsFactors = FALSE)
traj <- utils::read.delim(file.path(tables, "trajectories.tsv"), stringsAsFactors = FALSE)
mine <- ds[ds$trajectory_id == id, ]
t <- traj[traj$trajectory_id == id, ]
stopifnot(nrow(t) == 1L, nrow(mine) > 0L)
root <- if (length(args) >= 2L) args[[2L]] else file.path(home, "data", "sim")
truth_root <- if (length(args) >= 3L) args[[3L]] else file.path(home, "data", "sim")
truth <- readRDS(file.path(truth_root, t$simulator, "truth", paste0(id, ".rds")))
style <- rv_grf_style(t$simulator)
num <- function(s) if (is.na(s) || !nzchar(s)) numeric(0) else as.numeric(strsplit(as.character(s), ";")[[1]])

frequencies <- function(pop) pop / sum(pop)
tv <- function(a, b) {
  k <- union(names(a), names(b))
  pa <- stats::setNames(numeric(length(k)), k); pa[names(a)] <- a / sum(a)
  pb <- stats::setNames(numeric(length(k)), k); pb[names(b)] <- b / sum(b)
  0.5 * sum(abs(pa - pb))
}
mean_fitness <- function(pop) sum(frequencies(pop) * rv_fitness(truth$landscape, names(pop), style))
sample_counts <- function(pops, cells, seed, rel_days) {
  set.seed(seed)
  labels <- unique(unlist(lapply(pops, names)))
  m <- vapply(seq_along(pops), function(j) {
    out <- stats::setNames(numeric(length(labels)), labels)
    out[names(pops[[j]])] <- stats::rmultinom(1L, cells[j], pops[[j]] / sum(pops[[j]]))[, 1L]
    out
  }, numeric(length(labels)))
  m <- matrix(m, nrow = length(labels), dimnames = list(labels, as.character(rel_days)))
  m <- m[rowSums(m) > 0, , drop = FALSE]
  m[order(rowSums(m), decreasing = TRUE), , drop = FALSE]
}

index_rows <- list()
for (i in seq_len(nrow(mine))) {
  d <- mine[i, ]
  g <- designs[designs$set == d$set & designs$design == d$design, ]
  out <- file.path(root, t$simulator, "datasets", d$set, paste0(d$dataset_id, ".rds"))
  dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
  cells <- num(g$cells)
  regrowth <- NULL
  if (startsWith(g$source, "passage")) {
    pdays <- as.numeric(names(truth$passage_snapshots))
    window <- utils::tail(pdays[pdays < 120], g$paper_window)
    if (low_rate && length(window) < g$paper_window) {
      index_rows[[i]] <- data.frame(dataset_id = d$dataset_id, status = "insufficient_passages", file = NA)
      next
    }
    days <- if (isTRUE(g$paper_ends)) window[c(1L, length(window))] else window
    pops <- truth$passage_snapshots[as.character(days)]
    fdays <- pdays[pdays > max(days) & pdays <= 300]
    fpops <- truth$passage_snapshots[as.character(fdays)]
    cells <- rep(cells[1L], length(days))
    if (g$source == "passage_salehi") {
      pool <- utils::read.delim(file.path(Sys.getenv("RC_FROZEN"), "part4_rate_choice", "fig2d_truth", "salehi_cells.tsv"))$cells
      set.seed(d$dataset_seed + 1L)
      cells <- pmin(cells, sample(pool, length(days), replace = TRUE))
    }
  } else {
    days <- num(g$days)
    fdays <- num(g$forecast_days)
    if (g$bottleneck > 0) {
      start <- truth$snapshots[[as.character(days[1L])]]
      set.seed(d$dataset_seed + 7L)
      survivors <- stats::rmultinom(1L, g$bottleneck, start / sum(start))[, 1L]
      names(survivors) <- names(start)
      survivors <- survivors[survivors > 0]
      interval <- days[2L] - days[1L]
      rel_f <- fdays - days[1L]
      regrowth <- rv_sim_run(t$simulator, truth$landscape, survivors, beta = t$beta, seed = d$dataset_seed + 11L,
                             record_days = c(interval, rel_f), end_day = max(c(interval, rel_f)),
                             beta_chr = truth$beta_chr)
      pops <- list(start, regrowth$snapshots[[as.character(interval)]])
      fpops <- regrowth$snapshots[as.character(rel_f)]
    } else {
      pops <- truth$snapshots[as.character(days)]
      fpops <- truth$snapshots[as.character(fdays)]
    }
  }
  names(pops) <- as.character(days)
  names(fpops) <- as.character(fdays)
  ok <- length(pops) == length(days) && all(vapply(pops, function(p) length(p) > 0 && sum(p) > 0, logical(1)))
  if (!ok) {
    index_rows[[i]] <- data.frame(dataset_id = d$dataset_id, status = "no_population", file = NA)
    next
  }
  rel <- round(days - days[1L], 6)
  counts <- sample_counts(pops, cells, d$dataset_seed, rel)
  span <- max(days) - min(days)
  mf <- vapply(pops, mean_fitness, numeric(1))
  grid <- truth$timeline[truth$timeline$day > min(days) & truth$timeline$day <= max(days) &
                           truth$timeline$day %% 30 == 0, ]
  dynamics <- data.frame(
    span_days = span, tv_first_last = tv(pops[[1L]], pops[[length(pops)]]),
    turnover_per_30d = if (span > 0) tv(pops[[1L]], pops[[length(pops)]]) / (span / 30) else NA,
    turnover_30d_grid = if (nrow(grid)) mean(grid$turnover_30d, na.rm = TRUE) else NA,
    mean_fitness_first = mf[[1L]], mean_fitness_change_per_day = if (span > 0) (mf[[length(mf)]] - mf[[1L]]) / span else NA,
    dominant_first = max(frequencies(pops[[1L]])), dominant_last = max(frequencies(pops[[length(pops)]])),
    clones_first = length(pops[[1L]]), clones_last = length(pops[[length(pops)]]))
  two <- cbind(counts[, 1L], rowSums(counts[, -1L, drop = FALSE]))
  rownames(two) <- rownames(counts)
  nodes <- stt$stt_scoring_nodes(two, min_cn = 1L, max_cn = 8L, d1_cap = 2000L, d2_cap = 2000L, seed = d$dataset_seed)
  dataset <- list(dataset_id = d$dataset_id, pair_id = d$pair_id, simulator = t$simulator, set = d$set,
                  design = d$design, landscape_id = t$landscape_id, rate_condition = t$rate_condition,
                  beta = t$beta, beta_chr = truth$beta_chr, split = d$split, seed = d$dataset_seed,
                  days = days, cells = cells, counts = counts, bottleneck = g$bottleneck,
                  truth = list(populations = pops, forecast_populations = fpops, forecast_days = fdays,
                               trajectory_id = id, regrowth_passages = if (is.null(regrowth)) NULL else regrowth$passages),
                  dynamics = dynamics, nodes = nodes)
  tmp <- paste0(out, ".tmp", Sys.getpid())
  saveRDS(dataset, tmp)
  file.rename(tmp, out)
  index_rows[[i]] <- cbind(data.frame(dataset_id = d$dataset_id, status = "ok",
                                      file = sub(paste0(home, "/"), "", out, fixed = TRUE),
                                      n_timepoints = length(days), days = paste(days, collapse = ";"),
                                      cells = paste(cells, collapse = ";"), karyotypes_observed = nrow(counts),
                                      forecast_targets = length(fpops)), dynamics)
}
idx <- do.call(rbind, lapply(index_rows, function(x) { x[setdiff(names(index_rows[[which.max(lengths(index_rows))]]), names(x))] <- NA; x }))
idx_dir <- file.path(root, t$simulator, "datasets", "index")
dir.create(idx_dir, recursive = TRUE, showWarnings = FALSE)
utils::write.table(idx, file.path(idx_dir, paste0(id, ".tsv")), sep = "\t", quote = FALSE, row.names = FALSE)
cat(sprintf("%s: %d datasets (%d ok)\n", id, nrow(idx), sum(idx$status == "ok")))
