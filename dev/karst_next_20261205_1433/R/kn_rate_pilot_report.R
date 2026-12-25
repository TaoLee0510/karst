# kn_rate_pilot_report.R -- the report of the literature-rate pilot (design/RATE_PILOT.md 4 and 5). READ ONLY: it never writes
# design/tables/t0_active_set.tsv or any production table; it writes only under its output folder.
#
#   Rscript R/kn_rate_pilot_report.R [--lit STEM,STEM] [--r1 STEM] [--in-root DIR] [--out DIR] [--days 30,60,120,240] [--levels lit1,lit2,lit3,lit4]
#                                    [--card FILE] [--intervals 11,26,70 --depths 65,220,640] [--allow-missing-alfak] [--cores N]
#   --lit   results folders (under the input root) of the literature-rate populations (default pilot_rate_probe,pilot_rate_lit)
#   --r1    results folder of the r1 reference (default pilot_populations_ext)
#   --in-root  the folder that holds those results folders; default KN_OUT. The main line sets it to the results of the old HPC folder (read only:
#           hpc/rate_report.sh binds it read only and lists it in KN_EXTRA_ALLOWED); the report never writes there (stops if --out is under it).
#   --out   default <KN_OUT>/pilot/pilot_rate_lit  (pulled back to results_hpc/pilot/pilot_rate_lit by hpc/pull_freeze.sh). Must be new or empty: a second run is refused.
#   --cores N  result files are read one per forked process, N at a time (default: KN_REPORT_CORES, else SLURM_CPUS_PER_TASK, else 1). A worker that fails stops the report.
#   --allow-missing-alfak  only with Tao's decision (design/RATE_PILOT_AMENDMENT_1.md 2.5): list ABM-alfak lit1-lit3 rows without a result instead of stopping.
#           Default: the report stops (non-zero exit status, no outcome file) when any such row has no result. With the option the outcome is marked
#           "provisional: N ABM-alfak cells not fully judged" and every incomplete or unjudged cell is listed beside it.
# Main line only (design/RATE_PILOT_AMENDMENT_1.md, SHA-256 below): the 42 ABM-alfak lit4 rows are a side line (R/kn_sideline_lit4_report.R). They are left out at load,
# finished or not, before any statistic, and are not "missing"; the runaway rule at lit4 is judged on the ABM-Karst cells only. Everything else is unchanged.
# Merged mode (design/RATE_PILOT_AMENDMENT_2.md, off by default; hpc/rate_report.sh merged):
#   --merged --side-root DIR --side-stem NAME --patch-sha256 HASH [--patch-item NAME]
#   The 42 ABM-alfak lit4 rows are read ONLY from <side-root>/<side-stem>/ (a second read-only input root): the fast simulator's results. Any copy of them under --in-root is ignored before it
#   is opened. Their run records must carry the patch hash (item patch-item, default patch_sha256), the table's seeds and row hash; their stored rows must equal the table's; no duplicate, no
#   unexpected and no missing id. The frozen rule applies in full: both generators at all four levels; any missing ABM-alfak row stops (--allow-missing-alfak is refused here). The text cites
#   amendment 2 (SHA-256 below) and no sentence of amendment 1. Default output folder <KN_OUT>/pilot/pilot_rate_lit_merged. Amendment 1 is neither read nor checked in this mode.
#   --card  default cards/salehi_timepoint_summary.tsv (column quantiles over all rows, pooled; RULES 6.9). --intervals/--depths/--days/--levels
#           override the frozen values for TESTS only (the dry run, which also needs --min-days 1); the defaults are the frozen ones.
# Applies section 4 (RATE_PILOT.md version 1.1) exactly: step 1 (runaway rule per level, A_lit = days passing at all levels, extinction limit 10%), step 2 (E_miss, n_new, the pooled
# bag, the medians), outcome A, B or C. Writes RATE_PILOT_REPORT.md (the outcome and every condition of 4.4 as passed or failed) and the tables of section 5:
# span_<bag>.tsv (lit1..lit4, pooled, r1), span_by_{depth,T,role}.tsv, step2_ends.tsv, runaway_by_level.tsv, extinction.tsv, truth_descriptors.tsv,
# time_memory.tsv, timing_lit.tsv, levels.tsv. Per-level results are reported beside and never enter the outcome.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
source(file.path(KN_STUDY, "R", "kn_tables_lib.R")); source(file.path(KN_STUDY, "R", "kn_pilot_lib.R"))
a <- commandArgs(TRUE)
opt <- function(name, default) { i <- match(name, a); if (is.na(i)) default else a[i + 1L] }
# the amendment is part of the rule: the report runs only against the version whose hash it cites
merged <- "--merged" %in% a
AMENDMENT_FILE <- if (merged) file.path("design", "RATE_PILOT_AMENDMENT_2.md") else file.path("design", "RATE_PILOT_AMENDMENT_1.md")
AMENDMENT_SHA256 <- if (merged) "c75eb493f25296742aa7167938b880296530a8a68728138fd0e0c461725b9dba" else "940e1be32041575082745b28592a9d1ada2fecd2337b88d6c11e98cc39fcd1ae"
amend_have <- if (file.exists(file.path(KN_STUDY, AMENDMENT_FILE))) digest::digest(file.path(KN_STUDY, AMENDMENT_FILE), algo = "sha256", file = TRUE) else "missing"
if (!identical(amend_have, AMENDMENT_SHA256)) stop(sprintf("the main report needs %s with SHA-256 %s (found: %s): not run", AMENDMENT_FILE, AMENDMENT_SHA256, amend_have), call. = FALSE)
allow_missing_alfak <- "--allow-missing-alfak" %in% a
if (merged && allow_missing_alfak) stop("--allow-missing-alfak is not available in the merged mode: any missing ABM-alfak row stops the report (amendment 2, section 3)", call. = FALSE)
if (merged) {
  side_root <- opt("--side-root", ""); side_stem <- opt("--side-stem", ""); patch_sha <- tolower(opt("--patch-sha256", "")); patch_item <- opt("--patch-item", "patch_sha256")
  if (!nzchar(side_root) || !nzchar(side_stem) || !grepl("^[0-9a-f]{64}$", patch_sha)) stop("the merged mode needs --side-root, --side-stem and --patch-sha256 (64 hex digits)", call. = FALSE)
  if (!dir.exists(file.path(side_root, side_stem))) stop("the side-line results folder does not exist: ", file.path(side_root, side_stem), call. = FALSE)
}
if ("--cores" %in% a) options(kn.report.cores = suppressWarnings(as.integer(a[match("--cores", a) + 1L])))
lit_stems <- strsplit(opt("--lit", "pilot_rate_probe,pilot_rate_lit"), ",")[[1L]]
r1_stem <- opt("--r1", "pilot_populations_ext")
in_root <- opt("--in-root", KN_OUT)
out <- opt("--out", file.path(KN_OUT, "pilot", if (merged) "pilot_rate_lit_merged" else "pilot_rate_lit"))
if (!identical(in_root, KN_OUT) && .kn_under(kn_norm_path(out), kn_norm_path(in_root))) stop("--out is under --in-root: the input root is read only", call. = FALSE)
if (merged && .kn_under(kn_norm_path(out), kn_norm_path(side_root))) stop("--out is under --side-root: the input root is read only", call. = FALSE)
kn_require_fresh_out(out)
tab <- file.path(KN_STUDY, "design", "tables")
par <- utils::read.delim(file.path(tab, "observation_params.tsv"), stringsAsFactors = FALSE)
I <- if ("--intervals" %in% a) as.numeric(strsplit(opt("--intervals", ""), ",")[[1L]]) else as.numeric(par$value[par$item %in% c("I1", "I2", "I3")])
D <- if ("--depths" %in% a) as.numeric(strsplit(opt("--depths", ""), ",")[[1L]]) else as.numeric(par$value[par$item %in% c("D1", "D2", "D3")])
days <- if ("--days" %in% a) as.integer(strsplit(opt("--days", ""), ",")[[1L]]) else c(30L, 60L, 120L, 240L)
levels <- strsplit(opt("--levels", paste(names(KT$rates_lit), collapse = ",")), ",")[[1L]]
tab_rel <- opt("--table", "design/tables/rate_pilot/pilot_rate_lit.tsv")   # the 728-row table: every id must have a result (--table is for the dry run)
r1_tab_rel <- opt("--r1-table", "")
card <- opt("--card", file.path(KN_STUDY, "cards", "salehi_timepoint_summary.tsv"))
conditions <- utils::read.delim(file.path(tab, "conditions.tsv"), stringsAsFactors = FALSE)
spec <- kt_pilot_spec(); dev_cond <- spec$condition_id[spec$row <= 12]
# ---- load ----
pth <- function(x) if (startsWith(x, "/")) x else file.path(KN_STUDY, x)
expected <- utils::read.delim(pth(tab_rel), stringsAsFactors = FALSE)
expected <- expected[expected$rate_id %in% levels, ]
n_side <- sum(kn_is_side_line(expected$generator, expected$rate_id))   # table rows of the side line: not expected here, not missing (amendment 1, 2.4); in the merged mode they ARE expected
if (!merged) expected <- expected[!kn_is_side_line(expected$generator, expected$rate_id), ]
r1_expected <- if (nzchar(r1_tab_rel)) utils::read.delim(pth(r1_tab_rel), stringsAsFactors = FALSE)$population_id else NULL
# the side-line files are not read at all (skip = "side"); the population filter is the second line
by_stem <- lapply(lit_stems, function(s) if (dir.exists(file.path(in_root, s))) kn_load_pops(file.path(in_root, s), skip = "side") else list())
if (merged) {   # the 42 rows: the second root only (a copy in the first root was not opened above), checked before they are read and again after
  tbl_all <- utils::read.delim(pth(tab_rel), stringsAsFactors = FALSE, colClasses = c(population_id = "character"))
  tbl_side <- tbl_all[kn_is_side_line(tbl_all$generator, tbl_all$rate_id) & tbl_all$rate_id %in% levels, ]
  side_files <- if (dir.exists(file.path(side_root, side_stem))) list.files(file.path(side_root, side_stem), pattern = "[.]rds$", recursive = TRUE, full.names = TRUE) else character(0)
  side_files <- side_files[kn_is_side_file(side_files)]
  prob <- c(kn_side_check_ids(side_files, tbl_side), if (!length(side_files)) NULL else kn_side_check_records(side_files, tbl_side, patch_sha, patch_item))
  if (length(prob)) stop("the merged report is not run: the 42 ABM-alfak lit4 rows do not pass the checks (amendment 2): ", paste(prob, collapse = " | "), call. = FALSE)
  side_pops <- kn_by_file(side_files, kn_read_pop)
  prob <- kn_side_check_rows(side_pops, tbl_side)
  if (length(prob)) stop("the merged report is not run: a stored row differs from the table: ", paste(prob, collapse = " | "), call. = FALSE)
  # the order of the populations decides the row order of two tables (runaway_by_level.tsv, timing_lit.tsv): put the 42 rows where the listing of one results folder would put them
  # (per results folder: by generator folder, then by file name; the probe row 353 in the first folder when there are two, all others in the last)
  probe_ids <- if (length(lit_stems) > 1L && file.exists(file.path(tab, "rate_pilot", "pilot_rate_probe.tsv"))) utils::read.delim(file.path(tab, "rate_pilot", "pilot_rate_probe.tsv"), stringsAsFactors = FALSE, colClasses = c(population_id = "character"))$population_id else character(0)
  home <- vapply(side_pops, function(p) if (p$row$population_id %in% probe_ids) 1L else length(lit_stems), 1L)
  for (k in seq_along(by_stem)) { x <- c(by_stem[[k]], side_pops[home == k]); if (length(x)) by_stem[[k]] <- x[order(vapply(x, function(p) paste0(p$row$generator, "/", p$row$population_id, ".rds"), ""))] }
}
all_lit <- unlist(by_stem, recursive = FALSE)
if (!merged) all_lit <- kn_main_line_pops(all_lit)   # amendment 1: the second line of defence (the side-line files were not read at all)
ids <- vapply(all_lit, function(p) p$row$population_id, ""); all_lit <- all_lit[!duplicated(ids)]
level_pops <- stats::setNames(lapply(levels, function(L) Filter(function(p) p$row$rate_id == L, all_lit)), levels)
r1_pops <- if (dir.exists(file.path(in_root, r1_stem))) Filter(function(p) p$row$rate_id == "r1", kn_load_pops(file.path(in_root, r1_stem))) else list()
files_of <- function(pops) vapply(Filter(function(p) p$row$generator == "abm_karst" && p$row$condition_id %in% dev_cond, pops), function(p) p$file, "")
# completeness (C6 R2, B1; note 4.5: "not evaluable" is outcome C): every id of the table and the 120 r1 deciding ids must have a result
mi <- kn_rate_missing(level_pops, r1_pops, expected, r1_expected)
# amendment 2.5: an ABM-alfak lit1-lit3 row with no result stops the main report (Tao decides); the option exists only for his decision
miss_alfak <- mi$missing[mi$missing$generator == "abm_alfak", ]
if (nrow(miss_alfak) && merged) stop(sprintf("the merged report is not run: %d ABM-alfak row(s) have no result (amendment 2, section 3: any missing ABM-alfak row stops the report): %s", nrow(miss_alfak), paste(utils::head(miss_alfak$population_id, 5L), collapse = ", ")), call. = FALSE)
if (nrow(miss_alfak) && !allow_missing_alfak) {
  kt_write_tsv(miss_alfak, file.path(out, "STOPPED_missing_alfak.tsv"))
  stop(sprintf("the main report is not run: %d ABM-alfak row(s) of lit1-lit3 have no result (listed in %s). Amendment 1, 2.5: Tao decides (option --allow-missing-alfak).", nrow(miss_alfak), file.path(out, "STOPPED_missing_alfak.tsv")), call. = FALSE)
}
if (file.exists(file.path(out, "STOPPED_missing_alfak.tsv"))) file.remove(file.path(out, "STOPPED_missing_alfak.tsv"))
kt_write_tsv(mi$missing, file.path(out, "missing_ids.tsv"))
# with --allow-missing-alfak: every ABM-alfak cell (condition x level) with fewer rows than expected is listed beside the outcome, and the outcome is marked provisional (SL3 M2)
alfak_cells <- NULL
if (nrow(miss_alfak)) {
  kc <- function(d) paste(d$rate_id, d$condition_id, sep = "|")
  cl <- unique(kc(miss_alfak)); ex_alfak <- expected[expected$generator == "abm_alfak", ]
  alfak_cells <- data.frame(rate_id = sub("[|].*$", "", cl), condition_id = sub("^[^|]*[|]", "", cl), n_expected = as.integer(table(kc(ex_alfak))[cl]), n_missing = as.integer(table(kc(miss_alfak))[cl]), stringsAsFactors = FALSE)
  alfak_cells$n_present <- alfak_cells$n_expected - alfak_cells$n_missing; alfak_cells$judged <- alfak_cells$n_present > 0L
  kt_write_tsv(alfak_cells, file.path(out, "alfak_cells_not_fully_judged.tsv"))
}
prov <- if (!is.null(alfak_cells)) sprintf(" (provisional: %d ABM-alfak cells not fully judged)", nrow(alfak_cells)) else ""
cell_lines <- if (is.null(alfak_cells)) NULL else c(sprintf("**Provisional: %d ABM-alfak cell(s) (condition x level, lit1-lit3) are not fully judged** (option --allow-missing-alfak, used only on Tao's word; amendment 2.5). Each is judged on the rows that have a result, or not at all:", nrow(alfak_cells)),
  sprintf("- %s %s: %d of %d rows present%s", alfak_cells$rate_id, alfak_cells$condition_id, alfak_cells$n_present, alfak_cells$n_expected, ifelse(alfak_cells$judged, " (judged on the rows present)", " (NOT judged: no row)")), "")
