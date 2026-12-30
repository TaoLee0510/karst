# Part E, step E4: the random-stream gate (PLAN_E.md, E4).
#
#   Rscript expansion/populations/30_stream_gate.R tasks     write the gate's task table
#   Rscript expansion/populations/30_stream_gate.R compare   compare replicas with the stored truth
#                                                            (cwd ROUND_HOME)
#
# tasks: a stratified set of the review round's U0 trajectories (rate r1):
#   for each generator and wavelength, landscapes L001, L013 and L025 (first,
#   middle, last of the 25), i.e. 2 x 4 x 3 = 24 trajectories, written to
#   BENCH_HOME/Results/expansion/populations/gate/tasks.tsv (one column,
#   trajectory_id) for 20_population.R --gate. Refuses when the gate folder
#   already holds replicas or a verdict: every gate run starts from a fresh
#   root (move an earlier gate aside first, recorded in DECISIONS.md).
# compare: each replica (gate/<simulator>/<id>.rds) was simulated with the
#   stored trajectory's settings plus every expansion record day. It must
#   equal the stored truth (data/sim/<simulator>/truth/<id>.rds) on:
#     every snapshot day of the stored truth (counts by karyotype, exactly);
#     the passage table (step, day, totals before and after);
#     every passage snapshot.
#     the days the stored truth lacks (missing_days, extinction) among its own
#     record days.
#   Also required: exactly 24 trajectories; all replicas made by one code
#   version (prov$code_hash) and by the rvsim build now in use (md5 of its
#   sources). Trajectories without passages or with extinction are reported
#   (column note), since they test little.
#   Writes gate/compare.tsv (one row per trajectory and item) and
#   gate/verdict.txt ("PASS" or "FAIL" with the failing rows). A missing
#   replica or truth is a failure. A FAIL stops part E (stop-and-ask).
args <- commandArgs(trailingOnly = TRUE)
mode <- if (length(args)) args[[1L]] else stop("usage: 30_stream_gate.R tasks|compare", call. = FALSE)
source(file.path(Sys.getenv("BENCH_HOME"), "Code", "expansion", "lib", "ex_lib.R"))
P <- ex_paths()
home <- P$home
gate <- file.path(P$populations, "gate")
dir.create(gate, recursive = TRUE, showWarnings = FALSE)
traj <- utils::read.delim(file.path(home, "data", "sim", "design", "trajectories.tsv"), stringsAsFactors = FALSE,
                          colClasses = c(beta_chr = "character"))
land <- utils::read.delim(file.path(home, "data", "sim", "design", "landscapes.tsv"), stringsAsFactors = FALSE,
                          colClasses = c(level = "character"))
write_atomic <- ex_write_tsv

