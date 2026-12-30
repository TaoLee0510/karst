# Set the RNG in a fresh R process before calling the unchanged fit producer.
local({
  args <- commandArgs(trailingOnly = TRUE)
  stopifnot(length(args) == 5L)
  method <- args[[2L]]
  flavour <- c(alfak_dev = "dev", alfak_main = "main")[[method]]
  seed <- as.integer(Sys.getenv("REBUILD_DIAGNOSTIC_SEED"))
  stopifnot(!is.na(seed), identical(Sys.getenv("ALFAK"), flavour))
  package <- find.package("alfakR")
  expected <- c(dev = "/opt/pancankfls-host-r-library/4.4/alfakR",
                main = "/pinned/lib/alfak_main_4ad82b0/alfakR")[[flavour]]
  stopifnot(identical(package, expected))
  RNGkind("Mersenne-Twister", "Inversion", "Rejection")
  set.seed(seed)
  cat("Seed", seed, "RNG", paste(RNGkind(), collapse = "/"), "alfakR", package, "\n")
  source(file.path(Sys.getenv("ROUND_HOME"), "lib", "fit_task.R"))
})
