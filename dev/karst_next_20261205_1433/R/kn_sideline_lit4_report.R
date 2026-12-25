# kn_sideline_lit4_report.R -- the side-line report: the 42 ABM-alfak populations at rate lit4 (design/RATE_PILOT_AMENDMENT_1.md, section 4). READ ONLY.
#
#   Rscript R/kn_sideline_lit4_report.R [--lit STEM,STEM] [--in-root DIR] [--out DIR] [--table FILE] [--days 30,60,120,240]
#                                       [--intervals 11,26,70] [--cn-limit 8] [--cores N]
#   --lit      results folders (under the input root) searched for the rows (default pilot_rate_probe,pilot_rate_lit: row 353 is a probe task)
#   --in-root  the folder that holds them; default KN_OUT (the main line: the old HPC folder's results, bound read only by hpc/rate_report.sh)
#   --out      default <KN_OUT>/pilot/sideline_alfak_lit4 (its own folder; the main report's folder is never read or written). Must be new or empty.
#   --cores N  finished result files are read one per forked process, N at a time (default: KN_REPORT_CORES, else SLURM_CPUS_PER_TASK, else 1); a worker that fails stops the report.
#   --table    the 728-row table (default design/tables/rate_pilot/pilot_rate_lit.tsv); its abm_alfak lit4 rows are the 42 rows of the side line
# It reads only the files of those rows. It writes status, run time and memory (finished or not), runaway flags, extinction, diversity statistics per record day, the
# share of clones and of cells with any copy number above the limit (8) and the highest copy number. It computes no span, no validity of the main line and no
# outcome A, B or C, and nothing it writes is read by the main report. Its results never choose a prior, tune a parameter or change a main-line outcome (amendment 4).
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
source(file.path(KN_STUDY, "R", "kn_tables_lib.R")); source(file.path(KN_STUDY, "R", "kn_pilot_lib.R"))
a <- commandArgs(TRUE)
opt <- function(name, default) { i <- match(name, a); if (is.na(i)) default else a[i + 1L] }
lit_stems <- strsplit(opt("--lit", "pilot_rate_probe,pilot_rate_lit"), ",")[[1L]]
in_root <- opt("--in-root", KN_OUT)
out <- opt("--out", file.path(KN_OUT, "pilot", "sideline_alfak_lit4"))
if (!identical(in_root, KN_OUT) && .kn_under(kn_norm_path(out), kn_norm_path(in_root))) stop("--out is under --in-root: the input root is read only", call. = FALSE)
tab_rel <- opt("--table", "design/tables/rate_pilot/pilot_rate_lit.tsv")
tab_file <- if (startsWith(tab_rel, "/")) tab_rel else file.path(KN_STUDY, tab_rel)
tabd <- file.path(KN_STUDY, "design", "tables")
par <- utils::read.delim(file.path(tabd, "observation_params.tsv"), stringsAsFactors = FALSE)
I <- if ("--intervals" %in% a) as.numeric(strsplit(opt("--intervals", ""), ",")[[1L]]) else as.numeric(par$value[par$item %in% c("I1", "I2", "I3")])
days <- if ("--days" %in% a) as.integer(strsplit(opt("--days", ""), ",")[[1L]]) else c(30L, 60L, 120L, 240L)
cn_limit <- as.integer(opt("--cn-limit", 8L))
if ("--cores" %in% a) options(kn.report.cores = suppressWarnings(as.integer(a[match("--cores", a) + 1L])))
if (basename(out) %in% c("pilot_rate_lit", "pilot_rate_lit_main")) stop("--out must be the side line's own folder, not the main report's", call. = FALSE)
kn_require_fresh_out(out)

tb <- utils::read.delim(tab_file, stringsAsFactors = FALSE)
side <- tb[kn_is_side_line(tb$generator, tb$rate_id), ]
side <- side[order(side$task), ]
if (!nrow(side)) stop("the table has no abm_alfak lit4 row", call. = FALSE)

