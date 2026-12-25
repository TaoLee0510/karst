#!/usr/bin/env Rscript
# kn_validate_cards.R -- validate every cards/*.yml against cards/SCHEMA.md version 2.2 (package B4).
# usage (from the study folder):  Rscript scripts/kn_validate_cards.R [cards_dir]
# Exit 0 = all cards valid, 1 = at least one error. Writes nothing; prints one line per error.
# Reads only the cards. Rule 5 of the schema (not_reported / not_applicable allowed in any field) is
# applied to every field. Scalar enums are compared as strings.

suppressMessages(library(yaml))
args <- commandArgs(trailingOnly = TRUE)
dir <- if (length(args) >= 1) args[1] else "cards"
tab <- if (file.exists("survey/DATASETS.tsv")) read.delim("survey/DATASETS.tsv", stringsAsFactors = FALSE) else NULL
table_ids <- if (is.null(tab)) character(0) else tab$row_id
files <- sort(list.files(dir, pattern = "\\.yml$", full.names = TRUE))
NR <- "not_reported"; NA_ <- "not_applicable"

enum <- list(
  system = c("patient", "PDX", "organoid", "cell_line"),
  technology = c("DLP+", "ACT", "10x_CNV", "scKaryo-seq", "scWGS_other", "targeted_scDNA_panel", "scRNA_inferred",
                 "multiome_inferred", "scATAC_inferred", "M-FISH", "SKY", "G-banding", "interphase_FISH", "other"),
  treatment = c("untreated", "treated", "mixed"),
  lineage_structure = c("serial", "branching"),
  access = c("open", "controlled", "not_reported"),
  has_processed_cn_matrix = c("yes", "no", "unknown"),
  seen_by_karst = c("yes", "no", "unknown"),
  use_tier = c("V1", "V1-pending", "V2", "V3"))
required_ds <- c("system", "tissue", "technology", "tier", "cn_resolution", "n_timepoints", "interval_days",
                 "interval_passages", "doubling_time_hours", "interval_divisions_est", "cells_per_timepoint_qc",
                 "treatment", "ploidy_or_wgd", "lineage_structure", "access", "accession", "licence",
                 "has_processed_cn_matrix", "seen_by_karst")
optional_ds <- "use_tier"
ds_keys <- c("unit_ids", "row_ids", "data_set_name")
range_fields <- c("interval_days", "interval_passages", "interval_divisions_est", "cells_per_timepoint_qc")
field_keys <- c("value", "source_quote", "source_link", "source_locator", "as_stated", "b3", "derived_from", "note", "basis", "qc")
card_keys <- c("schema_version", "card_id", "fictitious", "source", "data_sets")
src_required <- c("citation", "doi_primary"); src_optional <- "doi_other"

errs <- character(0)
err <- function(card, where, msg) errs <<- c(errs, sprintf("%s | %s | %s", card, where, msg))
is_nr <- function(v) is.character(v) && length(v) == 1 && v %in% c(NR, NA_, "not_extracted")
chr <- function(x) as.character(unlist(x))
link_ok <- function(l) all(grepl("^https://", l) | l %in% c("survey/PROTOCOL.md", "dev/realdata_provenance_20261205/INVENTORY.md"))
cn_ok <- function(v) grepl("^[0-9.]+ kb bins$", v) || v %in% c("chromosome arm", "whole chromosome", NR) ||
  grepl("^locus probes \\([0-9]+\\)$", v) || grepl("^amplicon panel \\([0-9]+ amplicons\\)$", v)

check_common <- function(card, where, f, allow_empty_quote_only_nr = TRUE) {
  if (!is.list(f)) { err(card, where, "field is not a mapping"); return(invisible()) }
  bad <- setdiff(names(f), field_keys)
  if (length(bad)) err(card, where, paste("unknown key:", paste(bad, collapse = ",")))
  for (k in c("value", "source_quote", "source_link"))
    if (!(k %in% names(f))) err(card, where, paste("missing", k))
  if (!all(c("value", "source_quote", "source_link") %in% names(f))) return(invisible())
  q <- chr(f$source_quote); l <- chr(f$source_link)
  if (any(nchar(q) > 300)) err(card, where, "source_quote longer than 300 characters")
  if (length(l) == 0 || !link_ok(l)) err(card, where, paste("source_link not https:", paste(l, collapse = " ")))
  if (is.null(f$b3) || !(f$b3 %in% c("verified", "corrected", "derived", "absent_checked", "absent_unchecked"))) err(card, where, "b3 missing or invalid")
  if (f$b3 %in% c("absent_checked", "absent_unchecked") && !(is_nr(f$value) && f$value %in% c(NR, "not_extracted"))) err(card, where, "absent_* needs value not_reported or not_extracted")
  has_df <- !is.null(f$derived_from) && nzchar(chr(f$derived_from))
  if (identical(f$b3, "derived") != has_df) err(card, where, "derived_from must be present and non-empty exactly when b3 is derived")
  empty <- length(q) == 0 || all(q == "")
  if (empty && !is_nr(f$value)) err(card, where, "empty source_quote with a value other than not_reported/not_applicable")
  if (!is.null(f$note) && nchar(f$note) > 200) err(card, where, "note longer than 200 characters")
  if (any(grepl("([0-9]+[.,] ?){21}[0-9]+", c(q, chr(f$value), f$note, f$as_stated))))
    err(card, where, "string of 22 integers (karyotype label)")
}

