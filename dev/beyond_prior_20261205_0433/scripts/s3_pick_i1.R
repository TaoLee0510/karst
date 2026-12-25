# The identity check I1 of step 3, first row file: comparator fits of lib_s3 that equal their step-1 records. The TB-D A0 and A1 rows carry K1d (unseen_range = TRUE, an output
# option) and the B7b and B7 rows carry an oracle frame; the default model with every step-3 option unset is in the second row file (scripts/s3_pick_i1_default.R). Each must equal its step-1 record
# (identical(), no tolerance, same CPU model; the amended I1 of 2026-12-05 16:43 -- `states` trend and residual are stored with one formula already).
# Rows: A0 and A1 of step 1's ten I1 data sets (17 rows, >= 3 with code 1), the three A1 code-1 rows G2 added (step-1 rows 90, 176, 308 of
# tasks_tbd_base_b1.tsv), and B7b.A0 on five driver data sets (>= 2 with code 1, from the step-1 B7b records) = about 25 fits, all in tasks_s3_comp_b1.tsv.
# Also B7.A0 on two data sets. Writes results/step3/dev/identity/i1_rows.tsv (row, task_id, config, dataset_id, array, output) and i1_command.txt.
#   Rscript scripts/s3_pick_i1.R
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
t1 <- utils::read.delim(file.path(study, "results", "step1", "tasks.tsv"), stringsAsFactors = FALSE)
t3 <- utils::read.delim(file.path(study, "results", "step3", "dev", "tasks_s3_comp_b1.tsv"), stringsAsFactors = FALSE)
base <- utils::read.delim(file.path(study, "results", "step1", "tasks_tbd_base_b1.tsv"), stringsAsFactors = FALSE)
i1 <- utils::read.delim(file.path(study, "results", "step1", "identity", "i1_rows.tsv"), stringsAsFactors = FALSE)
ids <- c(i1$task_id, base$task_id[base$row %in% c(90L, 176L, 308L)])
code_of <- function(o) { x <- readRDS(file.path(study, o)); if (is.null(x$extract)) NA_integer_ else as.integer(x$extract$convergence) }
b7b <- t3[t3$config == "B7b.A0", ]
b7b$code <- vapply(b7b$step1_output, code_of, 0L)
set.seed(20261206, kind = "Mersenne-Twister", sample.kind = "Rejection")
cheap <- function(d) { s <- vapply(d$step1_output, function(o) readRDS(file.path(study, sub("\\.rds$", ".prov.rds", o)))$seconds, 0); d[s < 100, , drop = FALSE] }
c1 <- cheap(b7b[b7b$code %in% 1L, ]); c0 <- cheap(b7b[b7b$code %in% 0L, ])
pick_b7b <- c(sample(c1$task_id, min(3L, nrow(c1))), sample(c0$task_id, 2L))
b7 <- t3[t3$config == "B7.A0", ]; pick_b7 <- sample(cheap(b7)$task_id, 2L)
ids <- unique(c(ids, pick_b7b, pick_b7))
rows <- t3[match(ids, t3$task_id), c("row", "task_id", "config", "dataset_id", "array", "output", "step1_output")]
stopifnot(!anyNA(rows$row))
rows$code_step1 <- vapply(rows$step1_output, code_of, 0L)
rows <- rows[order(rows$row), ]
dir.create(file.path(study, "results", "step3", "dev", "identity"), showWarnings = FALSE)
f <- file.path(study, "results", "step3", "dev", "identity", "i1_rows.tsv")
if (file.exists(f)) stop(f, " exists (never overwritten)", call. = FALSE)
utils::write.table(rows, f, sep = "\t", quote = FALSE, row.names = FALSE)
cmd <- sprintf("sbatch --qos=xxlarge --time=04:00:00 --mem=8G --cpus-per-task=1 --exclude=\"${BP_EXCLUDE}\" -o step3/logs/replay_i1_%%j.out -e step3/logs/replay_i1_%%j.err --wrap \"bash hpc/s3_replay.sh pre/i1 results/step3/dev/tasks_s3_comp_b1.tsv %s\"", paste(rows$row, collapse = " "))
writeLines(cmd, file.path(study, "results", "step3", "dev", "identity", "i1_command.txt"))
cat("I1:", nrow(rows), "fits;", sum(rows$code_step1 == 1L, na.rm = TRUE), "with code 1 in step 1 (A1:", sum(rows$code_step1 == 1L & rows$config == "A1", na.rm = TRUE), ", B7b.A0:", sum(rows$code_step1 == 1L & rows$config == "B7b.A0", na.rm = TRUE), ")\n")
print(table(rows$config)); cat(cmd, "\n")