side_note <- if (merged) c(sprintf("**Merged mode, amendment 2** (%s, SHA-256 %s): the %d ABM-alfak lit4 rows of the table are the results of the fast ABM-alfak simulator (patch SHA-256 %s). They were read only from the second input root; any copy of them in the first input root was ignored before it was opened. All %d run records carry that patch hash (item %s), the table's seeds and the table row's hash, and the stored rows equal the table's; no id is duplicated, unexpected or missing.", AMENDMENT_FILE, AMENDMENT_SHA256, n_side, patch_sha, length(side_files), patch_item),
               "The frozen rule of RATE_PILOT.md 4 applies in full: the runaway rule judges both generators at all four levels, and any missing ABM-alfak row stops the report.",
               "What the main session had seen before the amendments were written: amendment 1 section 5, added to in log/MAIN.md (the entry answering SL3 m1; amendment 2 section 5 refers to both): the listing of the ABM-alfak lit3 probe file also showed first_invalid_day = NA (that one population is not truth-invalid), and the three probe files had cells on the five days printed (four or five of 31 record days each); no task log was read and no ABM-alfak lit4 value was seen.") else c(sprintf("**lit4 was tested on ABM-Karst only.** Amendment 1 to design/RATE_PILOT.md (%s, SHA-256 %s) makes the ABM-alfak lit4 rows a side line: the %d such rows of the table were left out at load, finished or not, before any statistic, and are not counted as missing; the runaway rule at lit4 is judged on the ABM-Karst cells only. %s", AMENDMENT_FILE, AMENDMENT_SHA256, n_side,
                       if (is.null(alfak_cells)) "At lit1-lit3 both generators are judged as before." else "At lit1-lit3 both generators are judged, except the ABM-alfak cells listed under the outcome."),
               "Leaving out the lit4 ABM-alfak cells can only keep or enlarge the set of admissible days; it makes the runaway check easier, not harder.",
               "What the main session had seen before the amendment was written: amendment section 5, added to in log/MAIN.md (the entry answering SL3 m1): the listing of the ABM-alfak lit3 probe file also showed first_invalid_day = NA (that one population is not truth-invalid), and the three probe files had cells on the five days printed (four or five of 31 record days each); no task log was read and no ABM-alfak lit4 value was seen.",
               if (!is.null(alfak_cells)) sprintf("Option --allow-missing-alfak was given (Tao's decision, amendment 2.5): %d ABM-alfak lit1-lit3 row(s) without a result are listed in missing_ids.tsv and alfak_cells_not_fully_judged.tsv.", nrow(miss_alfak)))
