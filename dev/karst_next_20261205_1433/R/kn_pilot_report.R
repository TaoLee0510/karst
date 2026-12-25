# kn_pilot_report.R -- the pilot's report and the runaway rule (DESIGN.md 10 and 11). Truth only.
#
#   Rscript R/kn_pilot_report.R STEM [--rule]
#     STEM   the results folder of the pilot under KN_OUT: pilot_populations (first run) or pilot_populations_ext (second run)
#     --rule apply the runaway rule to every possible day of the candidate file and write design/tables/t0_active_set.tsv
#            (starting set intersected with the days that pass). Needs the second run (END of every possible day); stops
#            otherwise, and stops if no starting candidate passes; refused once the active set of version 4.1 exists (design/tables/t0_active_set_v4.tsv) (DESIGN 11, consequence 2: report to Tao, no remedy here).
# Writes <KN_OUT>/pilot/<STEM>/: per_population.tsv (wall time, peak memory, seconds by age, file size, attempt, founder share),
#   timing.tsv (input of R/kn_resources.R), cells_by_day.tsv (median and 10%/90% points of mean fitness and of s per cell and record day;
#   populations with phi above 0.5 and above 1), and with --rule runaway.tsv, runaway_days.tsv, runaway_report.md (days removed, the cells
#   that failed and their median s). Sealed-only families (pilot rows 13 and 14): time, memory and pass flags only.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
if_else_na <- function(v) ifelse(is.na(v), "", sprintf(" (value %.3g)", v))
source(file.path(KN_STUDY, "R", "kn_tables_lib.R")); source(file.path(KN_STUDY, "R", "kn_pilot_lib.R")); source(file.path(KN_STUDY, "R", "kn_resources.R")); source(file.path(KN_STUDY, "R", "kn_tables_v4.R"))
a <- commandArgs(TRUE); rule <- "--rule" %in% a; a <- setdiff(a, "--rule")
if (length(a) != 1L) stop("usage: kn_pilot_report.R STEM [--rule]", call. = FALSE)
tab <- file.path(KN_STUDY, "design", "tables")
if (rule) kt_guard_old_active_set(tab)   # version 4.1: stops (before anything is read) once design/tables/t0_active_set_v4.tsv exists; --rule writes the first pilot's t0_active_set.tsv
conditions <- utils::read.delim(file.path(tab, "conditions.tsv"), stringsAsFactors = FALSE)
par <- utils::read.delim(file.path(tab, "observation_params.tsv"), stringsAsFactors = FALSE)
I <- as.numeric(par$value[par$item %in% c("I1", "I2", "I3")])
pops <- kn_load_pops(file.path(KN_OUT, a[[1L]]))
out <- file.path(KN_OUT, "pilot", a[[1L]]); dir.create(out, recursive = TRUE, showWarnings = FALSE)
cond_of <- vapply(pops, function(p) p$row$condition_id, ""); so <- conditions$sealed_only[match(cond_of, conditions$condition_id)]
per <- do.call(rbind, lapply(seq_along(pops), function(i) { p <- pops[[i]]; at <- p$age_timing
  data.frame(population_id = p$row$population_id, condition_id = p$row$condition_id, generator = p$row$generator, rate_id = p$row$rate_id, base_seed = p$row$base_seed,
             seconds = p$seconds + p$startup_seconds, peak_memory_mb = p$peak_memory_mb, file_mb = if (so[i]) NA_real_ else p$file_mb,   # sealed-only families: time, memory and validity only
             attempt = if (so[i]) NA else p$landscape_info$attempt, founder_dead_share = if (so[i]) NA_real_ else p$landscape_info$founder_dead_share,
             seconds_by_age = if (is.null(at)) NA_character_ else paste(sprintf("%g:%.2f", at$end_day, at$seconds), collapse = ";"),
             seconds_with_age_runs = if (is.null(at)) NA_real_ else p$seconds + p$startup_seconds + sum(at$seconds[-which.max(at$end_day)]),
             age_snapshots_identical = if (is.null(at)) NA else all(at$snapshots_identical[!is.na(at$snapshots_identical)]), stringsAsFactors = FALSE) }))
