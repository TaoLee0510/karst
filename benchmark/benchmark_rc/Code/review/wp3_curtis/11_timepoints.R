#!/usr/bin/env Rscript
# WP3a: map every Numbat time label (hash tag) to culture, replicate, day and
# passage, using the published Table S2 of Karlsson et al. (Nature 2023).
#
# Usage: Rscript 11_timepoints.R <TableS2.xlsx> <numbat_timepoints.tsv> <out_dir>
# Writes <out_dir>/timepoint_map.tsv and <out_dir>/passaging_summary.tsv.
# Reads only published metadata and the aggregate table of 10_inventory.R.

suppressMessages({ library(data.table); library(readxl) })
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 3)
s2 <- args[1]; tp_file <- args[2]; out <- args[3]
dir.create(out, showWarnings = FALSE, recursive = TRUE)
xl_date <- function(x) as.IDate(as.numeric(x), origin = "1899-12-30")

# ---- 10X sampling table (Early / Mid / Late) and freeze points of thawed lines
raw <- as.data.frame(read_excel(s2, sheet = "Sequencing dates for 10X, WGS", col_names = FALSE,
                                .name_repair = "minimal"))
grab <- function(rows, cols, labels) {
  rbindlist(lapply(rows, function(i) rbindlist(lapply(seq_along(labels), function(k) {
    cc <- cols[[k]]
    data.table(culture = raw[i, 1], label = labels[k], date = xl_date(raw[i, cc[1]]),
               passage = suppressWarnings(as.integer(raw[i, cc[2]])),
               day = suppressWarnings(as.integer(raw[i, cc[3]])))
  }))))
}
r10 <- which(raw[, 1] == "10X") + 1:9
tenx <- grab(r10, list(2:4, 5:7, 8:10), c("EARLY", "MID", "LATE"))
rth <- which(raw[, 1] == "Culture") + 1:9
thaw <- grab(rth, list(2:4, 5:7), c("freeze_point_mid_line", "freeze_point_late_line"))
# day zero (TP53 knock-out) per culture, from rows on the original (never
# thawed) line only: the Early 10X samples and the freeze points. Mid and Late
# 10X samples come from thawed lines, so their calendar dates do not map to days.
d0 <- rbind(tenx[label == "EARLY"], thaw)[!is.na(day) & !is.na(date), .(day0 = unique(date - day)), by = culture]
d0 <- d0[, .(day0 = day0[1], n_day0 = .N), by = culture]

# ---- ECB replicate cultures: T label -> day
ecb <- as.data.frame(read_excel(s2, sheet = "ECB replicate cultures", .name_repair = "unique"))
names(ecb)[1:10] <- c("donor", "clone", "rep", "viab", "total", "perwell", "seeded", "date", "tp", "day")
ecb <- as.data.table(ecb)[!is.na(donor), .(culture = paste0(donor, clone), rep, tp, day = as.integer(day),
                                           seeded = as.numeric(seeded), total = suppressWarnings(as.numeric(total)),
                                           viab = suppressWarnings(as.numeric(viab)))]

# ---- parse the hash tags of the aggregate inventory
tp <- fread(tp_file)[, .(folder, hash, cells)]
parse_one <- function(h) {
  r <- list(culture = NA_character_, replicate = "none", label = NA_character_, well = NA_character_,
            base = FALSE, tag_date = as.IDate(NA))
  if (h == "Multiplet") { r$label <- "multiplet"; return(r) }
  if (grepl("^RG_D\\d_WT", h)) { r$culture <- sub("^RG_(D\\d)_WT.*", "\\1WT", h); r$label <- "WT" }
  else if (grepl("^D\\dC\\d_R\\d_T\\d+", h)) {
    r$culture <- sub("^(D\\dC\\d)_.*", "\\1", h); r$replicate <- sub("^D\\dC\\d_(R\\d)_.*", "\\1", h)
    r$label <- sub("^D\\dC\\d_R\\d_(T\\d+).*", "\\1", h)
    if (grepl("_T\\d+_\\d+$", h)) r$well <- sub(".*_(\\d+)$", "\\1", h)
  } else if (grepl("^RG_D\\dC\\d", h)) {
    r$culture <- sub("^RG_(D\\dC\\d).*", "\\1", h)
    rest <- sub("^RG_D\\dC\\d_?", "", h)
    r$base <- grepl("_BASE", rest)
    if (grepl("\\d{6}$", rest)) r$tag_date <- as.IDate(strptime(sub(".*?(\\d{6})$", "\\1", rest), "%m%d%y"))
    lab <- sub("_BASE", "", sub("_?\\d{6}$", "", rest))
    r$label <- if (lab == "") "dated" else lab
  }
  r
}
pm <- rbindlist(lapply(tp$hash, parse_one))
tp <- cbind(tp, pm)
tp[, donor := substr(culture, 1, 2)]

