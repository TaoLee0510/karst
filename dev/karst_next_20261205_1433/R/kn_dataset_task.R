# kn_dataset_task.R -- one data set (one observation design on one true population) per task (package C5b;
# DESIGN.md sections 5, 6.2, 7, 9, 11).
#
#   Rscript R/kn_dataset_task.R TABLE ROW
#
#   TABLE  design/tables/datasets.tsv (production) or design/tables/dry/datasets.tsv (dry run); ROW = its
#          `dataset_task` number. The population comes from <KN_OUT>/<populations stem>/<generator>/.
#
# Sampling (DESIGN.md 7.4, 6.2). On every needed day the D_3 cells are drawn with rmultinom on the true frequencies,
# seed kn_seed("obs|<population_id>|<day>|<D_3>"); depths are nested (D_2 a subsample of the D_3 draw, D_1 of D_2, without replacement),
# seed kn_seed("obs_sub|<population_id>|<day>|<D_b>"). A day shared by several designs therefore has the same cells in all
# of them. The draws are made at all three depths on every training day and every target day (the three depths of the
# design table are read from observation_designs.tsv beside the table). Nothing here fits anything.
# Output <KN_OUT>/<stem>/<generator>/<dataset_id>.rds (+ .run.tsv, completed with the result; see kn_run_begin in kn_task_common.R):
#   counts (karyotype x training time point, columns named by days since the first time point), days (absolute),
#   status per day, targets (draws at every target day and depth), divisions (realised divisions per interval from the
#   30-day records: trapezoid of the mean true rate / ln 2), tv_t0_cutoff, scored_fit and scored_forecast (by target day; FALSE when a
#   used day is on or after the population's first truth-invalid day, DESIGN.md 11.3), reasons. No outcome of a sealed data set goes to the log.
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 2L) stop("usage: kn_dataset_task.R TABLE ROW", call. = FALSE)
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_task_common.R"))
table_rel <- args[[1L]]; row_n <- as.integer(args[[2L]])
table_file <- file.path(KN_STUDY, table_rel)
if (!file.exists(table_file)) stop("no such task table: ", table_rel, call. = FALSE)
tab_dir <- dirname(table_file)
ds <- utils::read.delim(table_file, stringsAsFactors = FALSE)
if (is.na(row_n) || !(row_n %in% ds$dataset_task)) stop("no task ", args[[2L]], " in ", table_rel, call. = FALSE)
t <- ds[ds$dataset_task == row_n, ]
stem <- paste0(kt_dry_prefix(tab_dir), sub("[.]tsv$", "", basename(table_file)))
pop_stem <- paste0(kt_dry_prefix(tab_dir), "populations")
out <- file.path(KN_OUT, stem, t$generator, paste0(t$dataset_id, ".rds"))
stopifnot(identical(t$dataset_id, kt_dataset_id(t$population_id, t$design_id)))
designs <- utils::read.delim(file.path(tab_dir, "observation_designs.tsv"), stringsAsFactors = FALSE)
depths <- sort(unique(designs$depth))
if (length(depths) != 3L || !isTRUE(all.equal(max(depths), t$depth_max))) stop("the design table's depths do not match the table row", call. = FALSE)
pop_file <- file.path(KN_OUT, pop_stem, t$generator, paste0(t$population_id, ".rds"))
if (!file.exists(pop_file) || !file.exists(paste0(pop_file, ".run.tsv"))) stop("the population is missing or has no completed run record: ", pop_file, call. = FALSE)
pop <- readRDS(pop_file)
stopifnot(identical(pop$row$population_id, t$population_id))
info <- kn_run_info(t$dataset_id, NA, script = file.path(KN_STUDY, "R", "kn_dataset_task.R"), inputs = character(0),
                    extra = list(row_md5 = digest::digest(paste(unlist(t), collapse = "|"), algo = "md5", serialize = FALSE),
                                 designs_md5 = digest::digest(paste(unlist(designs), collapse = "|"), algo = "md5", serialize = FALSE),
                                 population_content_md5 = digest::digest(pop$digests, algo = "md5"),   # the snapshots, not the file (seconds differ between runs)
                                 population_code_hash = pop$code_hash))
info <- rbind(info, data.frame(item = c("table", "row"), value = c(table_rel, row_n)))
if (kn_run_begin(out, info) == "exists") { cat(sprintf("EXISTS, not rerun (record matches): %s\n", t$dataset_id)); quit(status = 0L) }

