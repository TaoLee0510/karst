# kn_make_tables.R -- the design tables and task tables of design/DESIGN.md version 4.1 (package C5b, part 2 of C5b-V4).
#
#   Rscript design/tables/kn_make_tables.R            (cwd: the study folder)
#
# Reads: design/seed_check/out/{base_seeds,conditions_listing,t0_draw}.tsv (C5a, version 3.1), design/seed_check/out_v4/{rate_draw,counts_v4,rate_table,...}.tsv
#        (C5a-V4: the draw of the literature level and the counts the tables must reproduce), design/tables/matched_scale.tsv,
#        cards/DESIGN_RANGES.tsv (when present; else the placeholders of DESIGN.md 7.6),
#        design/tables/t0_active_set_v4.tsv (the active days 30 and 60, source "rate pilot A_lit; Tao 2026-12-06"; written once, never by this script).
#        design/tables/t0_active_set.tsv is the first pilot's file and an input of the rate pilot's manifest: this script does not read or write it.
# Writes (design/tables/):
#   conditions.tsv         75 conditions with the arguments of the landscape builder
#   blocks.tsv, base_seeds.tsv (list of record, copied from C5a with its sha256 in manifest.tsv), t0.tsv
#   base_rates.tsv         per base seed: the drawn literature level, its rate, T0, the r1 control (DESIGN 4.2; equal to out_v4/rate_draw.tsv, checked)
#   observation_designs.tsv, observation_params.tsv   (11 designs; mode, intervals, depths, source)
#   record_days.tsv        per base seed: T0, END, the record days
#   landscapes.tsv, populations.tsv (= the population task table: 3,560), datasets.tsv (= the data-set task table: 39,160)
#   pilot_populations.tsv  the pilot's 234 populations (the task table of the pilot)
#   counts_check.tsv       counts against design/seed_check/out_v4/counts_v4.tsv and rate_draw.tsv; the listing check
#   manifest.tsv           sha256 of every table and of every input
# Nothing here simulates. (Strict guard first, GUARD_USAGE.md.) Every table is rebuilt from the inputs; no number is typed except the
# constants of R/kn_tables_lib.R (KT).
Sys.setenv(KN_STUDY = normalizePath("."))
source(file.path(normalizePath("."), "R", "kn_boot_guard.R"))
study <- normalizePath(".")
stopifnot(file.exists(file.path(study, "R", "kn_tables_lib.R")))
source(file.path(study, "R", "kn_tables_lib.R"))
source(file.path(study, "R", "kn_tables_v4.R"))
tab <- file.path(study, "design", "tables")
sc <- file.path(study, "design", "seed_check", "out")
sc4 <- file.path(study, "design", "seed_check", "out_v4")
args <- commandArgs(trailingOnly = TRUE)
ranges_file <- Sys.getenv("KN_DESIGN_RANGES", file.path(study, "cards", "DESIGN_RANGES.tsv"))
out_dir <- if (length(args)) args[[1L]] else tab     # a test may write elsewhere only if KN_EXTRA_ALLOWED names the folder (strict guard)
checks <- data.frame(check = character(), ok = logical(), detail = character(), stringsAsFactors = FALSE)
chk <- function(name, ok, detail = "") { checks[nrow(checks) + 1L, ] <<- list(name, isTRUE(ok), detail); cat(if (isTRUE(ok)) "PASS " else "FAIL ", name, " ", detail, "\n", sep = "") }

# ---- conditions ----
cond <- kt_conditions()
chk("conditions reproduce C5a's listing (id, set, block, sealed-only, extra rates)",
    kt_check_against_listing(cond, file.path(sc, "conditions_listing.tsv")))
