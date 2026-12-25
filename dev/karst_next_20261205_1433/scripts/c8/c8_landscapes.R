# c8_landscapes.R -- Q1, Q2, Q3 on the development base landscapes (PLAN 7.5; DEFINITION 9; DESIGN 3.4). Truth only: no fit, no population.
#
#   Rscript scripts/c8/c8_landscapes.R [--out DIR] [--cores 1|2] [--only COND,COND] [--first N] [--dry]
#
#   One row per development base landscape and generator (ABM-Karst: all 915; ABM-alfak: the 305 landscapes flagged alfak) through
#   kn_qualify_landscape(); then the rules Q1 (V_B decides; S beside), Q2, Q3 and the measured patch size (DEFINITION 9.3).
#   Q1-Q3 are DECIDED on the ABM-Karst rows; ABM-alfak is shown beside (main session's ruling, R/kn_qualify.R header).
#   Each (landscape, generator) is cached as DIR/cache/landscapes/<id>__<generator>.rds (atomic), so a stopped run resumes.
#   --only / --first / --dry are for tests: they write to DIR as given and the verdict files are marked "TEST, not the qualification".
#   If Q1, Q2 or Q3 fails for the main patchy conditions the run writes DIR/STOP_Q123.txt and says so; nothing else is changed.
# Output (DIR default results/qualification): landscape_measures.tsv, q1.tsv, q1_verdict.tsv, q2.tsv, q3.tsv, q123_verdict.tsv,
#   patch_size.tsv, landscape_run_time.tsv.
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "c8_common.R"))
out <- c8_out_dir(); cores <- c8_cores()
test_mode <- c8_flag("--only") || c8_flag("--first") || c8_flag("--dry")
lands <- c8_read("landscapes.tsv"); conds <- c8_conditions()
cnt <- c8_sealed_counts(lands)
lands <- lands[lands$split == "development", ]; c8_stop_if_sealed(lands)
need <- unique(c(C8$controls, C8$patchy, "MG-J2-global", "MG-J3-global", "MG-J4-global", "MG-cont-P4-g", C8$q3_equal, "MG-J3-P4-g-match"))
only <- c8_opt("--only"); if (!is.null(only)) lands <- lands[lands$condition_id %in% strsplit(only, ",")[[1L]], ]
first <- c8_opt("--first"); if (!is.null(first)) lands <- do.call(rbind, lapply(split(lands, lands$condition_id), utils::head, as.integer(first)))
if (!nrow(lands)) stop("no landscape selected", call. = FALSE)
jobs <- do.call(rbind, c(list(data.frame(landscape_id = lands$landscape_id, generator = "abm_karst", stringsAsFactors = FALSE)),
                         list(data.frame(landscape_id = lands$landscape_id[lands$alfak], generator = "abm_alfak", stringsAsFactors = FALSE))))
cat(sprintf("%d development landscapes, %d jobs (%d sealed landscape rows counted, not opened)\n", nrow(lands), nrow(jobs), cnt[["sealed_rows"]]))
cache <- file.path(out, "cache", "landscapes"); dir.create(cache, recursive = TRUE, showWarnings = FALSE)

one <- function(j) {
  f <- file.path(cache, paste0(j$landscape_id, "__", j$generator, ".rds"))
  if (file.exists(f)) return(readRDS(f))
  L <- lands[lands$landscape_id == j$landscape_id, ]
  crow <- conds[conds$condition_id == L$condition_id, ]
  t0 <- proc.time()[["elapsed"]]
  x <- kn_build_landscape(crow, L$base_seed, conds)
  built <- proc.time()[["elapsed"]] - t0
  ls <- c8_qual_landscape(x, j$landscape_id, j$generator)
  row <- kn_qualify_landscape(ls)
  info <- kn_landscape_info(x)
  row <- cbind(data.frame(condition_id = L$condition_id, set = L$set, block_id = L$block_id, base_seed = L$base_seed, rate_id = L$rate_id, t0 = L$t0, stringsAsFactors = FALSE),
               row, data.frame(family = info$family, attempt = info$attempt, build_seconds = built, qualify_seconds = proc.time()[["elapsed"]] - t0 - built, stringsAsFactors = FALSE))
  kn_atomic_rds(row, f)
  row
}
t_all <- proc.time()[["elapsed"]]
rows <- c8_map(split(jobs, seq_len(nrow(jobs))), one, cores)
wall <- proc.time()[["elapsed"]] - t_all
cols <- Reduce(intersect, lapply(rows, names))
if (!all(vapply(rows, function(r) length(names(r)) == length(cols), TRUE))) stop("rows with different columns", call. = FALSE)
tab <- do.call(rbind, rows); rownames(tab) <- NULL
tab <- tab[order(tab$generator, tab$condition_id, tab$base_seed), ]
c8_write_tsv(tab, file.path(out, "landscape_measures.tsv"))
c8_write_tsv(data.frame(jobs = nrow(tab), wall_seconds = wall, cores = cores, mean_cpu_seconds_per_job = mean(tab$build_seconds + tab$qualify_seconds),
                        max_cpu_seconds = max(tab$build_seconds + tab$qualify_seconds), cpu_hours = sum(tab$build_seconds + tab$qualify_seconds) / 3600,
                        cached_jobs_included = TRUE), file.path(out, "landscape_run_time.tsv"))

