curtis_cultures <- c("D2C2_R1", "D2C2_R3", "D2C2_R2", "D1C3")
curtis_versions <- c("own09", "clone", "own05")
curtis_methods <- c("karst", "alfak_dev", "alfak_main")
curtis_minobs <- c(5L, 10L, 20L)
curtis_beta <- 5e-5

curtis_inputs <- function() file.path(Sys.getenv("ROUND_HOME"), "data", "real", "curtis")
curtis_read <- function(culture, version) {
  stopifnot(culture %in% curtis_cultures, version %in% curtis_versions)
  t <- utils::read.delim(file.path(curtis_inputs(), paste0(culture, "__", version, ".tsv")), check.names = FALSE,
                         row.names = "karyotype")
  x <- as.matrix(t)
  storage.mode(x) <- "double"
  stopifnot(ncol(x) == 2L, all(is.finite(x)), all(x >= 0), all(colSums(x) > 0), all(rowSums(x) > 0),
            all(lengths(strsplit(rownames(x), ".", fixed = TRUE)) == 22L), all(is.finite(as.numeric(colnames(x)))))
  x
}

curtis_population <- function(culture) {
  p <- utils::read.delim(file.path(curtis_inputs(), paste0(culture, "__passages.tsv")))
  valid <- function(x) x[is.finite(x) & x > 0]
  n0 <- round(stats::median(valid(p$seeded)))
  nb <- round(stats::median(valid(p$total_viable)))
  stopifnot(is.finite(n0), is.finite(nb), n0 > 0, nb > n0)
  data.frame(culture = culture, n0 = n0, nb = nb, passage_rows = nrow(p), post_thaw_rows = sum(p$thawed),
             seeded_rows = length(valid(p$seeded)), total_rows = length(valid(p$total_viable)))
}

curtis_fit_dir <- function(culture, version, method, minobs, root = file.path(Sys.getenv("ROUND_HOME"), "fits", "curtis")) {
  file.path(root, culture, version, method, paste0("m", minobs))
}