ms_file <- file.path(tab, "matched_scale.tsv")
cond$scale_value <- ifelse(cond$scale == "1", "1", NA_character_)
if (file.exists(ms_file)) {
  ms <- utils::read.delim(ms_file, stringsAsFactors = FALSE, colClasses = c(c_hex = "character"))
  cond$scale_value[cond$scale %in% "matched"] <- ms$c_hex[match(cond$condition_id[cond$scale %in% "matched"], ms$condition_id)]
  chk("matched-strength scale present for MG-J3-P4-g-match", !anyNA(cond$scale_value[cond$scale %in% "matched"]))
} else chk("matched-strength scale present for MG-J3-P4-g-match", FALSE, "design/tables/matched_scale.tsv missing: run design/tables/kn_matched_scale_run.R")
kt_write_tsv(cond, file.path(out_dir, "conditions.tsv"))

# ---- base seeds, T0 ----
bs <- utils::read.delim(file.path(sc, "base_seeds.tsv"), stringsAsFactors = FALSE)
chk("base seeds: 720 (300 development, 420 sealed), all distinct",
    nrow(bs) == 720L && sum(bs$split == "development") == 300L && !anyDuplicated(bs$base_seed))
chk("base seeds in 165001-170999", all(bs$base_seed >= 165001L & bs$base_seed <= 170999L))
act_file <- kt_active_set_v4_file(tab)
cand <- kt_t0_candidates(file.path(tab, "t0_candidates.tsv"))   # design/tables/t0_candidates.tsv overrides the built-in constants when present
active <- kt_active_set_v4_read(tab)      # stops unless the file is the active set of DESIGN 8.1 with its source label
stopifnot(length(active) >= 1L, !anyNA(active), all(active %in% cand$all))
chk("active set: days 30 and 60, step \"rate pilot A_lit; Tao 2026-12-06\"", identical(sort(active), c(30L, 60L)))
bs$t0 <- kt_t0(bs$base_seed, active, cand$all)
cat("T0 candidates from:", cand$source, "\n")
stopifnot(all(c("slot", "abm_alfak") %in% names(bs)))    # C5a's base_seeds.tsv has slot and abm_alfak
# "slot" is the slot (1-30, the split and the ABM-alfak rule); "replicate" is the number in the seed formula (31-50 for a reserve), as DESIGN 5 and 6.1 say
stopifnot(all(bs$slot >= 1L & bs$slot <= 30L), identical(as.logical(bs$abm_alfak), bs$slot %in% c(1:5, 16:20)))
# the literature level of every base seed (DESIGN 4.2), drawn here and compared with C5a-V4's listing
bs$rate_id <- kt_rate_draw(bs)
bs$beta <- kt_beta(bs$rate_id)
rate_ref <- utils::read.delim(file.path(sc4, "rate_draw.tsv"), stringsAsFactors = FALSE)
mr <- match(bs$base_seed, rate_ref$base_seed)
chk("rate draw: level of all 720 base seeds equals out_v4/rate_draw.tsv (drawn here by kt_rate_draw)", !anyNA(mr) && identical(bs$rate_id, rate_ref$rate_id[mr]) && all(bs$beta == rate_ref$beta[mr]),
    sprintf("%d of %d equal", sum(bs$rate_id == rate_ref$rate_id[mr], na.rm = TRUE), nrow(bs)))
chk("T0 of all 720 base seeds equals out_v4/rate_draw.tsv (first day of the seeded permutation in {30, 60})", identical(as.integer(bs$t0), as.integer(rate_ref$t0[mr])),
    sprintf("%d of %d equal", sum(bs$t0 == rate_ref$t0[mr], na.rm = TRUE), nrow(bs)))
chk("slot, block, split, ABM-alfak flag as out_v4/rate_draw.tsv", identical(bs$slot, rate_ref$slot[mr]) && identical(bs$block_id, rate_ref$block_id[mr]) && identical(bs$split, rate_ref$split[mr]) &&
      identical(as.logical(bs$abm_alfak), as.logical(rate_ref$abm_alfak[mr])))
chk("the levels in a half have the properties of DESIGN 4.2 (out_v4/properties.tsv all true; here: 3 or 4 per level, one level 3 times)",
    all(utils::read.delim(file.path(sc4, "properties.tsv"))$ok) && { n <- table(paste(bs$block_id, bs$split), factor(bs$rate_id, KT4$lit_ids)); all(n %in% 3:4) && all(rowSums(n == 3L) == 1L) })
