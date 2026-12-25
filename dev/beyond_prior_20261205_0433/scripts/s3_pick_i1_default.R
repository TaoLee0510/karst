# I1, second row file (audit m4): the default model with every step-3 option unset = three TB-O development A0 rows (no K1d: extra_hex is empty for TB-O), cheap, at least one with
# convergence code 1 in step 1. Written to results/step3/dev/identity/i1_rows_default.tsv and i1_command_default.txt; the same replay command as the first file.
#   Rscript scripts/s3_pick_i1_default.R
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
t3 <- utils::read.delim(file.path(study, "results", "step3", "dev", "tasks_s3_comp_b1.tsv"), stringsAsFactors = FALSE, na.strings = "NA", colClasses = c(extra_hex = "character"))
d <- t3[t3$config == "A0" & t3$set == "TB-O", ]
stopifnot(all(is.na(d$extra_hex) | !nzchar(d$extra_hex)))
info <- do.call(rbind, lapply(seq_len(nrow(d)), function(i) { x <- readRDS(file.path(study, d$step1_output[i]))
  data.frame(task_id = d$task_id[i], seconds = x$seconds, code = if (is.null(x$extract)) NA_integer_ else as.integer(x$extract$convergence)) }))
d <- cbind(d, info[c("seconds", "code")])
d <- d[d$seconds < 60, ]
set.seed(20261206, kind = "Mersenne-Twister", sample.kind = "Rejection")
pick <- c(sample(d$task_id[d$code %in% 1L], min(2L, sum(d$code %in% 1L))), sample(d$task_id[d$code %in% 0L], 1L))
rows <- d[match(pick, d$task_id), c("row", "task_id", "config", "dataset_id", "array", "output", "step1_output", "code")]
names(rows)[names(rows) == "code"] <- "code_step1"; rows <- rows[order(rows$row), ]
f <- file.path(study, "results", "step3", "dev", "identity", "i1_rows_default.tsv")
if (file.exists(f)) stop(f, " exists (never overwritten)", call. = FALSE)
utils::write.table(rows, f, sep = "\t", quote = FALSE, row.names = FALSE)
cmd <- sprintf("sbatch --qos=xxlarge --time=04:00:00 --mem=8G --cpus-per-task=1 --exclude=\"${BP_EXCLUDE}\" -o step3/logs/replay_i1d_%%j.out -e step3/logs/replay_i1d_%%j.err --wrap \"bash hpc/s3_replay.sh pre/i1_default results/step3/dev/tasks_s3_comp_b1.tsv %s\"", paste(rows$row, collapse = " "))
writeLines(cmd, file.path(study, "results", "step3", "dev", "identity", "i1_command_default.txt"))
print(rows[c("row", "dataset_id", "code_step1")]); cat(cmd, "\n")