# day and passage
tp <- merge(tp, tenx[, .(culture, label, day10x = day, passage10x = passage, date10x = date)],
            by = c("culture", "label"), all.x = TRUE, sort = FALSE)
tp <- merge(tp, d0[, .(culture, day0)], by = "culture", all.x = TRUE, sort = FALSE)
tp <- merge(tp, ecb[rep %in% c("R1", "R2", "R3"), .(culture, replicate = rep, label = tp, day_ecb = day)],
            by = c("culture", "replicate", "label"), all.x = TRUE, sort = FALSE)
par0 <- ecb[grepl("PARENT", rep) & tp == "T0", .(culture, label = "T0", day_parent = day)]
tp <- merge(tp, par0, by = c("culture", "label"), all.x = TRUE, sort = FALSE)
tp[, `:=`(day = NA_integer_, passage = NA_character_, day_source = NA_character_)]
tp[!base & !is.na(day10x), `:=`(day = day10x, passage = as.character(passage10x), day_source = "Table S2, 10X sampling")]
tp[is.na(day) & !base & !is.na(day_ecb), `:=`(day = day_ecb, passage = paste0("ECB ", label),
                                              day_source = "Table S2, ECB replicate cultures")]
tp[is.na(day) & !base & replicate != "none" & label == "T0" & !is.na(day_parent),
   `:=`(day = day_parent, passage = "ECB T0 (parent, before the split)", day_source = "Table S2, ECB parent")]
# tag dates without a 10X row: day = tag date - day zero of the culture (or donor)
dd <- d0[, .(donor = substr(culture, 1, 2), day0)][, .(day0_donor = day0[1], n = uniqueN(day0)), by = donor]
tp <- merge(tp, dd[, .(donor, day0_donor)], by = "donor", all.x = TRUE, sort = FALSE)
tp[is.na(day) & !is.na(tag_date) & !base,
   `:=`(day = as.integer(tag_date - fifelse(is.na(day0), day0_donor, day0)),
        day_source = "hash tag date minus day zero of the culture (donor if missing)")]
tp[base == TRUE, day_source := "unknown: _BASE label not documented (see curtis_inventory.md)"]
tp[label == "CDKN2A", day_source := "unknown: CDKN2A sample not documented in the paper or Table S2"]
tp[, tag_vs_10x_days := ifelse(!is.na(tag_date) & !is.na(date10x), as.integer(tag_date - date10x), NA_integer_)]
setorder(tp, folder, day, hash)
fwrite(tp[, .(folder, hash, donor, culture, replicate, label, well, base, day, passage, day_source,
              tag_date, date10x, tag_vs_10x_days, cells)], file.path(out, "timepoint_map.tsv"), sep = "\t")

# ---- passaging summary per ECB replicate between T labels (bottlenecks)
ps <- ecb[rep %in% c("R1", "R2", "R3")]
ps[, tn := as.integer(sub("T", "", tp))]
fwrite(ps[order(culture, rep, tn), .(culture, replicate = rep, tp, day, seeded, total, viab)],
       file.path(out, "ecb_passaging.tsv"), sep = "\t")

# ---- thawed lines: freeze point, first post-thaw count
lines <- rbindlist(lapply(c("Full trajectory Mid", "Full trajectory Late"), function(s) {
  x <- as.data.table(read_excel(s2, sheet = s)); setnames(x, make.names(names(x)))
  x[, culture := paste0(Donor, Culture)]
  x[, `:=`(tot = suppressWarnings(as.numeric(Total.viable.cells)), seed = suppressWarnings(as.numeric(Cells.seeded)),
           thawed = !(Thaw.date %in% c("Na", NA)), dayf = as.integer(Days_final))]
  x[, .(sheet = s, first_day = min(dayf), last_day = max(dayf), passages = .N,
        n_thaw_rows = sum(thawed),
        first_thaw_day = if (any(thawed)) dayf[which(thawed)[1]] else NA_integer_,
        first_count_after_thaw = if (any(thawed)) tot[which(thawed)[1] + 1] else NA_real_,
        min_total_viable = min(tot, na.rm = TRUE), median_total_viable = median(tot, na.rm = TRUE),
        min_seeded = min(seed, na.rm = TRUE), max_seeded = max(seed, na.rm = TRUE)), by = culture]
}))
fwrite(lines, file.path(out, "thawed_lines.tsv"), sep = "\t")
fwrite(thaw, file.path(out, "freeze_points.tsv"), sep = "\t")
message("wrote ", out)
