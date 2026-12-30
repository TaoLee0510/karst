# Collect the landscape score records for one simulator. A row is required
# for every dataset in the fit roster, including failed fit attempts.
# Rscript lib/collect_scores.R FIT_ROSTER [PILOT_SCORE_ROOT]
suppressPackageStartupMessages(library(data.table))
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) %in% c(1L, 2L))
home <- Sys.getenv("ROUND_HOME")
root <- if (length(args) == 2L) args[[2L]] else file.path(home, "scores", "sim", "landscapes")
roster <- fread(args[[1L]])
d <- unique(roster[, .(dataset_id, set)])
simulator <- unique(sub("__.*$", "", d$dataset_id))
stopifnot(length(simulator) == 1L, simulator %in% c("abm_karst", "abm_alfak"), !anyDuplicated(d$dataset_id))
file <- file.path(root, d$set, paste0(d$dataset_id, ".rds"))
if (any(!file.exists(file))) stop("missing score records: ", sum(!file.exists(file)), " of ", nrow(d))
for (set_name in unique(d$set)) {
  rows <- lapply(file[d$set == set_name], readRDS)
  for (view in c("common", "paper", "fits", "retrospective")) {
    tab <- rbindlist(lapply(rows, `[[`, view), fill = TRUE)
    if (nrow(tab)) fwrite(tab, file.path(root, sprintf("%s_%s_%s.tsv", view, simulator, set_name)), sep = "\t", na = "NA")
  }
  cat(simulator, set_name, length(rows), "dataset score records\n")
}