# ---- status of every row: finished = result and completed record; otherwise not finished (an attempt record may show when it started) ----
locate <- function(id) { for (s in lit_stems) { f <- file.path(in_root, s, "abm_alfak", paste0(id, ".rds")); if (file.exists(f) || file.exists(paste0(f, ".run.tsv.started"))) return(f) }; NA_character_ }
status <- do.call(rbind, lapply(seq_len(nrow(side)), function(i) {
  f <- locate(side$population_id[i]); fin <- !is.na(f) && file.exists(f) && file.exists(paste0(f, ".run.tsv"))
  st <- if (!is.na(f) && file.exists(paste0(f, ".run.tsv.started"))) tryCatch(utils::read.delim(paste0(f, ".run.tsv.started"), stringsAsFactors = FALSE), error = function(e) NULL) else NULL
  g <- function(item) if (is.null(st) || !item %in% st$item) NA_character_ else st$value[st$item == item][1L]
  data.frame(task = side$task[i], population_id = side$population_id[i], condition_id = side$condition_id[i], base_seed = side$base_seed[i],
             finished = fin, attempt_started = if (fin) NA_character_ else g("started"), attempt_slurm_job = if (fin) NA_character_ else g("slurm_job"), stringsAsFactors = FALSE)
}))
status$.file <- vapply(side$population_id, locate, "")

# ---- finished rows: one at a time (the snapshots are large) ----
cn_of <- function(labels) do.call(rbind, lapply(strsplit(labels, ".", fixed = TRUE), as.integer))
day_stats <- function(x, d) {
  pop <- x$snapshots[[format(d, scientific = FALSE, trim = TRUE)]]
  tl <- x$timeline[x$timeline$day == d, ]
  base <- data.frame(population_id = x$row$population_id, day = d, cells = if (nrow(tl)) tl$cells else NA_real_, clones = if (nrow(tl)) tl$clones else NA_real_,
                     dominant_share = if (nrow(tl)) tl$dominant_share else NA_real_, founder_share = if (nrow(tl)) tl$founder_share else NA_real_,
                     steps_mean = if (nrow(tl)) tl$steps_mean else NA_real_, share_f_le0 = if (nrow(tl)) tl$share_f_le0 else NA_real_,
                     speed_ratio = if (nrow(tl)) tl$speed_ratio else NA_real_, phi_1pct = if (nrow(tl)) tl$phi_1pct else NA_real_, stringsAsFactors = FALSE)
  empty <- is.null(pop) || !length(pop) || sum(pop) <= 0
  stats_names <- c("karyotypes_per_cell", "largest_clone_share", "singleton_karyotype_share", "evenness", paste0("step_share_", c(0:4, "ge5")),
                   "ploidy_share_lt1.5", "ploidy_share_1.5to2.5", "ploidy_share_2.5to3.5", "ploidy_share_3.5to4.5", "ploidy_share_ge4.5")
  if (empty) return(data.frame(base, extinct = TRUE, as.list(stats::setNames(rep(NA_real_, length(stats_names)), stats_names)), highest_copy_number = NA_integer_,
                               clone_share_above_limit = NA_real_, cell_share_above_limit = NA_real_, check.names = FALSE, stringsAsFactors = FALSE))
  pop <- pop[pop > 0]; cn <- cn_of(names(pop)); mx <- apply(cn, 1L, max)
  data.frame(base, extinct = FALSE, as.list(kn_timepoint_stats(pop)), highest_copy_number = max(mx),
             clone_share_above_limit = mean(mx > cn_limit), cell_share_above_limit = sum(pop[mx > cn_limit]) / sum(pop), check.names = FALSE, stringsAsFactors = FALSE)
}
one_row <- function(f) {   # one finished result file -> its population row and its record-day rows (run in its own forked process)
  x <- readRDS(f); pid <- x$row$population_id; rd <- x$record_days
  ds <- do.call(rbind, lapply(rd, function(d) day_stats(x, d)))
  s_at <- function(d) { w <- x$timeline$speed_ratio[x$timeline$day == d]; if (!length(w) || !(d %in% rd)) NA_real_ else w[1L] }
  r <- data.frame(population_id = pid, condition_id = x$row$condition_id, base_seed = x$row$base_seed, seconds = x$seconds + x$startup_seconds, hours = (x$seconds + x$startup_seconds) / 3600,
                  peak_memory_mb = x$peak_memory_mb, file_mb = file.size(f) / 2^20, end_day = max(rd), n_record_days = length(rd), n_extinct_record_days = sum(ds$extinct),
                  first_extinct_day = if (any(ds$extinct)) min(ds$day[ds$extinct]) else NA_real_, first_invalid_day = x$first_invalid_day,
                  highest_copy_number = suppressWarnings(max(ds$highest_copy_number, na.rm = TRUE)),
                  max_clone_share_above_limit = suppressWarnings(max(ds$clone_share_above_limit, na.rm = TRUE)), max_cell_share_above_limit = suppressWarnings(max(ds$cell_share_above_limit, na.rm = TRUE)), stringsAsFactors = FALSE)
  for (T in days) {
    end <- kt_end_day(T, I)
    r[[sprintf("invalid_by_END_%d", T)]] <- !is.na(x$first_invalid_day) && x$first_invalid_day <= end
    r[[sprintf("s_at_%d", T)]] <- s_at(T); r[[sprintf("s_at_%d_plus_I2", T)]] <- s_at(T + I[2])
    bag_days <- T + c(0, I)
    r[[sprintf("died_out_bag_%d", T)]] <- any(vapply(bag_days, function(d) !(d %in% rd) || d %in% x$missing_days || { w <- x$timeline$cells[x$timeline$day == d]; length(w) == 1L && w == 0 }, TRUE))
  }
  list(pop = r, day = ds)
}
fin <- which(status$finished)
res_rows <- if (length(fin)) kn_by_file(status$.file[fin], one_row) else list()   # one forked process per file; 0 finished rows is a normal state
rows_pop <- lapply(res_rows, `[[`, "pop"); rows_day <- lapply(res_rows, `[[`, "day")
pop_tab <- if (length(rows_pop)) do.call(rbind, rows_pop) else NULL
day_tab <- if (length(rows_day)) do.call(rbind, rows_day) else NULL
inf_to_na <- function(x) { for (n in names(x)) if (is.numeric(x[[n]])) x[[n]][is.infinite(x[[n]])] <- NA; x }
if (!is.null(pop_tab)) pop_tab <- inf_to_na(pop_tab)

