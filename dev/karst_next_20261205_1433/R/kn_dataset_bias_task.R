# kn_dataset_bias_task.R -- one biased data set per task (package S, step S6, part 2; start/BIAS_ARM.md revision 2, sections 2 to 6).
#
#   Rscript R/kn_dataset_bias_task.R TABLE BIAS_TASK [--replay]
#
#   TABLE  design/tables/datasets_bias.tsv (production) or design/tables/dry_v4/datasets_bias.tsv (dry run); BIAS_TASK = its `bias_task` number.
#          The population comes from <KN_OUT>/<populations stem>/<generator>/ (as the fair task). It reads no fair data-set file.
#   --replay  the replay of R/kn_replay_bias.R: the result goes to <KN_OUT>/<stem>_replay/..., an existing replica stops the task (fresh), and a sealed row is refused.
#
# The first time point of the pair is drawn biased: rmultinom at the largest depth D_3 on frequency x capture weight (key obs_bias|<population_id>|<T0>|<D_3>|<level>),
# then the nested subsamples (key obs_bias_sub|...|<depth>|<level>), as DESIGN.md 7.4. The second time point and every target day are made by the two
# functions of R/kn_dataset_task.R (draw_full, draw_depth, copied below unchanged) with the FAIR keys: they are the cells of the fair data set.
# Output <KN_OUT>/<stem>/<split>/<generator>/<bias_dataset_id>.rds (+ .run.tsv): every field of a fair data-set file, and the list `bias` (labels, digests).
# Run only through kn_rscript of hpc/env.sh on the HPC (the fair task's order() and table() follow the locale; no LC_* or LANG is set here).
# No fit and no flag output is read. No outcome of a sealed row goes to the log.
args <- commandArgs(trailingOnly = TRUE)
replay <- "--replay" %in% args; args <- args[args != "--replay"]
if (length(args) != 2L) stop("usage: kn_dataset_bias_task.R TABLE BIAS_TASK [--replay]", call. = FALSE)
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_task_common.R"))
source(file.path(KN_STUDY, "R", "kn_bias_lib.R"))
table_rel <- args[[1L]]; row_n <- as.integer(args[[2L]])
table_file <- file.path(KN_STUDY, table_rel)
if (!file.exists(table_file)) stop("no such task table: ", table_rel, call. = FALSE)
tab_dir <- dirname(table_file)
ds <- utils::read.delim(table_file, stringsAsFactors = FALSE)
if (is.na(row_n) || !(row_n %in% ds$bias_task)) stop("no task ", args[[2L]], " in ", table_rel, call. = FALSE)
t <- ds[ds$bias_task == row_n, ]
if (replay && t$split == "sealed") stop("the replay takes development rows only (BIAS_ARM.md 9, point 5)", call. = FALSE)
stem <- paste0(kt_dry_prefix(tab_dir), sub("[.]tsv$", "", basename(table_file)))
pop_stem <- paste0(kt_dry_prefix(tab_dir), "populations")
out <- file.path(KN_OUT, if (replay) paste0(stem, "_replay") else stem, t$split, t$generator, paste0(t$bias_dataset_id, ".rds"))
stopifnot(identical(t$fair_dataset_id, kt_dataset_id(t$population_id, t$design_id)),
          identical(t$bias_dataset_id, paste0(t$fair_dataset_id, "__bias-", t$bias_level)),
          t$bias_level %in% KB$levels$level, identical(t$biased_days, t$t0))
designs <- utils::read.delim(file.path(tab_dir, "observation_designs.tsv"), stringsAsFactors = FALSE)
depths <- sort(unique(designs$depth))
if (length(depths) != 3L || !isTRUE(all.equal(max(depths), t$depth_max))) stop("the design table's depths do not match the table row", call. = FALSE)
pop_file <- file.path(KN_OUT, pop_stem, t$generator, paste0(t$population_id, ".rds"))
if (!file.exists(pop_file) || !file.exists(paste0(pop_file, ".run.tsv"))) stop("the population is missing or has no completed run record: ", pop_file, call. = FALSE)
pop <- readRDS(pop_file)
stopifnot(identical(pop$row$population_id, t$population_id))
lib_sha <- kt_sha256(file.path(KN_STUDY, "R", "kn_bias_lib.R"))
want_lib <- Sys.getenv("KN_BIAS_LIB_SHA256", "")      # set by hpc/submit_bias.sh for the whole array
if (nzchar(want_lib) && !identical(want_lib, lib_sha)) stop("the bias library's sha256 ", lib_sha, " differs from the array's ", want_lib, " (a file changed during the array)", call. = FALSE)
# the record: the fair task's four extra items, plus the sha256 of the bias library (kn_code_files() has a fixed list). No item holds a status, a label or a count (check X4).
info <- kn_run_info(t$bias_dataset_id, NA, script = file.path(KN_STUDY, "R", "kn_dataset_bias_task.R"), inputs = character(0),
                    extra = list(row_md5 = digest::digest(paste(unlist(t), collapse = "|"), algo = "md5", serialize = FALSE),
                                 designs_md5 = digest::digest(paste(unlist(designs), collapse = "|"), algo = "md5", serialize = FALSE),
                                 population_content_md5 = digest::digest(pop$digests, algo = "md5"),   # the snapshots, not the file (seconds differ between runs)
                                 population_code_hash = pop$code_hash,
                                 bias_lib_sha256 = lib_sha))
