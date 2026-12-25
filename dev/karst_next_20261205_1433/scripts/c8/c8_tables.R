# c8_tables.R -- the qualification tables from the per-population caches, the data-set flags and the landscape measures (brief C8, phase 2 input).
#
#   Rscript scripts/c8/c8_tables.R [--out DIR] [--partial]
#
#   Needs, in DIR (default results/qualification): tasks_populations.tsv, cache/populations/*.rds (c8_population_task.R), cache/dataset_flags/*.tsv
#   (c8_dataset_flags.R) and landscape_measures.tsv (c8_landscapes.R). It reads nothing else but cards/salehi_timepoint_summary.tsv (DESIGN 8.2:
#   one pooled bag of column quantiles). Without --partial a missing population or data-set row stops the run; --partial (tests) makes the
#   tables of what is there and names what could not be made. It fits nothing.
#   Writes (all TSV, atomic): q4.tsv, q4_by_design.tsv, q4_by_t0_level.tsv, q5.tsv, q5_by_design.tsv, q5_by_level.tsv, q5_by_patch.tsv,
#   fast.tsv, fast_by_level.tsv, truth_invalid_cells.tsv, truth_invalid_by_level.tsv, truth_invalid_paired.tsv, truth_invalid_populations.tsv,
#   extinct.tsv, t0_span.tsv and its beside-tables, landscape_by_rate.tsv, tv_t0_last.tsv, tables_manifest.tsv.
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "c8_common.R"))
out <- c8_out_dir(); partial <- c8_flag("--partial")
note <- character(0); say <- function(...) { m <- sprintf(...); cat(m, "\n", sep = ""); invisible(m) }
w <- function(x, name) { c8_write_tsv(x, file.path(out, name)); invisible(x) }
tasks <- utils::read.delim(file.path(out, "tasks_populations.tsv"), stringsAsFactors = FALSE, colClasses = c(population_id = "character")); c8_stop_if_sealed(tasks)

# ---- load -----------------------------------------------------------------------------------------------------------------
cf <- file.path(out, "cache", "populations", paste0(tasks$population_id, ".rds"))
have <- file.exists(cf)
if (!all(have)) {
  m <- sprintf("%d of %d development populations have no cache file (first: %s)", sum(!have), length(have), paste(utils::head(tasks$population_id[!have], 3L), collapse = ", "))
  if (!partial) stop(m, call. = FALSE); note <- c(note, m)
}
res <- lapply(cf[have], readRDS)
rows <- do.call(rbind, lapply(res, `[[`, "row"))
qual <- do.call(rbind, lapply(res, function(z) z$qual))
qual <- merge(qual, rows[, c("population_id", "condition_id", "rate_id", "rate_set", "base_seed", "first_invalid_day", "truth_invalid_by_END")], by = "population_id")
qual$level <- ifelse(qual$rate_set == "main", qual$rate_id, "r1")
conds <- c8_conditions(); qual$patch <- conds$patch[match(qual$condition_id, conds$condition_id)]; qual$has_driver <- conds$kind[match(qual$condition_id, conds$condition_id)] == "driver"
say("%d populations loaded", nrow(rows))
ref <- c8_designs(); last_key <- c("T2-i1-d2", "T2-i2-d2", "T2-i3-d2", "S4-d2", "S8-d2")
designs_of <- function(k) paste(ref$design_id[ref$cutoff_offset == ref$cutoff_offset[ref$design_id == k]], collapse = ";")

# ---- Q4 (DESIGN 9) --------------------------------------------------------------------------------------------------------
q4pop <- function(d) data.frame(condition_id = d$condition_id, generator = d$generator, landscape_id = d$landscape_id, rate_id = d$rate_id, informative = d$informative, stringsAsFactors = FALSE)
q <- qual[qual$design_id == C8$ref_design, ]
q4 <- kn_q4_v4(q4pop(q)); w(q4, "q4.tsv")
q4d <- do.call(rbind, lapply(last_key, function(k) { z <- kn_q4_v4(q4pop(qual[qual$design_id == k, ])); z$design_id <- k; z$designs <- designs_of(k); z })); w(q4d, "q4_by_design.tsv")
grp <- function(d, by) do.call(rbind, lapply(split(d, d[by], drop = TRUE), function(z) cbind(z[1L, by, drop = FALSE], n = nrow(z), n_informative = sum(z$informative), share = mean(z$informative), row.names = NULL)))
q4t <- do.call(rbind, lapply(last_key, function(k) { d <- qual[qual$design_id == k, ]; g <- grp(d, c("generator", "rate_set", "level", "t0")); g$design_id <- k; g })); w(q4t, "q4_by_t0_level.tsv")
say("Q4 (ABM-Karst main, at least 8 of 15): %s", paste(names(table(q4$label[q4$decides])), table(q4$label[q4$decides]), collapse = "; "))