finish_c <- function(reason) {
  L <- c("# Literature-rate pilot: report (design/RATE_PILOT.md 4, 5)", "", sprintf("**Outcome: C%s.** %s", prov, reason), "", cell_lines, side_note, "",
         sprintf("Missing deciding populations: %d (listed in missing_ids.tsv); missing others (ABM-alfak, rows 13-14): %d. A missing deciding population counts as died out (4.2 point 4); a pilot with a missing deciding or r1 population is not evaluable (4.5).", mi$n_missing_deciding, mi$n_missing_other))
  writeLines(L, file.path(out, "RATE_PILOT_REPORT.md")); writeLines(paste0("C", prov), file.path(out, "outcome.txt")); cat(sprintf("rate pilot report: outcome C%s (%s)\nfiles in %s\n", prov, reason, out)); quit(status = 0L)
}
if (any(vapply(level_pops, length, 1L) == 0L)) finish_c(paste("no populations for level(s)", paste(levels[vapply(level_pops, length, 1L) == 0L], collapse = ", "), "(not evaluable)"))
if (!length(r1_pops)) finish_c("no r1 reference populations (not evaluable)")
# ---- step 1 ----
min_days <- as.integer(opt("--min-days", 2L))
v <- kn_rate_validity(level_pops, days, I, conditions, min_days = min_days, expected = expected)   # --min-days is for the dry run only; the rule is 2
kt_write_tsv(v$runaway, file.path(out, "runaway_by_level.tsv")); kt_write_tsv(v$extinction, file.path(out, "extinction.tsv"))
kt_write_tsv(kn_rate_extinction_cells(level_pops, v$A_lit, I), file.path(out, "extinction_by_cell.tsv"))
kt_write_tsv(data.frame(day = as.integer(rownames(v$by_level)), END = vapply(as.integer(rownames(v$by_level)), kt_end_day, 1, I = I), as.data.frame(v$by_level)), file.path(out, "runaway_days_by_level.tsv"))
# ---- step 2 ----
sim_lv <- sim_r1 <- NULL
if (v$ok && mi$n_missing_deciding == 0L) {
  sim_lv <- stats::setNames(lapply(levels, function(L) kn_sim_timepoints(files_of(level_pops[[L]]), v$A_lit, I, D, exclude_invalid = TRUE)), levels)
  sim_r1 <- kn_sim_timepoints(files_of(r1_pops), v$A_lit, I, D, exclude_invalid = TRUE)   # E_miss is always recomputed from the r1 populations (version 1.1)
}
res <- if (mi$n_missing_deciding > 0L) list(outcome = "C", reason = sprintf("not evaluable: %d deciding population(s) have no result (missing_ids.tsv)", mi$n_missing_deciding), step2 = NULL) else kn_rate_outcome(v, sim_r1, sim_lv, card)
if (v$ok && mi$n_missing_deciding == 0L) {   # item 4 of section 5: what was left out of the bags
  lo <- function(z, nm) { l <- attr(z, "left_out"); data.frame(bag = nm, populations_left_out = length(unique(l$population_id)), population_T_left_out = nrow(unique(l[, c("population_id", "T0")])), timepoints_left_out = nrow(l) * length(D), timepoints_in_bag = if (is.null(z)) 0L else nrow(z), time_points_without_cells = attr(z, "n_missing_timepoints")) }
  kt_write_tsv(rbind(do.call(rbind, lapply(names(sim_lv), function(L) lo(sim_lv[[L]], L))), lo(sim_r1, "r1")), file.path(out, "left_out.tsv"))
}
if (v$ok && mi$n_missing_deciding == 0L) {
  pooled <- do.call(rbind, sim_lv)
  bags <- c(sim_lv, list(pooled = pooled, r1 = sim_r1))
  for (b in names(bags)) kt_write_tsv(kn_span_table(bags[[b]], card), file.path(out, paste0("span_", b, ".tsv")))
  gs <- c(depth = "depth", T = "T0", role = "role")
  for (nm in names(gs)) for (b in c("pooled", "r1")) kt_write_tsv(kn_span_groups(bags[[b]], card, gs[[nm]]), file.path(out, sprintf("span_%s_by_%s.tsv", b, nm)))
  for (L in names(sim_lv)) for (nm in names(gs)) kt_write_tsv(kn_span_groups(sim_lv[[L]], card, gs[[nm]]), file.path(out, sprintf("span_%s_by_%s.tsv", L, nm)))   # per level beside (item 1)
  kt_write_tsv(res$step2$ends_reached_new, file.path(out, "step2_ends.tsv"))
  kt_write_tsv(data.frame(rate_id = names(sim_lv), vapply(sim_lv, function(z) nrow(z), 1L), n_reached_of_E_miss = vapply(sim_lv, function(z) {
    st <- kn_span_table(z, card); m <- res$step2$E_miss
    sum(vapply(seq_len(nrow(m)), function(i) isTRUE(st[[if (m$end[i] == "low") "reached_low" else "reached_high"]][match(m$column[i], st$column)]), TRUE)) }, 1)), file.path(out, "step2_per_level.tsv"))
}
# ---- descriptors, time and memory (beside; sealed-only conditions: time, memory and the runaway flags only) ----
so <- function(p) isTRUE(conditions$sealed_only[match(p$row$condition_id, conditions$condition_id)])
desc <- do.call(rbind, lapply(c(all_lit, r1_pops), function(p) if (so(p) || !p$row$condition_id %in% dev_cond) NULL else
  data.frame(rate_id = p$row$rate_id, generator = p$row$generator, condition_id = p$row$condition_id, p$timeline[, c("day", "clones", "dominant_share", "founder_share", "steps_mean", "share_f_le0", "mean_fitness", "speed_ratio", "phi_1pct")], stringsAsFactors = FALSE)))
