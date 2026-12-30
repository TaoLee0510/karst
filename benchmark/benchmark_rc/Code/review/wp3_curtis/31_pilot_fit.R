# One Curtis two-time-point fit at a fixed threshold and rate.
# Rscript wp3_curtis/31_pilot_fit.R CULTURE VERSION METHOD MINOBS [PILOT_ROOT]
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) %in% c(4L, 5L))
home <- Sys.getenv("ROUND_HOME")
source(file.path(home, "wp3_curtis", "pilot_lib.R"))
source(file.path(home, "lib", "methods.R"))
culture <- args[[1L]]; version <- args[[2L]]; method <- args[[3L]]; minobs <- as.integer(args[[4L]])
stopifnot(method %in% curtis_methods, minobs %in% curtis_minobs)
out <- if (length(args) == 5L) curtis_fit_dir(culture, version, method, minobs, args[[5L]]) else
  curtis_fit_dir(culture, version, method, minobs)
file <- file.path(out, "run.Rds")
if (file.exists(file)) quit(save = "no")
x <- curtis_read(culture, version)
p <- curtis_population(culture)
settings <- list(origin = "real", n0 = p$n0, nb = p$nb, pm = curtis_beta, minobs = minobs,
                 karst_args = list(min_cn = 1), dataset_id = paste(culture, version, sep = "__"))
rv_fit_method(x, method, settings, out)
run <- readRDS(file)
cat(sprintf("Curtis %s %s %s m%d: %s in %.2f s (peak %.1f MB)\n", culture, version, method, minobs,
            run$status, run$seconds, run$peak_mb))