# ---- Q5 (reported) --------------------------------------------------------------------------------------------------------
q5f <- function(d) { d$rate_set <- ifelse(d$rate_set == "main", "main", "r1 control"); kn_q_rule_q5(d, by = c("condition_id", "generator", "rate_set")) }
q5 <- q5f(q); q5$patch <- conds$patch[match(q5$condition_id, conds$condition_id)]; w(q5, "q5.tsv")
q5d <- do.call(rbind, lapply(last_key, function(k) { z <- q5f(qual[qual$design_id == k, ]); z$design_id <- k; z })); w(q5d, "q5_by_design.tsv")
sm <- q[!is.na(q$patches_crossed), ]
q5l <- do.call(rbind, lapply(split(sm, sm[c("generator", "rate_set", "level")], drop = TRUE), function(z) data.frame(generator = z$generator[1L], rate_set = z$rate_set[1L], level = z$level[1L], n = nrow(z), n_crossing_2 = sum(z$patches_crossed >= 2L), share = mean(z$patches_crossed >= 2L), stringsAsFactors = FALSE)))
w(q5l, "q5_by_level.tsv")
q5p <- do.call(rbind, lapply(split(sm, sm[c("generator", "rate_set", "patch")], drop = TRUE), function(z) data.frame(generator = z$generator[1L], rate_set = z$rate_set[1L], patch = z$patch[1L], n = nrow(z), n_crossing_2 = sum(z$patches_crossed >= 2L), share = mean(z$patches_crossed >= 2L), stringsAsFactors = FALSE)))
w(q5p, "q5_by_patch.tsv")
w(q[, c("population_id", "condition_id", "generator", "rate_id", "level", "t0", "design_id", "last_training_day", "tv_t0_L", "informative", "first_day_1pct")], "tv_t0_last.tsv")

# ---- "fast" label (DESIGN 11, consequence 5) -----------------------------------------------------------------------------
# median s at the design's last training day over the ABM-Karst main populations, the four levels pooled; by level, ABM-alfak and r1 beside.
# s_median: every population with a defined s at that day (the literal reading). s_median_scored: only populations whose truth is valid on that day.
fastq <- qual[qual$design_id %in% last_key, ]
fastq$valid_at_L <- is.na(fastq$first_invalid_day) | fastq$first_invalid_day > fastq$last_training_day
fg <- function(d) data.frame(n_populations = nrow(d), n_s_defined = sum(!is.na(d$speed_ratio_L)), s_median = stats::median(d$speed_ratio_L, na.rm = TRUE), s_q90 = unname(stats::quantile(d$speed_ratio_L, 0.9, na.rm = TRUE)),
                             s_median_scored = stats::median(d$speed_ratio_L[d$valid_at_L], na.rm = TRUE), n_not_record_day = sum(!d$is_record_day))
fast <- do.call(rbind, lapply(split(fastq, fastq[c("condition_id", "design_id", "generator", "rate_set")], drop = TRUE), function(d)
  cbind(d[1L, c("condition_id", "design_id", "generator", "rate_set", "has_driver")], designs = designs_of(d$design_id[1L]), fg(d), row.names = NULL)))
fast$fast <- !is.na(fast$s_median) & fast$s_median > 2; fast$fast_scored_only <- !is.na(fast$s_median_scored) & fast$s_median_scored > 2
fast$decides <- fast$generator == "abm_karst" & fast$rate_set == "main"
w(fast[order(fast$condition_id, fast$design_id, fast$generator, fast$rate_set), ], "fast.tsv")
fl <- do.call(rbind, lapply(split(fastq, fastq[c("condition_id", "design_id", "generator", "level")], drop = TRUE), function(d)
  cbind(d[1L, c("condition_id", "design_id", "generator", "level")], fg(d), row.names = NULL)))
