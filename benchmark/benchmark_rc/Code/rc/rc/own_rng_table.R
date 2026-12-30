# benchmark_rc: seed records of the own benchmark's ALFA-K fits (B1 main and
# far tables, B2 rate grid, review WP5 L2; DECISIONS.md 2026-12-04 12:52). These
# fits keep only their predictions (<dataset>__<method>.rds); alfak's own files
# were removed after each fit, so the record is a table beside the fits folder.
# stt_run_method() (benchmark/sparse_two_timepoint/methods.R) keys each fit by
# its identity and calls rc_set_seed("alfak/<method name or alfak>") just
# before alfakR::alfak(); this script makes the same key and seed for every
# ALFA-K result file in FITS_DIR:
#   key  = own_fit | dataset | alfak | minobs | fitted rate | deparse(arguments)
#   seed = rc_seed_of(benchmark_rc | key | stage), kinds Mersenne-Twister, Inversion, Rejection
# The fitted rate is the result's beta_fitted (rate grids) or the dataset's
# rate. RNGkind(kind); set.seed(seed) just before the same alfakR::alfak() call
# reproduces the fit.
#   Rscript rc/own_rng_table.R FITS_DIR OUT_TSV        (STT_DATA_DIR: the datasets)
args <- commandArgs(TRUE)
stopifnot(length(args) == 2L)
script_dir <- file.path(Sys.getenv("RC_HOME"), "Code", "rc", "own", "benchmark", "sparse_two_timepoint")
for (part in c("landscape.R", "config.R", "generate.R", "methods.R", "score.R")) source(file.path(script_dir, part))
config <- stt_config(output_dir = tempdir(), data_dir = Sys.getenv("STT_DATA_DIR"))
files <- list.files(args[[1]], pattern = "__.+[.]rds$")
alfak_methods <- names(config$methods)[vapply(config$methods, function(m) identical(m$type, "alfak"), logical(1))]
method_of <- sub("^.*__", "", sub("[.]rds$", "", files))
files <- files[method_of %in% alfak_methods]
cat(length(files), "ALFA-K result files in", args[[1]], "\n")
rows <- lapply(files, function(f) {
  r <- readRDS(file.path(args[[1]], f))
  id <- r$dataset_id %||% sub("__[^_]+.*$", "", f)
  name <- r$method %||% sub("^.*__", "", sub("[.]rds$", "", f))
  method <- config$methods[[name]]
  beta <- r$beta_fitted %||% readRDS(stt_dataset_path(config, id))$beta
  key <- paste("own_fit", id, method$type, if (is.null(method$minobs)) "-" else method$minobs,
               format(beta, digits = 15), paste(deparse(method$arguments), collapse = ""), sep = "|")
  stage <- paste0("alfak/", method$name %||% "alfak")
  data.frame(file = f, dataset_id = id, method = name, minobs = method$minobs, beta = format(beta, digits = 15),
             status = r$status %||% NA_character_, task_key = key, stage = stage,
             seed = rc_seed_of(paste("benchmark_rc", key, stage, sep = "|")),
             kind = "Mersenne-Twister;Inversion;Rejection", stringsAsFactors = FALSE)
})
tab <- do.call(rbind, rows)
dir.create(dirname(args[[2]]), recursive = TRUE, showWarnings = FALSE)
tmp <- paste0(args[[2]], ".tmp", Sys.getpid())
utils::write.table(tab, tmp, sep = "\t", quote = FALSE, row.names = FALSE)
if (!file.rename(tmp, args[[2]])) stop("could not write ", args[[2]])
cat(nrow(tab), "rows ->", args[[2]], "\n")
