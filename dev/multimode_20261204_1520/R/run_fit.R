# Run the multi-start check on one stored fit.
# Rscript R/run_fit.R --fit=<karst_fit.Rds> --id=<id> --out=<result.rds> [--lib=<karst lib>] [--engine=<mm_engine.R>]
args <- commandArgs(trailingOnly = TRUE)
get <- function(name, default = NULL) {
  hit <- grep(paste0("^--", name, "="), args, value = TRUE)
  if (length(hit)) sub(paste0("^--", name, "="), "", hit[[1L]]) else default
}
fit_path <- get("fit")
id <- get("id")
out <- get("out")
lib <- get("lib", Sys.getenv("MM_LIB", "lib"))
engine <- get("engine", Sys.getenv("MM_ENGINE", "R/mm_engine.R"))
if (is.null(fit_path) || is.null(id) || is.null(out)) stop("--fit, --id and --out are required", call. = FALSE)

source(engine)
mm_load_karst(lib)
started <- Sys.time()
fit <- readRDS(fit_path)
result <- tryCatch(mm_check_fit(fit, id), error = function(e) list(id = id, error = conditionMessage(e)))
result$fit_path <- fit_path
result$seconds_total <- as.numeric(difftime(Sys.time(), started, units = "secs"))
result$karst <- list(version = as.character(utils::packageVersion("karst")), lib = normalizePath(lib))
result$r_version <- R.version.string
result$written <- format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z")
dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
tmp <- paste0(out, ".tmp")
saveRDS(result, tmp)
file.rename(tmp, out)

if (!is.null(result$error)) {
  cat("ERROR", id, result$error, "\n")
} else {
  s <- result$stored
  cat(sprintf("%s: latent %d, states %d (major %d), low %d, %.0f s\n", id, result$n_latent, result$n_states,
              result$n_major, result$low_states, result$seconds_total))
  cat(sprintf("stored: L0 %.4f (%s), fit posterior_objective %.4f, J0 %.4f, grad %.2e, min_eigen %.2e, self_return %s, relative_check %.1e\n",
              s$L0, s$L0_source, s$posterior_objective, s$J0, s$grad, s$min_eigen, s$self_return, result$relative_check))
  print(result$flat)
  st <- result$starts
  cat(sprintf("starts: %d, modes found by %d, failed/non-finite %d, not stationary %d, non-PD %d; seconds per start median %.1f max %.1f\n",
              nrow(st), sum(st$is_mode), sum(!is.finite(st$value)),
              sum(is.finite(st$value) & !(st$grad < 1e-6)), sum(is.finite(st$value) & !(st$min_eigen > 0)),
              stats::median(st$seconds), max(st$seconds)))
  print(result$modes, digits = 4)
}
