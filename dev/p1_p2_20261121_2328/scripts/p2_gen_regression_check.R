# Generator regression: datasets regenerated for dev_L01 (seed 71001) against
# the copied development inputs (counts and truth centroids).
#   Rscript scripts/p2_gen_regression_check.R GEN_DIR
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
gen <- commandArgs(TRUE)[[1]]
for (f in list.files(file.path(gen, "datasets"), full.names = TRUE)) {
  a <- readRDS(f); b <- readRDS(file.path(run_code, "inputs", "devbench", "datasets", basename(f)))
  same_counts <- identical(dim(a$counts), dim(b$counts)) && isTRUE(all.equal(a$counts, b$counts, check.attributes = TRUE))
  cat(basename(f), " seed", a$seed, b$seed, " counts identical:", same_counts,
      " centroids identical:", identical(a$truth$centroids, b$truth$centroids), "\n")
}