kt_write_tsv(bs[, c("block", "block_id", "slot", "replicate", "split", "base_seed", "replaced_from", "t0")], file.path(out_dir, "t0.tsv"))
cond_blocks_r1 <- unique(cond$block_id[cond$extra_rates])
bs$r1_control <- bs$block_id %in% cond_blocks_r1
kt_write_tsv(bs[, c("block", "block_id", "slot", "replicate", "split", "base_seed", "abm_alfak", "rate_id", "beta", "r1_control", "t0")], file.path(out_dir, "base_rates.tsv"))
kt_write_tsv(bs[, c("block", "block_id", "slot", "replicate", "split", "base_seed", "replaced_from")], file.path(out_dir, "base_seeds.tsv"))
kt_write_tsv(utils::read.delim(file.path(sc, "blocks_listing.tsv"), stringsAsFactors = FALSE), file.path(out_dir, "blocks.tsv"))

# ---- observation designs ----
par <- kt_observation_params(ranges_file)
par$second_source <- kt_second_source(par$D, file.path(study, "cards", "salehi_timepoint_summary.tsv"))
des <- kt_designs(par)
kt_write_tsv(des, file.path(out_dir, "observation_designs.tsv"))
kt_write_tsv(data.frame(item = c("mode", "source", paste0("I", 1:3), paste0("D", 1:3), paste0("card_I", 1:3), paste0("card_D", 1:3),
                                 "division_days_for_reading", "ranges_file_present", paste0("card_I_days", 1:3), paste0("card_I_div_for_reading", 1:3),
                                 "n_before_qc_tier1", "n_tier1_cells_data_sets", paste0("tier2_D", 1:3), paste0("second_source_D", 1:3)),
                        value = c(par$mode, par$source, par$I, par$D, par$card_I, par$card_D, KT$division_days, file.exists(ranges_file), par$card_I_days, par$card_I_div,
                                 par$n_before_qc, par$n_tier1_depth, par$tier2_D, par$second_source)),
             file.path(out_dir, "observation_params.tsv"))
chk("11 designs, intervals and depths strictly increasing", nrow(des) == 11L && all(diff(par$I) > 0) && all(diff(par$D) > 0), paste0("mode ", par$mode))
chk("division time 1.5416 days", abs(KT$division_days - 1.5416) < 5e-5, sprintf("%.6f", KT$division_days))

# ---- record days ----
rd <- do.call(rbind, lapply(seq_len(nrow(bs)), function(i) {
  d <- kt_record_days(bs$t0[i], par$I)
  data.frame(days_id = paste0("S", bs$base_seed[i]), base_seed = bs$base_seed[i], t0 = bs$t0[i], end_day = kt_end_day(bs$t0[i], par$I),
             n_days = length(d), record_days = paste(format(d, scientific = FALSE, trim = TRUE), collapse = ";"), stringsAsFactors = FALSE)
}))
kt_write_tsv(rd, file.path(out_dir, "record_days.tsv"))
chk("record days: all multiples of 0.1 and END covered", all(vapply(strsplit(rd$record_days, ";"), function(s) all(abs(as.numeric(s) * 10 - round(as.numeric(s) * 10)) < 1e-9), TRUE)) &&
      all(vapply(seq_len(nrow(rd)), function(i) max(as.numeric(strsplit(rd$record_days[i], ";")[[1]])) >= rd$end_day[i], TRUE)))

# ---- landscapes ----
ls_rows <- do.call(rbind, lapply(seq_len(nrow(cond)), function(i) {
  b <- bs[bs$block_id == cond$block_id[i], ]
  if (!nrow(b)) stop("no base seeds for block ", cond$block_id[i], call. = FALSE)
  data.frame(landscape_id = kt_landscape_id(cond$condition_id[i], b$base_seed), condition_id = cond$condition_id[i], set = cond$set[i],
             block_id = cond$block_id[i], slot = b$slot, replicate = b$replicate, split = b$split, base_seed = b$base_seed, t0 = b$t0,
             alfak = as.logical(b$abm_alfak), rate_id = b$rate_id, stringsAsFactors = FALSE)
}))
kt_write_tsv(ls_rows, file.path(out_dir, "landscapes.tsv"))