if (!is.null(desc)) {
  q <- function(x, p) stats::quantile(x, p, na.rm = TRUE, names = FALSE)
  keys <- paste(desc$rate_id, desc$generator, desc$condition_id, desc$day, sep = "|")
  kt_write_tsv(do.call(rbind, lapply(split(desc, keys), function(z) { r <- z[1, c("rate_id", "generator", "condition_id", "day")]; r$n <- nrow(z)
    for (cn in c("clones", "dominant_share", "founder_share", "steps_mean", "share_f_le0", "mean_fitness", "speed_ratio")) { r[[paste0(cn, "_p10")]] <- q(z[[cn]], .1); r[[paste0(cn, "_median")]] <- q(z[[cn]], .5); r[[paste0(cn, "_p90")]] <- q(z[[cn]], .9) }
    r$n_phi_gt_0.5 <- sum(z$phi_1pct > 0.5, na.rm = TRUE); r$n_phi_gt_1 <- sum(z$phi_1pct > 1, na.rm = TRUE); r })), file.path(out, "truth_descriptors.tsv"))
}
tm <- do.call(rbind, lapply(all_lit, function(p) { at <- p$age_timing
  data.frame(rate_id = p$row$rate_id, generator = p$row$generator, condition_id = p$row$condition_id, seconds = p$seconds + p$startup_seconds, peak_memory_mb = p$peak_memory_mb,
             file_mb = p$file_mb, seconds_by_age = if (is.null(at)) NA_character_ else paste(sprintf("%g:%.2f", at$end_day, at$seconds), collapse = ";"),
             end_day = max(p$record_days), seconds_with_age_runs = if (is.null(at)) NA_real_ else p$seconds + p$startup_seconds + sum(at$seconds[-which.max(at$end_day)]), stringsAsFactors = FALSE) }))
