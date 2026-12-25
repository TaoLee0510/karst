# kn_make_rate_pilot.R -- the tables of the literature-rate pilot (design/RATE_PILOT.md 3 and 6; package C5b).
#
#   Rscript design/tables/rate_pilot/kn_make_rate_pilot.R [--dry]          (cwd: the study folder)
#
# Writes design/tables/rate_pilot/ (own manifest; the production tables and design/tables/manifest.tsv are not touched):
#   pilot_rate_lit.tsv    728 populations: 14 pilot conditions x lit1..lit4 x (10 ABM-Karst + 3 ABM-alfak), days id pilot_lit, end day 510
#   pilot_rate_probe.tsv  the 8 probe tasks (MG-cont-P4-g, base seed 160501, both generators, four levels)
#   pilot_rate_lit_array.txt   the --array list of the 728 table without the probe rows (the probe is run first, from its own table)
#   record_days.tsv       days id pilot_lit: the days of pilot_ext up to 510 (31 days)
#   seed_check.tsv, counts_check.tsv, manifest.tsv
# With --dry: design/tables/dry/pilot_rate_lit.tsv, 2 tasks (MG-J4-P2-s, seed 160501: ABM-Karst at lit4, ABM-alfak at lit1), 90 days.
Sys.setenv(KN_STUDY = normalizePath("."))
source(file.path(normalizePath("."), "R", "kn_boot_guard.R"))
study <- normalizePath("."); source(file.path(study, "R", "kn_tables_lib.R"))
args <- commandArgs(TRUE); dry <- "--dry" %in% args
tab <- file.path(study, "design", "tables"); out <- file.path(tab, "rate_pilot")
cond <- utils::read.delim(file.path(tab, "conditions.tsv"), stringsAsFactors = FALSE)
checks <- data.frame(check = character(), ok = logical(), detail = character(), stringsAsFactors = FALSE)
chk <- function(name, ok, detail = "") { checks[nrow(checks) + 1L, ] <<- list(name, isTRUE(ok), detail); cat(if (isTRUE(ok)) "PASS " else "FAIL ", name, " ", detail, "\n", sep = "") }
if (dry) {
  # a short dry run (the full 210-day lit4 ABM-Karst run of the dry condition took more than 15 minutes on the Mac): intervals 2, 4, 6 days,
  # T = 30, END(30) = 64, record days up to the grid day 90
  Id <- c(2, 4, 6); rd <- sort(unique(c(seq(30, 90, by = 30), 30 + c(0, Id), 30 + 2 * 4 * 1:3)))
  kt_write_tsv(data.frame(days_id = "dry_rate", base_seed = NA, t0 = NA, end_day = 64, n_days = length(rd), record_days = paste(rd, collapse = ";")), file.path(tab, "dry", "record_days_pilot.tsv"))
  # task 1: ABM-Karst at lit4 (the most expensive level); task 2: ABM-alfak at lit1. ABM-alfak at lit4 did not finish 90 days in 30 minutes on the Mac.
  d <- rbind(kt_pilot_populations(cond, "lit4", 64, "dry_rate"), kt_pilot_populations(cond, "lit1", 64, "dry_rate"))
  d <- d[d$condition_id == "MG-J4-P2-s" & d$base_seed == 160501L & ((d$rate_id == "lit4" & d$generator == "abm_karst") | (d$rate_id == "lit1" & d$generator == "abm_alfak")), ]; d$task <- seq_len(nrow(d))
  kt_write_tsv(d, file.path(tab, "dry", "pilot_rate_lit.tsv"))
  r1 <- kt_pilot_populations(cond, "r1", 64, "dry_rate"); r1 <- r1[r1$condition_id == "MG-J4-P2-s" & r1$base_seed == 160501L & r1$generator == "abm_karst", ]; r1$task <- 1L
  kt_write_tsv(r1, file.path(tab, "dry", "pilot_rate_r1.tsv"))   # the r1 reference of the dry report, on the same record days
  cat(sprintf("dry rate pilot: %d tasks (%s); record days %s\n", nrow(d), paste(d$population_id, collapse = ", "), paste(rd, collapse = " "))); quit(status = 0L)
}
stopifnot(identical(unname(KT$rates_lit), c(0.00011, 0.00049, 0.0022, 0.01)))   # DESIGN RATE_PILOT 2.2
par <- utils::read.delim(file.path(tab, "observation_params.tsv"), stringsAsFactors = FALSE)
I <- as.numeric(par$value[par$item %in% c("I1", "I2", "I3")])
act <- utils::read.delim(file.path(tab, "t0_active_set.tsv"))$day
# record days: the days of pilot_ext up to 510
rdp <- utils::read.delim(file.path(tab, "record_days_pilot.tsv"), stringsAsFactors = FALSE)
ext <- as.numeric(strsplit(rdp$record_days[rdp$days_id == "pilot_ext"], ";")[[1L]])
END <- 510; days <- ext[ext <= END]
chk("record days: 31 days, last 510", length(days) == 31L && max(days) == END, paste(days, collapse = " "))
chk("record days hold T, T+I_1..3 of the active days {30,60,120,240} up to 510",
    identical(sort(as.integer(act)), c(30L, 60L, 120L, 240L)) && all(unlist(lapply(act, function(T) T + c(0, I))) %in% days))