# ---- populations (sections 1, 3.3, 4, 5) ----
pops <- kt_populations_v4(ls_rows, cond, stats::setNames(rd$end_day, rd$days_id))
kt_write_tsv(pops, file.path(out_dir, "populations.tsv"))
cv4 <- utils::read.delim(file.path(sc4, "counts_v4.tsv"), stringsAsFactors = FALSE)
cvv <- function(item) cv4$value[cv4$item == item]
cnt <- utils::read.delim(file.path(sc, "counts.tsv"), stringsAsFactors = FALSE)
cv <- function(item) cnt$value[cnt$item == item]
main <- pops$rate_id != "r1"
chk("populations: 3,560 (1,600 development), ids unique, seeds unique per (base seed, generator, rate)",
    nrow(pops) == cvv("populations, all") && sum(pops$split == "development") == cvv("populations, development") &&
      !anyDuplicated(pops$population_id) && length(unique(pops$pop_seed)) == nrow(unique(pops[, c("base_seed", "generator", "rate_id")])), paste(nrow(pops), sum(pops$split == "development")))
chk("main populations at lit1-lit4: 2,720 (1,220 development); r1 controls: 840 (380 development)",
    sum(main) == cvv("populations at lit1-lit4") && sum(main & pops$split == "development") == cvv("populations at lit1-lit4, development") &&
      sum(!main) == cvv("r1 control populations") && sum(!main & pops$split == "development") == cvv("r1 control populations, development"), sprintf("%d / %d", sum(main), sum(!main)))
chk("every base seed has one main population per generator at its own level; r1 only on the 23 conditions (19 with a development half)",
    all(pops$rate_id[main] == bs$rate_id[match(pops$base_seed[main], bs$base_seed)]) && length(unique(pops$condition_id[!main])) == cvv("conditions with the r1 control") &&
      length(unique(pops$condition_id[!main & pops$split == "development"])) == cvv("of these with a development half"))
chk("base seeds with an r1 control population: 360 (150 development)", length(unique(pops$base_seed[!main])) == cvv("base seeds with an r1 control population") &&
      length(unique(pops$base_seed[!main & pops$split == "development"])) == cvv("of these development"))
rt <- utils::read.delim(file.path(sc4, "rate_table.tsv"), stringsAsFactors = FALSE)
mine <- as.data.frame(table(rate_id = factor(pops$rate_id[main & pops$generator == "abm_karst"], KT4$lit_ids), split = pops$split[main & pops$generator == "abm_karst"]), responseName = "n")
mine_a <- as.data.frame(table(rate_id = factor(pops$rate_id[main & pops$generator == "abm_alfak"], KT4$lit_ids), split = pops$split[main & pops$generator == "abm_alfak"]), responseName = "n")
chk("main populations per level and split, ABM-Karst and ABM-alfak, equal out_v4/rate_table.tsv",
    all(mine$n[match(paste(rt$rate_id, rt$split), paste(mine$rate_id, mine$split))] == rt$populations_abm_karst) && all(mine_a$n[match(paste(rt$rate_id, rt$split), paste(mine_a$rate_id, mine_a$split))] == rt$populations_abm_alfak))
chk("ABM-Karst landscapes 2,040; landscapes run by ABM-alfak 680",
    nrow(ls_rows) == cv("landscapes (condition x base seed), ABM-Karst") && sum(ls_rows$alfak) == cv("landscapes used by ABM-alfak"))
chk("populations and base landscapes: every population's T0 is 30 or 60 and its END is 282 or 312 (grid to 300 or 330)", all(pops$t0 %in% c(30L, 60L)) && all(pops$end_day[pops$t0 == 30L] == 282) && all(pops$end_day[pops$t0 == 60L] == 312),
    paste(unique(paste(pops$t0, pops$end_day)), collapse = "; "))

