# W1.1 gate I2, first part: the model's objective in one build at given
# parameter vectors.
#
#   Rscript checks/w11_objective.R <lib_base|lib_known> <dataset_id>
#
# Run with lib_base first: it defines the points. Run with lib_known second:
# it reads the same points. The two builds are never loaded in one process.
#
# The objective is the template's joint negative log density
# (src/sparse_joint_model.h), built with TMB::MakeADFun() exactly as
# fit_sparse_joint() builds it (problem from sparse_joint_problem(), the same
# map and latent variables), and evaluated at a full parameter vector with
# `objective$env$f(par, order = 0)`, as the package's own convergence check
# evaluates it (sparse_joint_check_scales(), `joint()`). It is not the Laplace
# objective, which searches for an inner mode of its own: at a given vector of
# latent values and scales the joint density is the quantity that must differ
# by the prior terms alone.
#
# Points (the same vectors in both builds; names: zeta, g, coef, theta1 and
# the three free log scales dosage, curvature, residual):
#   P1  the latent values and the scales of the base build's fit
#   P2  P1 moved: every latent value by N(0, 0.05) (coefficients by
#       N(0, 0.1)), fixed seed, and the free log scales set to the logs of
#       0.03, 0.002 and 0.07, so that the dosage and the curvature scale
#       differ clearly and no moved coefficient is near zero
#
# Variants of the problem:
#   lib_base:  base     the fit's stored settings
#   lib_known: unset    the same settings (option unset)
#              drivers  settings + the data set's driver chromosomes
#              three    settings + chromosomes 1, 22 and the data set's first
#                       driver (supplementary: the ends of the index range and
#                       more than one driver)

source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "w11_common.R"))
options(warn = 1)
args <- commandArgs(TRUE)
lib <- args[[1L]]
id <- args[[2L]]
w11_setup(lib)

dataset <- w11_dataset(id)
fit <- w11_read("base_unset", paste0(id, ".rds"))$wrapper$fit
drivers <- dl_driver_chromosomes(dataset)
three <- sort(unique(c(1L, 22L, drivers[[1L]])))

build_objective <- function(settings) {
  problem <- karst:::sparse_joint_problem(fit$data, settings)
  objective <- TMB::MakeADFun(problem$tmb_data, problem$parameters, map = problem$map, random = problem$random,
                              DLL = "karst", silent = TRUE, inner.control = settings$inner_control)
  list(problem = problem, objective = objective)
}
with_drivers <- function(chromosomes) c(fit$settings, list(driver_chromosomes = chromosomes))

variants <- if (lib == "lib_base") list(base = fit$settings) else
  list(unset = fit$settings, drivers = with_drivers(drivers), three = with_drivers(three))

points_path <- file.path(w11_out, "objective", paste0(id, "__points.rds"))
if (lib == "lib_base") {
  built <- build_objective(fit$settings)
  par <- built$objective$env$par
  p1 <- par
  for (name in c("zeta", "g", "coef", "theta1")) {
    value <- as.numeric(fit$posterior[[name]])
    if (sum(names(par) == name) != length(value)) stop("length of ", name)
    p1[names(par) == name] <- value
  }
  p1[names(par) == "log_scale"] <- fit$posterior$log_scale[built$problem$free_scale]
  set.seed(20261204L)
  p2 <- p1 + stats::rnorm(length(p1), 0, ifelse(names(p1) == "coef", 0.1, 0.05))
  p2[names(par) == "log_scale"] <- log(c(0.03, 0.002, 0.07))
  points <- list(P1 = p1, P2 = p2)
  dir.create(dirname(points_path), recursive = TRUE, showWarnings = FALSE)
  saveRDS(points, points_path)
} else {
  points <- readRDS(points_path)
}

out <- lapply(variants, function(settings) {
  built <- build_objective(settings)
  objective <- built$objective
  if (!identical(names(objective$env$par), names(points$P1))) stop("the parameter vectors of the two builds differ")
  list(settings_driver_chromosomes = settings$driver_chromosomes,
       value = vapply(points, function(p) as.numeric(objective$env$f(p, order = 0)), numeric(1)),
       # The same density evaluated in plain doubles, without the AD tape.
       value_double = vapply(points, function(p) as.numeric(objective$env$f(p, order = 0, type = "double")), numeric(1)),
       problem = built$problem[c("tmb_data", "parameters", "map", "random", "free_scale", "template")],
       par_names = names(objective$env$par))
})
for (v in names(out)) cat(sprintf("%-8s %s  P1 %.10f  P2 %.10f\n", v, lib, out[[v]]$value[["P1"]], out[[v]]$value[["P2"]]))
w11_save(list(lib = lib, dataset_id = id, drivers = drivers, three = three, variants = out,
              karst = find.package("karst")),
         "objective", paste0(id, "__", lib, ".rds"))
