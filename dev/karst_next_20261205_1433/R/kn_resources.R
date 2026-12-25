# kn_resources.R -- the resource report of an array (package C5b). Every number is computed; nothing is typed by hand.
#
#   Rscript R/kn_resources.R KIND TABLE TIMING CORES CORES_SOURCE [QUEUE_MARGIN_H] [--by-rate] [--upper-bound generator:rate,...]
#     KIND     population | dataset
#     TABLE    task table relative to the study (design/tables/populations.tsv, ...)
#     TIMING   TSV (or a comma list of TSV files, joined) with columns generator, condition_id, rate_id, end_day, seconds, peak_memory_mb. Made by
#              kn_pilot_timing() (pilot populations: R/kn_pilot_report.R writes it) or kn_dataset_timing() (data sets of a
#              dry run or of the first finished tasks). REQUIRED: no timing source, no report.
#     CORES    cores expected to be available at once. REQUIRED, with CORES_SOURCE saying where the number comes from
#              (for example "sinfo on 2026-12-06 14:00: 640 idle cpus in xxlarge"); both are written into the report.
#     QUEUE_MARGIN_H  hours allowed for the queue before the first task starts (default 6; stated in the report).
#     --by-rate  (populations; for data sets it is not applied: their memory does not depend on the rate and the whole-table report is one contiguous list). A rate's list is cut into several
#              reports (<name>_<rate>_p1 ...) if it is longer than 4,000 characters (Slurm's limit 4,096); the report checks that every row is in exactly one list.
#              Besides the report of the whole table, one report per rate id of the table (<name>_<rate>.tsv/.env): memory tier and time limit from that rate's
#              rows alone, KN_ARRAY = the task numbers of that rate (hpc/submit.sh runs them as one array), the expected end and the verdict from the whole table (the
#              arrays share the cores). Version 4.1: lit4 needs a tier above lit1-lit3 (pilot peak 7.7 GB at 510 days), so one tier for all would be wasteful.
#     --stats-overhead X   (populations) seconds are multiplied by 1 + X for the timeline's statistics, which the pilot's timing does not hold (default 1; see kn_resource_report)
#     --upper-bound generator:rate,...   timing cells that are upper bounds (the pilot timed them with a slower build: ABM-alfak lit1-lit3 come from the simulator
#              without speed_B.patch; production uses the patch). The report names them and marks every rate group that holds one.
# Version 4.1: the literature-rate pilot's timing (results_hpc/pilot/pilot_rate_lit_merged/timing_lit.tsv) is the source for lit1-lit4, all at end day 510; the production
# end days are 282 and 312, so seconds are scaled by end day (an upper bound: the cost per day grows with the age of a population). Memory is not scaled down.
# The r1 controls are in no table of that pilot: add the second pilot's timing (results_hpc/pilot/pilot_populations_ext/timing.tsv) as a second file; where a class
# has no cell the slowest cell of the generator is taken and named (fallback cells).
# Estimate per population: seconds = median(seconds / end_day) of the pilot's populations of the same generator, class and
# rate x end_day (class: kn_class()); a class with no pilot cell takes the slowest cell of the generator and is NAMED in the
# report (fallback cells). Memory = 2 x the largest pilot peak of the class x max(1, END / the pilot's largest end day),
# rounded up to a tier of KT$tiers. Time limit = 1.5 x the longest estimate, rounded up to a whole hour, at most 12:00:00; a
# longest estimate above 12 h is flagged (the add-hours monitor extends the job) and the report gives no "ok".
# Expected end = now + margin + max(longest task, CPU-hours / cores). Verdict "ok" only if that is before 2026-12-08 12:00 or
# the start is after 2026-12-11 18:00. Writes <KN_OUT>/resources/<stem>_<time>.tsv and the same keys as <name>.env, which
# hpc/submit.sh reads (--report): KN_MEM, KN_TIME, KN_EXPECTED_END, KN_VERDICT, KN_CPU_HOURS, KN_TASKS.
kn_class <- function(cond) {
  with(cond, ifelse(kind %in% c("control_grf", "control_flat", "family_level"), "control",
         ifelse(kind == "driver", "driver", ifelse(!is.na(J) | !is.na(J_set), paste0("mix_J", ifelse(is.na(J), "var", J)), "mix_fam"))))
}
kn_pilot_timing <- function(pilot_dir) {   # from pilot .rds files (run on the HPC after the pilot)
  fs <- list.files(pilot_dir, pattern = "[.]rds$", recursive = TRUE, full.names = TRUE)
  if (!length(fs)) stop("no pilot results in ", pilot_dir, call. = FALSE)
  do.call(rbind, lapply(fs, function(f) { x <- readRDS(f); r <- x$row
    data.frame(generator = r$generator, condition_id = r$condition_id, rate_id = r$rate_id, end_day = max(x$record_days),
               seconds = x$seconds + x$startup_seconds, peak_memory_mb = x$peak_memory_mb,   # start-up counted: it is paid by every task
               seconds_with_age_runs = if (is.null(x$age_timing)) NA_real_ else x$seconds + x$startup_seconds + sum(x$age_timing$seconds[-which.max(x$age_timing$end_day)]), stringsAsFactors = FALSE) }))
}
kn_dataset_timing <- function(dataset_dir) {   # from finished data-set results (peak memory and seconds are in every result)
  fs <- list.files(dataset_dir, pattern = "[.]rds$", recursive = TRUE, full.names = TRUE)
  if (!length(fs)) stop("no data-set results in ", dataset_dir, call. = FALSE)
  do.call(rbind, lapply(fs, function(f) { x <- readRDS(f)
    data.frame(generator = "dataset", condition_id = x$row$condition_id, rate_id = x$row$rate_id, end_day = NA_real_, seconds = x$seconds_process,   # the whole process, start-up included

               peak_memory_mb = x$peak_memory_mb, stringsAsFactors = FALSE) }))
}
kn_read_timing <- function(files) {   # a comma list of timing files, joined on their common columns
  fs <- strsplit(files, ",", fixed = TRUE)[[1L]]
  x <- lapply(fs, function(f) { if (!file.exists(f)) stop("no timing file: ", f, call. = FALSE); utils::read.delim(f, stringsAsFactors = FALSE) })
  cols <- Reduce(intersect, lapply(x, names)); do.call(rbind, lapply(x, `[`, cols))
}
kn_expand_ints <- function(txt) { if (!nzchar(txt)) return(integer(0)); unlist(lapply(strsplit(txt, ",", fixed = TRUE)[[1L]], function(p) if (grepl("-", p)) { ab <- as.integer(strsplit(p, "-", fixed = TRUE)[[1L]]); seq(ab[1L], ab[2L]) } else as.integer(p))) }
# Slurm refuses an --array string longer than 4,096 characters (slurmctld); a list is cut at run boundaries into pieces of at most `max_chars` (audit C6-V4b F6)
kn_split_list <- function(v, max_chars = 4000L) {
  runs <- strsplit(kn_compress_ints(v), ",", fixed = TRUE)[[1L]]
  if (!length(runs) || !nzchar(runs[1L])) return(character(0))
  out <- character(0); cur <- character(0)
  for (r in runs) { if (length(cur) && nchar(paste(c(cur, r), collapse = ",")) > max_chars) { out <- c(out, paste(cur, collapse = ",")); cur <- character(0) }; cur <- c(cur, r) }
  c(out, paste(cur, collapse = ","))
}
kn_compress_ints <- function(v) { v <- sort(unique(as.integer(v))); if (!length(v)) return(""); r <- split(v, cumsum(c(1, diff(v) != 1))); paste(vapply(r, function(z) if (length(z) == 1) as.character(z) else paste0(z[1], "-", z[length(z)]), ""), collapse = ",") }
kn_resource_report <- function(kind, table_file, timing_file, cores, cores_source, margin_h = 6, now = Sys.time(), conditions_file, rate = NULL, upper_bound = character(0), stats_overhead = 1, tasks = NULL) {
  if (is.null(timing_file) || !nzchar(timing_file) || !all(file.exists(strsplit(timing_file, ",", fixed = TRUE)[[1L]]))) stop("no timing source: give a pilot or dry-run timing table (no number is estimated without it)", call. = FALSE)
  if (is.null(cores) || is.na(cores) || cores <= 0) stop("CORES is required (cores available at once)", call. = FALSE)
  if (is.null(cores_source) || !nzchar(cores_source)) stop("CORES_SOURCE is required (where the number of cores comes from)", call. = FALSE)
  x <- utils::read.delim(table_file, stringsAsFactors = FALSE)
  cond <- utils::read.delim(conditions_file, stringsAsFactors = FALSE)
  n <- nrow(x)
  tm <- kn_read_timing(timing_file)
  fallback <- character(0)
  if (kind == "population") {
    tm$class <- kn_class(cond[match(tm$condition_id, cond$condition_id), ]); x$class <- kn_class(cond[match(x$condition_id, cond$condition_id), ])
    key_t <- paste(tm$generator, tm$class, tm$rate_id); key_x <- paste(x$generator, x$class, x$rate_id)
    spd <- tapply(tm$seconds / tm$end_day, key_t, median); mem <- tapply(tm$peak_memory_mb, key_t, max)
    fallback <- setdiff(unique(key_x), names(spd))
    for (m in fallback) { g <- sub(" .*", "", m); rt <- sub("^.* ", "", m)
      alt <- names(spd)[startsWith(names(spd), paste0(g, " ")) & endsWith(names(spd), paste0(" ", rt))]   # the slowest cell of the generator AT THE SAME RATE; only if there is none, of the generator
      if (!length(alt)) alt <- names(spd)[startsWith(names(spd), paste0(g, " "))]
      if (!length(alt)) stop("no pilot cell of generator ", g, call. = FALSE)
      spd[m] <- max(spd[alt]); mem[m] <- max(mem[alt]) }
    sec <- unname(spd[key_x]) * x$end_day
    scale_end <- max(1, max(x$end_day) / max(tm$end_day))
    mb <- unname(mem[key_x]) * scale_end
  } else {
    d <- tm[tm$generator == "dataset", ]
    if (!nrow(d)) stop("the timing table has no data-set rows", call. = FALSE)
    sec <- rep(median(d$seconds), n); mb <- rep(max(d$peak_memory_mb), n); scale_end <- 1
  }
  # the timing's seconds are the simulation only; a population task also computes the timeline (the fitness of every clone on every record day). Version 4.1: the wall
  # time of the 42 ABM-alfak lit4 tasks of the side line (sacct, median 2,550 s) exceeds their timing seconds with the age runs (median 1,697 s) by 0.5 and their simulation
  # seconds (median 965 s) by 0.88: the default 1 adds the simulation's seconds once more (an upper bound). A dry run on the Mac took 4 times the simulation (log/C5b_V4.md).
  if (kind == "population" && stats_overhead > 0) sec <- sec * (1 + stats_overhead)
  age_note <- "not a pilot table"
  if (startsWith(basename(table_file), "pilot_populations")) {   # a pilot task also runs the population to 1/4 and 1/2 of END (kn_population_task.R)
    ratio <- if ("seconds_with_age_runs" %in% names(tm) && any(!is.na(tm$seconds_with_age_runs))) stats::median(tm$seconds_with_age_runs / tm$seconds, na.rm = TRUE) else 1.75
    sec <- sec * ratio; age_note <- sprintf("pilot table: x %.2f for the extra age runs (%s)", ratio, if ("seconds_with_age_runs" %in% names(tm) && any(!is.na(tm$seconds_with_age_runs))) "measured" else "assumed 1.75 = 1 + 0.25 + 0.5")
  }
  # a rate group (--by-rate): memory tier, time limit and the task list from its rows; the expected end and the verdict from all rows (the arrays share the cores)
  sel <- if (is.null(rate)) rep(TRUE, n) else x$rate_id == rate
  if (!is.null(tasks)) sel <- sel & (if (kind == "population") x$task else x$dataset_task) %in% tasks     # a piece of a rate's list (kn_split_list)
  if (!any(sel)) stop("no task of rate ", rate, " in ", table_file, call. = FALSE)
  ub_key <- paste(x$generator, x$rate_id, sep = ":"); is_ub <- ub_key %in% upper_bound
  tier_gb <- as.numeric(sub("G", "", KT$tiers)); need_gb <- 2 * max(mb[sel]) / 1024
  tier <- KT$tiers[which(tier_gb >= need_gb)[1L]]; if (is.na(tier)) tier <- tail(KT$tiers, 1L)
  longest_h <- max(sec[sel]) / 3600; longest_all_h <- max(sec) / 3600
  # Version 4.1 (audit C6-V4b F1): every task gets the full 12:00:00, for every rate and for the replay array. The estimate (class median, scaled by end day, statistics
  # added) cannot promise a task of 1 or 3 hours: 12 of the 140 ABM-Karst lit4 pilot rows would exceed 3,600 s, and a task killed at its limit when the add-hours monitor has not
  # started is lost (the first pilot lost two this way). The limit costs nothing: Slurm frees the core when the task ends. longest_h still decides whether a task could pass 12 h.
  limit_h <- 12
  cpu_h <- sum(sec[sel]) / 3600; cpu_all_h <- sum(sec) / 3600
  end_h <- margin_h + max(longest_all_h, cpu_all_h / cores)
  end <- now + end_h * 3600
  m0 <- as.POSIXct(KT$maintenance[1]); m1 <- as.POSIXct(KT$maintenance[2])
  ok <- ((end <= m0) || (now >= m1)) && longest_all_h <= 12
  ub_present <- sort(unique(ub_key[is_ub])); ub_group <- any(is_ub & sel)
  rows <- data.frame(item = c("kind", "table", "rate_group", "tasks", "tasks_in_table", "timing_file", "seconds_median", "seconds_max", "longest_estimate_hours", "over_12h",
                              "peak_memory_mb_max_pilot", "memory_scale_for_end_day", "memory_tier", "time_limit", "cpu_hours", "cpu_hours_table", "cores", "cores_source",
                              "age_runs", "queue_margin_hours", "expected_end_hours", "expected_end", "maintenance", "fallback_cells", "upper_bound_cells", "upper_bound_in_group",
                              "seconds_basis", "statistics_overhead", "verdict_ok"),
                     value = c(kind, table_file, if (is.null(rate)) "all" else rate, sum(sel), n, timing_file, round(median(sec[sel]), 1), round(max(sec[sel]), 1), round(longest_h, 2), longest_all_h > 12,
                               round(need_gb * 1024 / 2, 1), round(scale_end, 2), tier, sprintf("%02d:00:00", limit_h), round(cpu_h, 1), round(cpu_all_h, 1), cores, cores_source,
                               age_note, margin_h, round(end_h, 1), format(end, "%Y-%m-%d %H:%M:%S"), paste(KT$maintenance, collapse = " to "),
                               if (length(fallback)) paste(fallback, collapse = " | ") else "none",
                               if (length(ub_present)) paste(ub_present, collapse = ", ") else "none", ub_group,
                               "seconds = median pilot seconds per day x end day (pilot end day 510 or longer): an upper bound where the cost per day grows with age",
                               if (kind == "population") sprintf("x %.2f (the timeline's statistics, added to the simulation seconds; --stats-overhead)", 1 + stats_overhead) else "not applied (data-set timing is a whole process)", ok), stringsAsFactors = FALSE)
  attr(rows, "env") <- c(KN_MEM = tier, KN_TIME = sprintf("%02d:00:00", limit_h), KN_EXPECTED_END = format(end, "%Y-%m-%d %H:%M:%S"),
                         KN_VERDICT = if (ok) "ok" else "not_ok", KN_CPU_HOURS = round(cpu_h, 1), KN_TASKS = sum(sel),
                         if (!is.null(rate) || !is.null(tasks)) c(KN_RATE = if (is.null(rate)) "all" else rate, KN_ARRAY = kn_compress_ints(if (kind == "population") x$task[sel] else x$dataset_task[sel])),
                         KN_UPPER_BOUND = if (ub_group) "yes" else "no")
  attr(rows, "group") <- data.frame(rate = if (is.null(rate)) "all" else rate, tasks = sum(sel), seconds_median = round(median(sec[sel]), 1), seconds_max = round(max(sec[sel]), 1),
                                    longest_hours = round(longest_h, 2), cpu_hours = round(cpu_h, 1), memory_tier = tier, time_limit = sprintf("%02d:00:00", limit_h),
                                    upper_bound = ub_group, stringsAsFactors = FALSE)
  rows
}
if (sys.nframe() == 0L && length(commandArgs(TRUE)) >= 1L) {
  a <- commandArgs(TRUE)
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  source(file.path(KN_STUDY, "R", "kn_tables_lib.R"))
  by_rate <- "--by-rate" %in% a
  so <- if ("--stats-overhead" %in% a) as.numeric(a[match("--stats-overhead", a) + 1L]) else 1
  ub <- if ("--upper-bound" %in% a) strsplit(a[match("--upper-bound", a) + 1L], ",", fixed = TRUE)[[1L]] else character(0)
  drop <- c(which(a %in% c("--by-rate", "--upper-bound", "--stats-overhead")), if (length(ub)) match("--upper-bound", a) + 1L, if ("--stats-overhead" %in% a) match("--stats-overhead", a) + 1L)
  a <- if (length(drop)) a[-drop] else a
  if (length(a) < 5L) stop("usage: kn_resources.R KIND TABLE TIMING CORES CORES_SOURCE [QUEUE_MARGIN_H] [--by-rate] [--upper-bound generator:rate,...] [--stats-overhead X]", call. = FALSE)
  tf <- file.path(KN_STUDY, a[2L])
  tm_files <- paste(vapply(strsplit(a[3L], ",", fixed = TRUE)[[1L]], function(f) if (file.exists(f)) f else file.path(KN_STUDY, f), ""), collapse = ",")
  cf <- file.path(KN_STUDY, "design", "tables", "conditions.tsv"); margin <- if (length(a) >= 6L) as.numeric(a[6L]) else 6
  dir.create(file.path(KN_OUT, "resources"), showWarnings = FALSE, recursive = TRUE)
  base <- file.path(KN_OUT, "resources", sprintf("%s_%s", sub("[.]tsv$", "", basename(tf)), format(Sys.time(), "%Y%m%dT%H%M%S")))
  emit <- function(r, b) { kt_write_tsv(r, paste0(b, ".tsv")); writeLines(paste0(names(attr(r, "env")), "=", attr(r, "env")), paste0(b, ".env")); cat("report:", paste0(b, ".env"), "\n") }
  r <- kn_resource_report(a[1L], tf, tm_files, as.numeric(a[4L]), a[5L], margin, conditions_file = cf, upper_bound = ub, stats_overhead = so)
  cat(sprintf("%-28s %s\n", r$item, r$value), sep = "")
  emit(r, base)
  if (by_rate && a[1L] == "dataset") {
    cat("\n--by-rate: not applied to data sets. Their memory does not depend on the rate, and a list by rate is scattered (5,983 to 9,601 characters, above Slurm's 4,096).",
        "The whole-table report is the array: all rows, one contiguous list, one task per data set.\n")
  } else if (by_rate) {
    tx <- utils::read.delim(tf, stringsAsFactors = FALSE); id_col <- if (a[1L] == "population") "task" else "dataset_task"
    rates <- unique(tx$rate_id); rg <- list(); written <- integer(0); lens <- integer(0)
    for (rt in rates) {
      rows_rt <- tx[[id_col]][tx$rate_id == rt]; pieces <- kn_split_list(rows_rt)     # one piece when the list fits, else several arrays of this rate
      for (k in seq_along(pieces)) {
        pk <- kn_expand_ints(pieces[k])
        z <- kn_resource_report(a[1L], tf, tm_files, as.numeric(a[4L]), a[5L], margin, conditions_file = cf, rate = rt, upper_bound = ub, stats_overhead = so, tasks = if (length(pieces) > 1L) pk)
        emit(z, paste0(base, "_", rt, if (length(pieces) > 1L) paste0("_p", k)))
        g <- attr(z, "group"); if (length(pieces) > 1L) g$rate <- paste0(rt, "_p", k); rg[[length(rg) + 1L]] <- g
        written <- c(written, pk); lens <- c(lens, nchar(pieces[k]))
      }
    }
    # every row of the table exactly once in the lists of the reports written, each list within Slurm's limit
    stopifnot(!anyDuplicated(written), identical(sort(written), sort(tx[[id_col]])), all(lens <= 4096L))
    g <- do.call(rbind, rg); kt_write_tsv(g, paste0(base, "_by_rate.tsv"))
    cat("\nby rate (memory tier and time limit from each rate's rows; one array per report):\n"); print(g, row.names = FALSE)
    cat(sprintf("check: every one of the %d rows exactly once in %d array list(s); the longest list is %d characters (Slurm's limit 4,096)\n", nrow(tx), length(lens), max(lens)))
    cat("upper_bound = TRUE: the group holds timing cells that are upper bounds (", paste(ub, collapse = ", "), ")\n", sep = "")
  }
}