# ---- data sets ----
dsets <- do.call(rbind, lapply(seq_len(nrow(des)), function(j) {
  off <- kt_num(des$offsets[j]); tgt <- kt_num(des$targets_offsets[j])
  data.frame(population_id = pops$population_id, design_id = des$design_id[j],
             train_days = vapply(pops$t0, function(t) paste(t + off, collapse = ";"), ""),
             target_days = vapply(pops$t0, function(t) paste(t + tgt, collapse = ";"), ""),
             stringsAsFactors = FALSE)
}))
dsets <- merge(dsets, pops[, c("task", "population_id", "generator", "condition_id", "set", "split", "base_seed", "rate_id", "t0")], by = "population_id", sort = FALSE)
dsets <- merge(dsets, des[, c("design_id", "n_tp", "interval_days", "depth", "cutoff_offset")], by = "design_id", sort = FALSE)
dsets$dataset_id <- kt_dataset_id(dsets$population_id, dsets$design_id)
dsets$cutoff_day <- dsets$t0 + dsets$cutoff_offset
dsets$depth_max <- max(par$D)
dsets <- dsets[order(dsets$task, match(dsets$design_id, des$design_id)), ]
dsets$dataset_task <- seq_len(nrow(dsets))
names(dsets)[names(dsets) == "task"] <- "population_task"
dsets <- dsets[, c("dataset_task", "dataset_id", "population_id", "population_task", "design_id", "generator", "condition_id", "set", "split",
                   "base_seed", "rate_id", "t0", "n_tp", "interval_days", "depth", "depth_max", "cutoff_day", "train_days", "target_days")]
kt_write_tsv(dsets, file.path(out_dir, "datasets.tsv"))
chk("data sets: 39,160 (17,600 development), ids unique",
    nrow(dsets) == cvv("data sets, all (11 designs)") && sum(dsets$split == "development") == cvv("data sets, development") && !anyDuplicated(dsets$dataset_id),
    paste(nrow(dsets), sum(dsets$split == "development")))
chk("every data-set day is a record day of its population",
    all(vapply(seq(1, nrow(dsets), by = 37), function(i) {
      d <- c(kt_num(dsets$train_days[i]), kt_num(dsets$target_days[i]))
      all(d %in% as.numeric(strsplit(rd$record_days[match(paste0("S", dsets$base_seed[i]), rd$days_id)], ";")[[1]]))
    }, TRUE)))

# ---- pilot (section 10) ----
ps <- kt_pilot_spec()
pil <- do.call(rbind, lapply(seq_len(nrow(ps)), function(i) {
  rates <- strsplit(ps$rates[i], ";")[[1]]
  rows <- list()
  for (S in KT$pilot_seeds) for (g in c("abm_karst", "abm_alfak")) {
    if (g == "abm_alfak" && !(S %in% KT$pilot_seeds[1:3])) next
    for (r in rates) rows[[length(rows) + 1L]] <- data.frame(condition_id = ps$condition_id[i], pilot_row = ps$row[i], base_seed = S,
                                                              generator = g, rate_id = r, stringsAsFactors = FALSE)
  }
  do.call(rbind, rows)
}))
pil$landscape_id <- kt_landscape_id(pil$condition_id, pil$base_seed)
pil$population_id <- kt_population_id(pil$generator, pil$landscape_id, pil$rate_id)
pil$beta <- unname(KT$rates[pil$rate_id])
pil$pop_seed <- kt_pop_seed(pil$base_seed, pil$generator, pil$rate_id)
pil$set <- cond$set[match(pil$condition_id, cond$condition_id)]
pil$block_id <- cond$block_id[match(pil$condition_id, cond$condition_id)]
pil$slot <- NA_integer_; pil$replicate <- NA_integer_; pil$split <- "calibration"; pil$t0 <- NA_integer_
pil$end_day <- KT$pilot_end; pil$days_id <- "pilot"
pil$task <- seq_len(nrow(pil))
pil <- pil[, names(pops)]
kt_write_tsv(pil, file.path(out_dir, "pilot_populations.tsv"))
chk("pilot: 234 populations, 14 conditions, 18 condition-rate cells",
    nrow(pil) == 234L && length(unique(pil$condition_id)) == 14L && nrow(unique(pil[, c("condition_id", "rate_id")])) == 18L, as.character(nrow(pil)))
