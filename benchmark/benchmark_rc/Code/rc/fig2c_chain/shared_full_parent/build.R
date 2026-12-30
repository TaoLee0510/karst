# Step `sfp_build`: compile the analysis-only ABM input loader once.
#
#   Rscript shared_full_parent/build.R -
#
# abm_input_lookup.cpp (this folder, read only) is alfakR dev2 f93b2d2's
# src/abm_core.cpp (git f93b2d28550d8a39a9cfff22edf53cf4a50c875a, blob
# e179c7aa703b095f2cdf0dfd0b86989f649cc4d7, sha256
# 8bf1d368fff620136b0bebefb195a322d56eba169a0fb7c25fe932d8f3543cad) with the
# replacements of prepare_abm_source.py; its sha256 must equal
# LOADER_SHA256 below (prepare_abm_source.py prints both). The file is copied into
# shared_full_parent/cpp_cache/ (under RC_RESULTS) and compiled there with
# Rcpp::sourceCpp(cacheDir = that folder); cpp_driver.txt names the generated
# R driver that simulate.R sources (it loads the compiled library without
# recompiling). A smoke test compares the compiled simulator with the image's
# stock alfakR:::run_karyotype_abm on a small map (seeds 1 and 2): the counts
# must be identical.

chain_dir <- dirname(dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1]))))
source(file.path(chain_dir, "R", "common.R"))
step <- "sfp_build"
here <- file.path(chain_dir, "shared_full_parent")
LOADER_SHA256 <- "88b300ec8e4fa4cc26aa980f5aab018a96b47c184643750f2a829b8b1f11f054"
code_inputs <- file.path(here, "abm_input_lookup.cpp")
if (!file.exists(code_inputs)) stop("missing in Code: ", code_inputs, call. = FALSE)
cache <- file.path(F2C$sfp, "cpp_cache")
outputs <- file.path(F2C$sfp, "cpp_driver.txt")
f2c_skip_if_done(step)

have <- f2c_file_sha256(code_inputs[1])
if (!identical(have, LOADER_SHA256))
  stop("abm_input_lookup.cpp sha256 ", have, " differs from the recorded ", LOADER_SHA256, call. = FALSE)
unlink(cache, recursive = TRUE)
dir.create(file.path(cache, "src"), recursive = TRUE)
copy <- file.path(cache, "src", "abm_input_lookup.cpp")
stopifnot(file.copy(code_inputs[1], copy))
env <- new.env()
Rcpp::sourceCpp(copy, cacheDir = cache, rebuild = TRUE, env = env)
driver <- list.files(cache, pattern = "^abm_input_lookup[.]cpp[.]R$", recursive = TRUE, full.names = TRUE)
if (length(driver) != 1L) stop("expected one generated driver in ", cache, ", found ", length(driver), call. = FALSE)

# Smoke test against the stock simulator of the image.
# 30 distinct karyotypes: chromosomes 1-20 at 2 copies, the last two over a 6 x 5 grid
grid <- expand.grid(c21 = 1:6, c22 = 1:5)
keys <- karst:::format_karyotypes(cbind(matrix(2L, nrow(grid), 20), as.matrix(grid)))
stopifnot(!anyDuplicated(keys))
rates <- seq(0.2, 0.9, length.out = length(keys))
init <- stats::setNames(as.list(rep(500, 3)), keys[1:3])
run <- function(f, seed) f(initial_population_r = init, fitness_map_r = stats::setNames(as.list(rates), keys),
                           p_missegregation = 5e-3, dt = 0.1, n_steps = 100L, max_population_size = 1e5,
                           culling_survival_fraction = 0.01, record_interval = 10L, seed = seed,
                           grf_centroids = matrix(numeric(0), 0, 0), grf_lambda = NA_real_)
for (s in 1:2) {
  if (!identical(run(env$run_karyotype_abm, s), run(alfakR:::run_karyotype_abm, s)))
    stop("the compiled loader differs from the stock simulator on the smoke test (seed ", s, ")", call. = FALSE)
}
tmp <- f2c_tmp(outputs)
writeLines(normalizePath(driver), tmp)
stopifnot(file.rename(tmp, outputs))
f2c_mark_done(step, character(0), outputs)
cat("compiled:", driver, "\n")