w(fl, "fast_by_level.tsv")
say("fast (ABM-Karst main): %d of %d condition x design cells; by the scored-only reading: %d", sum(fast$fast[fast$decides]), sum(fast$decides), sum(fast$fast_scored_only[fast$decides]))

# ---- truth validity and extinction ---------------------------------------------------------------------------------------
tp <- do.call(rbind, lapply(split(rows, rows[c("condition_id", "generator", "rate_set", "rate_id")], drop = TRUE), function(d)
  data.frame(d[1L, c("condition_id", "generator", "rate_set", "rate_id")], n_present = nrow(d), n_truth_invalid_by_END = sum(d$truth_invalid_by_END), n_with_extinct_day = sum(d$n_missing_days > 0), stringsAsFactors = FALSE)))
w(tp, "truth_invalid_populations.tsv")
ff <- list.files(file.path(out, "cache", "dataset_flags"), pattern = "^flags_.*[.]tsv$", full.names = TRUE)
exp_ds <- if (file.exists(file.path(out, "tasks_datasets.tsv"))) nrow(utils::read.delim(file.path(out, "tasks_datasets.tsv"))) else NA_integer_
flags <- if (length(ff)) do.call(rbind, lapply(ff, utils::read.delim, stringsAsFactors = FALSE, colClasses = c(population_id = "character"))) else NULL
if (is.null(flags)) {
  note <- c(note, "no data-set flags: truth-invalid cells, extinct data sets not made")
} else {
  n_ds <- length(unique(flags$dataset_id))
  if (!is.na(exp_ds) && n_ds != exp_ds) { m <- sprintf("flags for %d of %d development data sets", n_ds, exp_ds); if (!partial) stop(m, call. = FALSE); note <- c(note, m) }
  x <- flags[, c("condition_id", "design_id", "generator", "rate_id", "landscape_id", "measure", "scored", "extinct")]
  ti <- tryCatch(kn_truth_invalid_cells(x), error = function(e) { if (!partial) stop(e); note <<- c(note, paste("truth-invalid cells not made:", conditionMessage(e))); NULL })
  if (!is.null(ti)) { w(ti$cells, "truth_invalid_cells.tsv"); w(ti$by_level, "truth_invalid_by_level.tsv"); w(ti$paired, "truth_invalid_paired.tsv")
    say("truth-invalid cells (main ABM-Karst fit): %d of %d labelled", sum(ti$cells$label != "" & ti$cells$generator == "abm_karst" & ti$cells$rate_set == "main" & ti$cells$measure == "fit"), sum(ti$cells$generator == "abm_karst" & ti$cells$rate_set == "main" & ti$cells$measure == "fit")) }
  ex <- do.call(rbind, lapply(split(flags, flags[c("generator", "rate_id", "design_id", "measure")], drop = TRUE), function(d)
    data.frame(d[1L, c("generator", "rate_id", "design_id", "measure")], n_data_sets = nrow(d), n_extinct = sum(d$extinct), n_not_scored = sum(!d$scored), n_not_scored_truth_invalid = sum(!d$scored & !d$extinct), stringsAsFactors = FALSE)))
  w(ex, "extinct.tsv")
  div <- flags[flags$measure == "fit", c("dataset_id", "condition_id", "generator", "rate_id", "design_id", "realised_divisions")]
  w(div, "realised_divisions.tsv")
}

