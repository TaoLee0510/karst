# Part E, step E4: one true population history (one array task).
#
#   Rscript expansion/populations/20_population.R TRAJECTORY_ID            (cwd ROUND_HOME)
#   Rscript expansion/populations/20_population.R --gate TRAJECTORY_ID     random-stream gate replica
#   Rscript expansion/populations/20_population.R --replay TRAJECTORY_ID   post-run replay of an expansion trajectory
#
# Expansion trajectory (default): reads
#   BENCH_HOME/Results/expansion/design/{trajectories.tsv, record_days.txt, landscapes/<id>.rds}
# (the landscape object's id, seed and design sha256 are checked), runs the
# trajectory's generator from 5e4 diploid founders to its end day and writes
# BENCH_HOME/Results/expansion/populations/<simulator>/truth/<id>.rds; skips a
# trajectory whose file exists. Log lines of sealed trajectories carry no
# outcome.
#
# --gate: a trajectory of the review round's design (U0), rerun with its own
# record days plus every expansion record day up to its end day, written to
# BENCH_HOME/Results/expansion/populations/gate/<simulator>/<id>.rds (an
# existing replica is an error: the gate always runs into a fresh root);
# populations/30_stream_gate.R compares its snapshots on the shared days with
# the review round's stored truth (data/sim/<simulator>/truth/<id>.rds). The
# gate passes only if adding record days leaves every shared snapshot, passage
# record and passage snapshot identical (PLAN_E.md, E4).
#
# --replay: an exploration trajectory of the expansion design rerun exactly as
# production (same record days) into BENCH_HOME/Results/expansion/populations/
# replay/<simulator>/<id>.rds (an existing replica is an error);
# populations/40_replay.R picks the trajectories (>= 2%, stratified by family
# and generator) and compares every replica with the production truth.
#
# Output (both modes), as sim/20_trajectory.R:
#   snapshots, passage_snapshots, passages, missing_days, timeline (per record
#   day: cells, clones, dominant share, mean fitness, Shannon diversity,
#   turnover = total-variation distance to the previous record day), landscape,
#   settings, seconds, peak memory, the snapshot digests by day, the task's
#   provenance (rc_task_info) and the md5 of the rvsim build's sources.
# Runs on the prebuilt simulators only (RVSIM_LIB). Writes atomically.
args <- commandArgs(trailingOnly = TRUE)
gate <- "--gate" %in% args
replay <- "--replay" %in% args
args <- setdiff(args, c("--gate", "--replay"))
if (length(args) != 1L || (gate && replay)) stop("usage: 20_population.R [--gate | --replay] TRAJECTORY_ID", call. = FALSE)
id <- args[[1L]]
source(file.path(Sys.getenv("BENCH_HOME"), "Code", "expansion", "lib", "ex_lib.R"))
P <- ex_paths()
home <- P$home
rvsim_sources <- ex_rvsim_sources()
source(file.path(home, "sim", "sim_api.R"))
review <- file.path(home, "data", "sim", "design")
expansion <- P$design
days_expansion <- as.numeric(readLines(file.path(expansion, "record_days.txt")))
if (gate) {
  traj <- utils::read.delim(file.path(review, "trajectories.tsv"), stringsAsFactors = FALSE,
                            colClasses = c(beta_chr = "character"))
  land_dir <- file.path(review, "landscapes")
  days_review <- as.numeric(readLines(file.path(review, "record_days.txt")))
} else {
  traj <- utils::read.delim(file.path(expansion, "trajectories.tsv"), stringsAsFactors = FALSE,
                            colClasses = c(beta_chr = "character"))
  land_dir <- file.path(expansion, "landscapes")
}
t <- traj[traj$trajectory_id == id, ]
if (nrow(t) != 1L) stop("Unknown trajectory ", id, call. = FALSE)
if (gate && !(t$set == "U0" && t$rate_condition == "r1")) stop("The gate reruns U0 trajectories (rate r1) only", call. = FALSE)
if (replay && t$split != "explore") stop("the replay reruns exploration trajectories only", call. = FALSE)
if (!gate && t$split == "sealed" && Sys.getenv("EX_SEALED_OPEN") != "1")
  stop("sealed trajectory: the sealed split is not open (EX_SEALED_OPEN=1 after Tao's approval)", call. = FALSE)
