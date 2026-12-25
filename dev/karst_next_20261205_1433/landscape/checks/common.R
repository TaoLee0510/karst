# Common header of the checks K1..K6 (package C2): guard, ROUND_HOME, the study's own rvsim
# library (build/lib_rvsim_kn), the simulators, the constructors.
source("/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433/landscape/code/kn_launch.R")
Sys.setenv(RVSIM_LIB = file.path(KN_STUDY, "build", "lib_rvsim_kn"))
source(file.path(KN_CODE, "sim", "sim_api.R"))
source(file.path(KN_CODE, "sim", "landscape", "kn_landscape.R"))
rv_load_simulators()
KN_OUT <- file.path(KN_STUDY, "landscape", "checks", "out")
dir.create(KN_OUT, showWarnings = FALSE, recursive = TRUE)
kn_results <- data.frame(check = character(), pass = logical(), detail = character(), stringsAsFactors = FALSE)
kn_check <- function(name, pass, detail = "") {
  pass <- isTRUE(pass)
  kn_results[nrow(kn_results) + 1L, ] <<- list(name, pass, detail)
  cat(sprintf("%s  %s  %s\n", if (pass) "PASS" else "FAIL", name, detail))
}
kn_write_results <- function(id) {
  utils::write.table(kn_results, file.path(KN_OUT, paste0(id, "_results.tsv")), sep = "\t", quote = FALSE, row.names = FALSE)
  cat(sprintf("%s: %d of %d checks pass\n", id, sum(kn_results$pass), nrow(kn_results)))
  invisible(all(kn_results$pass))
}