chk("pilot base seeds outside the design range and unique populations", all(pil$base_seed < 165001L) && !anyDuplicated(pil$population_id))
pd <- seq(30, KT$pilot_end, by = 30)
# DESIGN v3: records at exactly T + I_2 (and T, T + I_1) for every candidate day T
pd <- sort(unique(c(pd, unlist(lapply(cand$all, function(T) T + c(0, par$I))))))
pd <- pd[pd <= KT$pilot_end]
# second pilot run (DESIGN v3 section 10): to the largest END(T) of every possible day T, with T + I_1..I_3 added; own task table
end_max <- max(vapply(cand$all, kt_end_day, 1, I = par$I))
pd2 <- sort(unique(c(seq(30, ceiling(end_max / 30) * 30, by = 30), unlist(lapply(cand$all, function(T) T + c(0, par$I))))))
# no cut at END: the 30-day grid runs to the next multiple of 30 after the largest END (DESIGN 9), so the runner finds a record day at or after END
kt_write_tsv(data.frame(days_id = c("pilot", "pilot_ext"), base_seed = NA, t0 = NA, end_day = c(KT$pilot_end, end_max), n_days = c(length(pd), length(pd2)),
                        record_days = c(paste(pd, collapse = ";"), paste(pd2, collapse = ";"))), file.path(out_dir, "record_days_pilot.tsv"))
pil_ext <- pil; pil_ext$end_day <- end_max; pil_ext$days_id <- "pilot_ext"
kt_write_tsv(pil_ext, file.path(out_dir, "pilot_populations_ext.tsv"))
chk("pilot_ext: same populations; the last record day is at or after the largest END(T), and every T + I_1..3 is a record day",
    nrow(pil_ext) == 234L && max(pd2) >= end_max && all(unlist(lapply(cand$all, function(T) T + c(0, par$I))) %in% pd2), sprintf("last record day %g, largest END %g", max(pd2), end_max))
chk("first pilot: the last record day is its end day (2520)", max(pd) == KT$pilot_end)

# ---- manifest ----
kt_write_tsv(checks, file.path(out_dir, "counts_check.tsv"))
inputs <- c(file.path(study, "design", "tables", "kn_make_tables.R"), file.path(sc, c("base_seeds.tsv", "conditions_listing.tsv", "counts.tsv", "t0_draw.tsv", "blocks_listing.tsv")),
            file.path(sc4, c("rate_draw.tsv", "rate_lacking.tsv", "rate_table.tsv", "rate_by_t0.tsv", "rate_by_group.tsv", "properties.tsv", "counts_v4.tsv", "pop_seed_check.tsv", "pop_seed_hits.tsv", "kn_seed_check_v4.log")),
            file.path(study, "design", "seed_check", "kn_seed_check_v4.R"),
            file.path(study, "R", c("kn_tables_lib.R", "kn_tables_v4.R")), if (file.exists(ranges_file)) ranges_file, if (file.exists(ms_file)) ms_file, if (file.exists(act_file)) act_file)
outs <- file.path(out_dir, c("conditions.tsv", "blocks.tsv", "base_seeds.tsv", "t0.tsv", "base_rates.tsv", "observation_designs.tsv", "observation_params.tsv", "record_days.tsv",
                             "record_days_pilot.tsv", "landscapes.tsv", "populations.tsv", "datasets.tsv", "pilot_populations.tsv", "pilot_populations_ext.tsv"))
rel <- function(p) sub(paste0("^", study, "/"), "", p)
kt_write_tsv(data.frame(role = c(rep("input", length(inputs)), rep("output", length(outs))), file = rel(c(inputs, outs)), sha256 = kt_sha256(c(inputs, outs))),
             file.path(out_dir, "manifest.tsv"))
cat(sprintf("\n%d of %d checks pass\n", sum(checks$ok), nrow(checks)))
if (!all(checks$ok)) quit(status = 1L)
