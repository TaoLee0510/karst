# Part E, step E4: post-run replay of the expansion populations (stage-2
# audit; PLAN.md, at least 2% of the tasks replayed).
#
#   Rscript expansion/populations/40_replay.R tasks     pick the trajectories
#   Rscript expansion/populations/40_replay.R compare   replicas against production
#                                                       (cwd ROUND_HOME)
#
# tasks: from the exploration trajectories, per family x generator stratum
#   max(1, ceiling(2% of the stratum)) trajectories, drawn with the seed
#   rc_seed_of("expansion_population_replay_pick") (fixed, so the pick is
#   reproducible), written to BENCH_HOME/Results/expansion/populations/replay/
#   tasks.tsv (one column, trajectory_id) for 20_population.R --replay.
#   Refuses when the replay folder already holds replicas or results.
# compare: each replica (replay/<simulator>/<id>.rds) must equal production
#   (<simulator>/truth/<id>.rds) exactly on every snapshot, the passage table,
#   every passage snapshot, the missing days, the snapshot digests and the
#   record days; the replica must be made by the rvsim build in use. The
#   timeline (derived numbers) must agree within abs 1e-10 or rel 1e-8.
#   Writes replay/compare.tsv and replay/verdict.txt ("PASS" or "FAIL" with
#   the failing rows). A missing replica or production file is a failure.
args <- commandArgs(trailingOnly = TRUE)
mode <- if (length(args)) args[[1L]] else stop("usage: 40_replay.R tasks|compare", call. = FALSE)
source(file.path(Sys.getenv("BENCH_HOME"), "Code", "expansion", "lib", "ex_lib.R"))
P <- ex_paths()
root <- file.path(P$populations, "replay")
dir.create(root, recursive = TRUE, showWarnings = FALSE)
traj <- utils::read.delim(file.path(P$design, "trajectories.tsv"), stringsAsFactors = FALSE, colClasses = "character")
cond <- utils::read.delim(file.path(P$design, "conditions.tsv"), stringsAsFactors = FALSE, colClasses = "character")
traj <- traj[traj$split == "explore", ]
traj$family <- cond$family[match(traj$condition_id, cond$condition_id)]
if (anyNA(traj$family)) stop("trajectories without a family", call. = FALSE)

if (mode == "tasks") {
  old <- c(list.files(root, pattern = "[.]rds$", recursive = TRUE), list.files(root, pattern = "^(verdict|compare|tasks)"))
  if (length(old)) stop("the replay folder is not fresh (", length(old), " files): ", root, call. = FALSE)
  set.seed(rc_seed_of("expansion_population_replay_pick"))
  strata <- split(traj$trajectory_id, list(traj$family, traj$simulator), drop = TRUE)
  pick <- unlist(lapply(names(strata), function(k) {
    ids <- sort(strata[[k]])
    ids[sort(sample.int(length(ids), max(1L, ceiling(0.02 * length(ids)))))]
  }), use.names = FALSE)
  stopifnot(length(pick) >= ceiling(0.02 * nrow(traj)), !anyDuplicated(pick))
  ex_write_tsv(data.frame(trajectory_id = sort(pick)), file.path(root, "tasks.tsv"))
  tab <- table(traj$family[match(pick, traj$trajectory_id)], traj$simulator[match(pick, traj$trajectory_id)])
  print(tab)
  cat(sprintf("replay tasks: %d of %d exploration trajectories (%.1f%%)\n", length(pick), nrow(traj),
              100 * length(pick) / nrow(traj)))
} else if (mode == "compare") {
  ids <- utils::read.delim(file.path(root, "tasks.tsv"), stringsAsFactors = FALSE)$trajectory_id
  current_rvsim <- ex_rvsim_sources()
  same_counts <- function(a, b) {
    if (is.null(a) || is.null(b)) return(is.null(a) && is.null(b))
    a <- a[order(names(a))]; b <- b[order(names(b))]
    identical(names(a), names(b)) && identical(as.numeric(a), as.numeric(b))
  }
  close <- function(a, b) {
    if (!identical(dim(a), dim(b)) || !identical(names(a), names(b))) return(FALSE)
    for (v in names(a)) {
      x <- a[[v]]; y <- b[[v]]
      if (!identical(is.na(x), is.na(y))) return(FALSE)
      ok <- !is.na(x)
      d <- abs(x[ok] - y[ok])
      if (any(d > 1e-10 & d > 1e-8 * pmax(abs(x[ok]), abs(y[ok])))) return(FALSE)
    }
    TRUE
  }
  rows <- list()
  add <- function(id, item, ok, note = "") rows[[length(rows) + 1L]] <<-
    data.frame(trajectory_id = id, item = item, equal = ok, note = note, stringsAsFactors = FALSE)
  for (id in ids) {
    sim <- sub("__.*", "", id)
    f_prod <- file.path(P$populations, sim, "truth", paste0(id, ".rds"))
    f_rep <- file.path(root, sim, paste0(id, ".rds"))
    if (!file.exists(f_prod) || !file.exists(f_rep)) {
      add(id, "files", FALSE, paste(c(if (!file.exists(f_prod)) "production missing", if (!file.exists(f_rep)) "replica missing"),
                                     collapse = "; "))
      next
    }
    pr <- readRDS(f_prod); rp <- readRDS(f_rep)
    add(id, "rvsim_build", identical(rp$rvsim_sources[names(current_rvsim)], current_rvsim))
    add(id, "record_days", identical(as.numeric(pr$record_days), as.numeric(rp$record_days)))
    days <- union(names(pr$snapshots), names(rp$snapshots))
    bad <- days[!vapply(days, function(d) same_counts(pr$snapshots[[d]], rp$snapshots[[d]]), logical(1))]
    add(id, "snapshots", !length(bad), if (length(bad)) paste("differ on days", paste(bad, collapse = ";")) else
      sprintf("%d days", length(days)))
    add(id, "digests", identical(pr$digests, rp$digests))
    cols <- c("step", "day", "total_before", "total_after")
    add(id, "passages", identical(as.data.frame(pr$passages)[, cols], as.data.frame(rp$passages)[, cols]),
        sprintf("%d passages", nrow(pr$passages)))
    pd <- union(names(pr$passage_snapshots), names(rp$passage_snapshots))
    pbad <- pd[!vapply(pd, function(d) same_counts(pr$passage_snapshots[[d]], rp$passage_snapshots[[d]]), logical(1))]
    add(id, "passage_snapshots", !length(pbad), if (length(pbad)) paste("differ on", paste(pbad, collapse = ";")) else "")
    add(id, "missing_days", identical(sort(as.numeric(pr$missing_days)), sort(as.numeric(rp$missing_days))))
    add(id, "timeline", close(as.data.frame(pr$timeline), as.data.frame(rp$timeline)))
  }
  res <- do.call(rbind, rows)
  ex_write_tsv(res, file.path(root, "compare.tsv"))
  verdict <- if (all(res$equal) && all(ids %in% res$trajectory_id)) "PASS" else "FAIL"
  writeLines(c(verdict, utils::capture.output(print(res[!res$equal, ], row.names = FALSE))), file.path(root, "verdict.txt"))
  cat(verdict, ":", sum(res$equal), "of", nrow(res), "items equal over", length(ids), "trajectories\n")
  if (verdict != "PASS") quit(status = 1L)
} else stop("unknown mode ", mode, call. = FALSE)
