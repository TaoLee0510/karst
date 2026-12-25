# Prints the code hash of a task kind (population | dataset): the digest of the sha256 of every file whose content decides a result
# (kn_code_files in R/kn_task_common.R). hpc/submit.sh runs it once per array, records it in log/jobs.tsv and exports it as KN_CODE_HASH;
# every task compares its own hash with it and stops if they differ (a file changed during the array).
#   Rscript R/kn_code_hash.R population|dataset
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_task_common.R"))
a <- commandArgs(TRUE)
script <- switch(a[1L], population = "kn_population_task.R", dataset = "kn_dataset_task.R", stop("usage: kn_code_hash.R population|dataset", call. = FALSE))
cat(kn_code_hash(file.path(KN_STUDY, "R", script)), "\n", sep = "")