# ---- span (DESIGN 8.2) --------------------------------------------------------------------------------------------------
sim <- do.call(rbind, Filter(NROW, lapply(res, `[[`, "span")))
if (is.null(sim)) { note <- c(note, "no span time points"); sim <- data.frame() } else {
  sim$rate_id <- sub("^.*__", "", sim$population_id); sim$generator <- sub("__.*$", "", sim$population_id)
}
span <- function(d) if (NROW(d)) kn_span_table(d, C8$card) else NULL
spang <- function(d, by) { if (!NROW(d)) return(NULL); do.call(rbind, lapply(split(d, d[by], drop = TRUE), function(z) { s <- span(z); s$group <- paste(unlist(z[1L, by]), collapse = "|"); s$group_by <- paste(by, collapse = "|"); s })) }
if (nrow(sim)) {
  km <- sim[sim$generator == "abm_karst" & sim$rate_id != "r1", ]
  s0 <- span(km); s0$group <- "ABM-Karst main, levels pooled as drawn"; w(s0, "t0_span.tsv")
  km$T0f <- paste0("T0=", km$T0)
  w(rbind(spang(km, "rate_id"), spang(km, "T0f"), spang(km, "role"), spang(km, "depth")), "t0_span_beside_karst_main.tsv")
  w(kn_span_by_depth(km, C8$card), "t0_span_by_depth_quantiles.tsv")
  rk <- span(sim[sim$generator == "abm_karst" & sim$rate_id == "r1", ]); if (!is.null(rk)) w(rk, "t0_span_r1_karst.tsv")
  w(spang(sim[sim$generator == "abm_alfak" & sim$rate_id != "r1", ], "rate_id"), "t0_span_abm_alfak_main_by_level.tsv")
  al <- sim[sim$generator == "abm_alfak" & sim$rate_id != "r1", ]; if (nrow(al)) { z <- span(al); z$group <- "ABM-alfak main, levels pooled"; w(z, "t0_span_abm_alfak_main.tsv") }
  ar <- sim[sim$generator == "abm_alfak" & sim$rate_id == "r1", ]; if (nrow(ar)) w(span(ar), "t0_span_r1_abm_alfak.tsv")
  sp_sum <- do.call(rbind, lapply(list(list("abm_karst main pooled", km), list("abm_karst r1", sim[sim$generator == "abm_karst" & sim$rate_id == "r1", ]), list("abm_alfak main pooled", al), list("abm_alfak r1", ar)), function(g) {
    s <- span(g[[2L]]); if (is.null(s)) NULL else data.frame(group = g[[1L]], n_timepoints = nrow(g[[2L]]), judged_spanned = sum(s$spanned & s$judged), judged_total = sum(s$judged), median_inside = sum(s$median_inside & s$judged), stringsAsFactors = FALSE) }))
  w(sp_sum, "t0_span_summary.tsv")
}
lo <- rows[, c("population_id", "condition_id", "generator", "rate_id", "rate_set", "t0", "first_invalid_day", "truth_invalid_by_END", "span_timepoints", "span_timepoints_missing")]
w(lo, "t0_span_population_flags.tsv")

# ---- landscapes by rate (reported, no rule) ---------------------------------------------------------------------------------
lm <- file.path(out, "landscape_measures.tsv")
if (file.exists(lm)) {
  L <- utils::read.delim(lm, stringsAsFactors = FALSE)
  cols <- intersect(c("kurtosis", "vb_r2", "vb_r4", "vb_r8", "share_r4", "peak_sd", "effect_sd", "viable_1", "f_le0_1"), names(L))
  lr <- do.call(rbind, lapply(split(L, L[c("generator", "rate_id", "set")], drop = TRUE), function(d) {
    z <- data.frame(d[1L, c("generator", "rate_id", "set")], n = nrow(d), stringsAsFactors = FALSE)
    for (cl in cols) z[[paste0("median_", cl)]] <- stats::median(d[[cl]], na.rm = TRUE); z }))
  w(lr, "landscape_by_rate.tsv")
} else note <- c(note, "no landscape_measures.tsv: landscape_by_rate.tsv not made")

# ---- manifest -------------------------------------------------------------------------------------------------------------
tf <- list.files(out, pattern = "[.]tsv$", full.names = TRUE)
man <- data.frame(file = basename(tf), rows = vapply(tf, function(f) max(0L, length(readLines(f)) - 1L), 1L), sha256 = vapply(tf, function(f) digest::digest(f, algo = "sha256", file = TRUE), ""), stringsAsFactors = FALSE)
w(man, "tables_manifest.tsv")
if (length(note)) { writeLines(note, file.path(out, "tables_notes.txt")); say("notes:\n  %s", paste(note, collapse = "\n  ")) }
say("done")
