# Collect timelines and every scheduled sampling window from both simulators.
# Runs once on RED after the inherited trajectory and dataset arrays finish.
suppressPackageStartupMessages(library(data.table))
home <- Sys.getenv("ROUND_HOME")
design <- file.path(home, "data", "sim", "design")
traj <- fread(file.path(design, "trajectories.tsv"))
ds <- fread(file.path(design, "datasets.tsv"))
out <- file.path(home, "tables", "wp4")
dir.create(out, recursive = TRUE, showWarnings = FALSE)

ids <- unique(ds[set == "U0", trajectory_id])
u1 <- unique(ds[set == "U1", trajectory_id])
tr <- traj[trajectory_id %in% ids]
timeline <- rbindlist(lapply(seq_len(nrow(tr)), function(i) {
  t <- tr[i]
  p <- file.path(home, "data", "sim", t$simulator, "truth", paste0(t$trajectory_id, ".rds"))
  if (!file.exists(p)) stop("missing U0 truth record: ", t$trajectory_id)
  s <- as.data.table(readRDS(p)$timeline)
  if (!nrow(s)) return(NULL)
  cbind(t[, .(trajectory_id, simulator, landscape_id)], u1 = t$trajectory_id %in% u1, s)
}), fill = TRUE)
fwrite(timeline, file.path(out, "sim_timelines.tsv"), sep = "\t", na = "NA")

index <- rbindlist(lapply(c("abm_alfak", "abm_karst"), function(sim) {
  paths <- Sys.glob(file.path(home, "data", "sim", sim, "datasets", "index", "*.tsv"))
  rbindlist(lapply(paths, fread), fill = TRUE)
}), fill = TRUE)
stopifnot(!anyDuplicated(index$dataset_id))
win <- index[ds[set %in% c("U0", "U1")], on = "dataset_id"]
win[, first_day := vapply(strsplit(as.character(days), ";", fixed = TRUE), function(s) as.numeric(s[1L]), numeric(1))]
win[, last_day := vapply(strsplit(as.character(days), ";", fixed = TRUE), function(s) as.numeric(unlist(tail(s, 1L))), numeric(1))]
fwrite(win[, .(dataset_id, pair_id, trajectory_id, simulator, set, design, landscape_id, status, first_day, last_day, days,
              n_timepoints, cells, turnover_per_30d, turnover_30d_grid, mean_fitness_first, mean_fitness_change_per_day,
              dominant_first, dominant_last)], file.path(out, "sim_windows.tsv"), sep = "\t", na = "NA")

wide <- dcast(timeline, landscape_id + day ~ simulator, value.var = c("cells", "clones", "dominant", "mean_fitness", "shannon", "turnover_30d"))
measures <- c("cells", "clones", "dominant", "mean_fitness", "shannon", "turnover_30d")
g5 <- rbindlist(lapply(measures, function(m) {
  a <- wide[[paste0(m, "_abm_alfak")]]
  b <- wide[[paste0(m, "_abm_karst")]]
  data.table(landscape_id = wide$landscape_id, day = wide$day, measure = m, alfak = a, karst = b, difference = a - b)
}))
fwrite(g5, file.path(out, "simulator_g5_paired.tsv"), sep = "\t", na = "NA")

sealed <- index[ds[split == "sealed"], on = "dataset_id"]
present <- which(sealed$status %in% "ok" & file.exists(file.path(home, sealed$file)))
sealed[, sha256 := NA_character_]
sealed$sha256[present] <- vapply(file.path(home, sealed$file[present]), digest::digest, character(1), algo = "sha256",
                                serialize = FALSE, file = TRUE)
fwrite(sealed[, .(dataset_id, simulator, landscape_id, design, status, file, sha256)], file.path(out, "sealed_U2.tsv"),
       sep = "\t", na = "NA")
cat(nrow(timeline), "timeline rows,", nrow(win), "windows and", length(present), "sealed dataset checksums\n")
