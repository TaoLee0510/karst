# benchmark_rc (PLAN section 8): C8a v3's regenerated simulations against the
# rc freeze's copy (rc_1.1.4/results_rc/part4_rate_choice/dev_results/realdata/
# noise/v3/sims). The freeze copied these simulations from the original run;
# here they are made again (brc_dev.sh dev_fits truth stage and dev_v3_sims).
# Files that are byte-identical need no check. For every other .rds file the
# two objects are compared element by element; an element may differ only if
# it is in ALLOWED (run time in seconds, which no result reads).
#
#   Rscript rc/v3_sims_compare.R NEW_DIR OLD_DIR OUT_TSV
# Writes OUT_TSV (file, byte_identical, differing elements, verdict) and prints
# the counts. Stops with status 1 if any file is missing on either side or
# differs outside ALLOWED.
args <- commandArgs(TRUE)
new_dir <- args[[1L]]; old_dir <- args[[2L]]; out <- args[[3L]]
ALLOWED <- "seconds"
rel <- function(d) sort(list.files(d, recursive = TRUE, all.files = FALSE))
skip <- function(f) grepl("(^|/)cpp_cache/", f)
fn <- rel(new_dir); fo <- rel(old_dir)
fn <- fn[!skip(fn)]; fo <- fo[!skip(fo)]
only_new <- setdiff(fn, fo); only_old <- setdiff(fo, fn)
files <- intersect(fn, fo)
md5n <- unname(tools::md5sum(file.path(new_dir, files)))
md5o <- unname(tools::md5sum(file.path(old_dir, files)))
rows <- lapply(seq_along(files), function(i) {
  f <- files[i]
  if (identical(md5n[i], md5o[i]))
    return(data.frame(file = f, byte_identical = TRUE, differing = "", verdict = "equal", stringsAsFactors = FALSE))
  if (!grepl("[.]rds$", f))
    return(data.frame(file = f, byte_identical = FALSE, differing = "(not rds)", verdict = "differs",
                      stringsAsFactors = FALSE))
  a <- readRDS(file.path(new_dir, f)); b <- readRDS(file.path(old_dir, f))
  if (!is.list(a) || !is.list(b) || !identical(sort(names(a)), sort(names(b)))) {
    d <- "(structure)"
  } else {
    d <- names(a)[!vapply(names(a), function(n) identical(a[[n]], b[[n]]), logical(1))]
  }
  data.frame(file = f, byte_identical = FALSE, differing = paste(d, collapse = ";"),
             verdict = if (length(d) && all(d %in% ALLOWED)) "equal_except_allowed" else if (!length(d)) "equal" else "differs",
             stringsAsFactors = FALSE)
})
res <- do.call(rbind, rows)
if (length(only_new)) res <- rbind(res, data.frame(file = only_new, byte_identical = FALSE, differing = "",
                                                   verdict = "only_new", stringsAsFactors = FALSE))
if (length(only_old)) res <- rbind(res, data.frame(file = only_old, byte_identical = FALSE, differing = "",
                                                   verdict = "only_old", stringsAsFactors = FALSE))
dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
utils::write.table(res, out, sep = "\t", quote = FALSE, row.names = FALSE)
print(table(res$verdict))
bad <- res[!res$verdict %in% c("equal", "equal_except_allowed"), ]
if (nrow(bad)) { print(utils::head(bad, 20), row.names = FALSE); quit(status = 1L) }
cat(sprintf("v3 sims: %d files, %d byte-identical, %d equal except %s; none missing\n", nrow(res),
            sum(res$byte_identical), sum(res$verdict == "equal_except_allowed"), paste(ALLOWED, collapse = ", ")))