check_range <- function(card, name, f) {
  v <- f$value
  if (is_nr(v)) return(invisible())
  if (!is.list(v) || !setequal(names(v), c("min", "median", "max"))) { err(card, name, "range must be not_reported, not_applicable or {min, median, max}"); return(invisible()) }
  mn <- v$min; md <- v$median; mx <- v$max
  if (!is.numeric(mn) || !is.numeric(mx) || length(mn) != 1 || length(mx) != 1) { err(card, name, "min and max must be numbers"); return(invisible()) }
  if (mn > mx) err(card, name, "min > max")
  if (mn <= 0 && name != "cells_per_timepoint_qc") err(card, name, "value not > 0")
  if (is.numeric(md)) { if (md < mn || md > mx) err(card, name, "median outside [min, max]")
  } else if (!identical(md, NR)) err(card, name, "median must be a number or not_reported")
  q <- f$source_quote
  if (is.list(q) || length(q) > 1) {
    qq <- chr(q)
    if (length(qq) > 3) err(card, name, "more than three quote texts")
    d <- grep("^derived: median", qq)
    vals <- unique(as.character(c(mn, mx, if (is.numeric(md)) md)))
    for (t in qq[d]) {
      t2 <- gsub("(pdx|patients|organoids|cell_lines)[-_][0-9]+", "", t)
      for (vv in vals) if (grepl(paste0("(^|[^0-9.,])", gsub(".", "\\.", vv, fixed = TRUE), "([^0-9]|$)"), t2)) err(card, name, paste("median quote repeats the value", vv))
    }
  }
  if (name == "cells_per_timepoint_qc") {
    if (mn != round(mn) || mx != round(mx)) err(card, name, "min and max must be integers")
    if (is.null(f$basis) || !(f$basis %in% c("per_time_point", "range", "total_divided"))) err(card, name, "basis missing or invalid")
    if (is.null(f$qc) || !(f$qc %in% c("after_qc", "before_qc"))) err(card, name, "qc missing or invalid")
    if (identical(f$basis, "total_divided") && !(is.numeric(md) && mn == md && md == mx)) err(card, name, "total_divided needs min = median = max")
    if (identical(f$basis, "range") && !identical(md, NR)) err(card, name, "basis range needs median not_reported")
  }
  invisible()
}

