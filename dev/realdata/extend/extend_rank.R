#!/usr/bin/env Rscript
# X4 ranking test of dev/realdata/extend/PLAN.md (no ABM): for one Salehi
# trajectory, the members of E seen at neither input time point; label = seen
# in a later passage within 60 days of the parent (descendants up to depth 4,
# as forecast_score.R); score = each method's fitness on E (X2). AUC per method
# and distance class to the parent sample (1, 2, >2; 1 and 2 are judged).
#   Rscript dev/realdata/extend/extend_rank.R TASK_FILE ID
# Output: DEV_RESULTS/realdata/extend/rank/<id>.rds
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "realdata", "R", "realdata.R"))
rd_load_karst()
args <- commandArgs(TRUE)
task <- dev_task_row(args[[1]], args[[2]])
out_file <- file.path(dev_results, "realdata", "extend", "rank", paste0(task$id, ".rds"))
if (file.exists(out_file)) quit(save = "no")
setwd(file.path(dev_repo, "benchmark", "paper"))
Sys.setenv(BENCH_RESULTS = file.path(dev_results, "realdata", "extend", "bench_unused"))
for (f in list.files("R", full.names = TRUE)) source(f)
paths <- bench_paths()
max_depth <- 4L
done <- function(status, ...) {
  dev_save_rds(c(list(id = task$id, status = status), list(...)), out_file)
  cat(task$id, status, "\n")
  quit(save = "no")
}

lst <- readRDS(file.path(dev_results, "realdata", "extend", "lists", "two_step", paste0(task$id, ".rds")))
fit <- lapply(c(alfak = "alfak", karst = "karst"), function(m) {
  f <- file.path(dev_results, "realdata", "extend", "fitness", m, paste0(task$id, ".rds"))
  if (!file.exists(f)) return(NULL)
  x <- readRDS(f)
  if (identical(x$status, "ok")) x$E_mean else NULL
})
if (any(vapply(fit, is.null, logical(1)))) done("missing fitness", have = names(fit)[!vapply(fit, is.null, logical(1))])

## later passages within 60 days, as extend_forecast.R and forecast_score.R
meta <- utils::read.csv(paths$salehi_meta, stringsAsFactors = FALSE)
lineages <- readRDS(paths$salehi_lineages)
inputs <- list.files(paths$salehi_inputs)
parent <- utils::tail(lineages[[task$id]]$ids, 1)
tp <- function(uid) as.numeric(sub("X", "", meta$timepoint[match(uid, meta$uid)]))
days_per_p <- ifelse(meta$PDX_id[match(parent, meta$uid)] %in% c("SA906", "SA039"), 5, 15)
desc <- list(); frontier <- parent
for (depth in seq_len(max_depth)) {
  frontier <- meta$uid[!is.na(meta$parent) & meta$parent %in% frontier]
  if (!length(frontier)) break
  desc[[depth]] <- data.frame(uid = frontier, depth = depth, stringsAsFactors = FALSE)
}
if (!length(desc)) done("no descendants")
desc <- do.call(rbind, desc)
desc$days <- (tp(desc$uid) - tp(parent)) * days_per_p
desc <- desc[desc$days <= 60, ]
if (!nrow(desc)) done("no descendant within 60 days")
canon <- function(v) karst:::format_karyotypes(karst:::parse_karyotypes(v))
later <- unique(unlist(lapply(desc$uid, function(uid) {
  stem <- paste(meta$datasetname[match(uid, meta$uid)], meta$timepoint[match(uid, meta$uid)], sep = "_")
  hit <- inputs[startsWith(inputs, paste0(stem, "_l_"))]
  if (!length(hit)) return(character(0))
  x <- readRDS(file.path(paths$salehi_inputs, hit[[1]]))$x
  canon(rownames(x)[x[, ncol(x)] > 0])
})))
if (!length(later)) done("no scored passage")

## AUC (Mann-Whitney, average ranks for ties)
auc <- function(score, label) {
  n1 <- sum(label); n0 <- sum(!label)
  if (n1 == 0L || n0 == 0L) return(NA_real_)
  r <- rank(score)
  (sum(r[label]) - n1 * (n1 + 1) / 2) / (n1 * n0)
}
new <- !lst$observed
seen_later <- lst$E %in% later
rows <- do.call(rbind, lapply(c("1", "2", ">2"), function(cl) {
  i <- new & lst$dist_class == cl
  data.frame(id = task$id, dist_class = cl, n = sum(i), n_pos = sum(seen_later[i]),
             auc_alfak = auc(fit$alfak[i], seen_later[i]), auc_karst = auc(fit$karst[i], seen_later[i]),
             stringsAsFactors = FALSE)
}))
done("ok", rows = rows, n_later = length(later), later_in_E = mean(later %in% lst$E),
     later_new_in_E = sum(later %in% lst$E[new]))
