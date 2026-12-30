#!/usr/bin/env Rscript
# WP3a: coarse agreement of the pooled Numbat calls with shallow WGS.
#
# What exists: Table S3 lists, per culture, the day each arm-level alteration
# was first seen by sWGS and stayed present at every later sWGS time point.
# Per-sample sWGS copy-number profiles are not in the data folder, so this is a
# presence check of persistent sWGS events in the Numbat calls, not a
# matched-time-point comparison.
#
# Usage: Rscript 12_swgs_check.R <TableS3.xlsx> <tables_dir>
# Reads <tables_dir>/numbat_segments.tsv, timepoint_map.tsv, freeze_points.tsv;
# writes <tables_dir>/swgs_check.tsv.

suppressMessages({ library(data.table); library(readxl) })
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 2)
s3 <- args[1]; td <- args[2]

ev <- as.data.table(read_excel(s3, sheet = "Copy Number Alteration", skip = 2))
setnames(ev, c("culture", "day", "event"))
ev <- ev[!is.na(culture)]
ev[, focal := !grepl("^\\d+[pq][+-]$", event)]
ev[focal == FALSE, `:=`(chrom = as.integer(sub("^(\\d+).*", "\\1", event)),
                arm = sub("^\\d+([pq]).*", "\\1", event),
                sign = sub("^\\d+[pq]([+-])$", "\\1", event))]

seg <- fread(file.path(td, "numbat_segments.tsv"))[!grepl("^toDelete/", folder)]
tpm <- fread(file.path(td, "timepoint_map.tsv"))[!grepl("^toDelete/", folder)]
frz <- fread(file.path(td, "freeze_points.tsv"))
# original (non-barcoded) lines only, labelled time points with a known day
tpm <- tpm[replicate == "none" & label %in% c("EARLY", "MID", "LATE") & base == FALSE & !is.na(day) & cells >= 30]
tpm <- merge(tpm, dcast(frz, culture ~ label, value.var = "day"), by = "culture", all.x = TRUE)
# day up to which an sWGS event must already be present in this sample's line
tpm[, horizon := fifelse(label == "MID", pmin(day, freeze_point_mid_line),
                  fifelse(label == "LATE", pmin(day, freeze_point_late_line), day))]

seg[, sign := fifelse(cons_state %in% c("del", "bdel"), "-", fifelse(cons_state %in% c("amp", "bamp"), "+", "0"))]
seg[, share := pmax(share_own09, share_clone)]
lab <- function(s) paste0(s$CHROM, fifelse(s$arm == "whole", "", fifelse(s$arm == "p+q", "pq", s$arm)), s$sign)

out <- rbindlist(lapply(seq_len(nrow(tpm)), function(i) {
  r <- tpm[i]
  s <- seg[folder == r$folder & hash == r$hash]
  e <- ev[culture == r$culture & focal == FALSE & day <= r$horizon]
  found <- vapply(seq_len(nrow(e)), function(k) {
    m <- s[CHROM == e$chrom[k] & sign == e$sign[k] & (arm == e$arm[k] | arm %in% c("whole", "p+q"))]
    nrow(m) > 0 && max(m$share) >= 0.3
  }, logical(1))
  all_ev <- ev[culture == r$culture & focal == FALSE]
  big <- s[share >= 0.5 & sign != "0"]
  unexplained <- big[!vapply(seq_len(nrow(big)), function(k) {
    any(all_ev$chrom == big$CHROM[k] & all_ev$sign == big$sign[k] &
          (all_ev$arm == big$arm[k] | big$arm[k] %in% c("whole", "p+q")))
  }, logical(1))]
  data.table(folder = r$folder, hash = r$hash, culture = r$culture, label = r$label, day = r$day,
             swgs_horizon_day = r$horizon,
             swgs_events_expected = nrow(e), swgs_events_found_ge30pct = sum(found),
             swgs_expected = paste(e$event, collapse = ","),
             swgs_missing = paste(e$event[!found], collapse = ","),
             numbat_events_ge50pct = nrow(big),
             numbat_events_ge50pct_not_in_swgs_list = paste(unique(lab(unexplained)), collapse = ","))
}))
fwrite(out[order(culture, day)], file.path(td, "swgs_check.tsv"), sep = "\t")
message("wrote swgs_check.tsv")
