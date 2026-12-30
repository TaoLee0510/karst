# Part E, step E5: the observed counts of one population (one array task).
#
#   Rscript expansion/schedules/20_observations.R TRAJECTORY_ID      (cwd ROUND_HOME)
#
# Reads  BENCH_HOME/Results/expansion/design/trajectories.tsv
#        BENCH_HOME/Results/expansion/populations/<simulator>/truth/<id>.rds
#        BENCH_HOME/Results/expansion/schedules/observations.tsv (the (day, depth) pairs)
# Writes BENCH_HOME/Results/expansion/observations/<simulator>/<id>.rds (+ .prov.tsv):
#   counts   one named count vector per "day|depth". Depth 1,000: cells drawn with
#            replacement from the true population on that day (rmultinom on its
#            frequencies, as the review round's sim/30_datasets.R). Smaller depths
#            (fixed-budget arms): a subsample without replacement of that day's
#            1,000-cell draw, so the budget arms see part of the same cells as the
#            fixed-depth arms (nested, paired)
#   status   per (day, depth): "ok", or "extinct" / "no snapshot" with no counts
# Every draw is seeded from its identity, rc_seed_of("expansion_obs|<trajectory>|<day>|<depth>")
# (subsamples: "expansion_obs_sub|..."),
# so a visit shared by several arms has the same counts in all of them (paired arms) and
# the counts do not depend on job grouping or order. Every method fitted on an arm reads
# these same counts. Sealed trajectories are refused until the sealed split is opened
# (EX_SEALED_OPEN=1, set only after Tao's approval; PLAN_E E11).
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L) stop("usage: 20_observations.R TRAJECTORY_ID", call. = FALSE)
id <- args[[1L]]
source(file.path(Sys.getenv("BENCH_HOME"), "Code", "expansion", "lib", "ex_lib.R"))
P <- ex_paths()
if (!exists("rc_seed_of", mode = "function")) stop("rc_seed_of() missing: run through round_rscript", call. = FALSE)
traj_file <- file.path(P$design, "trajectories.tsv")
obs_file <- file.path(P$ex, "schedules", "observations.tsv")
traj <- utils::read.delim(traj_file, stringsAsFactors = FALSE, colClasses = c(beta_chr = "character"))
t <- traj[traj$trajectory_id == id, ]
if (nrow(t) != 1L) stop("Unknown trajectory ", id, call. = FALSE)
if (t$split == "sealed" && Sys.getenv("EX_SEALED_OPEN") != "1")
  stop("sealed trajectory: the sealed split is not open", call. = FALSE)
truth_file <- file.path(P$populations, t$simulator, "truth", paste0(id, ".rds"))
out <- file.path(P$ex, "observations", t$simulator, paste0(id, ".rds"))
if (file.exists(out) && file.exists(paste0(out, ".prov.tsv"))) { cat("exists:", out, "\n"); quit(status = 0L) }
truth <- readRDS(truth_file)
stopifnot(identical(truth$trajectory_id, id))
obs <- utils::read.delim(obs_file)
FULL <- 1000L
stopifnot(all(obs$depth <= FULL), all(obs$day[obs$depth < FULL] %in% obs$day[obs$depth == FULL]))
obs <- obs[order(obs$depth != FULL, obs$day, -obs$depth), ]   # the 1,000-cell draws first
key_of <- function(day, depth) sprintf("%s|%d", format(day, scientific = FALSE, trim = TRUE), depth)
counts <- list(); status <- character(nrow(obs))
for (i in seq_len(nrow(obs))) {
  day <- obs$day[i]; depth <- obs$depth[i]
  k <- key_of(day, depth)
  if (depth < FULL) {
    parent <- counts[[key_of(day, FULL)]]
    if (is.null(parent)) { status[i] <- status[obs$day == day & obs$depth == FULL][1L]; next }
    set.seed(rc_seed_of(paste("expansion_obs_sub", id, k, sep = "|")))
    cells <- sample(rep(names(parent), parent), depth)
    x <- table(cells)
    counts[[k]] <- stats::setNames(as.numeric(x), names(x))[order(names(x))]
    status[i] <- "ok"
    next
  }
  pop <- truth$snapshots[[as.character(day)]]
  if (is.null(pop)) { status[i] <- if (day %in% truth$missing_days) "extinct" else "no snapshot"; next }
  if (!length(pop) || sum(pop) <= 0) { status[i] <- "extinct"; next }
  set.seed(rc_seed_of(paste("expansion_obs", id, k, sep = "|")))
  x <- stats::rmultinom(1L, depth, pop / sum(pop))[, 1L]
  names(x) <- names(pop)
  x <- x[x > 0]
  counts[[k]] <- x[order(names(x))]
  status[i] <- "ok"
}
res <- list(trajectory_id = id, simulator = t$simulator, landscape_id = t$landscape_id, condition_id = t$condition_id,
            split = t$split, counts = counts,
            status = data.frame(day = obs$day, depth = obs$depth, status = status, stringsAsFactors = FALSE),
            truth_md5 = unname(tools::md5sum(truth_file)))
dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
ex_prov(out, c(traj_file, obs_file, truth_file))
tmp <- paste0(out, ".tmp", Sys.getpid())
saveRDS(res, tmp)
if (!file.rename(tmp, out)) stop("could not write ", out, call. = FALSE)
cat(sprintf("%s: %d of %d visits drawn%s\n", id, sum(status == "ok"), length(status),
            if (t$split == "sealed") " (sealed)" else ""))
