# A stored subset of inputs against the same files regenerated in this run:
# every file of SUBSET_DIR must exist under FULL_DIR (same name) and be equal
# by rc_compare() (Code/common/repro.R). Character values that are paths of a
# results root are compared after mapping the roots to one placeholder: the
# as-run roots (OLD_ROOTS, ":"-separated) and this run's (NEW_ROOT).
#
#   Rscript Code/common/compare_subset.R SUBSET_DIR FULL_DIR OUT_TSV NEW_ROOT [OLD_ROOTS]
# Used for C3 step 0, which reads stored subsets of the v7 simulations and the
# own benchmark's datasets (Data/rc/dispersion_gate_step0) while C8a and B1
# regenerate them. Exits 1 if any file is missing or differs.
args <- commandArgs(trailingOnly = TRUE)
subset_dir <- args[[1L]]; full_dir <- args[[2L]]; out <- args[[3L]]; new_root <- args[[4L]]
old_roots <- if (length(args) >= 5L) strsplit(args[[5L]], ":", fixed = TRUE)[[1L]] else character(0)
for (d in c(subset_dir, full_dir)) if (!dir.exists(d)) stop("folder does not exist: ", d, call. = FALSE)
files <- sort(list.files(subset_dir, pattern = "\\.[Rr]ds$"))
if (!length(files)) stop("no files in ", subset_dir, call. = FALSE)
roots <- unique(c(old_roots, new_root))
roots <- roots[nzchar(roots)]
normalise <- function(x) {
  if (is.character(x)) {
    for (r in roots) x <- gsub(paste0(sub("/$", "", r), "/"), "<ROOT>/", x, fixed = TRUE)
    return(x)
  }
  if (is.list(x) && !is.data.frame(x)) { a <- attributes(x); x <- lapply(x, normalise); attributes(x) <- a; return(x) }
  if (is.data.frame(x)) { for (j in seq_along(x)) x[[j]] <- normalise(x[[j]]); return(x) }
  x
}
rows <- lapply(files, function(f) {
  g <- file.path(full_dir, f)
  if (!file.exists(g)) return(data.frame(file = f, result = "missing", detail = "not regenerated"))
  d <- rc_compare(normalise(readRDS(file.path(subset_dir, f))), normalise(readRDS(g)))
  if (!nrow(d)) return(data.frame(file = f, result = "equal", detail = ""))
  data.frame(file = f, result = "differs", detail = paste(utils::head(paste0(d$path, " [", d$problem, "]"), 10L), collapse = " | "))
})
res <- do.call(rbind, rows)
dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
utils::write.table(res, out, sep = "\t", quote = FALSE, row.names = FALSE)
cat(sprintf("%d files: %d equal, %d differ, %d missing -> %s\n", nrow(res), sum(res$result == "equal"),
            sum(res$result == "differs"), sum(res$result == "missing"), out))
if (any(res$result != "equal")) { print(utils::head(res[res$result != "equal", ], 20), row.names = FALSE); quit(status = 1L) }
