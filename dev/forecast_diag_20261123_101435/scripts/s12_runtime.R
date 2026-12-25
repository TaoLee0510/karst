# Step 00 / 12 (local): per job of this run, the final Slurm states of its tasks,
# exit codes, the longest and median task time and the largest task peak memory
# (sacct MaxRSS of the batch step), from results/sacct_raw.txt (sacct -P of every
# job in RED jobs.tsv) and results/jobs_red.tsv.
#   Rscript scripts/s12_runtime.R      -> manifest/runtime.tsv, report/slurm_final_states.tsv
x <- utils::read.delim("results/sacct_raw.txt", sep = "|", header = FALSE, stringsAsFactors = FALSE,
                       col.names = c("JobID", "JobName", "State", "ExitCode", "ElapsedRaw", "MaxRSS"))
jobs <- utils::read.delim("results/jobs_red.tsv", header = FALSE, stringsAsFactors = FALSE)
names(jobs)[1:9] <- c("job", "monitor", "name", "script", "task_file", "n", "mem", "limit", "submitted")
main <- x[!grepl("\\.", x$JobID), ]; bat <- x[grepl("\\.batch$", x$JobID), ]
main$job <- sub("_.*$", "", main$JobID); bat$job <- sub("[_.].*$", "", bat$JobID)
mb <- function(s) { v <- suppressWarnings(as.numeric(sub("[KMG]$", "", s))); u <- sub("^[0-9.]+", "", s)
  v * ifelse(u == "K", 1 / 1024, ifelse(u == "M", 1, ifelse(u == "G", 1024, 1 / 1048576))) }
out <- do.call(rbind, lapply(unique(main$job), function(j) { m <- main[main$job == j, ]; b <- bat[bat$job == j, ]
  data.frame(job = j, name = m$JobName[1], tasks = nrow(m), states = paste(names(table(m$State)), table(m$State), sep = ":", collapse = " "),
             nonzero_exit = sum(m$ExitCode != "0:0"), max_seconds = max(m$ElapsedRaw), median_seconds = stats::median(m$ElapsedRaw),
             total_cpu_hours = round(sum(m$ElapsedRaw) / 3600, 2), max_rss_mb = round(max(mb(b$MaxRSS), na.rm = TRUE), 1),
             requested_mem = jobs$mem[match(j, jobs$job)], limit = jobs$limit[match(j, jobs$job)], script = jobs$script[match(j, jobs$job)]) }))
out <- out[order(out$job), ]
utils::write.table(out, "manifest/runtime.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(out[, c("job", "name", "tasks", "states", "nonzero_exit")], "report/slurm_final_states.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
print(out[, c("job", "name", "tasks", "states", "nonzero_exit", "max_seconds", "median_seconds", "total_cpu_hours", "max_rss_mb")], row.names = FALSE)
cat("total CPU hours:", sum(out$total_cpu_hours), "\n")
