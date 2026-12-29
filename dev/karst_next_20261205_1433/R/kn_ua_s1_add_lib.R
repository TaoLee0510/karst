# kn_ua_s1_add_lib.R -- line UA, step 1.2s fix rounds (S3, S4, S5, R3 of log/UA_1.3s_audit_A.md, S1 of both audits): small functions of the second versions of the scorers. A new file.
# Sourced by the two scorers, R/kn_ua_s1_score_Ver2.R and R/kn_ua_axis1_score_Ver2.R (R/kn_ua_s1_tables_Ver2.R holds its own copy of the folder test). R/kn_ua_s1_lib.R and R/kn_ua_s1_io.R are not changed: part B sources them
# and they are in the code hash of the forecasts. Needs R/kn_ua_s1_lib.R, sourced by the caller before the functions are CALLED.

# S3: `path` is the label folder <study>/results_hpc/ua/ua_s1_<date> itself (nothing below, above or beside it).
kus_is_label_root <- function(study, path) {
  p <- sub("/+$", "", path)
  kus_label_ok(basename(p)) && identical(p, file.path(study, "results_hpc", "ua", basename(p)))
}

# S4: why the scorer must not run at all, or NULL. A gate file that is there but does not start with PASS, or that names (line `<sha256>  <path>`) a file which is absent.
# No gate file is no reason to stop: the level part then gets the word `not read` (kus_pilot_gate).
kus_pilot_gate_stop <- function(study, file) {
  if (!file.exists(file)) return(NULL)
  l <- readLines(file, warn = FALSE)
  if (!length(l) || l[1L] != "PASS") return("the pilot gate file does not start with PASS")
  named <- regmatches(l, regexec("^[0-9a-f]{64} +(\\S+)\\s*$", l))
  for (p in vapply(named[lengths(named) == 2L], function(z) z[2L], "")) if (!file.exists(if (startsWith(p, "/")) p else file.path(study, p))) return(paste("a file that the pilot gate file names is absent:", p))
  NULL
}

# S5: 95% intervals of the three parts in nat per cell, for every reading of part 2 of one set. The resamples are those of the interval of the gap in kus_parts_stat: whole bases in radix order,
# the key UA|boot|<set>|<reading>, the same number of draws. All resamples enter (no restriction to a gap above 0). Fewer than 6 bases: NA.
kus_part2_intervals <- function(u, set, n_boot = KUS$n_boot) {
  u$interval <- kus_interval_of(u$design_id)
  rd <- kus_parts_readings()
  parts <- c(level = "level_part", support = "support_part", values = "values_part")
  do.call(rbind, lapply(seq_len(nrow(rd)), function(i) {
    s <- if (is.na(rd$col[i])) u else u[u[[rd$col[i]]] == rd$value[i], , drop = FALSE]
    ids <- sort(unique(s$base), method = "radix")
    out <- data.frame(set = set, reading = rd$reading[i], stringsAsFactors = FALSE)
    idx <- if (length(ids) >= KUS$min_bases) fm_boot_indices(ids, kus_boot_key(set, rd$reading[i]), n_boot)$idx else NULL
    f <- factor(s$base, levels = ids)
    for (p in names(parts)) {
      ci <- c(NA_real_, NA_real_)
      if (!is.null(idx)) { per <- as.numeric(tapply(s[[parts[[p]]]], f, mean)); ci <- fm_interval(rowMeans(matrix(per[idx], nrow = n_boot)), KUS$conf) }
      out[[paste0("mean_", p, "_lo")]] <- ci[1L]; out[[paste0("mean_", p, "_hi")]] <- ci[2L]
    }
    out
  }))
}
# The table of part 2 of one set with the intervals beside it.
kus_part2_add <- function(t2, u, set, n_boot = KUS$n_boot) {
  ci <- kus_part2_intervals(u, set, n_boot)
  if (!identical(ci$reading, t2$reading) || !identical(ci$set, t2$set)) kus_defect("the intervals of the parts are not those of the rows of part 2")
  cbind(t2, ci[, setdiff(names(ci), c("set", "reading")), drop = FALSE])
}

# S1 of rounds A and B, one function for both scorers: the gap experiment's recomputation gate must hold, below its line PASS, the sha256 of score_<gap tag>/gap_manifest.tsv, so that it speaks for
# the score that is read. Needs R/kn_ua_s1_io.R (kus_gap_gate). Returns the two sha256 and the line for the sheet.
kus_gap_tie <- function(gate_file, gap_root, gap_tag) {
  sha <- kus_gap_gate(gate_file)
  man <- file.path(gap_root, paste0("score_", gap_tag), "gap_manifest.tsv")
  if (!file.exists(man)) kus_defect(paste("refused: the gap experiment's score of this tag is missing:", man))
  man_sha <- kn_run2_sha256(man)
  if (!any(grepl(man_sha, readLines(gate_file, warn = FALSE)[-1L], fixed = TRUE)))
    kus_defect("refused: the recomputation gate does not hold, below its PASS, the sha256 of the gap_manifest.tsv of this score (--gap-root, --gap-tag)")
  list(gate_sha = sha, manifest_sha = man_sha, line = sprintf("gap experiment's score: root %s, tag %s, gap_manifest.tsv sha256 %s", gap_root, gap_tag, man_sha))
}

# R3 of round A: the item-2 table that part A's scorer takes is the one that part B's scorer wrote into ROOT/score/axis1 (its ua_manifest.tsv). Returns the sha256 of that manifest.
kus_item2_tie <- function(root, item2_file) {
  man <- file.path(root, "score", "axis1", "ua_manifest.tsv")
  if (!file.exists(man)) kus_defect("refused: part B's manifest score/axis1/ua_manifest.tsv is missing, the item-2 table cannot be checked")
  m <- kl2g_read_plain(man)
  k <- which(m$file == "ua_item2_for_g1.tsv")
  if (length(k) != 1L || !identical(kn_run2_sha256(item2_file), m$sha256[k])) kus_defect("refused: the item-2 table (--item2) is not the one that part B's manifest names")
  kn_run2_sha256(man)
}
