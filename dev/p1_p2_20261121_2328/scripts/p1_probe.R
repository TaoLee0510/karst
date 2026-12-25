# P1 probe: structure of the Salehi metadata, lineages and inputs (prints only
# summaries; no cell-level output).
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_paper_helpers()
paths <- bench_paths()
meta <- utils::read.csv(paths$salehi_meta, stringsAsFactors = FALSE)
cat("meta columns:", names(meta), "\n"); cat("meta rows:", nrow(meta), "\n")
print(utils::head(meta[, intersect(c("uid", "parent", "timepoint", "PDX_id", "datasetname", "library_ids"), names(meta))], 5))
print(table(meta$PDX_id, useNA = "ifany"))
lin <- readRDS(paths$salehi_lineages)
cat("lineages:", length(lin), "\n"); str(lin[[1]])
files <- list.files(paths$salehi_inputs, pattern = "\\.Rds$")
ids <- sub("\\.Rds$", "", files)
cat("files:", length(files), " in lineages:", sum(ids %in% names(lin)), "\n")
mism <- 0; ex <- NULL
for (id in ids) {
  yi <- readRDS(file.path(paths$salehi_inputs, paste0(id, ".Rds")))
  if (is.null(ex)) { ex <- yi; cat("input fields:", names(yi), " dt:", yi$dt, " cols:", colnames(yi$x), "\n") }
  li <- lin[[id]]
  if (is.null(li) || length(li$ids) != ncol(yi$x)) mism <- mism + 1
  else {
    tpm <- as.numeric(sub("X", "", meta$timepoint[match(li$ids, meta$uid)]))
    if (!isTRUE(all.equal(tpm, as.numeric(colnames(yi$x))))) mism <- mism + 1
  }
}
cat("files whose lineage ids do not match their columns (count, timepoint):", mism, "\n")
