# kn_resources_bias.R -- the resource report of the bias array (BIAS_ARM.md 6.4, 10; the bias arm's counterpart of R/kn_resources.R). Every number is computed.
#
#   Rscript R/kn_resources_bias.R --timing OUT.tsv [--source "TEXT"] DIR [DIR ...]
#       make a timing file from finished bias result files. Only a DEVELOPMENT folder or the dry run's split folder is accepted (DIR = <results>/datasets_bias/development or
#       <results>/dry_v4_datasets_bias/calibration); a parent folder, a sealed folder, or any listed file with /sealed/ in its path stops the script. TEXT is written into the file's `source` column.
#   Rscript R/kn_resources_bias.R TABLE TIMING CORES CORES_SOURCE --fair-tiers SPEC [--margin H] [--rows LIST]
#       TABLE   design/tables/datasets_bias.tsv (relative to the study); TIMING  a TSV (or a comma list of TSV files) with columns rate_id, bias_kind, generator, seconds, peak_memory_mb
#               [, source]: MEASURED bias tasks (the dry run, then the probe rows of section 10). REQUIRED: no timing source, no report.
#       CORES, CORES_SOURCE  as R/kn_resources.R (required; both are written into the report).     --margin H  hours allowed for the queue (default 6).
#       --fair-tiers SPEC  REQUIRED, no default: the memory tier of the fair data-set task at each rate, "lit1=16G,lit2=16G,lit3=32G,lit4=64G,r1=16G" (or "all=64G" for one tier at every rate).
#               The fair tiers are known only after the fair data-set probe; without them (or without a tier for a rate in the rows) the script refuses.
#       --rows LIST  report only these rows of the table (task numbers, "50001-50008,61000"): the probe rows. The expected end and the verdict are those of the selected rows.
# Estimate per task: the median of the measured seconds of its class (rate id x kind: strength or miss); a class with no measured task takes the slowest measured cell of the same rate,
# else the slowest cell, and is NAMED in the report (fallback cells). MEMORY, per rate: the larger of 2 x the largest measured bias peak (of that rate; else of all measured tasks, named) rounded
# up to a tier of KT$tiers, and the fair data-set tier of that rate (BIAS_ARM.md 10: "the tier of the fair data-set task of the same population"). Time limit 12:00:00 for every task (as the
# fair data-set report). Expected end = now + margin + max(longest task, CPU-hours / cores) over the selected rows; verdict "ok" only if that is before the maintenance start or the start is
# after its end, and no task is estimated above 12 h. Writes <KN_OUT>/resources/<stem>_<time>_<rate>[_pK].{tsv,env} (one report per rate; a rate's list is cut into pieces of at most 4,000
# characters) with KN_MEM, KN_TIME, KN_EXPECTED_END, KN_VERDICT, KN_CPU_HOURS, KN_TASKS, KN_RATE, KN_ARRAY and KN_TIMING_NOTE, and <stem>_<time>_by_rate.tsv. hpc/submit_bias.sh reads the .env.
# A timing file whose `source` says "dry" (the dry run: lit4, 115 days, on the Mac, peak_memory_mb there is the current resident size, not the peak) is NOT production timing: the report says so
# (item timing_is_production = FALSE, KN_TIMING_NOTE, and a line on the screen). The timing is of the whole process, start-up included (it is paid by every task).
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
source(file.path(KN_STUDY, "R", "kn_tables_lib.R")); source(file.path(KN_STUDY, "R", "kn_tables_v4.R"))
# Tao, 2026-12-11: the reservation 2026Q4Maintenance was removed early; submit now. Only change against R/kn_resources_bias.R: the maintenance end below (verified by `scontrol show reservation` at 09:30; the next MAINT ALL_NODES reservation starts 2027-03-10).
KT$maintenance[2] <- "2026-12-11 09:30:00"
kn_compress_ints <- function(v) { v <- sort(unique(as.integer(v))); if (!length(v)) return(""); r <- split(v, cumsum(c(1, diff(v) != 1))); paste(vapply(r, function(z) if (length(z) == 1) as.character(z) else paste0(z[1], "-", z[length(z)]), ""), collapse = ",") }
kn_expand_ints <- function(txt) { if (!nzchar(txt)) return(integer(0)); unlist(lapply(strsplit(txt, ",", fixed = TRUE)[[1L]], function(p) if (grepl("-", p)) { ab <- as.integer(strsplit(p, "-", fixed = TRUE)[[1L]]); seq(ab[1L], ab[2L]) } else as.integer(p))) }
kn_split_list <- function(v, max_chars = 4000L) {   # Slurm refuses an --array string longer than 4,096 characters: cut at run boundaries
  runs <- strsplit(kn_compress_ints(v), ",", fixed = TRUE)[[1L]]
  if (!length(runs) || !nzchar(runs[1L])) return(character(0))
  out <- character(0); cur <- character(0)
  for (r in runs) { if (length(cur) && nchar(paste(c(cur, r), collapse = ",")) > max_chars) { out <- c(out, paste(cur, collapse = ",")); cur <- character(0) }; cur <- c(cur, r) }
  c(out, paste(cur, collapse = ","))
}
# timing rows from finished bias result files (the fields seconds_process and peak_memory_mb, and the table row). Development or dry-split folders only.
kn_bias_timing <- function(dirs, source = "measured") {
  nd <- vapply(dirs, function(d) { if (!dir.exists(d)) stop("no such folder: ", d, call. = FALSE); normalizePath(d) }, "")
  okdir <- basename(nd) %in% c("development", "calibration") & grepl("(^|_)datasets_bias$", basename(dirname(nd)))
  if (!all(okdir)) stop("only a development folder (<results>/datasets_bias/development) or the dry split's folder (<results>/dry_v4_datasets_bias/calibration) is read for timing; refused: ",
                        paste(nd[!okdir], collapse = ", "), call. = FALSE)
  fs <- unlist(lapply(nd, list.files, pattern = "[.]rds$", recursive = TRUE, full.names = TRUE))
  if (any(grepl("/sealed/", fs, fixed = TRUE))) stop("a sealed file is never read for timing (BIAS_ARM.md 9)", call. = FALSE)
  if (!length(fs)) stop("no bias results in ", paste(nd, collapse = ", "), call. = FALSE)
  do.call(rbind, lapply(fs, function(f) { x <- readRDS(f)
    data.frame(rate_id = x$row$rate_id, bias_kind = if (x$row$bias_level == "miss") "miss" else "strength", generator = x$row$generator,
               seconds = x$seconds_process, peak_memory_mb = x$peak_memory_mb, source = source, stringsAsFactors = FALSE) }))
}
opt <- function(name, default = NULL) { i <- match(name, a); if (is.na(i)) return(default); if (i == length(a)) stop(name, " needs a value", call. = FALSE); v <- a[i + 1L]; a <<- a[-c(i, i + 1L)]; v }
a <- commandArgs(TRUE)
if (length(a) >= 1L && a[1L] == "--timing") {
  src <- opt("--source", "measured"); a <- a[-1L]
  if (length(a) < 2L) stop("usage: kn_resources_bias.R --timing OUT.tsv [--source TEXT] DIR [DIR ...]", call. = FALSE)
  kt_write_tsv(kn_bias_timing(a[-1L], src), a[1L]); cat("timing written:", a[1L], "\n"); quit()
}
fair_spec <- opt("--fair-tiers"); margin_h <- as.numeric(opt("--margin", "6")); rows_spec <- opt("--rows")
if (length(a) != 4L) stop("usage: kn_resources_bias.R TABLE TIMING CORES CORES_SOURCE --fair-tiers SPEC [--margin H] [--rows LIST]  |  --timing OUT.tsv [--source TEXT] DIR...", call. = FALSE)
if (is.null(fair_spec) || !nzchar(fair_spec)) stop("--fair-tiers is required: the memory tier of the fair data-set task at each rate (known after the fair data-set probe). No report without it.", call. = FALSE)
table_file <- file.path(KN_STUDY, a[1L]); x <- utils::read.delim(table_file, stringsAsFactors = FALSE)
tfiles <- vapply(strsplit(a[2L], ",", fixed = TRUE)[[1L]], function(f) if (file.exists(f)) f else file.path(KN_STUDY, f), "")
if (!length(tfiles) || !all(file.exists(tfiles))) stop("no timing source: give the measured bias tasks' timing table (no number is estimated without it)", call. = FALSE)
cores <- as.numeric(a[3L]); cores_source <- a[4L]
if (is.na(cores) || cores <= 0) stop("CORES is required (cores available at once)", call. = FALSE)
if (!nzchar(cores_source)) stop("CORES_SOURCE is required (where the number of cores comes from)", call. = FALSE)
if (!is.null(rows_spec)) { want <- kn_expand_ints(rows_spec); if (anyNA(want) || !all(want %in% x$bias_task)) stop("--rows names a task that is not in the table", call. = FALSE); x <- x[x$bias_task %in% want, ] }
stopifnot(nrow(x) >= 1L)
fp <- strsplit(strsplit(fair_spec, ",", fixed = TRUE)[[1L]], "=", fixed = TRUE)
if (!all(vapply(fp, length, 1L) == 2L)) stop("--fair-tiers: write rate=TIER pairs, e.g. lit1=16G,lit4=64G or all=64G", call. = FALSE)
fair <- stats::setNames(vapply(fp, `[`, "", 2L), vapply(fp, `[`, "", 1L))
if (!all(fair %in% KT$tiers)) stop("--fair-tiers: not a tier of KT$tiers (", paste(KT$tiers, collapse = " "), "): ", paste(fair[!(fair %in% KT$tiers)], collapse = ", "), call. = FALSE)
rates <- unique(x$rate_id)
fair_of <- vapply(rates, function(r) if (r %in% names(fair)) fair[[r]] else if ("all" %in% names(fair)) fair[["all"]] else NA_character_, "")
if (anyNA(fair_of)) stop("--fair-tiers has no tier for the rate(s): ", paste(rates[is.na(fair_of)], collapse = ", "), call. = FALSE)
names(fair_of) <- rates
tm <- do.call(rbind, lapply(tfiles, function(f) { z <- utils::read.delim(f, stringsAsFactors = FALSE); if (!("source" %in% names(z))) z$source <- "measured"; z[, c("rate_id", "bias_kind", "generator", "seconds", "peak_memory_mb", "source")] }))
stopifnot(nrow(tm) >= 1L)
kd <- ifelse(x$bias_kind == "miss", "miss", "strength")
key_t <- paste(tm$rate_id, tm$bias_kind); key_x <- paste(x$rate_id, kd)
spd <- tapply(tm$seconds, key_t, median)
fallback <- setdiff(unique(key_x), names(spd))
for (m in fallback) { rt <- sub(" .*", "", m); alt <- names(spd)[startsWith(names(spd), paste0(rt, " "))]; if (!length(alt)) alt <- names(spd); spd[m] <- max(spd[alt]) }
sec <- unname(spd[key_x])
peak_rate <- tapply(tm$peak_memory_mb, tm$rate_id, max); mem_fallback <- setdiff(rates, names(peak_rate))
for (r in mem_fallback) peak_rate[r] <- max(tm$peak_memory_mb)
tier_gb <- as.numeric(sub("G", "", KT$tiers))
meas_tier <- vapply(rates, function(r) { n <- which(tier_gb >= 2 * peak_rate[[r]] / 1024)[1L]; if (is.na(n)) length(KT$tiers) else n }, 1L)
fair_idx <- match(fair_of, KT$tiers)
tier_idx <- pmax(meas_tier, fair_idx); names(tier_idx) <- rates
now <- Sys.time()
longest_h <- max(sec) / 3600; cpu_h <- sum(sec) / 3600
end_h <- margin_h + max(longest_h, cpu_h / cores); end <- now + end_h * 3600
m0 <- as.POSIXct(KT$maintenance[1]); m1 <- as.POSIXct(KT$maintenance[2])
ok <- ((end <= m0) || (now >= m1)) && longest_h <= 12
fmt <- function(t) format(t, "%Y-%m-%d %H:%M:%S")
srcs <- paste(sort(unique(tm$source)), collapse = " | "); is_prod <- !any(grepl("dry|not production", tm$source, ignore.case = TRUE))
note <- if (is_prod) srcs else paste0("NOT PRODUCTION TIMING: ", srcs)
dir.create(file.path(KN_OUT, "resources"), showWarnings = FALSE, recursive = TRUE)
base <- file.path(KN_OUT, "resources", sprintf("%s_%s", sub("[.]tsv$", "", basename(table_file)), format(now, "%Y%m%dT%H%M%S")))
summ <- list(); written <- integer(0)
for (r in rates) {
  sel <- x$rate_id == r; ids <- x$bias_task[sel]; pieces <- kn_split_list(ids)
  for (k in seq_along(pieces)) {
    pk <- kn_expand_ints(pieces[k]); s2 <- x$bias_task %in% pk
    tier <- KT$tiers[tier_idx[[r]]]
    rp <- data.frame(item = c("kind", "table", "rate", "tasks", "tasks_selected", "timing_file", "timing_rows", "timing_source", "timing_is_production", "seconds_median", "seconds_max", "longest_estimate_hours", "over_12h",
                               "peak_memory_mb_max_measured_of_rate", "memory_tier_from_bias_peak", "memory_tier_fair_data_set", "memory_tier", "time_limit", "cpu_hours", "cpu_hours_selected", "cores", "cores_source",
                               "queue_margin_hours", "expected_end_hours", "expected_end", "maintenance", "fallback_cells", "memory_fallback_rates", "seconds_basis", "verdict_ok"),
                      value = c("dataset_bias", a[1L], r, sum(s2), nrow(x), a[2L], nrow(tm), srcs, is_prod, round(median(sec[s2]), 1), round(max(sec[s2]), 1), round(max(sec[s2]) / 3600, 2), longest_h > 12,
                                round(peak_rate[[r]], 1), KT$tiers[meas_tier[[r]]], fair_of[[r]], tier, "12:00:00", round(sum(sec[s2]) / 3600, 1), round(cpu_h, 1), cores, cores_source,
                                margin_h, round(end_h, 1), fmt(end), paste(KT$maintenance, collapse = " to "), if (length(fallback)) paste(fallback, collapse = " | ") else "none",
                                if (length(mem_fallback)) paste(mem_fallback, collapse = ", ") else "none",
                                "median measured seconds (whole process) of the class rate id x kind; fallback = slowest measured cell of the same rate, else the slowest. Memory = the larger of 2 x the measured bias peak and the fair data-set tier of the rate", ok),
                      stringsAsFactors = FALSE)
    env <- c(KN_MEM = tier, KN_TIME = "12:00:00", KN_EXPECTED_END = fmt(end), KN_VERDICT = if (ok) "ok" else "not_ok", KN_CPU_HOURS = round(sum(sec[s2]) / 3600, 1), KN_TASKS = sum(s2), KN_RATE = r,
             KN_ARRAY = pieces[k], KN_TIMING_NOTE = note)
    b <- paste0(base, "_", r, if (length(pieces) > 1L) paste0("_p", k))
    kt_write_tsv(rp, paste0(b, ".tsv")); writeLines(paste0(names(env), "=", env), paste0(b, ".env")); written <- c(written, pk)
    summ[[length(summ) + 1L]] <- data.frame(report = basename(b), rate = r, tasks = sum(s2), memory_tier = tier, memory_tier_from_bias_peak = KT$tiers[meas_tier[[r]]], memory_tier_fair_data_set = fair_of[[r]],
                                            seconds_median = round(median(sec[s2]), 1), cpu_hours = round(sum(sec[s2]) / 3600, 1), array_chars = nchar(pieces[k]), stringsAsFactors = FALSE)
  }
}
stopifnot(!anyDuplicated(written), identical(sort(written), sort(x$bias_task)), all(vapply(summ, function(z) z$array_chars <= 4096L, TRUE)))
g <- do.call(rbind, summ); kt_write_tsv(g, paste0(base, "_by_rate.tsv"))
cat(sprintf("table %s: %d rows selected; fallback cells: %s; expected end %s; verdict %s\n", a[1L], nrow(x), if (length(fallback)) paste(fallback, collapse = " | ") else "none", fmt(end), if (ok) "ok" else "NOT OK"))
if (!is_prod) cat("NOTE: ", note, "\n", sep = "")
print(g, row.names = FALSE); cat("reports:", paste0(base, "_<rate>.env"), "\n")