for (fn in files) {
  card <- sub("\\.yml$", "", basename(fn))
  y <- tryCatch(yaml.load_file(fn), error = function(e) { err(card, "file", paste("YAML error:", conditionMessage(e))); NULL })
  if (is.null(y)) next
  bad <- setdiff(names(y), card_keys); if (length(bad)) err(card, "card", paste("unknown key:", paste(bad, collapse = ",")))
  miss <- setdiff(card_keys, names(y)); if (length(miss)) err(card, "card", paste("missing key:", paste(miss, collapse = ",")))
  if (!identical(y$schema_version, 1L)) err(card, "schema_version", "must be 1")
  if (!is.character(y$card_id) || !grepl("^[a-z0-9_]+$", y$card_id) || y$card_id != card) err(card, "card_id", "invalid or not equal to file name")
  if (!identical(y$fictitious, FALSE)) err(card, "fictitious", "must be false")
  # source
  s <- y$source
  bad <- setdiff(names(s), c(src_required, src_optional)); if (length(bad)) err(card, "source", paste("unknown key:", paste(bad, collapse = ",")))
  for (k in src_required) {
    if (is.null(s[[k]])) { err(card, paste0("source.", k), "missing"); next }
    check_common(card, paste0("source.", k), s[[k]])
  }
  if (!is.null(s$doi_primary) && !(is_nr(s$doi_primary$value) || grepl("^10\\.[0-9]{4,9}/.+", s$doi_primary$value))) err(card, "source.doi_primary", "value not a DOI")
  if (!is.null(s$doi_other)) check_common(card, "source.doi_other", s$doi_other)
  # data sets
  dss <- y$data_sets
  if (!is.list(dss) || length(dss) < 1) { err(card, "data_sets", "at least one entry"); next }
  for (i in seq_along(dss)) {
    ds <- dss[[i]]; w <- function(f) sprintf("data_sets[%d].%s", i, f)
    bad <- setdiff(names(ds), c(ds_keys, required_ds, optional_ds)); if (length(bad)) err(card, w("*"), paste("unknown key:", paste(bad, collapse = ",")))
    if ("timepoint_labels" %in% names(ds)) err(card, w("timepoint_labels"), "key not allowed")
    if (length(chr(ds$unit_ids)) < 1) err(card, w("unit_ids"), "missing")
    if (length(chr(ds$row_ids)) < 1) err(card, w("row_ids"), "missing")
    for (f in required_ds) {
      if (is.null(ds[[f]])) { err(card, w(f), "required field missing"); next }
      x <- ds[[f]]
      check_common(card, w(f), x)
      if (!is.list(x) || is.null(x$value)) next
      v <- x$value
      if (f %in% names(enum) && !is_nr(v) && !(chr(v) %in% enum[[f]])) err(card, w(f), paste("value not allowed:", chr(v)))
      if (f %in% c("system", "technology", "tier", "n_timepoints", "seen_by_karst", "has_processed_cn_matrix") && is_nr(v)) err(card, w(f), "not_reported not allowed for this field")
      if (f == "technology" && identical(v, "other") && is.null(x$as_stated)) err(card, w(f), "other needs as_stated")
      if (f == "tier" && !(is.numeric(v) && v %in% 1:3)) err(card, w(f), "tier must be 1, 2 or 3")
      if (f == "n_timepoints" && !(is.numeric(v) && v >= 2 && v == round(v))) err(card, w(f), "n_timepoints must be integer >= 2")
      if (f == "cn_resolution" && !cn_ok(v)) err(card, w(f), paste("cn_resolution form not allowed:", v))
      if (f == "doubling_time_hours" && !is_nr(v) && !(is.numeric(v) && v > 0)) err(card, w(f), "must be a number > 0")
      if (f == "accession" && !is_nr(v) && !all(grepl("^[A-Za-z0-9_.-]+:[^ ]+$", chr(v)))) err(card, w(f), "accession form <repository>:<id>")
      if (f %in% range_fields) check_range(card, w(f), x)
      if (f == "interval_passages" && identical(ds$system$value, "patient") && !is_nr(v)) err(card, w(f), "patient interval_passages must be not_applicable or not_reported")
      if (f %in% c("interval_days", "interval_passages", "interval_divisions_est") && is.list(v) && identical(ds$n_timepoints$value, 2L) && is.numeric(v$median) && !(v$min == v$median && v$median == v$max))
        err(card, w(f), "n_timepoints = 2 but min, median, max differ with a stated median")
      if (f %in% c("tier") && !grepl("^\\| [123] \\|", chr(x$source_quote))) err(card, w(f), "tier quote is not a PROTOCOL line")
    }
    # divisions = days * 24 / doubling within 1 %
    dv <- ds$interval_divisions_est$value; dd <- ds$interval_days$value; dt <- ds$doubling_time_hours$value
    if (is.list(dv)) {
      if (!is.list(dd) || !is.numeric(dt)) err(card, w("interval_divisions_est"), "needs interval_days and doubling_time_hours")
      else for (k in c("min", "median", "max")) {
        if (is.numeric(dd[[k]]) && is.numeric(dv[[k]])) {
          exp_ <- dd[[k]] * 24 / dt
          if (abs(dv[[k]] - exp_) > 0.01 * exp_) err(card, w("interval_divisions_est"), paste("entry", k, "differs from days*24/doubling by > 1%"))
        } else if (!identical(dv[[k]], dd[[k]])) err(card, w("interval_divisions_est"), paste("entry", k, "does not match interval_days"))
      }
      if (!all(grepl("^derived:", chr(ds$interval_divisions_est$source_quote)[1]))) err(card, w("interval_divisions_est"), "quote must start with derived:")
    } else if (is.list(dd) && is.numeric(dt)) err(card, w("interval_divisions_est"), "should be derived: days and doubling time are both present")
    for (f in c("tier", "use_tier", "interval_divisions_est"))
      if (!is.null(ds[[f]]) && !is_nr(ds[[f]]$value) && !identical(ds[[f]]$b3, "derived")) err(card, w(f), "must be b3: derived")
    # row ids against the table
    if (!all(chr(ds$row_ids) %in% table_ids)) err(card, w("row_ids"), "row_id not in survey/DATASETS.tsv")
    # use_tier against the other fields (V1 versus V1-pending versus V3 needs the cell counts and is not decided here)
    if (!is.null(ds$use_tier) && is.numeric(ds$tier$value)) {
      u <- ds$use_tier$value; sn <- ds$seen_by_karst$value
      exp_ok <- if (ds$tier$value != 1 || sn != "no") "V3" else if (!identical(ds$access$value, "open") || !identical(ds$has_processed_cn_matrix$value, "yes")) "V2" else c("V1", "V1-pending", "V3")
      if (!(u %in% exp_ok)) err(card, w("use_tier"), paste("use_tier", u, "does not follow from tier, seen, access, processed CN; expected one of", paste(exp_ok, collapse = "/")))
    }
    # seen / use_tier
    if (!is.null(ds$use_tier)) {
      check_common(card, w("use_tier"), ds$use_tier)
      if (!(chr(ds$use_tier$value) %in% enum$use_tier)) err(card, w("use_tier"), "value not allowed")
    }
  }
}

cat(sprintf("cards checked: %d; errors: %d\n", length(files), length(errs)))
if (length(errs)) { writeLines(head(errs, 400)); quit(status = 1) }
