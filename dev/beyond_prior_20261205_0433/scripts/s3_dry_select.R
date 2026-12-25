# Choose the dry-run rows of step 3 (W3.4m): 3 tasks per array, cheap data sets (small step-1 fit seconds), spread over timing a, timing b and a control where the array has
# them; the comparator array adds a code-1 row (step-1 convergence code 1) and K1d rows. Writes results/step3/dev/dry_run/rows.tsv. Rscript scripts/s3_dry_select.R
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
dev <- file.path(study, "results", "step3", "dev")
t3 <- utils::read.delim(file.path(dev, "tasks.tsv"), stringsAsFactors = FALSE, na.strings = "NA", colClasses = c(extra_hex = "character", base = "character"))
t1 <- utils::read.delim(file.path(study, "results", "step1", "tasks.tsv"), stringsAsFactors = FALSE)
defs <- s3_cfg <- NULL; source(file.path(study, "R", "s3_variants.R")); defs <- s3_config_defs()
src <- t1$output[match(paste(t3$dataset_id, defs$base_config[match(t3$config, defs$config)]), paste(t1$dataset_id, t1$config))]
rd <- function(o, f) vapply(o, function(x) { p <- file.path(study, sub("\\.rds$", ".prov.rds", x)); if (file.exists(p)) as.numeric(readRDS(p)[[f]]) else NA_real_ }, 0, USE.NAMES = FALSE)
t3$s <- rd(src, "seconds")
t3$code <- vapply(src, function(x) { r <- readRDS(file.path(study, x)); if (is.null(r$extract)) NA_integer_ else as.integer(r$extract$convergence) }, 0L, USE.NAMES = FALSE)
pick <- function(d, n) head(d[order(d$s), ], n)
out <- list()
add <- function(d) { d$family <- d$array; out[[length(out) + 1L]] <<- d[c("family", "array", "row", "task_id", "config", "dataset_id", "set", "role", "timing", "s", "code")] }
cheap <- function(d, hi = 25) d[is.finite(d$s) & d$s > 2 & d$s < hi, ]
for (a in c("s3_K0a", "s3_K0b", "s3_A0s", "s3_K1a", "s3_K1a_wide")) {
  d <- cheap(t3[t3$array == a & t3$set == "TB-D" & !grepl("B7|A1", t3$config), ])
  add(rbind(pick(d[d$timing == "a" & d$role == "driver", ], 1), pick(d[d$timing == "b" & d$role == "driver", ], 1), pick(d[d$role == "control", ], 1)))
}
# the forms under their other-prior base: one extra row each is covered by K0a..K0c below (B7b, B7) and K1a.A1 (A1 rows) -- 3 per array: keep the rule, but replace the control by an oracle row where useful
for (a in c("s3_K0c")) { d <- cheap(t3[t3$array == a & t3$set == "TB-D" & !grepl("B7", t3$config), ], 12); add(rbind(pick(d[d$timing == "a" & d$role == "driver", ], 1), pick(d[d$timing == "b" & d$role == "driver", ], 1), pick(d[d$role == "control", ], 1))) }
d <- cheap(t3[t3$array == "s3_cal", ], 10); add(pick(d, 3))
c0 <- cheap(t3[t3$array == "s3_comp", ])
code1 <- c0[c0$code %in% 1L & c0$config %in% c("A0", "A1"), ]
add(rbind(pick(code1[code1$config == "A1", ], 1), pick(c0[c0$config == "A0" & c0$set == "TB-D" & c0$timing == "a" & nzchar(c0$extra_hex), ], 1), pick(c0[c0$config == "B7b.A0" & c0$code %in% 1L, ], 1)))
rows <- do.call(rbind, out)
# one K1a-wide row under A1 and one K0a row under B7b are added as extras: the other-prior bases must be seen by the extraction too
ex <- rbind(pick(cheap(t3[t3$config == "K1a.A1", ]), 1), pick(cheap(t3[t3$config == "K0a.B7b", ]), 1), pick(cheap(t3[t3$config == "K0c.B7b", ], 12), 1))
ex$family <- paste0(ex$array, "_extra"); rows <- rbind(rows, ex[names(rows)])
dir.create(file.path(dev, "dry_run"), showWarnings = FALSE)
utils::write.table(rows, file.path(dev, "dry_run", "rows.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(rows[c("family", "row", "config", "dataset_id", "timing", "role", "s", "code")])