# ---- rules ------------------------------------------------------------------------------------------------------------------
have <- unique(tab$condition_id)
pat <- intersect(C8$patchy, have)
ok_controls <- all(C8$controls %in% have)
q1 <- q2 <- q3 <- NULL
if (ok_controls && length(intersect(names(C8$patch_of_rule), have))) {
  q1 <- kn_q_rule_q1(tab, C8$controls, C8$patch_of_rule[names(C8$patch_of_rule) %in% have], beside = C8$beside[names(C8$beside) %in% have])
  c8_write_tsv(q1, file.path(out, "q1.tsv"))
  q1v <- kn_q_rule_q1_verdict(q1); c8_write_tsv(q1v, file.path(out, "q1_verdict.tsv"))
  main_q2 <- intersect(C8$patchy, have)
  q2 <- kn_q_rule_q2(tab, C8$controls, main_q2); q2$in_rule <- TRUE
  var_q2 <- intersect(c("MG-cont-P4-g", C8$q3_equal, "MG-J3-P4-g-match"), have)
  if (length(var_q2)) { v <- kn_q_rule_q2(tab, C8$controls, var_q2); v$in_rule <- FALSE; q2 <- rbind(q2, v) }
  c8_write_tsv(q2, file.path(out, "q2.tsv"))
  if (all(c(C8$q3_heights, C8$q3_equal) %in% have)) { q3 <- kn_q_rule_q3(tab, C8$q3_heights, C8$q3_equal); c8_write_tsv(q3, file.path(out, "q3.tsv")) }
}
ps <- tab[tab$condition_id %in% c(pat, "MG-J2-global", "MG-J3-global", "MG-J4-global", "MG-cont-P4-g", C8$q3_equal, "MG-J3-P4-g-match"), ]
if (nrow(ps)) {
  pst <- kn_q_patch_size_table(ps); pst$nominal_patch <- C8$patch_level(pst$condition_id)
  c8_write_tsv(pst, file.path(out, "patch_size.tsv"))
}
# ---- verdict ----------------------------------------------------------------------------------------------------------------
verdict <- data.frame(rule = c("Q1", "Q2", "Q3"), decides_on = "abm_karst", met = NA, evaluable = NA, detail = "", stringsAsFactors = FALSE)
if (!is.null(q1)) {
  v <- q1v[q1v$generator == "abm_karst", ]
  if (nrow(v)) verdict[1L, c("met", "evaluable", "detail")] <- list(v$q1_met, v$evaluable == v$conditions, sprintf("%d of %d rule conditions meet the rule (V_B; at least 80%% of the base landscapes above the pooled 95th percentile of the controls)", v$met, v$conditions))
  d <- q2[q2$generator == "abm_karst" & q2$in_rule, ]
  if (nrow(d)) verdict[2L, c("met", "evaluable", "detail")] <- list(all(d$rule_met), all(d$evaluable), sprintf("%d of %d patchy conditions have a median kurtosis above every control's (landscapes with wavelength span >= 4)", sum(d$rule_met), nrow(d)))
  if (!is.null(q3)) { d <- q3[q3$generator == "abm_karst", ]; verdict[3L, c("met", "evaluable", "detail")] <- list(d$rule_met, d$evaluable, sprintf("median paired peak_sd difference %.4g (eta 0.5 minus equal heights), larger in %s of %s landscapes", d$median_paired_diff, d$paired_larger, d$paired_n)) }
}
verdict$test_mode <- test_mode
c8_write_tsv(verdict, file.path(out, "q123_verdict.tsv"))
print(verdict[, c("rule", "met", "evaluable", "detail")], row.names = FALSE)
stopfile <- file.path(out, "STOP_Q123.txt")
if (!test_mode && !all(verdict$met %in% TRUE)) {
  writeLines(c("Q1, Q2 or Q3 is not met (or not evaluable) for the main patchy conditions on ABM-Karst.",
               "Brief C8: the generator does not deliver goal 2. Stop and report to the main session; change nothing.",
               paste(verdict$rule, verdict$met, verdict$detail, sep = ": ")), stopfile)
  cat("STOP: Q1, Q2 or Q3 not met; see", stopfile, "\n")
} else if (file.exists(stopfile) && !test_mode) file.remove(stopfile)
cat(sprintf("done: %d rows, wall %.0f s on %d worker(s), %.2f CPU-h\n", nrow(tab), wall, cores, sum(tab$build_seconds + tab$qualify_seconds) / 3600))
