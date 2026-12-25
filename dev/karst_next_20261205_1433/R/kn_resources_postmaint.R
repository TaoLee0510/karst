# kn_resources_postmaint.R -- R/kn_resources.R with ONE change: the end of the maintenance window (KT$maintenance[2]) is overridden.
# Reason: the reservation 2026Q4Maintenance was removed early (the next MAINT ALL_NODES reservation, 2027Q1Maintenance, starts 2027-03-10 06:00);
# Tao, 2026-12-11: submit now, do not wait for 18:00. R/kn_resources.R, R/kn_tables_lib.R (and so the manifest) are NOT edited.
#   Rscript R/kn_resources_postmaint.R KIND TABLE TIMING CORES CORES_SOURCE [QUEUE_MARGIN_H] [--by-rate] [--upper-bound ...] [--stats-overhead X]   (same arguments)
# Function part: kn_resources.R is sourced (its main block runs only when sys.nframe() == 0, so it does not run here).
# Main block: copied verbatim from kn_resources.R (the lines from `if (sys.nframe() == 0L ...` to its end), because it cannot be reused without running; its only
# differences are the study path (taken from this file's own location, as there) and the override line marked OVERRIDE.
MAINT_END_OVERRIDE <- "2026-12-11 09:30:00"   # verified 2026-12-11 09:30 by `scontrol show reservation`: no MAINT+ALL_NODES reservation active; next 2027Q1Maintenance from 2027-03-10 06:00
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
source(file.path(KN_STUDY, "R", "kn_tables_lib.R"))
KT$maintenance[2] <- MAINT_END_OVERRIDE   # OVERRIDE
cat("maintenance end overridden to ", MAINT_END_OVERRIDE, ", reservation 2026Q4Maintenance removed early, Tao 2026-12-11\n", sep = "")
source(file.path(KN_STUDY, "R", "kn_resources.R"))   # functions only (main block does not run: sys.nframe() > 0)
if (!identical(KT$maintenance[2], MAINT_END_OVERRIDE)) stop("the override was lost after sourcing kn_resources.R", call. = FALSE)
# ---- main block, verbatim from kn_resources.R lines 141-185, except: the condition (no sys.nframe test here) and the four lines that set the study path and source the boot guard and tables lib (done above, before the override) ----
if (length(commandArgs(TRUE)) >= 1L) {   # CHANGED: kn_resources.R has: sys.nframe() == 0L && length(commandArgs(TRUE)) >= 1L
  a <- commandArgs(TRUE)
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
# ---- added: the statement in the report's own files (a comment line in the .env, which hpc/submit.sh reads by key only, and a note file) ----
if (exists("base", inherits = FALSE)) {
  msg <- sprintf("maintenance end overridden to %s, reservation 2026Q4Maintenance removed early, Tao 2026-12-11 (report made by R/kn_resources_postmaint.R)", MAINT_END_OVERRIDE)
  for (f in paste0(base, c(".env", if (exists("rg", inherits = FALSE)) NULL))) if (file.exists(f)) cat(paste0("# ", msg, "\n"), file = f, append = TRUE)
  for (f in Sys.glob(paste0(base, "*.env"))) if (!any(grepl(msg, readLines(f), fixed = TRUE))) cat(paste0("# ", msg, "\n"), file = f, append = TRUE)
  writeLines(msg, paste0(base, ".maintenance_note.txt"))
}