kt_write_tsv(per, file.path(out, "per_population.tsv"))
kt_write_tsv(data.frame(generator = per$generator, condition_id = per$condition_id, rate_id = per$rate_id, end_day = vapply(pops, function(p) max(p$record_days), 1),
                        seconds = per$seconds, peak_memory_mb = per$peak_memory_mb, seconds_with_age_runs = per$seconds_with_age_runs), file.path(out, "timing.tsv"))
cells <- do.call(rbind, lapply(seq_along(pops), function(i) { p <- pops[[i]]; if (so[i]) return(NULL)
  data.frame(cell = paste(p$row$condition_id, p$row$generator, p$row$rate_id, sep = "|"), population_id = p$row$population_id, p$timeline[, c("day", "mean_fitness", "speed_ratio", "phi_1pct")], stringsAsFactors = FALSE) }))
if (!is.null(cells)) {
  q <- function(x, p) stats::quantile(x, p, na.rm = TRUE, names = FALSE)
  agg <- do.call(rbind, lapply(split(cells, list(cells$cell, cells$day), drop = TRUE), function(z) data.frame(cell = z$cell[1], day = z$day[1], n = nrow(z),
    fit_median = q(z$mean_fitness, .5), fit_p10 = q(z$mean_fitness, .1), fit_p90 = q(z$mean_fitness, .9), s_median = q(z$speed_ratio, .5), s_p10 = q(z$speed_ratio, .1), s_p90 = q(z$speed_ratio, .9),
    n_phi_gt_0.5 = sum(z$phi_1pct > 0.5, na.rm = TRUE), n_phi_gt_1 = sum(z$phi_1pct > 1, na.rm = TRUE), stringsAsFactors = FALSE)))
  kt_write_tsv(agg, file.path(out, "cells_by_day.tsv"))
}
cat(sprintf("pilot report: %d populations, written to %s\n", length(pops), out))
if (rule) {
  cand <- kt_t0_candidates(file.path(tab, "t0_candidates.tsv"))
  d <- kn_runaway(pops, cand$all, I, conditions)
  kt_write_tsv(d, file.path(out, "runaway.tsv"))
  pass <- kn_runaway_days(d)
  kt_write_tsv(data.frame(day = as.integer(names(pass)), END = vapply(as.integer(names(pass)), kt_end_day, 1, I = I), pass = unname(pass), starting = as.integer(names(pass)) %in% cand$start), file.path(out, "runaway_days.tsv"))
  active <- sort(intersect(cand$start, as.integer(names(pass))[pass]))
  rep <- c("# Runaway rule (DESIGN 11) on the pilot", "", sprintf("Intervals used: %s days.", paste(I, collapse = ", ")), "")
  for (T in cand$all) { f <- d[d$day == T & !d$pass, ]
    rep <- c(rep, sprintf("- day %d: %s%s", T, if (pass[as.character(T)]) "passes" else "FAILS", if (nrow(f)) paste0(" in ", paste(sprintf("%s part %d%s", f$cell, f$part, if_else_na(f$value)), collapse = "; ")) else "")) }
  rep <- c(rep, "", "If Part 2 removes a day, the first time points are younger for it (DESIGN 11).")
  writeLines(rep, file.path(out, "runaway_report.md"))
  if (!length(active)) { writeLines(rep, stderr()); stop("no starting candidate passes the runaway rule: stop and report to Tao with the pilot table (DESIGN 11, consequence 2)", call. = FALSE) }
  kt_write_tsv(data.frame(day = active, pilot_stem = a[[1L]], intervals = paste(I, collapse = ";"), step = "runaway_rule", written = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z")), file.path(tab, "t0_active_set.tsv"))
  cat("runaway rule: active set", paste(active, collapse = " "), "written to design/tables/t0_active_set.tsv; removed:", paste(setdiff(cand$start, active), collapse = " "), "\n")
}
