#!/usr/bin/env Rscript
# X1 of dev/realdata/extend/PLAN.md: the extended list E of one Salehi
# trajectory, from its input alone: the original list (alfak's rule, as
# as_alfak(): frequent karyotypes with >= 10 cells over both time points, their
# one-step neighbours, and those neighbours' neighbours), every karyotype
# observed at either input time point, and their neighbours within two steps
# (one chromosome +-1 per step, no copy number below 1). Each member's distance
# class to the parent sample (0, 1, 2, >2) by the same steps.
#   Rscript dev/realdata/extend/extend_list.R TASK_FILE ID [one_step_rare]
# With "one_step_rare" (the PLAN's fallback): karyotypes seen in one cell only
# are extended by one step.
# Output: DEV_RESULTS/realdata/extend/lists/<variant>/<id>.rds
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "realdata", "R", "realdata.R"))
rd_load_karst()
args <- commandArgs(TRUE)
task <- dev_task_row(args[[1]], args[[2]])
variant <- if (length(args) >= 3L && args[[3]] == "one_step_rare") "one_step_rare" else "two_step"
out_file <- file.path(dev_results, "realdata", "extend", "lists", variant, paste0(task$id, ".rds"))
if (file.exists(out_file)) quit(save = "no")
setwd(file.path(dev_repo, "benchmark", "paper"))
Sys.setenv(BENCH_RESULTS = file.path(dev_results, "realdata", "extend", "bench_unused"))
for (f in list.files("R", full.names = TRUE)) source(f)
paths <- bench_paths()
nbr <- karst:::alfak_neighbours
started <- proc.time()[["elapsed"]]
yi <- salehi_input(task$id, ends = TRUE, paths)
x <- as.matrix(yi$x)
canon <- function(v) karst:::format_karyotypes(karst:::parse_karyotypes(v))
rownames(x) <- canon(rownames(x))
observed <- rownames(x)[rowSums(x) > 0]
fq <- rownames(x)[rowSums(x) >= 10]
nn <- nbr(fq)
original <- unique(c(fq, nn, nbr(nn)))
if (variant == "two_step") {
  one <- nbr(observed)
  extended_obs <- unique(c(observed, one, nbr(one)))
} else {
  rare <- observed[rowSums(x[observed, , drop = FALSE]) == 1]
  common <- setdiff(observed, rare)
  one_c <- nbr(common)
  extended_obs <- unique(c(observed, nbr(rare), one_c, nbr(one_c)))
}
E <- unique(c(original, extended_obs))
parent <- rownames(x)[x[, ncol(x)] > 0]
p1 <- nbr(parent)
p2 <- nbr(p1)
dist_class <- ifelse(E %in% parent, "0", ifelse(E %in% p1, "1", ifelse(E %in% p2, "2", ">2")))
dev_save_rds(list(id = task$id, variant = variant, E = E, in_original = E %in% original, observed = E %in% observed,
                  dist_class = dist_class, n_observed = length(observed), n_parent = length(parent),
                  n_fq = length(fq), n_original = length(original), n_E = length(E),
                  seconds = proc.time()[["elapsed"]] - started),
             out_file)
cat(task$id, variant, "observed", length(observed), "original", length(original), "E", length(E), "\n")
