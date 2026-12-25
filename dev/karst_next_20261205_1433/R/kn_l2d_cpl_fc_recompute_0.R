# Header-only reader and the dev-row reader for L2D_C.F11 (copies of l2d_header / l2d_read_dev_tsv of kn_l2d_lib_Ver3.R)
source("R/kn_split_guard.R")
kn_split_guard_start()
l2d_header <- function(f) {
  stopifnot(kn_split_guard_active())
  con <- if (grepl("\\.gz$", f)) gzfile(f, "rt") else file(f, "rt")
  on.exit(close(con))
  strsplit(readLines(con, n = 1L), "\t", fixed = TRUE)[[1L]]
}
l2d_read_dev_tsv <- function(f, colClasses = NULL) {
  stopifnot(kn_split_guard_active())
  hd <- l2d_header(f)
  if (is.null(colClasses)) { colClasses <- rep(NA_character_, length(hd)); names(colClasses) <- hd
    idc <- hd[grepl("(^|_)(id|seed|base|key|dataset|population|label)$|^base|^dataset|^population|^key$|^seed$", hd)]
    colClasses[intersect(hd, idc)] <- "character" }
  con <- if (grepl("\\.gz$", f)) gzfile(f, "rt") else file(f, "rt")
  on.exit(close(con))
  x <- utils::read.delim(con, stringsAsFactors = FALSE, quote = "", comment.char = "", na.strings = "NA", colClasses = colClasses)
  if (!("split" %in% names(x))) stop("no split column")
  kn_dev_rows(x)
}