kt_write_tsv(tm[, c("generator", "condition_id", "rate_id", "end_day", "seconds", "peak_memory_mb", "seconds_with_age_runs")], file.path(out, "timing_lit.tsv"))   # input of R/kn_resources.R
kt_write_tsv(do.call(rbind, lapply(split(tm, paste(tm$generator, tm$condition_id, tm$rate_id)), function(z) data.frame(generator = z$generator[1], condition_id = z$condition_id[1], rate_id = z$rate_id[1], n = nrow(z),
  seconds_median = stats::median(z$seconds), seconds_max = max(z$seconds), peak_memory_mb_median = stats::median(z$peak_memory_mb), peak_memory_mb_max = max(z$peak_memory_mb), file_mb_max = max(z$file_mb), seconds_by_age_first = z$seconds_by_age[1]))),
  file.path(out, "time_memory.tsv"))
kt_write_tsv(data.frame(rate_id = names(KT$rates_lit), beta = unname(KT$rates_lit), label = ifelse(KT$rates_lit <= 0.00174, "inside the non-cancer range (and the cancer range)", "cancer range only")), file.path(out, "levels.tsv"))
# ---- the report ----
mark <- function(x) if (isTRUE(x)) "passed" else "FAILED"
L <- c("# Literature-rate pilot: report (design/RATE_PILOT.md 4, 5)", "",
       sprintf("**Outcome: %s%s.** %s", res$outcome, prov, res$reason), "", cell_lines,
       sprintf("Days %s; intervals %s; depths %s; levels %s; r1 reference: %s. Read only: no active set, no table of the design was written.", paste(days, collapse = ", "), paste(I, collapse = ", "), paste(D, collapse = ", "), paste(levels, collapse = ", "), r1_stem), "",
       side_note, "",
       "## Conditions of section 4.4", "",
       sprintf("- Step 1, runaway rule per level (Part 2 at the level): A_lit = {%s} (%d day(s); at least %d needed); %s.", paste(v$A_lit, collapse = ", "), length(v$A_lit), min_days, mark(length(v$A_lit) >= min_days)),
       sprintf("- Step 1, extinction (more than 12 of 120 deciding populations died out fails the level): %s (%s).", mark(!any(v$extinction$fails)), paste(sprintf("%s %d of %d", v$extinction$rate_id, v$extinction$n_without_cells, v$extinction$n_populations), collapse = "; ")))