if (mode == "tasks") {
  old <- c(list.files(gate, pattern = "[.]rds$", recursive = TRUE), list.files(gate, pattern = "^(verdict|compare)"))
  if (length(old)) stop("the gate folder is not fresh (", length(old), " replica or result files): ", gate, call. = FALSE)
  u0 <- land[land$set == "U0", ]
  pick <- u0$landscape_id[sub(".*__L", "", u0$landscape_id) %in% c("001", "013", "025")]
  stopifnot(length(pick) == 12L)
  ids <- traj$trajectory_id[traj$landscape_id %in% pick & traj$rate_condition == "r1" & traj$set == "U0"]
  stopifnot(length(ids) == 24L)
  write_atomic(data.frame(trajectory_id = sort(ids)), file.path(gate, "tasks.tsv"))
  cat("gate tasks:", length(ids), "\n")
} else if (mode == "compare") {
  ids <- utils::read.delim(file.path(gate, "tasks.tsv"), stringsAsFactors = FALSE)$trajectory_id
  if (length(ids) != 24L || anyDuplicated(ids)) stop("the gate needs 24 distinct trajectories, tasks.tsv has ", length(ids), call. = FALSE)
  current_rvsim <- ex_rvsim_sources()
  hashes <- character(0)
  same_counts <- function(a, b) {
    if (is.null(a) || is.null(b)) return(FALSE)
    a <- a[order(names(a))]; b <- b[order(names(b))]
    identical(names(a), names(b)) && identical(as.numeric(a), as.numeric(b))
  }
  rows <- list()
  add <- function(id, item, ok, note = "") rows[[length(rows) + 1L]] <<-
    data.frame(trajectory_id = id, item = item, equal = ok, note = note, stringsAsFactors = FALSE)
  for (id in ids) {
    sim <- sub("__.*", "", id)
    f_truth <- file.path(home, "data", "sim", sim, "truth", paste0(id, ".rds"))
    f_rep <- file.path(gate, sim, paste0(id, ".rds"))
    if (!file.exists(f_truth) || !file.exists(f_rep)) {
      add(id, "files", FALSE, paste(c(if (!file.exists(f_truth)) "truth missing", if (!file.exists(f_rep)) "replica missing"),
                                     collapse = "; "))
      next
    }
    tr <- readRDS(f_truth); rp <- readRDS(f_rep)
    hashes <- c(hashes, if (is.null(rp$prov$code_hash)) NA_character_ else rp$prov$code_hash)
    add(id, "rvsim_build", identical(rp$rvsim_sources[names(current_rvsim)], current_rvsim),
        "the replica's rvsim sources equal the build in use")
    days <- names(tr$snapshots)
    lost <- setdiff(days, names(rp$snapshots))
    add(id, "snapshot_days", !length(lost), if (length(lost)) paste("replica lacks days", paste(lost, collapse = ";")) else
      sprintf("%d stored days, %d replica days", length(days), length(rp$snapshots)))
    bad <- days[!vapply(days, function(d) same_counts(tr$snapshots[[d]], rp$snapshots[[d]]), logical(1))]
    add(id, "snapshots", !length(bad), if (length(bad)) paste("differ on days", paste(bad, collapse = ";")) else "")
    cols <- c("step", "day", "total_before", "total_after")
    add(id, "passages", identical(as.data.frame(tr$passages)[, cols], as.data.frame(rp$passages)[, cols]))
    pd <- names(tr$passage_snapshots)
    pbad <- pd[!vapply(pd, function(d) same_counts(tr$passage_snapshots[[d]], rp$passage_snapshots[[d]]), logical(1))]
    add(id, "passage_snapshots", identical(sort(pd), sort(names(rp$passage_snapshots))) && !length(pbad),
        if (length(pbad)) paste("differ on", paste(pbad, collapse = ";")) else "")
    stored_days <- as.numeric(c(names(tr$snapshots), tr$missing_days))
    rp_missing <- rp$missing_days[rp$missing_days %in% stored_days]
    add(id, "missing_days", identical(sort(as.numeric(tr$missing_days)), sort(as.numeric(rp_missing))),
        sprintf("stored %d, replica %d on the stored record days", length(tr$missing_days), length(rp_missing)))
    weak <- c(if (!nrow(tr$passages)) "no passages", if (length(tr$missing_days)) "extinct before the end")
    add(id, "informative", TRUE, paste(weak, collapse = "; "))
  }
  res <- do.call(rbind, rows)
  one_code <- length(unique(hashes)) == 1L && !anyNA(hashes) && length(hashes) == length(ids)
  res <- rbind(res, data.frame(trajectory_id = "all", item = "one_code_version", equal = one_code,
                               note = paste(unique(hashes), collapse = "; "), stringsAsFactors = FALSE))
  write_atomic(res, file.path(gate, "compare.tsv"))
  verdict <- if (all(res$equal) && length(setdiff(ids, res$trajectory_id)) == 0L) "PASS" else "FAIL"
  writeLines(c(verdict, utils::capture.output(print(res[!res$equal, ], row.names = FALSE))), file.path(gate, "verdict.txt"))
  cat(verdict, ":", sum(res$equal), "of", nrow(res), "items equal over", length(ids), "trajectories\n")
  if (verdict != "PASS") quit(status = 1L)
} else stop("unknown mode ", mode, call. = FALSE)
