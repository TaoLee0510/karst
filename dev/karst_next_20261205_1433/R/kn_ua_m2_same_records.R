# kn_ua_m2_same_records.R -- line UA, module M2, by the main session: are the records of two labels the same but for their provenance (hashes, times, paths, labels)? Prints numbers of records only, and the
# names of fields that differ; no value.   Rscript R/kn_ua_m2_same_records.R OLD_LABEL NEW_LABEL
A <- commandArgs(trailingOnly = TRUE); R <- file.path("results_hpc", "ua", A)
prov <- "(hash|sha|sha256|code|time|sec|seconds|elapsed|date|stamp|host|node_name|job|file|files|path|root|label|manifest|version|session|run|tier|mem|inputs|provenance|^t_)"
strip <- function(x) { if (!is.list(x)) { attributes(x) <- attributes(x)[intersect(names(attributes(x)), c("dim", "dimnames", "names"))]; return(x) }
  n <- names(x); k <- if (is.null(n)) rep(TRUE, length(x)) else !grepl(prov, n, ignore.case = TRUE); x <- as.list(x)[k]; lapply(x, strip) }
diffs <- function(a, b, at = "") { if (identical(a, b)) return(character(0)); if (is.list(a) && is.list(b) && length(a) && identical(names(a), names(b)) && !is.null(names(a))) return(unlist(lapply(names(a), function(n) diffs(a[[n]], b[[n]], paste0(at, "$", n))))); at }
for (d in c("maps", "maps_default", "draws", "draws_default", "forecasts", "forecasts_default", "units_u1", "units_u1_default", "map_units_u1")) {
  f <- list.files(file.path(R[1L], d), pattern = "\\.rds$", recursive = TRUE); g <- list.files(file.path(R[2L], d), pattern = "\\.rds$", recursive = TRUE); b <- intersect(f, g)
  one <- lapply(b, function(z) diffs(strip(readRDS(file.path(R[1L], d, z))), strip(readRDS(file.path(R[2L], d, z)))))
  bad <- lengths(one) > 0L
  cat(sprintf("%-18s records %5d and %5d, in both %5d, content differs %d\n", d, length(f), length(g), length(b), sum(bad)))
  if (any(bad)) print(utils::head(sort(table(unlist(one[bad])), decreasing = TRUE), 8L))
}
cat("SAME RECORDS DONE\n")
