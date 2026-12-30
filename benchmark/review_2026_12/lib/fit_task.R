# One fit of round review_2026_12 (one array task) on a simulated dataset:
#
#   Rscript lib/fit_task.R DATASET_FILE METHOD FIT_BETA MINOBS OUT_ROOT
#
#   DATASET_FILE  data/sim/<simulator>/datasets/<set>/<dataset_id>.rds (relative
#                 to ROUND_HOME, or absolute)
#   METHOD        karst | karst_pairwise | karst_state_space | alfak_dev | alfak_main
#   FIT_BETA      "true" (the dataset's simulated rate; the mean rate for
#                 per-chromosome rates) or a number (e.g. 5e-5)
#   MINOBS        semicolon-separated, e.g. "10" or "10;5;20" (the first is the
#                 one the common view's predictions use)
#   OUT_ROOT      fits root; the fit goes to OUT_ROOT/<set>/<method>__b<rate>/<dataset_id>/
#
# Skips a fit whose run.Rds exists. Settings: lib/methods.R.
args <- commandArgs(trailingOnly = TRUE)
home <- Sys.getenv("ROUND_HOME")
source(file.path(home, "lib", "methods.R"))
file <- args[[1L]]; method <- args[[2L]]; fit_beta <- args[[3L]]
minobs <- as.numeric(strsplit(args[[4L]], ";")[[1L]]); out_root <- args[[5L]]
if (!startsWith(file, "/")) file <- file.path(home, file)
d <- readRDS(file)
beta <- if (fit_beta == "true") d$beta else as.numeric(fit_beta)
out_dir <- file.path(out_root, d$set, sprintf("%s__b%s", method, format(beta, scientific = TRUE)), d$dataset_id)
if (file.exists(file.path(out_dir, "run.Rds"))) { cat("exists:", out_dir, "\n"); quit(status = 0L) }
paper <- startsWith(d$design, "P-")
settings <- list(n0 = if (paper) 2e5 else 5e4, nb = if (paper) 2e7 else 2e6, pm = beta, minobs = minobs,
                 origin = if (paper) "paper" else "sim", karst_args = list(), dataset_id = d$dataset_id,
                 fit_beta = fit_beta)
ok <- rv_fit_method(d$counts, method, settings, out_dir, nodes = d$nodes$karyotype)
run <- readRDS(file.path(out_dir, "run.Rds"))
cat(sprintf("%s %s: %s in %.0f s, peak %.0f MB %s\n", d$dataset_id, method, run$status, run$seconds,
            run$peak_mb, if (is.na(run$message)) "" else run$message))
