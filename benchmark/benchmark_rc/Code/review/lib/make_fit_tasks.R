# Task tables of the fits on simulated data (PLAN.md, section 7):
#
#   Rscript lib/make_fit_tasks.R OUT_DIR [SIMULATOR] [INHERITED_TASK_DIR]
#
# Reads data/sim/design/{datasets.tsv, landscapes.tsv} and the dataset files
# that exist; writes one table per method into OUT_DIR (columns: the arguments
# of lib/fit_task.R: file, method, fit_beta, minobs, out_root), leaving out fits
# whose run.Rds exists. Sealed U2 datasets are never listed.
#
# Which fits:
#   karst, alfak_dev, alfak_main  every dataset of U0, U1, U2 (explore), U3, U4
#   karst_pairwise, karst_state_space  datasets with more than two time points:
#     U0 paper designs P-w4_all, P-w8_all on L001-L010 of every wavelength;
#     U1 D-*-N4 and D-*-N8 on wavelength 0.8 (L001-L010);
#     U2 C-*-n8g6 on L001-L010 of every family level
#   minobs  10; also 5 and 20 on U0's paper designs of L001-L010 (KARST derives
#     every minobs from one fit; alfak fits once per minobs)
#   rate    the dataset's simulated rate ("true"); U3 r2 and r4 (true 2e-4) also
#     at 5e-5, so that each U3 condition is fitted at the default rate and at
#     the true mean rate
args <- commandArgs(trailingOnly = TRUE)
out <- args[[1L]]
simulator <- if (length(args) >= 2L) args[[2L]] else NULL
if (!is.null(simulator) && !simulator %in% c("abm_alfak", "abm_karst")) stop("unknown simulator: ", simulator)
inherited_dir <- if (length(args) >= 3L) args[[3L]] else NULL
home <- Sys.getenv("ROUND_HOME")
design <- file.path(home, "data", "sim", "design")
ds <- utils::read.delim(file.path(design, "datasets.tsv"), stringsAsFactors = FALSE)
ds <- ds[ds$split != "sealed", ]
if (!is.null(simulator)) ds <- ds[ds$simulator == simulator, ]
ds$file <- file.path("data", "sim", ds$simulator, "datasets", ds$set, paste0(ds$dataset_id, ".rds"))
# benchmark_rc: every dataset of the design must have been simulated; a
# missing file stops the step instead of leaving the dataset out
absent <- !file.exists(file.path(home, ds$file))
if (any(absent)) stop(sum(absent), " dataset files of datasets.tsv are missing, e.g. ", ds$file[absent][1L])
if (!nrow(ds)) stop("no eligible dataset files found", if (!is.null(simulator)) paste0(" for ", simulator))
lnum <- as.integer(sub(".*__L", "", ds$landscape_id))
paper <- startsWith(ds$design, "P-")
ds$minobs <- ifelse(ds$set == "U0" & paper & lnum <= 10L, "10;5;20", "10")
series <- (ds$set == "U0" & ds$design %in% c("P-w4_all", "P-w8_all") & lnum <= 10L) |
  (ds$set == "U1" & grepl("-N[48]$", ds$design) & startsWith(ds$landscape_id, "G-w0p8") & lnum <= 10L) |
  (ds$set == "U2" & grepl("n8g6$", ds$design) & lnum <= 10L)
fits_root <- file.path(home, "fits")
rows <- list()
add <- function(sel, method, fit_beta) {
  if (!any(sel)) return(invisible())
  rows[[length(rows) + 1L]] <<- data.frame(file = ds$file[sel], method = method, fit_beta = fit_beta,
                                           minobs = ds$minobs[sel], out_root = fits_root, set = ds$set[sel],
                                           dataset_id = ds$dataset_id[sel], stringsAsFactors = FALSE)
}
for (m in c("karst", "alfak_dev", "alfak_main")) {
  add(rep(TRUE, nrow(ds)), m, "true")
  add(ds$set == "U3" & ds$rate_condition %in% c("r2", "r4"), m, "5e-5")
}
for (m in c("karst_pairwise", "karst_state_space")) add(series, m, "true")
tasks <- do.call(rbind, rows)
beta_of <- function(i) {
  if (tasks$fit_beta[i] != "true") return(as.numeric(tasks$fit_beta[i]))
  rc <- ds$rate_condition[match(tasks$dataset_id[i], ds$dataset_id)]
  c(r1 = 5e-5, r2 = 2e-4, r3 = 5e-5, r4 = 2e-4)[[rc]]
}
tasks$beta <- vapply(seq_len(nrow(tasks)), beta_of, numeric(1))
tasks$done <- file.exists(file.path(fits_root, tasks$set, sprintf("%s__b%s", tasks$method, format(tasks$beta, scientific = TRUE)),
                                    tasks$dataset_id, "run.Rds"))
inherited <- character()
key <- function(x) paste(basename(x$file), x$method, x$fit_beta, x$minobs, sep = "|")
if (!is.null(inherited_dir)) {
  existing_files <- list.files(inherited_dir, pattern = "^fit_.*__[a-z]+[.]tsv$", full.names = TRUE)
  stopifnot(length(existing_files) > 0L)
  inherited <- unique(unlist(lapply(existing_files, function(f) key(utils::read.delim(f, colClasses = "character"))), use.names = FALSE))
}
tasks$inherited <- key(tasks) %in% inherited
tasks$to_submit <- !tasks$done & !tasks$inherited
dir.create(out, recursive = TRUE, showWarnings = FALSE)
# Memory and time tiers, from the timing jobs of 2026-11-30 (peak memory:
# KARST <= 5.5 GB; alfak-dev 32 GB at 3,000 cells and more than 32 GB on the
# paper's all-time-point windows with minobs 5; alfak-main <= 6 GB):
#   small  8G, 6 h      two time points (KARST, alfak-main)
#   mid   16G, 24 h     more than two time points; alfak-dev otherwise
#   big   64G, 24 h     alfak-dev on 3,000-cell designs and the paper's two-time-point
#                       windows; alfak-main on the paper's all-time-point windows
#   huge 128G, 48 h     alfak-dev on the paper's all-time-point windows
design <- sub(".*__", "", tasks$dataset_id)
multi <- grepl("_all$|-N[48]$|-S4$|-P4|-C[48]$|-T[48]$|n8g6$", design)
paper <- startsWith(design, "P-")
tasks$tier <- ifelse(tasks$method == "alfak_dev",
                     ifelse(paper & multi, "huge", ifelse(paper | grepl("3000", design), "big", "mid")),
              ifelse(tasks$method == "alfak_main" & paper & multi, "big",
              ifelse(multi | tasks$method %in% c("karst_pairwise", "karst_state_space"), "mid", "small")))
utils::write.table(tasks[, c("file", "set", "dataset_id", "method", "beta", "minobs", "out_root", "tier")],
                   file.path(out, "fit_roster.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
for (m in unique(tasks$method)) for (tier in unique(tasks$tier[tasks$method == m])) {
  t <- tasks[tasks$method == m & tasks$tier == tier & tasks$to_submit, c("file", "method", "fit_beta", "minobs", "out_root")]
  if (nrow(t)) utils::write.table(t, file.path(out, sprintf("fit_%s__%s.tsv", m, tier)), sep = "\t", quote = FALSE,
                                  row.names = FALSE)
}
summary <- stats::aggregate(cbind(fits = 1, done = tasks$done, inherited_unfinished = tasks$inherited & !tasks$done,
                                  to_submit = tasks$to_submit) ~ method + set, data = tasks, FUN = sum)
print(summary)
utils::write.table(summary, file.path(out, "fit_summary.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