info <- rbind(info, data.frame(item = c("table", "row"), value = c(table_rel, row_n)))
if (kn_run_begin(out, info, fresh = replay) == "exists") { cat(sprintf("EXISTS, not rerun (record matches): %s\n", t$bias_dataset_id)); quit(status = 0L) }

startup_seconds <- proc.time()[["elapsed"]]   # elapsed since the process started (R, library, guard, reading the population)
started <- startup_seconds
train <- kt_num(t$train_days); target <- kt_num(t$target_days)
stopifnot(length(train) == 2L)
D3 <- t$depth_max
# ---- the two functions of R/kn_dataset_task.R, copied unchanged (fair keys; the second time point and the targets) -----------------------------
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
# ---- fair draws on every needed day (the same calls as the fair task) --------------------------------------------------------------------------
all_days <- sort(unique(c(train, target)))
full <- stats::setNames(lapply(all_days, draw_full), format(all_days, scientific = FALSE, trim = TRUE))
dkey <- function(d) format(d, scientific = FALSE, trim = TRUE)
status <- data.frame(day = all_days, role = ifelse(all_days %in% train, "train", "target"), status = vapply(full, function(z) z$status, ""), stringsAsFactors = FALSE)
col2 <- draw_depth(full[[dkey(train[2L])]], train[2L], t$depth)      # the second column: the 220 cells of day T1 with the fair keys
targets <- lapply(target, function(d) stats::setNames(lapply(depths, function(b) draw_depth(full[[dkey(d)]], d, b)), paste0("d", seq_along(depths))))
names(targets) <- dkey(target)
# ---- the biased first time point and the labels --------------------------------------------------------------------------------------------------------
mb <- kb_make_bias(pop$snapshots[[dkey(train[1L])]], pop$snapshots[[dkey(train[2L])]], col2, t$bias_level, t$base_seed, t$population_id, train[1L], t$depth, depths)
usable <- identical(mb$status, "built")
counts <- NULL
if (usable) {
  cols <- list(mb$first[[as.character(t$depth)]], col2)
  labs <- unique(unlist(lapply(cols, names)))
  m <- vapply(cols, function(x) { o <- stats::setNames(numeric(length(labs)), labs); o[names(x)] <- x; o }, numeric(length(labs)))
  m <- matrix(m, nrow = length(labs), dimnames = list(labs, as.character(train - train[1L])))
  m <- m[order(-rowSums(m), rownames(m)), , drop = FALSE]
  counts <- m
}
# the digests of section 5.1, for every row whatever its status: day T1 at the data set's depth (the empty set for an extinct row), and every target day at every depth
second_md5 <- kb_cells_md5(if (identical(mb$status, "extinct")) NULL else col2)
targets_md5 <- stats::setNames(unlist(lapply(target, function(d) vapply(seq_along(depths), function(i) kb_cells_md5(targets[[dkey(d)]][[paste0("d", i)]]), ""))),
                               unlist(lapply(target, function(d) paste0(dkey(d), "|", format(depths, scientific = FALSE, trim = TRUE)))))
bias <- c(mb$bias, list(second_md5 = second_md5, targets_md5 = targets_md5))
# realised divisions per interval between consecutive training days: trapezoid of the mean true rate over the records, / ln 2 (as the fair task)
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
if (identical(mb$status, "extinct")) reasons <- c(reasons, "a training day has no cells (extinct)")
if (identical(mb$status, "no_candidate")) reasons <- c(reasons, "no karyotype qualifies as the missed karyotype (level miss; BIAS_ARM.md 4)")
if (any(status$status[status$role == "target"] != "ok")) reasons <- c(reasons, "a target day has no cells (extinct)")
# the fair task's truth-validity rule (DESIGN 11.3)
fi <- pop$first_invalid_day
scored_fit <- usable && (is.na(fi) || all(train < fi))
scored_forecast <- stats::setNames(vapply(target, function(d) status$status[status$day == d] == "ok" && scored_fit && (is.na(fi) || d < fi), TRUE), dkey(target))
if (!is.na(fi) && any(c(train, target) >= fi)) reasons <- c(reasons, sprintf("first truth-invalid day %g is at or before a used day", fi))
row <- t; row$dataset_id <- t$bias_dataset_id; row$dataset_task <- t$bias_task      # the fair file's row has these two columns: a fit script reads either file the same way
res <- list(dataset_id = t$bias_dataset_id, row = row, counts = counts, days = train, days_rel = train - train[1L], depth = t$depth, depths = depths,
            status = status, targets = targets, divisions = divisions, tv_t0_cutoff = tv, scored_fit = scored_fit, scored_forecast = scored_forecast,
            reasons = reasons, first_invalid_day = fi, cutoff_day = t$cutoff_day, t0 = t$t0,
            code_hash = kn_code_hash(file.path(KN_STUDY, "R", "kn_dataset_bias_task.R")), seconds = proc.time()[["elapsed"]] - started, startup_seconds = startup_seconds, seconds_process = proc.time()[["elapsed"]],
            peak_memory_mb = kn_peak_memory_mb(), bias = bias)
kn_atomic_rds(res, out)
kn_run_complete(out)
if (t$split == "sealed") {
  cat(sprintf("%s: written (sealed; no outcome logged)\n", t$bias_dataset_id))
} else {
  cat(sprintf("%s: %s, %s karyotypes, scored_fit %s, forecasts scored %d of %d%s\n", t$bias_dataset_id, bias$status, if (is.null(counts)) "NA" else nrow(counts), scored_fit, sum(scored_forecast), length(scored_forecast),
              if (length(reasons)) paste0(" (", paste(reasons, collapse = "; "), ")") else ""))
}
