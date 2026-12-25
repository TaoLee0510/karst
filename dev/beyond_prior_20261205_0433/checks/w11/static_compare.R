# W1.1: static comparison of two source trees: which top-level objects of
# R/*.R differ, and which files of src/ differ. Loads no karst.
#
#   Rscript checks/w11/static_compare.R <tree_a> <tree_b> <out.txt>
args <- commandArgs(TRUE)
a <- args[[1L]]; b <- args[[2L]]
objects <- function(tree) {
  out <- list()
  for (file in list.files(file.path(tree, "R"), pattern = "[.]R$", full.names = TRUE)) {
    for (expr in parse(file, keep.source = FALSE)) {
      if (is.call(expr) && identical(expr[[1L]], as.name("<-")) && is.name(expr[[2L]])) {
        out[[as.character(expr[[2L]])]] <- paste(deparse(expr[[3L]]), collapse = "\n")
      }
    }
  }
  out
}
oa <- objects(a); ob <- objects(b)
common <- intersect(names(oa), names(ob))
changed <- common[!vapply(common, function(n) identical(oa[[n]], ob[[n]]), logical(1))]
src <- function(tree) {
  files <- list.files(file.path(tree, "src"), pattern = "[.](h|cpp)$|^Makevars")
  stats::setNames(unname(tools::md5sum(file.path(tree, "src", files))), files)
}
sa <- src(a); sb <- src(b)
src_changed <- names(sa)[sa != sb[names(sa)]]
lines <- c(sprintf("Static comparison of %s (a) and %s (b), %s", a, b, format(Sys.time(), "%Y-%m-%d %H:%M:%S")),
           sprintf("Top-level objects of R/*.R: %d in a, %d in b; unchanged %d; changed %d; only in b %d; only in a %d",
                   length(oa), length(ob), length(common) - length(changed), length(changed),
                   length(setdiff(names(ob), names(oa))), length(setdiff(names(oa), names(ob)))),
           paste("changed:", paste(sort(changed), collapse = ", ")),
           paste("only in b:", paste(sort(setdiff(names(ob), names(oa))), collapse = ", ")),
           paste("only in a:", paste(sort(setdiff(names(oa), names(ob))), collapse = ", ")),
           sprintf("src/: %d source files; changed: %s", length(sa), if (length(src_changed)) paste(src_changed, collapse = ", ") else "none"),
           sprintf("NAMESPACE identical: %s", identical(readLines(file.path(a, "NAMESPACE")), readLines(file.path(b, "NAMESPACE")))))
writeLines(lines, args[[3L]])
cat(lines, sep = "\n")
