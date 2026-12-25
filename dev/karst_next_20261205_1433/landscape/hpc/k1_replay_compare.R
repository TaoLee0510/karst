# K1, trajectory part against the review round's STORED trajectories (for C7 / the steward on the HPC).
# A developer cannot run this: the stored truth files and the design tables lie under the sealed
# benchmark_rc/Results and Data. It regenerates trajectories with THIS STUDY's code and library and
# the review round's own design (tables, landscapes, seeds), then compares the populations with the
# stored ones using identical().
#
# Interface (stable; C5b calls it):
#   ROUND_HOME=<study landscape/code> [RVSIM_LIB=<lib with rvsim built from landscape/code>] \
#     Rscript hpc/k1_replay_compare.R STORED_TRUTH_DIR DESIGN_DIR PILOT_OUT_DIR ID [ID ...]
#   STORED_TRUTH_DIR  holds <simulator>/truth/<id>.rds of the review round
#   DESIGN_DIR        the review round's data/sim/design (trajectories.tsv, record_days.txt, landscapes/,
#                     landscapes.tsv, low_rate/ for the ids ending __r5 / __r6)
#   PILOT_OUT_DIR     must be empty or not exist; the replay writes <simulator>/truth/<id>.rds into it
#   ID                trajectory ids, sampled stratified by simulator x family x set
# Writes PILOT_OUT_DIR/k1_replay.tsv (one row per id) and exits non-zero if any id differs or any step fails.
#
# How: a temporary ROUND_HOME is built with links  sim -> $ROUND_HOME/sim (the study's code),
# env -> $ROUND_HOME/env, data/sim/design -> DESIGN_DIR, so that the unchanged copy of
# sim/20_trajectory.R finds the round's design and sources the study's sim_api.R. The table is chosen as
# 20_trajectory.R chooses it (design/low_rate for ids ending __r5 or __r6). Before the replay, run
# hpc/check_alfak_source.sh on the round's alfakR tarball.
args <- commandArgs(trailingOnly = TRUE)
if (length(args) < 4L) stop("usage: k1_replay_compare.R STORED_TRUTH_DIR DESIGN_DIR PILOT_OUT_DIR ID [ID ...]", call. = FALSE)
stored <- normalizePath(args[[1L]], mustWork = TRUE)
design <- normalizePath(args[[2L]], mustWork = TRUE)
out <- args[[3L]]; ids <- args[-(1:3)]
home <- normalizePath(Sys.getenv("ROUND_HOME"), mustWork = TRUE)
if (dir.exists(out) && length(list.files(out, all.files = TRUE, no.. = TRUE))) stop("PILOT_OUT_DIR is not empty: ", out, call. = FALSE)
dir.create(out, recursive = TRUE, showWarnings = FALSE)
out <- normalizePath(out, mustWork = TRUE)
tmp_home <- tempfile("k1_home_")
dir.create(file.path(tmp_home, "data", "sim"), recursive = TRUE)
stopifnot(file.symlink(file.path(home, "sim"), file.path(tmp_home, "sim")),
          file.symlink(file.path(home, "env"), file.path(tmp_home, "env")),
          file.symlink(design, file.path(tmp_home, "data", "sim", "design")))
on.exit(unlink(tmp_home, recursive = TRUE), add = TRUE)
res <- data.frame(id = character(), identical_snapshots = logical(), identical_passages = logical(),
                  identical_passage_snapshots = logical(), identical_timeline = logical(), stringsAsFactors = FALSE)
for (id in ids) {
  tables <- if (grepl("__r[56]$", id)) file.path(design, "low_rate") else design
  traj <- utils::read.delim(file.path(tables, "trajectories.tsv"), stringsAsFactors = FALSE, colClasses = c(beta_chr = "character"))
  sim <- traj$simulator[traj$trajectory_id == id]
  if (length(sim) != 1L) stop("Unknown or duplicated trajectory id ", id, call. = FALSE)
  status <- system2(file.path(R.home("bin"), "Rscript"), c(shQuote(file.path(tmp_home, "sim", "20_trajectory.R")), id, shQuote(out)),
                    env = c(paste0("ROUND_HOME=", tmp_home), paste0("RVSIM_LIB=", Sys.getenv("RVSIM_LIB"))))
  if (!identical(as.integer(status), 0L)) stop("20_trajectory.R failed for ", id, " (status ", status, ").", call. = FALSE)
  new_file <- file.path(out, sim, "truth", paste0(id, ".rds"))
  if (!file.exists(new_file)) stop("The replay wrote no file for ", id, call. = FALSE)
  a <- readRDS(file.path(stored, sim, "truth", paste0(id, ".rds")))
  b <- readRDS(new_file)
  res[nrow(res) + 1L, ] <- list(id, identical(a$snapshots, b$snapshots), identical(a$passages, b$passages),
                                identical(a$passage_snapshots, b$passage_snapshots),
                                identical(a$timeline[setdiff(names(a$timeline), character(0))], b$timeline[names(a$timeline)]))
}
utils::write.table(res, file.path(out, "k1_replay.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(res)
if (!all(unlist(res[-1L]))) stop("K1 replay: a trajectory differs from the stored one.", call. = FALSE)
