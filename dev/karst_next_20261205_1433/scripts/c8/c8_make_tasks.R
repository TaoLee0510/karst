# c8_make_tasks.R -- the C8 task tables: one row per DEVELOPMENT population and per development data set (DESIGN 3.4).
#
#   Rscript scripts/c8/c8_make_tasks.R [--out DIR]
#
# Reads design/tables/populations.tsv and datasets.tsv; keeps split == "development"; the sealed rows are COUNTED and nothing else.
# Writes DIR/tasks_populations.tsv (task, population_id, generator, ...) and DIR/tasks_datasets.tsv (task, dataset_id, ...) with
# their own task numbers (1..n) in table order, so that a Slurm array over a table never meets a sealed row.
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "c8_common.R"))
out <- c8_out_dir()
pops <- c8_read("populations.tsv"); ds <- c8_read("datasets.tsv")
cat(sprintf("populations: %d rows, %d sealed (counted, not read); data sets: %d rows, %d sealed\n", nrow(pops), sum(pops$split == "sealed"), nrow(ds), sum(ds$split == "sealed")))
pd <- pops[pops$split == "development", ]; dd <- ds[ds$split == "development", ]
c8_stop_if_sealed(pd); c8_stop_if_sealed(dd)
pd$rate_set <- kn_rate_set(pd$rate_id)
pd$c8_task <- seq_len(nrow(pd)); pd <- pd[, c("c8_task", setdiff(names(pd), "c8_task"))]
dd$c8_task <- seq_len(nrow(dd)); dd <- dd[, c("c8_task", setdiff(names(dd), "c8_task"))]
dd$landscape_id <- pd$landscape_id[match(dd$population_id, pd$population_id)]
if (anyNA(dd$landscape_id)) stop("a development data set has no development population", call. = FALSE)
c8_write_tsv(pd, file.path(out, "tasks_populations.tsv")); c8_write_tsv(dd, file.path(out, "tasks_datasets.tsv"))
cat(sprintf("development populations %d (%s), data sets %d\n", nrow(pd), paste(names(table(paste(pd$generator, pd$rate_set))), table(paste(pd$generator, pd$rate_set)), collapse = "; "), nrow(dd)))
