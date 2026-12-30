# Append-only overlay for the approved low-rate simulation design.
# All original tables, ids, seeds and landscape files remain byte-identical.
# Run with ROUND_HOME set. The new tables live in data/sim/design/low_rate/.
home <- Sys.getenv("ROUND_HOME")
base <- file.path(home, "data", "sim", "design")
output <- file.path(base, "low_rate")
files <- file.path(base, c("landscapes.tsv", "trajectories.tsv", "designs.tsv", "datasets.tsv", "record_days.txt"))
stopifnot(all(file.exists(files)), requireNamespace("digest", quietly = TRUE))
read <- function(name) utils::read.delim(file.path(base, name), stringsAsFactors = FALSE, check.names = FALSE)
hash <- function(f) vapply(f, digest::digest, character(1), algo = "sha256", file = TRUE, serialize = FALSE, USE.NAMES = FALSE)
hashes <- hash(files)
land <- read("landscapes.tsv")
original_traj <- read("trajectories.tsv")
original_designs <- read("designs.tsv")
original_data <- read("datasets.tsv")

selected <- sprintf("G-w0p8__L%03d", seq_len(25L))
land_files <- file.path(base, "landscapes", paste0(selected, ".rds"))
stopifnot(all(selected %in% land$landscape_id), all(file.exists(land_files)))
land_hashes <- hash(land_files)
rates <- c(r5 = 2.5e-5, r6 = 1.25e-5)
traj <- original_traj[original_traj$landscape_id %in% selected & original_traj$rate_condition == "r1", ]
traj <- traj[traj$simulator == "abm_alfak" | traj$landscape_id %in% selected[seq_len(15L)], ]
traj <- do.call(rbind, lapply(seq_along(rates), function(i) {
  t <- traj
  t$rate_condition <- names(rates)[i]
  t$beta <- unname(rates[i])
  t$abm_seed <- 940000L + 2L * (match(t$landscape_id, selected) - 1L) + i
  t$trajectory_id <- paste(t$simulator, t$landscape_id, t$rate_condition, sep = "__")
  paper_only <- !t$landscape_id %in% selected[seq_len(15L)]
  t$end_day[paper_only] <- 300
  t$record_days[paper_only] <- "paper passages to day 300"
  t
}))
stopifnot(nrow(traj) == 80L, !anyDuplicated(traj$trajectory_id), !any(traj$trajectory_id %in% original_traj$trajectory_id),
          !any(traj$abm_seed %in% original_traj$abm_seed))

core <- original_designs[original_designs$set == "U3", ]
paper <- original_designs[original_designs$set == "U0" & original_designs$source == "passage", ]
paper$set <- "U3lowPaper"
salehi <- paper
salehi$design <- paste0(salehi$design, "-salehi")
salehi$source <- "passage_salehi"
designs <- rbind(core, paper, salehi)
datasets <- do.call(rbind, lapply(seq_len(nrow(traj)), function(i) {
  t <- traj[i, ]
  d <- designs[(designs$set == "U3" & t$landscape_id %in% selected[seq_len(15L)]) |
                (designs$set == "U3lowPaper" & t$simulator == "abm_alfak"), ]
  data.frame(trajectory_id = t$trajectory_id, simulator = t$simulator, landscape_id = t$landscape_id,
             rate_condition = t$rate_condition, set = d$set, design = d$design, stringsAsFactors = FALSE)
}))
datasets$pair_id <- with(datasets, paste(set, landscape_id, rate_condition, design, sep = "__"))
datasets$dataset_id <- paste(datasets$simulator, datasets$pair_id, sep = "__")
datasets$dataset_seed <- 941000L + match(datasets$pair_id, unique(datasets$pair_id))
datasets$split <- land$split[match(datasets$landscape_id, land$landscape_id)]
datasets <- datasets[names(original_data)]
stopifnot(sum(datasets$set == "U3") == 360L, sum(datasets$set == "U3lowPaper") == 500L,
          !anyDuplicated(datasets$dataset_id), !any(datasets$dataset_id %in% original_data$dataset_id),
          !any(datasets$dataset_seed %in% original_data$dataset_seed), all(datasets$split == "explore"))

stage <- tempfile(".low_rate_", tmpdir = base)
dir.create(stage)
write <- function(data, f) utils::write.table(data, file.path(stage, f), sep = "\t", quote = FALSE, row.names = FALSE)
write(traj, "trajectories.tsv")
write(designs, "designs.tsv")
write(datasets, "datasets.tsv")
write(data.frame(file = c(basename(files), file.path("landscapes", basename(land_files))),
                 sha256 = c(hashes, land_hashes)), "base_sha256.tsv")
stopifnot(identical(hashes, hash(files)), identical(land_hashes, hash(land_files)))
if (dir.exists(output)) {
  names <- sort(list.files(stage))
  same <- identical(hash(file.path(stage, names)), hash(file.path(output, names)))
  unlink(stage, recursive = TRUE)
  if (!same) stop("existing low-rate design differs; keep the original overlay")
} else if (!file.rename(stage, output)) stop("could not publish the low-rate design overlay")
task_dir <- file.path(home, "tasks", "sim_low_rate")
dir.create(task_dir, recursive = TRUE, showWarnings = FALSE)
is_core <- traj$landscape_id %in% selected[seq_len(15L)]
for (group in c("core", "paper_extra")) {
  use <- if (group == "core") is_core else !is_core
  for (simulator in unique(traj$simulator[use])) {
    path <- file.path(task_dir, paste0("trajectories_", group, "_", simulator, ".tsv"))
    tasks <- traj[use & traj$simulator == simulator, "trajectory_id", drop = FALSE]
    utils::write.table(tasks, path, sep = "\t", quote = FALSE, row.names = FALSE)
  }
}
cat(nrow(traj), "new trajectories,", nrow(designs), "new designs and", nrow(datasets), "datasets\n")
print(with(datasets, table(set, simulator)))