pop_root <- P$populations
out <- if (gate) file.path(pop_root, "gate", t$simulator, paste0(id, ".rds")) else
  if (replay) file.path(pop_root, "replay", t$simulator, paste0(id, ".rds")) else
  file.path(pop_root, t$simulator, "truth", paste0(id, ".rds"))
if (file.exists(out)) {
  if (gate) stop("gate replica exists (the gate needs a fresh root): ", out, call. = FALSE)
  if (replay) stop("replay replica exists (the replay needs a fresh root): ", out, call. = FALSE)
  cat("exists:", out, "\n"); quit(status = 0L)
}
dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
landscape <- readRDS(file.path(land_dir, paste0(t$landscape_id, ".rds")))
if (!gate) {
  design_sha <- unname(ex_sha256(file.path(expansion, "landscapes.tsv")))
  lt <- utils::read.delim(file.path(expansion, "landscapes.tsv"), stringsAsFactors = FALSE)
  if (!identical(landscape$landscape_id, t$landscape_id) || !identical(landscape$design_sha256, design_sha) ||
      !identical(as.numeric(landscape$landscape_seed), as.numeric(lt$landscape_seed[lt$landscape_id == t$landscape_id])))
    stop("landscape ", t$landscape_id, " was not built from the current design", call. = FALSE)
}
days <- if (gate) sort(unique(c(days_review, days_expansion))) else days_expansion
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
# digest of a snapshot: sorted karyotype labels and counts
digest <- function(pop) {
  if (!length(pop)) return("empty")
  o <- order(names(pop))
  f <- tempfile(); on.exit(unlink(f))
  writeLines(paste(names(pop)[o], format(unname(pop)[o], scientific = FALSE, trim = TRUE), sep = "\t"), f)
  unname(tools::md5sum(f))
}
snaps <- run$snapshots
day_names <- names(snaps)
timeline <- do.call(rbind, lapply(seq_along(snaps), function(i) {
  s <- summarise(snaps[[i]])
  cbind(data.frame(day = as.numeric(day_names[i])), s,
        turnover_prev = if (i > 1L) tv(snaps[[i - 1L]], snaps[[i]]) else NA_real_,
        days_since_prev = if (i > 1L) as.numeric(day_names[i]) - as.numeric(day_names[i - 1L]) else NA_real_)
}))
digests <- data.frame(day = as.numeric(day_names), md5 = vapply(snaps, digest, character(1)), stringsAsFactors = FALSE)
res <- list(trajectory_id = id, simulator = t$simulator, landscape_id = t$landscape_id, set = t$set,
            condition_id = if (gate) NA_character_ else t$condition_id, split = if (gate) "explore" else t$split,
            rate_condition = t$rate_condition, beta = t$beta, beta_chr = beta_chr, abm_seed = t$abm_seed,
            landscape = landscape, snapshots = snaps, passage_snapshots = run$passage_snapshots,
            passages = run$passages, missing_days = run$missing_days, timeline = timeline, digests = digests,
            record_days = days, gate = gate, replay = replay, settings = run$settings, seconds = seconds,
            prov = if (exists("rc_task_info", mode = "function")) rc_task_info() else NULL,
            rvsim_sources = rvsim_sources,
            peak_memory_mb = tryCatch(as.numeric(sub("[^0-9]*([0-9]+).*", "\\1",
              grep("VmHWM", readLines("/proc/self/status"), value = TRUE))) / 1024, error = function(e) NA))
tmp <- paste0(out, ".tmp", Sys.getpid())
saveRDS(res, tmp)
stopifnot(file.rename(tmp, out))
if (identical(res$split, "sealed")) {
  cat(sprintf("%s: written (sealed; no outcome logged)\n", id))
} else {
  cat(sprintf("%s%s: %.0f s, %d snapshots, %d passages, extinct days %d, last clones %d\n",
              if (gate) "[gate] " else if (replay) "[replay] " else "",
              id, seconds, length(snaps), nrow(run$passages), length(run$missing_days),
              if (length(snaps)) length(snaps[[length(snaps)]]) else 0L))
}