st_out <- status[, setdiff(names(status), ".file")]
if (!is.null(pop_tab)) st_out <- merge(st_out, pop_tab[, c("population_id", "seconds", "hours", "peak_memory_mb", "file_mb", "end_day")], by = "population_id", all.x = TRUE)   # with no finished row there is nothing to merge (SL3 M1)
st_out <- st_out[order(st_out$task), ]
kt_write_tsv(st_out, file.path(out, "sideline_status.tsv"))
if (!is.null(pop_tab)) { kt_write_tsv(pop_tab, file.path(out, "sideline_populations.tsv")); kt_write_tsv(inf_to_na(day_tab), file.path(out, "sideline_by_day.tsv")) }

# ---- per condition (cell): counts and flags, information only (not the rule of the main line) ----
cells <- do.call(rbind, lapply(split(st_out, st_out$condition_id), function(z) {
  p <- if (is.null(pop_tab)) NULL else pop_tab[pop_tab$condition_id == z$condition_id[1L], ]
  r <- data.frame(condition_id = z$condition_id[1L], n_rows = nrow(z), n_finished = sum(z$finished), n_not_finished = sum(!z$finished), stringsAsFactors = FALSE)
  r$n_with_extinct_day <- if (is.null(p)) NA_integer_ else sum(p$n_extinct_record_days > 0)
  for (T in days) {
    r[[sprintf("n_invalid_by_END_%d", T)]] <- if (is.null(p) || !nrow(p)) NA_integer_ else sum(p[[sprintf("invalid_by_END_%d", T)]])
    r[[sprintf("median_s_at_%d", T)]] <- if (is.null(p) || !nrow(p)) NA_real_ else stats::median(p[[sprintf("s_at_%d", T)]], na.rm = TRUE)
    r[[sprintf("median_s_at_%d_plus_I2", T)]] <- if (is.null(p) || !nrow(p)) NA_real_ else stats::median(p[[sprintf("s_at_%d_plus_I2", T)]], na.rm = TRUE)
  }
  r$highest_copy_number <- if (is.null(p) || !nrow(p)) NA_integer_ else max(p$highest_copy_number, na.rm = TRUE)
  r })); cells <- inf_to_na(cells)
kt_write_tsv(cells, file.path(out, "sideline_cells.tsv"))

