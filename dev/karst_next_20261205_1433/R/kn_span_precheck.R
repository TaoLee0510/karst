# kn_span_precheck.R -- the span pre-check on the pilot and the widening rule (DESIGN.md 8.2, 8.3). Truth only.
#
#   Rscript R/kn_span_precheck.R STEM [CARD_FILE]
#   Rscript R/kn_span_precheck.R STEM --read-only --rates r1,lit2 --days 30,60,120,240 --out DIR [--card FILE] [--intervals ..] [--depths ..]
#     READ-ONLY mode (literature-rate pilot, design/RATE_PILOT.md 6): STEM may be a comma list of result folders (the rate pilot: pilot_rate_probe,pilot_rate_lit); for each rate id the bag of 4.1 on the fixed
#     day set is built and its span table written to DIR/span_<rate>.tsv; t0_active_set.tsv is NOT read, NOT written, no day is widened, no other file of design/ is touched.
#     STEM       pilot_populations_ext (needs the records at every possible day)
#     CARD_FILE  default cards/salehi_timepoint_summary.tsv (pooled bag, RULES.md 6.9)
# (Refused once the active set of version 4.1, design/tables/t0_active_set_v4.tsv, exists; the read-only mode is not.)
# Reads design/tables/t0_active_set.tsv (written by kn_pilot_report.R --rule) and <KN_OUT>/pilot/<STEM>/runaway_days.tsv. For ABM-Karst
# pilot populations at r1 of pilot rows 1-12, takes the time points at T, T+I_1, T+I_2, T+I_3 for each active T at the three depths, pools them,
# compares the 5% and 95% quantiles with the 10% and 90% quantiles of the card columns, applies the widening rule (adds 30 and 3840 if a judged
# column is not spanned and the day passes the runaway rule), repeats once, writes the final active set to design/tables/t0_active_set.tsv.
# Output <KN_OUT>/pilot/<STEM>/span_precheck.tsv, span_precheck_widened.tsv (when a day was added), widening_log.tsv, span_precheck.md.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
source(file.path(KN_STUDY, "R", "kn_tables_lib.R")); source(file.path(KN_STUDY, "R", "kn_pilot_lib.R"))
source(file.path(KN_STUDY, "R", "kn_tables_v4.R"))
a <- commandArgs(TRUE)
if ("--read-only" %in% a) {
  opt <- function(name, default) { i <- match(name, a); if (is.na(i)) default else a[i + 1L] }
  tab <- file.path(KN_STUDY, "design", "tables"); par <- utils::read.delim(file.path(tab, "observation_params.tsv"), stringsAsFactors = FALSE)
  I <- if ("--intervals" %in% a) as.numeric(strsplit(opt("--intervals", ""), ",")[[1L]]) else as.numeric(par$value[par$item %in% c("I1", "I2", "I3")])
  D <- if ("--depths" %in% a) as.numeric(strsplit(opt("--depths", ""), ",")[[1L]]) else as.numeric(par$value[par$item %in% c("D1", "D2", "D3")])
  days <- as.integer(strsplit(opt("--days", ""), ",")[[1L]]); rates <- strsplit(opt("--rates", "r1"), ",")[[1L]]
  card <- opt("--card", file.path(KN_STUDY, "cards", "salehi_timepoint_summary.tsv")); out <- opt("--out", ""); if (!nzchar(out)) stop("--out DIR is required in read-only mode", call. = FALSE)
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  spec <- kt_pilot_spec(); dev_conditions <- spec$condition_id[spec$row <= 12]
  fs <- unlist(lapply(strsplit(a[[1L]], ",")[[1L]], function(st) list.files(file.path(KN_OUT, st, "abm_karst"), pattern = "[.]rds$", full.names = TRUE)))
  fs <- fs[!duplicated(basename(fs))]   # a population run in the probe is also a row of the 728 table: count it once
  for (r in rates) {
    f <- fs[grepl(paste0("__", r, "[.]rds$"), fs) & vapply(fs, function(x) any(startsWith(basename(x), paste0("abm_karst__", dev_conditions, "__S"))), TRUE)]
    if (!length(f)) stop("no ABM-Karst population of pilot rows 1-12 at rate ", r, call. = FALSE)
    sim <- kn_sim_timepoints(f, days, I, D, exclude_invalid = TRUE)   # the bags of RATE_PILOT 4.1: truth-invalid populations are left out
    kt_write_tsv(kn_span_table(sim, card), file.path(out, paste0("span_", r, ".tsv")))
    cat(sprintf("read-only span (%s): %d populations, %d time points on days %s\n", r, length(f), nrow(sim), paste(days, collapse = ",")))
  }
  quit(status = 0L)
}
if (length(a) < 1L) stop("usage: kn_span_precheck.R STEM [CARD_FILE]", call. = FALSE)
tab <- file.path(KN_STUDY, "design", "tables")
kt_guard_old_active_set(tab)   # version 4.1: this mode writes the first pilot's t0_active_set.tsv and widens days; refused once t0_active_set_v4.tsv exists
card <- if (length(a) >= 2L) a[[2L]] else file.path(KN_STUDY, "cards", "salehi_timepoint_summary.tsv")
par <- utils::read.delim(file.path(tab, "observation_params.tsv"), stringsAsFactors = FALSE)
I <- as.numeric(par$value[par$item %in% c("I1", "I2", "I3")]); D <- as.numeric(par$value[par$item %in% c("D1", "D2", "D3")])
out <- file.path(KN_OUT, "pilot", a[[1L]])
active <- utils::read.delim(file.path(tab, "t0_active_set.tsv"))$day
rd <- utils::read.delim(file.path(out, "runaway_days.tsv"))
cond <- utils::read.delim(file.path(tab, "conditions.tsv"), stringsAsFactors = FALSE)
spec <- kt_pilot_spec(); dev_conditions <- spec$condition_id[spec$row <= 12]
fs <- list.files(file.path(KN_OUT, a[[1L]], "abm_karst"), pattern = "[.]rds$", full.names = TRUE)
fs <- fs[grepl("__r1[.]rds$", fs) & vapply(fs, function(f) any(startsWith(basename(f), paste0("abm_karst__", dev_conditions, "__S"))), TRUE)]
if (!length(fs)) stop("no ABM-Karst r1 pilot population of rows 1-12 in ", a[[1L]], call. = FALSE)
w <- kn_widen(fs, active, I, D, card, stats::setNames(rd$pass, rd$day))
kt_write_tsv(w$first, file.path(out, "span_precheck.tsv"))
n_miss <- attr(kn_sim_timepoints(fs, w$active, I, D), "n_missing_timepoints")
if (!is.null(w$second)) kt_write_tsv(w$second, file.path(out, "span_precheck_widened.tsv"))
kt_write_tsv(w$log, file.path(out, "widening_log.tsv"))
kt_write_tsv(kn_span_by_depth(kn_sim_timepoints(fs, w$active, I, D), card), file.path(out, "span_by_depth.tsv"))
kt_write_tsv(data.frame(day = w$active, pilot_stem = a[[1L]], intervals = paste(I, collapse = ";"), step = "span_precheck", written = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z")), file.path(tab, "t0_active_set.tsv"))
writeLines(c("# Span pre-check on the pilot (DESIGN 8.2, 8.3)", "",
             sprintf("- populations: %d ABM-Karst at r1 (pilot rows 1-12); active days before: %s; time points without cells: %d", length(fs), paste(active, collapse = " "), n_miss),
             "- columns karyotypes_per_cell, singleton_karyotype_share and evenness use time points at depths >= 100 cells only (ruling; D_1 is below the summary's smallest bin); the quantiles by depth are in span_by_depth.tsv",
             sprintf("- judged columns not spanned before widening: %s", if (length(w$not_spanned_first)) paste(w$not_spanned_first, collapse = ", ") else "none"),
             sprintf("- widening: %s", paste(sprintf("%d %s", w$log$day, ifelse(w$log$added, "added", "not added")), collapse = "; ")),
             sprintf("- active days after: %s", paste(w$active, collapse = " ")),
             sprintf("- judged columns still not spanned: %s%s", if (length(w$still_not_spanned)) paste(w$still_not_spanned, collapse = ", ") else "none",
                     if (length(w$still_not_spanned)) " (label: time points do not span the card range in these columns; report at G-A)" else "")), file.path(out, "span_precheck.md"))
cat("span pre-check: active set", paste(w$active, collapse = " "), "; not spanned before:", length(w$not_spanned_first), "; after:", length(w$still_not_spanned), "\n")
