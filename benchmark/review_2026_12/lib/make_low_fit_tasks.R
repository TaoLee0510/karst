# Build the L3a or L3b fit roster from the low-rate design overlay.
# Rscript lib/make_low_fit_tasks.R OUT_DIR core|paper SIMULATOR
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 3L, args[[2L]] %in% c("core", "paper"), args[[3L]] %in% c("abm_karst", "abm_alfak"))
out <- args[[1L]]
is_paper <- args[[2L]] == "paper"
sim <- args[[3L]]
if (is_paper && sim != "abm_alfak") stop("the approved paper-design extension uses alfak's ABM simulator")
home <- Sys.getenv("ROUND_HOME")
design <- file.path(home, "data", "sim", "design", "low_rate")
set_name <- if (is_paper) "U3lowPaper" else "U3"
original <- utils::read.delim(file.path(design, "datasets.tsv"), stringsAsFactors = FALSE)
ds <- original[original$set == set_name & original$simulator == sim, ]
stopifnot(nrow(ds) > 0L, all(ds$split == "explore"), !anyDuplicated(ds$dataset_id))
ds$file <- file.path("data", "sim", sim, "datasets", ds$set, paste0(ds$dataset_id, ".rds"))
expected <- nrow(ds)
has_data <- file.exists(file.path(home, ds$file))
dir.create(out, recursive = TRUE, showWarnings = FALSE)
utils::write.table(ds[!has_data, ], file.path(out, "datasets_without_files.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
ds <- ds[has_data, ]
stopifnot(nrow(ds) > 0L)
methods <- c("karst", "alfak_dev", if (!is_paper) "alfak_main")
roster <- do.call(rbind, lapply(methods, function(m) {
  a <- ds[c("file", "set", "dataset_id", "design", "rate_condition")]
  a$method <- m
  rbind(transform(a, fit_beta = "true"), transform(a, fit_beta = "5e-5"))
}))
rates <- c(r5 = 2.5e-5, r6 = 1.25e-5)
roster$beta <- ifelse(roster$fit_beta == "true", unname(rates[roster$rate_condition]), 5e-5)
roster$minobs <- 10L
roster$out_root <- file.path(home, "fits")
multi <- grepl("(_all(-salehi)?$|n8g6$)", roster$design)
roster$tier <- ifelse(roster$method == "alfak_dev",
                       if (is_paper) ifelse(multi, "huge", "big") else ifelse(multi, "big", "mid"),
                       ifelse(multi, "mid", "small"))
beta_label <- vapply(roster$beta, format, character(1), scientific = TRUE)
done <- file.exists(file.path(roster$out_root, roster$set, sprintf("%s__b%s", roster$method, beta_label),
                              roster$dataset_id, "run.Rds"))
write <- function(x, path) utils::write.table(x, path, sep = "\t", row.names = FALSE, quote = FALSE)
write(roster[, c("file", "set", "dataset_id", "method", "beta", "minobs", "out_root", "tier")], file.path(out, "fit_roster.tsv"))
for (m in methods) for (tier in unique(roster$tier[roster$method == m])) {
  tab <- roster[roster$method == m & roster$tier == tier & !done, c("file", "method", "fit_beta", "minobs", "out_root")]
  write(tab, file.path(out, sprintf("fit_%s__%s.tsv", m, tier)))
}
cat(expected, "planned sets;", nrow(ds), "dataset files;", nrow(roster), "fits,", sum(!done), "remaining\n")
print(with(roster[!done, ], table(method, tier)))
