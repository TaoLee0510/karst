# Build a task table for one simulator's fit roster. Use an empty score root
# for the initial run. Existing score records are omitted on restart.
# Rscript lib/score_tasks.R FIT_ROSTER OUTPUT_TSV [MODE [OUTPUT_ROOT]]
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) %in% c(2L, 3L, 4L))
mode <- if (length(args) >= 3L) args[[3L]] else "landscapes"
stopifnot(mode %in% c("landscapes", "forecasts", "contrasts"))
home <- Sys.getenv("ROUND_HOME")
roster <- utils::read.delim(args[[1L]], stringsAsFactors = FALSE)
d <- unique(roster[c("dataset_id", "set", "file")])
stopifnot(!anyDuplicated(d$dataset_id), nrow(d) > 0L)
if (mode == "forecasts") d <- d[d$set == "U0" | (d$set == "U1" & grepl("-[NSC]2$", d$dataset_id)), ]
if (mode == "contrasts") d <- d[d$set %in% c("U0", "U2", "U4"), ]
prefix <- if (mode == "contrasts") c("wp6", "rows") else c("sim", mode)
root <- if (length(args) == 4L) args[[4L]] else file.path(home, "scores", prefix[1L], prefix[2L])
out <- file.path(root, d$set, paste0(d$dataset_id, ".rds"))
todo <- d$file[!file.exists(out)]
tasks <- data.frame(file = todo, roster = rep(args[[1L]], length(todo)))
if (length(args) == 4L) tasks$score_root <- rep(root, length(todo))
dir.create(dirname(args[[2L]]), recursive = TRUE, showWarnings = FALSE)
utils::write.table(tasks, args[[2L]], quote = FALSE, row.names = FALSE, sep = "\t")
cat(nrow(d), "dataset rows in the roster;", nrow(tasks), "score tasks remain\n")
