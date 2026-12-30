# Check the native alfak-main matrix-dimension failures against the original inputs.
# Rscript wp4_robustness/35_alfak_main_fit_failures.R FIT_ROSTER OUTPUT_TSV U0 U2
suppressPackageStartupMessages(library(data.table))
args <- commandArgs(trailingOnly = TRUE)
home <- Sys.getenv("ROUND_HOME")
stopifnot(length(args) >= 3L, Sys.getenv("ALFAK") == "main")
sets <- args[-seq_len(2L)]
roster <- fread(args[[1L]])[method == "alfak_main" & set %in% sets]
simulator <- unique(sub("__.*$", "", roster$dataset_id))
stopifnot(length(simulator) == 1L, !anyDuplicated(roster$dataset_id), all(sets %in% roster$set))

root <- file.path(home, "scores", "sim", "landscapes")
fits <- rbindlist(lapply(file.path(root, sprintf("fits_%s_%s.tsv", simulator, sets)), fread))
failure <- fits[method == "alfak_main" & fit_status == "failed" & fit_message == "non-numeric matrix extent"]
failure <- roster[, .(dataset_id, file)][failure, on = "dataset_id"]
stopifnot(nrow(failure) > 0L, !anyNA(failure$file))

frequency <- function(path) {
  d <- readRDS(path)
  totals <- rowSums(d$counts)
  list(main_frequent = sum(totals > 10), dev_frequent = sum(totals >= 10), timepoints = ncol(d$counts))
}
failure <- cbind(failure, rbindlist(lapply(failure$file, frequency)))
failure[, exact_recheck := NA_character_]

for (set_name in unique(failure[main_frequent == 1L, set])) {
  i <- which(failure$set == set_name & failure$main_frequent == 1L)[1L]
  d <- readRDS(failure$file[i])
  paper <- startsWith(d$design, "P-")
  scratch <- tempfile("alfak_main_matrix_")
  stack <- character()
  result <- tryCatch(withCallingHandlers(suppressWarnings(alfakR::alfak(
    list(x = data.frame(d$counts, check.names = FALSE), dt = 1), scratch,
    passage_times = as.numeric(colnames(d$counts)), minobs = 10, nboot = 45,
    n0 = if (paper) 2e5 else 5e4, nb = if (paper) 2e7 else 2e6, pm = failure$fit_beta[i])),
    error = function(e) stack <<- vapply(sys.calls(), function(call) deparse1(call[[1L]]), "")),
    error = conditionMessage)
  unlink(scratch, recursive = TRUE)
  stopifnot(identical(result, failure$fit_message[i]), "compute_dx_dt" %in% stack)
  failure[i, exact_recheck := "Single-row normalization dropped matrix dimensions"]
}

fwrite(failure, args[[2L]], sep = "\t", na = "NA")
print(failure[, .(cases = .N, exact_rechecks = sum(!is.na(exact_recheck))),
              by = .(simulator, set, main_frequent)])
