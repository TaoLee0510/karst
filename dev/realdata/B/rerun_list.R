#!/usr/bin/env Rscript
# Task rows of a phase-B table whose record failed with a message matching
# PATTERN; with --delete the records are removed so that the rows can be
# submitted again. Prints the indices as a Slurm array list.
#   Rscript dev/realdata/B/rerun_list.R TASK_FILE PATTERN [--delete]
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "realdata", "R", "realdata.R"))
args <- commandArgs(TRUE)
tasks <- utils::read.delim(args[[1]], stringsAsFactors = FALSE)
files <- file.path(rd_results, "B", tasks$kind, tasks$cancer, sprintf("%s__%s.rds", tasks$sample, tasks$variant))
hit <- vapply(files, function(f) {
  if (!file.exists(f)) return(FALSE)
  r <- readRDS(f)
  !is.null(r$message) && grepl(args[[2]], r$message)
}, logical(1))
if ("--delete" %in% args) unlink(files[hit])
cat(sum(hit), "rows:", paste(which(hit), collapse = ","), "\n")