startup_seconds <- proc.time()[["elapsed"]]   # elapsed since the process started (R, library, guard, reading the population)
started <- startup_seconds
train <- kt_num(t$train_days); target <- kt_num(t$target_days)
D3 <- t$depth_max
draw_full <- function(day) {
  p <- pop$snapshots[[format(day, scientific = FALSE, trim = TRUE)]]
  if (is.null(p) && !(day %in% pop$missing_days))
    stop("DEFECT: the population has no snapshot on day ", day, ", which the table lists as a record day (no_snapshot is not an extinction): ", t$population_id, call. = FALSE)
  if (is.null(p) || !length(p) || sum(p) <= 0) return(list(status = "extinct", counts = NULL))
  kn_set_seed(sprintf("obs|%s|%s|%d", t$population_id, format(day, scientific = FALSE, trim = TRUE), as.integer(D3)))
  x <- stats::rmultinom(1L, D3, p / sum(p))[, 1L]
  names(x) <- names(p)
  x <- x[x > 0]
  list(status = "ok", counts = x[order(names(x))])
}
# DESIGN v3: depths are nested D1 in D2 in D3: D2 is a subsample of the D3 draw, D1 a subsample of D2
# (seed kn_seed("obs_sub|<population_id>|<day>|<depth>") for the depth being drawn).
draw_depth <- function(full, day, depth) {
  if (is.null(full$counts)) return(NULL)
  if (depth >= D3) return(full$counts)
  parent <- draw_depth(full, day, depths[which(depths > depth)[1L]])
  kn_set_seed(sprintf("obs_sub|%s|%s|%d", t$population_id, format(day, scientific = FALSE, trim = TRUE), as.integer(depth)))
  cells <- sample(rep(names(parent), parent), depth)
  x <- table(cells)
  stats::setNames(as.numeric(x), names(x))[order(names(x))]
}
all_days <- sort(unique(c(train, target)))
full <- stats::setNames(lapply(all_days, draw_full), format(all_days, scientific = FALSE, trim = TRUE))
dkey <- function(d) format(d, scientific = FALSE, trim = TRUE)
status <- data.frame(day = all_days, role = ifelse(all_days %in% train, "train", "target"), status = vapply(full, function(z) z$status, ""), stringsAsFactors = FALSE)
cols <- lapply(train, function(d) draw_depth(full[[dkey(d)]], d, t$depth))
usable <- !any(vapply(cols, is.null, TRUE))
counts <- NULL
if (usable) {
  labs <- unique(unlist(lapply(cols, names)))
  m <- vapply(cols, function(x) { o <- stats::setNames(numeric(length(labs)), labs); o[names(x)] <- x; o }, numeric(length(labs)))
  m <- matrix(m, nrow = length(labs), dimnames = list(labs, as.character(train - train[1L])))
  m <- m[order(-rowSums(m), rownames(m)), , drop = FALSE]
  counts <- m
}
targets <- lapply(target, function(d) stats::setNames(lapply(depths, function(b) draw_depth(full[[dkey(d)]], d, b)), paste0("d", seq_along(depths))))
names(targets) <- dkey(target)
# realised divisions per interval between consecutive training days: trapezoid of the mean true rate over the records, / ln 2
tl <- pop$timeline
divisions <- vapply(seq_len(length(train) - 1L), function(i) {
  w <- tl[tl$day >= train[i] & tl$day <= train[i + 1L], ]
  if (nrow(w) < 2L || anyNA(w$mean_rate) || !(train[i] %in% w$day) || !(train[i + 1L] %in% w$day)) return(NA_real_)
  sum(diff(w$day) * (w$mean_rate[-1L] + w$mean_rate[-nrow(w)]) / 2) / log(2)
}, 1)
tv <- NA_real_
a <- pop$snapshots[[dkey(train[1L])]]; b <- pop$snapshots[[dkey(t$cutoff_day)]]
if (!is.null(a) && !is.null(b) && length(a) && length(b)) {
  k <- union(names(a), names(b)); pa <- stats::setNames(numeric(length(k)), k); pb <- pa
  pa[names(a)] <- a / sum(a); pb[names(b)] <- b / sum(b); tv <- 0.5 * sum(abs(pa - pb))
}
reasons <- character(0)
if (!usable) reasons <- c(reasons, "a training day has no cells (extinct)")
if (any(status$status[status$role == "target"] != "ok")) reasons <- c(reasons, "a target day has no cells (extinct)")
# DESIGN 11, consequence 3: "a data set or forecast that uses a day on or after the first truth-invalid day is not scored".
# scored_fit: the training days only; scored_forecast: one flag per target day (a target day is not scored when it, or the
# cutoff, is on or after that day). Which flag the 20% count of consequence 4 uses is for the main session (log/C5b.md).
fi <- pop$first_invalid_day
scored_fit <- usable && (is.na(fi) || all(train < fi))
scored_forecast <- stats::setNames(vapply(target, function(d) status$status[status$day == d] == "ok" && scored_fit && (is.na(fi) || d < fi), TRUE), dkey(target))
if (!is.na(fi) && any(c(train, target) >= fi)) reasons <- c(reasons, sprintf("first truth-invalid day %g is at or before a used day", fi))
res <- list(dataset_id = t$dataset_id, row = t, counts = counts, days = train, days_rel = train - train[1L], depth = t$depth, depths = depths,
            status = status, targets = targets, divisions = divisions, tv_t0_cutoff = tv, scored_fit = scored_fit, scored_forecast = scored_forecast,
            reasons = reasons, first_invalid_day = fi, cutoff_day = t$cutoff_day, t0 = t$t0,
            code_hash = kn_code_hash(file.path(KN_STUDY, "R", "kn_dataset_task.R")), seconds = proc.time()[["elapsed"]] - started, startup_seconds = startup_seconds, seconds_process = proc.time()[["elapsed"]],
            peak_memory_mb = kn_peak_memory_mb())
kn_atomic_rds(res, out)
kn_run_complete(out)
if (t$split == "sealed") {
  cat(sprintf("%s: written (sealed; no outcome logged)\n", t$dataset_id))
} else {
  cat(sprintf("%s: %d time points, %s karyotypes, scored_fit %s, forecasts scored %d of %d%s\n", t$dataset_id, length(train), if (is.null(counts)) "NA" else nrow(counts), scored_fit, sum(scored_forecast), length(scored_forecast),
              if (length(reasons)) paste0(" (", paste(reasons, collapse = "; "), ")") else ""))
}
