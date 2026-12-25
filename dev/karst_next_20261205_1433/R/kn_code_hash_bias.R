# Prints the code hash of the bias task and the sha256 of its library (BIAS_ARM.md 6.4). hpc/submit_bias.sh runs it once per array, records the code hash in
# log/jobs.tsv and exports both (KN_CODE_HASH, KN_BIAS_LIB_SHA256); every task compares its own values with them and stops if they differ.
#   Rscript R/kn_code_hash_bias.R code     kn_code_hash() of R/kn_dataset_bias_task.R (the same function the fair kinds use, R/kn_task_common.R)
#   Rscript R/kn_code_hash_bias.R lib      sha256 of R/kn_bias_lib.R
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_task_common.R"))
a <- commandArgs(TRUE)
what <- if (length(a) == 1L) a[1L] else stop("usage: kn_code_hash_bias.R code|lib", call. = FALSE)
cat(switch(what, code = kn_code_hash(file.path(KN_STUDY, "R", "kn_dataset_bias_task.R")), lib = kt_sha256(file.path(KN_STUDY, "R", "kn_bias_lib.R")),
           stop("usage: kn_code_hash_bias.R code|lib", call. = FALSE)), "\n", sep = "")
