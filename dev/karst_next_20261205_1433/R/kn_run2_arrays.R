# kn_run2_arrays.R -- cuts a list of task numbers into Slurm arrays below both limits (step RUN-2; PLAN_Ver5 12).
#   Rscript R/kn_run2_arrays.R LIST                       LIST = task numbers, e.g. "1-52800" or "5,9-12"
#   Rscript R/kn_run2_arrays.R LIST TABLE KIND METHOD     also checks that every task is a development row of TABLE with this
#                                                         kind and method (hpc/run2_submit.sh; the pilot's lists, E3 F9)
# Prints one line per array: <offset> TAB <--array list> TAB <number of tasks>. Task = SLURM_ARRAY_TASK_ID + offset.
# Indices stay at most 99,999 (MaxArraySize 100001) and the list at most 4,000 characters (slurmctld: 4,096).
# With TABLE the task table is read through the split guard (rule 3); nothing else is read.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
a <- commandArgs(trailingOnly = TRUE)
if (!(length(a) %in% c(1L, 4L))) stop("usage: kn_run2_arrays.R LIST [TABLE KIND METHOD]", call. = FALSE)
if (length(a) == 4L) {
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  suppressPackageStartupMessages(library(digest))
  source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
  source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
  table_file <- if (grepl("^/", a[[2L]])) a[[2L]] else file.path(KN_STUDY, a[[2L]])
  tab <- kn_split_guard_start(table_file); kn_run2_assert_guard()                   # last setup step (rule 1)
  tasks <- kn_run2_expand(a[[1L]])
  r <- tab[match(tasks, tab$task), , drop = FALSE]
  if (anyNA(r$task)) stop(sum(is.na(r$task)), " task(s) are not development rows of ", basename(table_file), " (first: ", tasks[is.na(r$task)][1L], ")", call. = FALSE)
  bad <- r$kind != a[[3L]] | r$method != a[[4L]]
  if (any(bad)) stop(sum(bad), " task(s) are not of kind ", a[[3L]], " and method ", a[[4L]], " (first: ", r$task[bad][1L], " is ", r$kind[bad][1L], "/", r$method[bad][1L], ")", call. = FALSE)
} else source(file.path(dirname(this), "kn_run2_lib.R"))
p <- kn_run2_cut_arrays(kn_run2_expand(a[[1L]]))
cat(sprintf("%d\t%s\t%d\n", p$offset, p$array, p$n), sep = "")
