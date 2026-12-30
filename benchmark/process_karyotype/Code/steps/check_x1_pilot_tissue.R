args <- commandArgs(trailingOnly = TRUE)
if (!length(args) %in% c(2L, 3L)) {
  stop("Usage: Rscript check_x1_pilot_tissue.R PROJECT TISSUE [timing]")
}
project <- args[[1L]]
id <- args[[2L]]
stage <- if (length(args) == 3L) "repair_timing" else "X1"
if (length(args) == 3L) stopifnot(args[[3L]] == "timing")
source(file.path(project, "Code/config/experiment_design.R"))
s <- process_schedule
pilot <- read.delim(file.path(project, "Results/02_design/pilot_arms.tsv"))
arms <- pilot[pilot$tissue == id & pilot$split == "exploration", ]
stopifnot(nrow(arms) == 4L, setequal(arms$geometry, s$x2_geometries))
if (stage == "repair_timing") arms <- arms[arms$geometry == "random", , drop = FALSE]

results <- lapply(arms$arm_id, function(arm_id) {
  x <- readRDS(file.path(project, "Results/04_observation", stage, paste0(arm_id, ".rds")))
  records <- x$records
  day <- vapply(records, `[[`, numeric(1), "day")
  count <- vapply(records, `[[`, numeric(1), "population")
  observation <- vapply(records, `[[`, character(1), "name")
  train <- vapply(records, `[[`, character(1), "role") == "train"
  stopifnot(x$tissue$tissue == id, x$tissue$split == "exploration",
            x$arm$arm_id == arm_id, all(diff(day) > 0), !anyDuplicated(observation),
            identical(count[train], as.numeric(s$planned_samples)),
            identical(count[match(paste0("N", s$target_sizes), observation)], as.numeric(s$target_sizes)),
            identical(count, vapply(records, function(r) sum(r$truth$counts), numeric(1))))
  for (record in records[train]) {
    stopifnot(nrow(record$cells) == process_defaults$sample_cells,
              !anyDuplicated(record$cells$cell_id),
              all(grepl("^([0-9]+[.]){21}[0-9]+$", record$cells$karyotype)))
  }
  post_saturation <- startsWith(observation, "sat_day")
  if (x$tissue$mode == "homogeneous") {
    expected <- s$homogeneous_after_saturation_days
    stopifnot(identical(observation[post_saturation], paste0("sat_day", expected)),
              abs(diff(day[post_saturation]) - diff(expected)) < 0.01)
  } else {
    stopifnot(!any(post_saturation))
  }
  rows <- data.frame(tissue = id, arm_id = arm_id, observation, day,
                     population = count, role = ifelse(train, "train", "target"),
                     sampled_cells = vapply(records, function(r) NROW(r$cells), integer(1)),
                     species = vapply(records, function(r) nrow(r$truth), integer(1)))
  list(rows = rows, first_day = day[[1L]], first_truth = records[[1L]]$truth)
})
reference <- results[[1L]]
for (result in results) {
  stopifnot(result$first_day == reference$first_day,
            identical(result$first_truth, reference$first_truth))
}
rows <- do.call(rbind, lapply(results, `[[`, "rows"))
path <- file.path(project, "Results/03_tissue_simulation", stage, id, "observation_check.tsv")
tmp <- paste0(path, ".", Sys.getpid(), ".part")
write.table(rows, tmp, sep = "\t", quote = FALSE, row.names = FALSE)
stopifnot(file.rename(tmp, path))
cat(nrow(rows), "records validated across", length(results), "arms\n")
