# One simulated trajectory of round review_2026_12 (one array task):
#
#   Rscript sim/20_trajectory.R TRAJECTORY_ID [PILOT_OUTPUT_ROOT]
#
# Reads data/sim/design/{trajectories.tsv, record_days.txt, landscapes/<id>.rds},
# runs the trajectory's simulator from 5e4 diploid founders to day 2,520 and
# writes data/sim/<simulator>/truth/<trajectory_id>.rds:
#   snapshots          population (named cell counts) at every record day
#                      (every 30 days and every day a design or forecast needs)
#   passage_snapshots  population just before each thinning, up to day 300
#   passages           every thinning: step, day, totals before and after
#   timeline           per record day: cells, clones, dominant share, mean
#                      fitness (cell-weighted, the simulator's own fitness),
#                      Shannon diversity, turnover (total-variation distance to
#                      the record 30 days earlier)
#   landscape, settings, seconds, peak memory
# Skips a trajectory whose file exists.
args <- commandArgs(trailingOnly = TRUE)
id <- args[[1L]]
home <- Sys.getenv("ROUND_HOME")
source(file.path(home, "sim", "sim_api.R"))
design <- file.path(home, "data", "sim", "design")
tables <- if (grepl("__r[56]$", id)) file.path(design, "low_rate") else design
traj <- utils::read.delim(file.path(tables, "trajectories.tsv"), stringsAsFactors = FALSE,
                         colClasses = c(beta_chr = "character"))
t <- traj[traj$trajectory_id == id, ]
if (nrow(t) != 1L) stop("Unknown trajectory ", id, call. = FALSE)
root <- if (length(args) >= 2L) args[[2L]] else file.path(home, "data", "sim")
out <- file.path(root, t$simulator, "truth", paste0(id, ".rds"))
if (file.exists(out)) { cat("exists:", out, "\n"); quit(status = 0L) }
dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
landscape <- readRDS(file.path(design, "landscapes", paste0(t$landscape_id, ".rds")))
days <- as.numeric(readLines(file.path(design, "record_days.txt")))
days <- days[days <= t$end_day]
beta_chr <- if (!is.na(t$beta_chr) && nzchar(t$beta_chr)) as.numeric(strsplit(t$beta_chr, ";")[[1]]) else NULL
founder <- stats::setNames(5e4, paste(rep(2L, 22), collapse = "."))

started <- proc.time()[["elapsed"]]
run <- rv_sim_run(t$simulator, landscape, founder, beta = t$beta, seed = t$abm_seed, record_days = days,
                  passages_until = t$passages_until, end_day = t$end_day, beta_chr = beta_chr)
seconds <- proc.time()[["elapsed"]] - started

style <- rv_grf_style(t$simulator)
summarise <- function(pop) {
  if (!length(pop)) return(data.frame(cells = 0, clones = 0, dominant = NA, mean_fitness = NA, shannon = NA))
  p <- pop / sum(pop)
  f <- rv_fitness(landscape, names(pop), style)
  data.frame(cells = sum(pop), clones = length(pop), dominant = max(p), mean_fitness = sum(p * f),
             shannon = -sum(p * log(p)))
}
tv <- function(a, b) {
  if (is.null(a) || is.null(b)) return(NA_real_)
  k <- union(names(a), names(b))
  pa <- stats::setNames(numeric(length(k)), k); pa[names(a)] <- a / sum(a)
  pb <- stats::setNames(numeric(length(k)), k); pb[names(b)] <- b / sum(b)
  0.5 * sum(abs(pa - pb))
}
snaps <- run$snapshots
timeline <- do.call(rbind, lapply(names(snaps), function(d) {
  s <- summarise(snaps[[d]])
  before <- snaps[[as.character(as.numeric(d) - 30)]]
  cbind(data.frame(day = as.numeric(d)), s, turnover_30d = tv(before, snaps[[d]]))
}))
res <- list(trajectory_id = id, simulator = t$simulator, landscape_id = t$landscape_id, set = t$set,
            rate_condition = t$rate_condition, beta = t$beta, beta_chr = beta_chr, abm_seed = t$abm_seed,
            landscape = landscape, snapshots = snaps, passage_snapshots = run$passage_snapshots,
            passages = run$passages, missing_days = run$missing_days, timeline = timeline,
            settings = run$settings, seconds = seconds,
            peak_memory_mb = tryCatch(as.numeric(sub("[^0-9]*([0-9]+).*", "\\1",
              grep("VmHWM", readLines("/proc/self/status"), value = TRUE))) / 1024, error = function(e) NA))
tmp <- paste0(out, ".tmp", Sys.getpid())
saveRDS(res, tmp)
if (!file.rename(tmp, out)) stop("could not write ", out, call. = FALSE)
# benchmark_rc: no outcome in the log of a sealed trajectory (U2 L501-L515)
lands <- utils::read.delim(file.path(design, "landscapes.tsv"), stringsAsFactors = FALSE)
if (identical(lands$split[match(t$landscape_id, lands$landscape_id)], "sealed")) {
  cat(sprintf("%s: written (sealed; no outcome logged)\n", id))
} else {
  cat(sprintf("%s: %.0f s, %d snapshots, %d passages, extinct days %d, last clones %d\n", id, seconds,
              length(snaps), nrow(run$passages), length(run$missing_days),
              if (length(snaps)) length(snaps[[length(snaps)]]) else 0L))
}
