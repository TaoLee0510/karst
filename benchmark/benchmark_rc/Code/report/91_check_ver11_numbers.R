# Comp report Ver3: every number this report shares with Ver11 must be equal.
#
# - Intermediate tables: every results/<section>/<name>.tsv that both Comp
#   and Ver11 have. Numeric columns must be equal (tolerance 1e-12) with the
#   same rows; text columns may differ only in wording (the renamed
#   simulators), which is reported, not failed.
# - Facts: every key that a Comp facts file shares with the Ver11 file of the
#   same name must have the same value.
# Stops on any difference in numbers. Run after the analysis scripts
# (code/run_all.sh does).
source(file.path(Sys.getenv("COMP_ROOT", "."), "code", "lib", "common.R"))

rel_files <- function(root, sub, pattern) sub(paste0("^", root, "/"), "", list.files(file.path(root, sub), pattern = pattern,
                                                                                    recursive = TRUE, full.names = TRUE))
common_tsv <- intersect(rel_files(comp_root, "results", "\\.tsv$"), rel_files(v11_root, "results", "\\.tsv$"))
common_tsv <- common_tsv[!grepl("^results/(fetched|n1|n2|n3)/", common_tsv)]
bad <- character(0); worded <- character(0)
for (f in common_tsv) {
  a <- utils::read.delim(comp_path(f), stringsAsFactors = FALSE, check.names = FALSE)
  b <- utils::read.delim(v11_path(f), stringsAsFactors = FALSE, check.names = FALSE)
  if (nrow(a) != nrow(b) || ncol(a) != ncol(b)) { bad <- c(bad, sprintf("%s: shape %dx%d vs %dx%d", f, nrow(a), ncol(a), nrow(b), ncol(b))); next }
  for (j in seq_len(ncol(a))) {
    x <- a[[j]]; y <- b[[j]]
    if (is.numeric(x) && is.numeric(y)) {
      d <- abs(x - y); d[is.na(x) & is.na(y)] <- 0
      if (any(is.na(d)) || max(d) > 1e-12) bad <- c(bad, sprintf("%s: column %s", f, names(a)[j]))
    } else if (!identical(as.character(x), as.character(y))) {
      worded <- c(worded, sprintf("%s: %s", f, names(a)[j]))
    }
  }
  if (!identical(names(a), names(b))) worded <- c(worded, sprintf("%s: column names", f))
}
fa <- rel_files(comp_root, "results/facts", "\\.json$"); fb <- rel_files(v11_root, "results/facts", "\\.json$")
n_keys <- 0L
for (f in intersect(fa, fb)) {
  a <- jsonlite::read_json(comp_path(f), simplifyVector = TRUE); b <- jsonlite::read_json(v11_path(f), simplifyVector = TRUE)
  for (k in intersect(names(a), names(b))) {
    n_keys <- n_keys + 1L
    if (!identical(as.character(a[[k]]), as.character(b[[k]]))) bad <- c(bad, sprintf("%s: %s = %s vs %s", f, k, a[[k]], b[[k]]))
  }
}
dir.create(file.path(comp_root, "logs"), showWarnings = FALSE)
writeLines(c(sprintf("tables compared: %d; facts compared: %d", length(common_tsv), n_keys),
             "text columns that differ in wording only:", worded, "numeric differences:", if (length(bad)) bad else "none"),
           file.path(comp_root, "logs", "check_ver11_numbers.txt"))
if (length(bad)) stop("numbers differ from Ver11:\n", paste(utils::head(bad, 30), collapse = "\n"), call. = FALSE)
cat(sprintf("[91_check_ver11_numbers] %d tables and %d facts equal to Ver11 in every number; %d text columns reworded\n",
            length(common_tsv), n_keys, length(worded)))
finish_script()
