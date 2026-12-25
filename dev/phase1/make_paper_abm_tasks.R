#!/usr/bin/env Rscript
# Task table of the ALFA-K paper ABM harness (dev/R/paper_abm.R).
#   Rscript dev/phase1/make_paper_abm_tasks.R METHOD LIB SETS [EXTRA] [SAMPLE]
# SETS, comma-separated:
#   abm_w2      raw/ABM, every simulation, design w2_ends, minobs 5,10,20, pm 5e-5
#   abm_ends    raw/ABM, designs w2/w4/w8_ends, minobs 5,10,20, pm 5e-5
#   misseg      raw/ABM_varyMisseg, designs w2/w4/w8_ends, minobs 10, pm = true rate
# EXTRA: R expression of further fit arguments (see dev/R/paper_abm.R).
# SAMPLE: keep every n-th row (for checks), default 1.
# Simulation ids are listed from PAPER_DATA (run where the data are, e.g. on
# HPC inside the image) or, if that is not readable, from
# dev/phase1/tasks/paper_abm_sims.tsv (written on the first run with data).
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "R", "paper_abm.R"))
dev_paper_source()
a <- commandArgs(TRUE)
method <- a[[1]]; lib <- a[[2]]; sets <- strsplit(a[[3]], ",", fixed = TRUE)[[1]]
extra <- if (length(a) >= 4) a[[4]] else ""
step <- if (length(a) >= 5) as.integer(a[[5]]) else 1L
dir <- file.path(dev_repo, "dev", "phase1", "tasks")
dir.create(dir, recursive = TRUE, showWarnings = FALSE)
cache <- file.path(dir, "paper_abm_sims.tsv")
list_sims <- function(source) {
  raw <- dev_paper_raw(source)
  if (dir.exists(raw)) sub("\\.Rds$", "", list.files(raw, pattern = "\\.Rds$")) else {
    if (!file.exists(cache)) stop("No data in ", raw, " and no ", cache)
    s <- utils::read.delim(cache, stringsAsFactors = FALSE)
    s$dataset[s$source == source]
  }
}
sims <- rbind(data.frame(source = "abm", dataset = list_sims("abm")),
              data.frame(source = "misseg", dataset = list_sims("misseg")))
if (!file.exists(cache)) utils::write.table(sims, cache, sep = "\t", quote = FALSE, row.names = FALSE)
rows <- list()
add <- function(source, designs, minobs, pm_of) {
  ids <- sims$dataset[sims$source == source]
  g <- expand.grid(design = designs, dataset = ids, stringsAsFactors = FALSE)
  data.frame(method = method, lib = lib, source = source, dataset = g$dataset, design = g$design,
             minobs = minobs, pm = vapply(g$dataset, pm_of, numeric(1)), extra = extra, stringsAsFactors = FALSE)
}
s <- bench_settings
for (set in sets) {
  rows[[set]] <- switch(set,
    abm_w2 = add("abm", "w2_ends", paste(s$minobs, collapse = ","), function(id) s$abm$pm),
    abm_ends = add("abm", c("w2_ends", "w4_ends", "w8_ends"), paste(s$minobs, collapse = ","), function(id) s$abm$pm),
    misseg = add("misseg", c("w2_ends", "w4_ends", "w8_ends"), as.character(s$misseg$minobs),
                 function(id) abm_sim_info(id)$pmis),
    stop("Unknown set ", set))
}
tasks <- do.call(rbind, rows)
tasks <- tasks[seq(1L, nrow(tasks), by = step), ]
path <- file.path(dir, sprintf("paper_abm_%s.tsv", method))
utils::write.table(tasks, path, sep = "\t", quote = FALSE, row.names = FALSE)
cat(path, nrow(tasks), "tasks\n")