if (!is.null(res$step2)) {
  s2 <- res$step2
  L <- c(L, sprintf("- E_miss (ends the r1 bag does not reach on A_lit): %d of 20; n_new (reached by the pooled bag): %d.", s2$n_miss, s2$n_new),
         sprintf("- A: pooled bag spans all 10 judged columns: %s; every pooled median inside the card range: %s; E_miss not empty: %s; so A %s.", mark(s2$all_spanned), mark(s2$all_medians_inside), mark(s2$n_miss > 0L), mark(res$outcome == "A")),
         sprintf("- B: n_new = 0: %s; so B %s.", mark(s2$n_new == 0L), mark(res$outcome == "B")),
         sprintf("- Ends reached by r1 on A_lit that the pooled bag loses: %d.", nrow(s2$lost_vs_r1)))
}
L <- c(L, sprintf("- C: every other result: %s.", mark(res$outcome == "C")), "",
       "Labels: lit1 and lit2 lie inside the non-cancer range; lit3 and lit4 are cancer-only rates (levels.tsv). Per-level tables are beside; they never enter A, B or C.",
       "Rows 13 and 14 (MF-S-P4-g, MX-GK): time, memory and the runaway flags only (no descriptor, no bag).")
writeLines(L, file.path(out, "RATE_PILOT_REPORT.md"))
writeLines(paste0(res$outcome, prov), file.path(out, "outcome.txt"))
cat(sprintf("rate pilot report: outcome %s%s (%s)\nfiles in %s\n", res$outcome, prov, res$reason, out))