chk("END(240) = 492 <= 510", kt_end_day(240, I) == 492)
kt_write_tsv(data.frame(days_id = "pilot_lit", base_seed = NA, t0 = NA, end_day = END, n_days = length(days), record_days = paste(days, collapse = ";")), file.path(out, "record_days.tsv"))
# the tables
lit <- kt_pilot_populations(cond, names(KT$rates_lit), END, "pilot_lit")
chk("728 populations; 56 condition-level cells", nrow(lit) == 728L && nrow(unique(lit[, c("condition_id", "rate_id")])) == 56L, as.character(nrow(lit)))
chk("480 deciding (ABM-Karst, rows 1-12), 80 ABM-Karst rows 13-14, 168 ABM-alfak",
    sum(lit$generator == "abm_karst" & lit$condition_id %in% kt_pilot_spec()$condition_id[1:12]) == 480L &&
      sum(lit$generator == "abm_karst" & lit$condition_id %in% kt_pilot_spec()$condition_id[13:14]) == 80L && sum(lit$generator == "abm_alfak") == 168L)
chk("unique population ids", !anyDuplicated(lit$population_id))
chk("betas are the four levels", identical(sort(unique(lit$beta)), sort(unname(KT$rates_lit))))
kt_write_tsv(lit, file.path(out, "pilot_rate_lit.tsv"))
probe <- lit[lit$condition_id == "MG-cont-P4-g" & lit$base_seed == 160501L, ]
probe$task <- seq_len(nrow(probe))
chk("probe: 8 tasks, both generators, four levels", nrow(probe) == 8L && length(unique(probe$rate_id)) == 4L && length(unique(probe$generator)) == 2L)
kt_write_tsv(probe, file.path(out, "pilot_rate_probe.tsv"))
rest <- sort(lit$task[!(lit$population_id %in% probe$population_id)])
r <- split(rest, cumsum(c(1, diff(rest) != 1)))
writeLines(paste(vapply(r, function(v) if (length(v) == 1) as.character(v) else paste0(v[1], "-", v[length(v)]), ""), collapse = ","), file.path(out, "pilot_rate_lit_array.txt"))
chk("array list: 720 tasks (the 728 without the 8 probe rows)", length(rest) == 720L)
# the new seeds against the register, the design and the existing pilot (a hit is reported, nothing is redrawn)
source(file.path(out, "kn_rate_seed_check.R"))
hits <- kt_rate_seed_check(study, out, cond)
chk("seed check: 52 new population seeds, 0 hits in every comparison (seed_check.tsv)", hits == 0L, paste(hits, "hits"))
kt_write_tsv(checks, file.path(out, "counts_check.tsv"))
note <- file.path(study, "design", "RATE_PILOT.md"); nl <- readLines(note)
frozen <- sub(".*frozen before any run: ([0-9a-f]{64}).*", "\\1", nl[length(nl)])
chk("the note (version 1.1) is the frozen one: SHA-256 of the file without its last line equals the hash it states",
    startsWith(nl[length(nl)], "- frozen before any run:") && identical(digest::digest(paste0(paste(nl[-length(nl)], collapse = "\n"), "\n"), algo = "sha256", serialize = FALSE), frozen), substr(frozen, 1, 16))
rel <- function(p) sub(paste0("^", study, "/"), "", p)
inputs <- c(note, file.path(tab, c("conditions.tsv", "observation_params.tsv", "observation_designs.tsv", "t0_active_set.tsv", "record_days_pilot.tsv", "base_seeds.tsv")))
outs <- file.path(out, c("pilot_rate_lit.tsv", "pilot_rate_probe.tsv", "pilot_rate_lit_array.txt", "record_days.tsv", "seed_check.tsv"))
src <- c(file.path(study, "R", "kn_tables_lib.R"), file.path(out, c("kn_make_rate_pilot.R", "kn_rate_seed_check.R")), file.path(study, "design", "seed_check", "kn_seed_check.R"))
kt_write_tsv(data.frame(role = c(rep("input", length(inputs) + length(src)), rep("output", length(outs))), file = rel(c(inputs, src, outs)), sha256 = kt_sha256(c(inputs, src, outs))), file.path(out, "manifest.tsv"))
cat(sprintf("\n%d of %d checks pass\n", sum(checks$ok), nrow(checks)))
if (!all(checks$ok)) quit(status = 1L)
