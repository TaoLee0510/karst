# W3.4c common helpers: libraries, data sets, fits and TMB objects for K0a's MCMC check (NOTE_P0 section 6).
STUDY <- "/Users/4482173/Documents/GitHub/karst/dev/beyond_prior_20261205_0433"
MC <- file.path(STUDY, "step3", "mcmc")
Sys.setenv(OMP_NUM_THREADS = "1", OPENBLAS_NUM_THREADS = "1", MKL_NUM_THREADS = "1", BP_STUDY = STUDY)
# Library order of the brief: lib_s3 (karst) first, then lib_mcmc (tmbstan), then the system library.
.libPaths(c(file.path(STUDY, "lib_s3"), file.path(STUDY, "lib_mcmc"), .libPaths()))
suppressPackageStartupMessages({
  library(karst)
  library(TMB)
})
stopifnot(startsWith(find.package("karst"), file.path(STUDY, "lib_s3")))

DATASETS <- data.frame(
  cell = c("a x1.3", "a x2", "b x1.3", "b x2", "control a", "control b", "b x2 residual"),
  dataset_id = c("drv_L06_a_A2_T15_main", "drv_L02_a_A3_T50_main", "drv_L12_b_A2_T50_main", "drv_L08_b_A3_T50_main",
                 "drv_L06_a_A0_d1440_d1448_main", "drv_L06_b_A0_d17_d41_main", "drv_L07_b_A3_T15_main"),
  stringsAsFactors = FALSE)
MODELS <- c(default = "A0", K0a = "K0a")
SEED <- 20261206L
BOX <- c(lower = log(1e-4), upper = log(0.5))

fit_path <- function(id, model) file.path(MC, "fits", sprintf("%s__%s.rds", model, id))

# The task row of the runner for a data set and a model (K0a: tasks_s3_K0a, config K0a; default: tasks_s3_comp, config A0).
task_row <- function(id, model) {
  file <- file.path(STUDY, "results", "step3", "dev", if (model == "K0a") "tasks_s3_K0a_b1.tsv" else "tasks_s3_comp_b1.tsv")
  t <- utils::read.delim(file, stringsAsFactors = FALSE, check.names = FALSE, na.strings = "NA",
                         colClasses = c(args_hex = "character", extra_hex = "character", oracle = "character",
                                        oracle_file = "character", oracle_sha256 = "character", base = "character",
                                        variant = "character"))
  row <- t[t$dataset_id == id & t$config == MODELS[[model]], , drop = FALSE]
  stopifnot(nrow(row) == 1L)
  row
}

# The fit's own TMB objective (sparse_joint_problem() on the stored data and settings: the chosen history, one value).
# scales = "fixed": log scales mapped off at the fitted values, latent variables at the stored mode (Part 1; as
#   sparse_joint_rebuild() builds it).
# scales = "free": the problem's own map (the three free log scales) and the problem's own initial values (Part 2).
build_objective <- function(fit, scales = c("fixed", "free")) {
  scales <- match.arg(scales)
  problem <- karst:::sparse_joint_problem(fit$data, fit$settings)
  parameters <- problem$parameters
  map <- problem$map
  if (scales == "fixed") {
    stored <- intersect(names(parameters), names(fit$posterior))
    parameters[stored] <- fit$posterior[stored]
    map$log_scale <- factor(rep(NA, length(parameters$log_scale)))
  }
  obj <- TMB::MakeADFun(problem$tmb_data, parameters, map = map, random = problem$random, DLL = "karst",
                        silent = TRUE, inner.control = fit$settings$inner_control)
  list(obj = obj, problem = problem, parameters = parameters, map = map)
}

# The fit's mode as the full parameter vector of `obj` (latent variables at the stored mode; with free scales the
# fitted log scales of the free entries first, as TMB orders them).
mode_vector <- function(fit, built) {
  obj <- built$obj
  par <- obj$env$par
  nm <- names(par)
  out <- par
  for (name in unique(nm)) {
    at <- which(nm == name)
    value <- as.numeric(fit$posterior[[name]])
    if (!is.null(built$map[[name]])) {   # mapped: one value per level (log_scale: the free entries)
      f <- built$map[[name]]
      value <- as.numeric(tapply(value, f, mean))
    }
    stopifnot(length(value) == length(at))
    out[at] <- value
  }
  out
}
