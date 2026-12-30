# Make fit timing strata from the cost proxies of the final array roster.
# A pilot fit is an exact production call with its output path redirected.
# Rscript lib/sim_fit_pilots.R TASK_DIR PILOT_DIR
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 2L)
home <- Sys.getenv("ROUND_HOME")
task_dir <- args[[1L]]
pilot_dir <- normalizePath(args[[2L]], mustWork = FALSE)
dir.create(pilot_dir, recursive = TRUE, showWarnings = FALSE)
roster <- utils::read.delim(file.path(task_dir, "fit_roster.tsv"), stringsAsFactors = FALSE)
sim <- unique(sub("__.*$", "", roster$dataset_id))
stopifnot(length(sim) == 1L, sim %in% c("abm_alfak", "abm_karst"))
indexes <- list.files(file.path(home, "data", "sim", sim, "datasets", "index"), pattern = "[.]tsv$", full.names = TRUE)
info <- data.table::rbindlist(lapply(indexes, data.table::fread), fill = TRUE)
info <- info[info$status == "ok", ]
stopifnot(nrow(info) > 0L, !anyDuplicated(info$dataset_id))
files <- list.files(task_dir, pattern = "^fit_.*__[a-z]+[.]tsv$", full.names = TRUE)
stopifnot(length(files) > 0L)
for (file in files) {
  fit <- utils::read.delim(file, stringsAsFactors = FALSE, colClasses = "character")
  if (!nrow(fit)) next
  id <- sub("[.]rds$", "", basename(fit$file))
  pos <- match(id, info$dataset_id)
  stopifnot(!anyNA(pos), all(is.finite(info$karyotypes_observed[pos])))
  use <- info[pos, ]
  span <- vapply(strsplit(as.character(use$days), ";", fixed = TRUE), function(x) diff(range(as.numeric(x))), numeric(1))
  proxy <- use$karyotypes_observed * sqrt(use$n_timepoints) * (1 + log1p(span) / 10)
  cost <- order(proxy, id, fit$fit_beta, fit$minobs)
  count <- nrow(fit)
  n_pilot <- min(count, max(3L, ceiling(count / 100)))
  groups <- split(cost, ceiling(seq_len(count) * n_pilot / count))
  select <- vapply(groups, function(i) i[ceiling(length(i) / 2)], integer(1))
  select[n_pilot] <- utils::tail(cost, 1L)
  pick <- fit[select, , drop = FALSE]
  pick$out_root <- file.path(pilot_dir, "fits")
  name <- basename(file)
  write <- function(x, path) utils::write.table(x, path, sep = "\t", row.names = FALSE, quote = FALSE)
  write(pick, file.path(pilot_dir, name))
  write(data.frame(production_index = select - 1L, represented = lengths(groups), array_tasks = count,
                   proxy = proxy[select], n_timepoints = use$n_timepoints[select], n_k = use$karyotypes_observed[select]),
        file.path(pilot_dir, paste0("design_", name)))
  cat(name, count, "array tasks;", nrow(pick), "pilot fits\n")
}
