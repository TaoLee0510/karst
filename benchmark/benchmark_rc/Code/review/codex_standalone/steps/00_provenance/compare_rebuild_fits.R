# Compare fitted landscape means by karyotype and report all tolerance failures.
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) %in% c(5L, 6L))
source(args[[1L]])
historical <- args[[2L]]
rebuilt <- args[[3L]]
id <- args[[4L]]
destination <- args[[5L]]
stopifnot(!file.exists(destination))
methods <- if (length(args) == 6L) args[[6L]] else names(rebuild_build)
stopifnot(all(methods %in% names(rebuild_build)))

compare <- function(method) {
  rel <- file.path("U1", paste0(method, "__b5e-05"), id, "minobs_10", "landscape.Rds")
  a <- readRDS(file.path(historical, rel))
  b <- readRDS(file.path(rebuilt, rel))
  stopifnot(!anyDuplicated(a$k), !anyDuplicated(b$k), setequal(a$k, b$k))
  b <- b[match(a$k, b$k), , drop = FALSE]
  stopifnot(identical(is.finite(a$mean), is.finite(b$mean)))
  keep <- is.finite(a$mean)
  stopifnot(any(keep))
  expected <- a$mean[keep]
  delta <- abs(b$mean[keep] - expected)
  limit <- rebuild_tolerance$absolute + rebuild_tolerance$relative * abs(expected)
  data.frame(method = method, matched_states = nrow(a), finite_states = sum(keep),
             states_exceeding_tolerance = sum(delta > limit), max_abs_delta = max(delta),
             rmse = sqrt(mean(delta^2)), absolute_tolerance = rebuild_tolerance$absolute,
             relative_tolerance = rebuild_tolerance$relative, pass = all(delta <= limit))
}

result <- do.call(rbind, lapply(methods, compare))
write.table(result, destination, sep = "\t", row.names = FALSE, quote = FALSE)
print(result, row.names = FALSE)
if (!all(result$pass)) quit(status = 2L)
