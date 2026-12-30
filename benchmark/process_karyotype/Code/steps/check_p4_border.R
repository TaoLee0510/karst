args <- commandArgs(trailingOnly = TRUE)
if (!length(args) %in% c(2L, 3L)) {
  stop("Usage: Rscript check_p4_border.R PROJECT MANIFEST [without-x5]")
}
project <- args[[1L]]
manifest <- read.delim(args[[2L]])
partial <- length(args) == 3L
if (partial) stopifnot(args[[3L]] == "without-x5")
source(file.path(project, "Code/config/experiment_design.R"))
schedule <- process_schedule
sim <- file.path(project, "Results/03_tissue_simulation")
observations <- file.path(project, "Results/04_observation")
pilot <- read.delim(file.path(project, "Results/02_design/pilot.tsv"))
pilot <- pilot[pilot$mode == "border" & pilot$engine == "fork" & pilot$split == "exploration", ]
arms <- read.delim(file.path(project, "Results/02_design/pilot_arms.tsv"))
arms <- arms[arms$tissue %in% pilot$tissue, ]
stopifnot(nrow(pilot) == 22L, identical(manifest$tissue, pilot$tissue), nrow(arms) == 46L)
if (partial) {
  pilot <- pilot[pilot$experiment != "X5", ]
  arms <- arms[arms$tissue %in% pilot$tissue, ]
  stopifnot(nrow(pilot) == 18L, nrow(arms) == 42L)
}

verify_tissue <- function(index) {
  tissue <- pilot[index, ]
  tissue_arms <- arms[arms$tissue == tissue$tissue, ]
  timing <- read.delim(file.path(sim, tissue$experiment, tissue$tissue, "timing.tsv"))
  stopifnot(nrow(timing) == 1L, timing$tissue == tissue$tissue,
            timing$experiment == tissue$experiment, timing$mode == "border",
            timing$arms == nrow(tissue_arms), timing$build == "p4-quiet-time",
            timing$seconds > 0, timing$peak_mib > 0)
  outputs <- lapply(tissue_arms$arm_id, function(id) {
    observation <- readRDS(file.path(observations, tissue$experiment, paste0(id, ".rds")))
    stopifnot(observation$tissue$tissue == tissue$tissue,
              observation$tissue$tissue_seed == tissue$tissue_seed,
              observation$tissue$split == "exploration", observation$arm$arm_id == id)
    records <- observation$records
    day <- vapply(records, `[[`, numeric(1), "day")
    population <- vapply(records, `[[`, numeric(1), "population")
    name <- vapply(records, `[[`, character(1), "name")
    role <- vapply(records, `[[`, character(1), "role")
    sampled <- vapply(records, function(record) NROW(record$cells), integer(1))
    stopifnot(all(is.finite(day)), all(diff(day) > 0), !anyDuplicated(name),
              all(population == vapply(records, function(record) sum(record$truth$counts), numeric(1))),
              all(sampled[role == "train"] == process_defaults$sample_cells),
              all(sampled[role == "target"] == 0))
    for (record in records[role == "train"]) {
      stopifnot(!anyDuplicated(record$cells$cell_id),
                all(grepl("^([1-8][.]){21}[1-8]$", record$cells$karyotype)))
    }
    expected <- c(schedule$planned_samples, schedule$target_sizes)
    if (tissue$experiment == "X3") {
      expected <- c(schedule$x3_resection_at, schedule$x3_recurrence, schedule$target_sizes)
      resection <- observation$intervention
      stopifnot(resection$removed + resection$residue == expected[[1L]],
                abs(resection$residue / expected[[1L]] - schedule$x3_residue) <= 0.002,
                resection$type == tissue$arm, identical(role, c("train", "train", rep("target", 3L))))
    } else if (tissue$experiment == "X4") {
      expected <- if (tissue$arm == "early") schedule$x4_early_before_switch else schedule$planned_samples
      post <- tail(day, 2L) - observation$intervention$day
      stopifnot(length(day) == length(expected) + 2L,
                all(abs(post - schedule$x4_after_switch_days) < 0.05),
                observation$intervention$death_multiplier == schedule$x4_death_multiplier,
                sum(role == "train") == if (tissue$arm == "early") 2L else 4L)
    } else {
      stopifnot(identical(role, c(rep("train", 4L), rep("target", 2L))))
    }
    stopifnot(all(population[seq_along(expected)] == expected),
              length(population) == length(expected) + 2L * (tissue$experiment == "X4"))
    list(first = records[[1L]]$truth,
         table = data.frame(tissue = tissue$tissue, experiment = observation$arm$experiment,
                            arm_id = id, observation = name, day, population, role, sampled))
  })
  first <- outputs[[1L]]$first
  stopifnot(all(vapply(outputs, function(item) identical(first, item$first), logical(1))))
  list(timing = timing, observation = do.call(rbind, lapply(outputs, `[[`, "table")))
}

results <- lapply(seq_len(nrow(pilot)), verify_tissue)
out <- file.path(sim, if (partial) "p4_border_without_x5" else "p4_border")
dir.create(out, recursive = TRUE, showWarnings = FALSE)
for (name in c("timing", "observation")) {
  rows <- do.call(rbind, lapply(results, `[[`, name))
  expected <- if (name == "timing") nrow(pilot) else if (partial) 242L else 266L
  stopifnot(nrow(rows) == expected)
  file <- file.path(out, paste0(name, "s.tsv"))
  tmp <- paste0(file, ".", Sys.getpid(), ".part")
  write.table(rows, tmp, sep = "\t", quote = FALSE, row.names = FALSE)
  stopifnot(file.rename(tmp, file))
}
cat("Validated", nrow(pilot), "border tissues,", nrow(arms), "arms, and", expected, "records\n")