# ---- diversity by record day (medians and 10% / 90% points over the finished populations) ----
if (!is.null(day_tab)) {
  dcols <- c("clones", "dominant_share", "founder_share", "steps_mean", "share_f_le0", "karyotypes_per_cell", "largest_clone_share", "singleton_karyotype_share", "evenness",
             "clone_share_above_limit", "cell_share_above_limit", "highest_copy_number")
  q <- function(x, p) if (all(is.na(x))) NA_real_ else stats::quantile(x, p, na.rm = TRUE, names = FALSE)
  dd <- do.call(rbind, lapply(split(day_tab, day_tab$day), function(z) { r <- data.frame(day = z$day[1L], n_populations = nrow(z), n_extinct = sum(z$extinct))
    for (cn in dcols) { r[[paste0(cn, "_p10")]] <- q(z[[cn]], .1); r[[paste0(cn, "_median")]] <- q(z[[cn]], .5); r[[paste0(cn, "_p90")]] <- q(z[[cn]], .9) }; r }))
  kt_write_tsv(inf_to_na(dd), file.path(out, "sideline_diversity_by_day.tsv"))
}

# ---- the report ----
nf <- sum(st_out$finished); nn <- nrow(st_out)
L <- c("# Side line: ABM-alfak at lit4 (design/RATE_PILOT_AMENDMENT_1.md section 4)", "",
       "These rows are not read by the main report and this report computes no span, no validity of the main line and no outcome A, B or C. Nothing here chooses a prior, tunes a parameter or changes a main-line outcome.", "",
       sprintf("Rows of the table: %d. Finished: %d. Not finished: %d.", nn, nf, nn - nf), "")
if (nn - nf > 0L) L <- c(L, sprintf("Not finished (task numbers): %s.", paste(st_out$task[!st_out$finished], collapse = ", ")), "")
if (!is.null(pop_tab)) {
  L <- c(L, sprintf("Run time of the finished rows (hours): median %.2f, maximum %.2f. Peak memory (MB): median %.0f, maximum %.0f. Result file (MB): maximum %.0f.",
                    stats::median(pop_tab$hours), max(pop_tab$hours), stats::median(pop_tab$peak_memory_mb), max(pop_tab$peak_memory_mb), max(pop_tab$file_mb)), "",
         sprintf("Extinction: %d of %d finished populations have a record day without cells.", sum(pop_tab$n_extinct_record_days > 0), nrow(pop_tab)),
         paste0("Runaway flags (truth-invalid by END(T), phi above 1): ", paste(sprintf("T = %d: %d of %d", days, vapply(days, function(T) sum(pop_tab[[sprintf("invalid_by_END_%d", T)]]), 1L), nrow(pop_tab)), collapse = "; "), "."),
         sprintf("Copy numbers: highest copy number seen %s; %d of %d populations have a clone above %d at some record day; the largest share of clones above %d on a record day is %.3f and of cells %.3f.",
                 format(max(pop_tab$highest_copy_number, na.rm = TRUE)), sum(pop_tab$max_clone_share_above_limit > 0, na.rm = TRUE), nrow(pop_tab), cn_limit, cn_limit,
                 suppressWarnings(max(pop_tab$max_clone_share_above_limit, na.rm = TRUE)), suppressWarnings(max(pop_tab$max_cell_share_above_limit, na.rm = TRUE))), "")
}
L <- c(L, "Notes on reading these numbers (SL3 m9):",
       "- Medians and percentage points over the finished rows favour fast populations: the rows still running or killed at the deadline are the slow ones, so every summary over finished rows understates run time, memory and probably the number of clones.",
       "- The 15 time-point statistics (karyotypes per cell, largest clone share, evenness, ...) are computed from the full snapshot (up to about 2e6 cells) and rounded to 2 digits; they cannot be compared with the 65-640-cell time points of the main report or with the summary of the card.",
       "- \"Extinction\" in the text above means any record day without cells; `died_out_bag_<T>` in sideline_populations.tsv is the pilot's definition (no cells or no record on a bag day of T).", "",
       "Files: sideline_status.tsv (every row), sideline_populations.tsv, sideline_by_day.tsv, sideline_diversity_by_day.tsv, sideline_cells.tsv. Cell tables are information only; the rule of the main line is not applied here.")
writeLines(L, file.path(out, "SIDELINE_REPORT.md"))
cat(sprintf("side-line report: %d of %d rows finished\nfiles in %s\n", nf, nn, out))
