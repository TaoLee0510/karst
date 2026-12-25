# kn_l2d_cpl_tables_Ver2.R -- the design tables of stage C of line L2d, landscapes with a set coupling (step C.4, code B; design/D2d_COUPLING_r2.md, sha256   # L2D_C.6afix
# Ver2 of R/kn_l2d_cpl_tables.R (fix round L2D_C.6afix of audit L2D_C.6a; the first version is unchanged): the file names of the other Ver2 files, and the measure kernel is LOADED from lib_l2d_cpl_measure, not compiled (finding 5).   # L2D_C.6afix
# 916a25e4fdc5d314021cfbafb3c8ee597ef00eae6e3fdd2024aa6962d32f7f6d, sections 4.5, 4.7, 8, 12.1, 12.2, 15.3, 15.4, 15.5, 15.6; PLAN_L2d_AMENDMENT_3_r3.md fc19a493...9416, 8.3, 13, 15).
# Marked copy in spirit of R/kn_l2d_m1_tables_Ver2.R (sha256 1ae34d16a55b6c46e3b8544b7782140f241b48593537fbe11050e04cd4d25667): the layout (a library of functions, a builder,
# a checker, a writer, a manifest), the days and the nine designs are the M1 file's; what is different is stated at every function. Nothing of M1's file is edited.
#
#   Rscript R/kn_l2d_cpl_tables_Ver2.R OUT_DIR [--block 41] [--share 0.6] [--n-solve 4000] [--seeds-only]      (compute node; hpc/l2d_cpl_job_Ver2.sh tables)   # L2D_C.6afix
#   source("R/kn_l2d_cpl_tables_Ver2.R")                                                                         (functions only; KN_STUDY set)   # L2D_C.6afix
#
# Writes into OUT_DIR (the caller names it; the script never writes design/tables on its own):
#   l2d_cpl_landscapes.tsv l2d_cpl_populations.tsv l2d_cpl_record_days.tsv l2d_cpl_datasets.tsv   (split = development and landscape_id on every row: note 15.4 S2)
#   l2d_cpl_seed_check.tsv l2d_cpl_selection.tsv l2d_cpl_manifest.tsv observation_designs.tsv       (plain tables: no id of a design table, no `split` column)
# The fit tables (l2d_cpl_fits.tsv, _modes, _xw_fits) are step C.5's and are not made here.
#
# What this file decides, with the section of the note (also in log/L2D_C.4.md):
#  * Base seeds (12.1): block 41, seeds 169001 to 169015, reserves 169031 to 169040. The seed check (kn_l2d_cpl_seed_check) runs on all 25 BEFORE any landscape is built; a hit takes
#    the next reserve, not counted towards the cap; a truth-only reason (code A's kn_cpl_select_bases) is counted; more than 3 of 15: stop S-C2 (nothing is written but the selection table).
#    If the block is in use (the guard's count of ids built on one of its 50 seeds is not 0): the next free block upward, printed.
#  * Tables are read only through the split guard (15.4); this file never reads a table with a `split` column except through kn_split_guard_start() and the guard's own lookup.
#  * `group` is set by kn_l2d_cpl_group() (15.6 G1), never by km_group_of().
#  * Days and designs (15.5): T0 by the study's rule (kt_t0, key t0|S, the active days of design/tables/t0_active_set_v4.tsv), the population runs to the first multiple of 30 at or after
#    T0 + 140, the record days are the study's kt_record_days() up to that day, the nine two-time-point designs are the rows of observation_designs.tsv with n_tp = 2 (intervals 11, 26, 70
#    and depths 65, 220, 640 are CHECKED against it, never typed in as a source).

.kn_l2d_cpl_need <- function(file, probe) if (!exists(probe, mode = "function")) source(file.path(Sys.getenv("KN_STUDY"), "R", file))
if (!nzchar(Sys.getenv("KN_STUDY"))) {     # run as a script: the study folder is the parent of this file's folder
  f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(f) && file.exists(file.path(dirname(f), "kn_tables_lib.R"))) Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(f), "..")))
  else stop("kn_l2d_cpl_tables_Ver2.R: KN_STUDY is not set", call. = FALSE)   # L2D_C.6afix
}
.kn_l2d_cpl_need("kn_tables_lib.R", "kt_beta")
.kn_l2d_cpl_need("kn_tables_v4.R", "kt_active_set_v4_read")
.kn_l2d_cpl_need("kn_split_guard.R", "kn_split_guard_start")
.kn_l2d_cpl_need("kn_run2_lib.R", "kn_run2_sha256")
.kn_l2d_cpl_need("kn_l2d_cpl_landscape.R", "kn_cpl_landscape")      # constants KN_CPL, ids, keys, hexadecimal text; no compiled code is needed to source it

KL2DC <- list(
  version = "L2d cpl tables Ver1 (design/D2d_COUPLING_r2.md 916a25e4)",
  note_sha256 = "916a25e4fdc5d314021cfbafb3c8ee597ef00eae6e3fdd2024aa6962d32f7f6d",
  amendment_sha256 = "fc19a493724ab69c3fc07dc2a222681824271f3236ca2a4216ac1ecc93fa9416",
  block = 41L, block_ids = "CPL41", set = "L2d-cpl",
  levels = c("str", "m0p50", "m0p25", "p0p00", "p0p25"), twin = "hng",
  rate_id = "lit2", generators = c("abm_karst", "abm_alfak"),
  days_after_t0 = 140, grid = 30, n_designs = 9L, intervals = c(11, 26, 70), depths = c(65, 220, 640),   # design note 7.6: CHECKED against observation_designs.tsv
  stages = c("timing", "main"),
  purposes = c(pop = "L2d-cpl-pop", ds = "L2d-cpl-ds", truth = "L2d-cpl-truth", qual = "L2d-cpl-qual", prefit = "L2d-cpl-prefit"),
  files = c(landscapes = "l2d_cpl_landscapes.tsv", populations = "l2d_cpl_populations.tsv", record_days = "l2d_cpl_record_days.tsv", datasets = "l2d_cpl_datasets.tsv",
            seed_check = "l2d_cpl_seed_check.tsv", selection = "l2d_cpl_selection.tsv", manifest = "l2d_cpl_manifest.tsv", designs = "observation_designs.tsv"),
  # note 12.2 with every recommendation (Q9 five levels, Q10 15 base seeds with ABM-alfak on 5, Q11 both event conditions, Q14 the twin event-free): 11 conditions
  counts = list(timing = c(landscapes = 11L, populations = 22L, datasets = 198L), main = c(landscapes = 165L, populations = 220L, datasets = 1980L))
)

# ---- 1. condition ids, `group` (15.3, 15.6) -------------------------------------------------------------------------------------------------
# G1: three labels by exact patterns; any other id stops. The study's km_group_of() is never asked (it returns NA for these ids).
kn_l2d_cpl_group <- function(condition_id) {
  c <- as.character(condition_id)
  out <- rep(NA_character_, length(c))
  out[grepl("^CPL-J3P4g-(str|m0p50|m0p25|p0p00|p0p25)$", c)] <- "cpl"
  out[grepl("^CPL-J3P4g-(str|m0p50|m0p25|p0p00|p0p25)-chr-x2$", c)] <- "cpl-chr"
  out[grepl("^CPL-J3P4g-hng$", c)] <- "cpl-hng"
  if (anyNA(out)) stop("kn_l2d_cpl_group: not a condition id of stage C: ", paste(utils::head(c[is.na(out)], 3L), collapse = ", "), call. = FALSE)
  out
}
# The conditions in table order: the five levels event-free, the hinge twin (event-free only, Q14), the five levels with the one chromosome event.
kn_l2d_cpl_conditions <- function(twin = TRUE) {
  lv <- c(KL2DC$levels, if (twin) KL2DC$twin)
  x <- rbind(data.frame(level_id = lv, event = FALSE, stringsAsFactors = FALSE), data.frame(level_id = KL2DC$levels, event = TRUE, stringsAsFactors = FALSE))
  x$condition_id <- mapply(kn_cpl_condition_id, x$level_id, x$event, USE.NAMES = FALSE)
  x$group <- kn_l2d_cpl_group(x$condition_id)
  x
}
kn_l2d_cpl_population_id <- function(generator, landscape_id) kt_population_id(generator, landscape_id, KL2DC$rate_id)    # <generator>__<landscape_id>__lit2 (15.3)
kn_l2d_cpl_pop_seed <- function(S, generator) kn_run2_seed(sprintf("pop|%d|%s|%s", as.integer(S), generator, KL2DC$rate_id))   # key pop|S|<generator>|lit2 (= kt_pop_seed): shared by every level of a base seed (4.5); kn_run2_seed is vectorised (kn_landscape.R's kn_seed is not)
kn_l2d_cpl_days_id <- function(S) paste0("CPLS", as.integer(S))
# E = the first multiple of 30 at or after T0 + 140 (M1 note D5, unchanged)
kn_l2d_cpl_end_day <- function(t0) ceiling((t0 + KL2DC$days_after_t0) / KL2DC$grid) * KL2DC$grid
kn_l2d_cpl_design_dir <- function() Sys.getenv("KN_CPL_DESIGN_DIR", file.path(Sys.getenv("KN_STUDY"), "design", "tables"))
kn_l2d_cpl_stage_rank <- function(stage) match(stage, KL2DC$stages)

# ---- 2. the seed check (12.1; the study's seed-check code of design note 6.3, kn_seed_check.R and kn_seed_check_v4.R, reproduced; those scripts write files and are not run) ----------
# The register: copied unchanged from design/seed_check/kn_seed_check.R (itself copied from dev/beyond_prior_20261205_0433/w03/seed_check.R).
.kn_cpl_register <- function() {
  bases <- c(61000, 62000, 63000, 64000, 71000, 82000, seq(93000, 99000, 1000), seq(100000, 104000, 1000), 111000, 112000, 131000, 141000, 151000)
  hist_ls <- unique(c(71001:71015, 82001:82500, as.vector(outer(bases, 0:999, "+")), 276001:276100, 287001:287500, 333001:333040))
  used_ls <- unique(c(71001:71015, 82001:82500, 61000 + 1:48, 62000 + 1:48, 63000 + 1:48, 64001:64012, 93000 + 1:15, 94000 + 1:200, 95001:95028, 96001:96028,
                      97001:97200, 99001:99024, 111001:111012, 112001:112012, 131001:131020, 141001:141010, 276001:276100, 287001:287300, 333001:333040))
  later <- list(c(105001L, 105015L), c(160001L, 160999L), c(910001L, 949999L), c(3000000L, 3999999L), c(20261201L, 20261400L))
  old_landscape <- unique(c(hist_ls, 105001:105015, 160001:160999, 910001:919999, as.vector(outer(3000000L + 10L * 1:570, 0:9, "+")), 20261201:20261400))
  list(hist_ls = hist_ls, used_ls = used_ls, later = later, old_landscape = old_landscape)
}
.kn_cpl_in_ranges <- function(x, ranges) Reduce(`|`, lapply(ranges, function(r) x >= r[1L] & x <= r[2L]), rep(FALSE, length(x)))
# derive() of the register, with the owner (the index of the new seed) of every derived number
.kn_cpl_derive <- function(ls, patients = 1:8, scen = 1:14) {
  n <- length(ls); key <- ls %% 100000L
  abm <- as.numeric(ls) * 100 + rep(patients, each = n)
  ds <- as.numeric(outer(outer(key * 1000L, 20L * patients, "+"), scen, "+"))
  list(landscape = ls, key = key, abm = abm, abm_owner = rep(seq_len(n), times = length(patients)),
       ds = c(ds, ds + 1, ds + 2), ds_owner = rep(seq_len(n), times = length(patients) * length(scen) * 3L))
}
# The keys of one base seed that stage C draws from (landscape definition 10; note 4.2, 4.4, 4.5): the landscape-building keys of attempts 0 to 9
# (components 1-6, gates 1-6, height), the other keys of the landscape (J, levels, amplitudes), the driver, T0, the population key at lit2, and the three keys of the layer.
kn_l2d_cpl_keys <- function(S, t_max = 9L, j_max = 6L) {
  S <- as.integer(S); g <- expand.grid(S = S, t = 0:t_max, KEEP.OUT.ATTRS = FALSE)
  lsk <- function(stream) sprintf("ls|%d|%d|%s", g$S, g$t, stream)
  k <- rbind(
    data.frame(kind = "height", S = g$S, key = lsk("height")),
    do.call(rbind, lapply(seq_len(j_max), function(j) data.frame(kind = "comp", S = g$S, key = lsk(paste0("comp|", j))))),
    do.call(rbind, lapply(seq_len(j_max), function(j) data.frame(kind = "gate", S = g$S, key = lsk(paste0("gate|", j))))),
    data.frame(kind = "ls_other", S = g$S, key = lsk("J")), data.frame(kind = "ls_other", S = g$S, key = lsk("levels")), data.frame(kind = "ls_other", S = g$S, key = lsk("amp")),
    data.frame(kind = "drv_order", S = S, key = sprintf("drv|%d|order", S)),
    data.frame(kind = "drv_other", S = rep(S, 3L), key = c(sprintf("drv|%d|ctx|%d", rep(S, 2L), rep(1:2, each = length(S))), sprintf("drv|%d|iso", S))),
    data.frame(kind = "t0", S = S, key = sprintf("t0|%d", S)),
    do.call(rbind, lapply(KL2DC$generators, function(gen) data.frame(kind = "pop", S = S, key = sprintf("pop|%d|%s|%s", S, gen, KL2DC$rate_id)))),
    data.frame(kind = "cpl", S = rep(S, 3L), key = c(kn_cpl_key(S, "layer"), kn_cpl_key(S, "anchor"), kn_cpl_key(S, "solve"))))
  k$seed <- kn_run2_seed(k$key)
  k
}
# kinds that decide (the keys in use of v4's collision check: the population keys; here also the layer, the driver order and T0) and the landscape-building kinds (kn_seed_check.R)
.KN_CPL_DECIDING <- c("pop", "cpl", "drv_order", "t0")
.KN_CPL_BUILD <- c("comp", "gate", "height")
# The design's own keys, for the seeds of the design's blocks 1 to 28 with replicates 1 to 50 (a superset of its 720 base seeds): the landscape-building keys, the other keys of
# v4's `other`, the population keys at r1, r4, r16 and lit1 to lit4. Built once per process.
.kn_cpl_design_cache <- new.env(parent = emptyenv())
.kn_cpl_design_keys <- function() {
  if (!is.null(.kn_cpl_design_cache$k)) return(.kn_cpl_design_cache$k)
  S <- as.integer(unique(as.vector(outer(165000L + 100L * (0:27), 1:50, "+"))))
  k <- kn_l2d_cpl_keys(S)
  k <- k[!(k$kind %in% c("pop", "cpl")), , drop = FALSE]
  pk <- expand.grid(S = S, gen = KL2DC$generators, rate = c("r1", "r4", "r16", paste0("lit", 1:4)), stringsAsFactors = FALSE)
  pk <- data.frame(kind = ifelse(pk$rate == "r1", "pop_r1", "pop_other"), S = pk$S, key = sprintf("pop|%d|%s|%s", pk$S, pk$gen, pk$rate)); pk$seed <- kn_run2_seed(pk$key)
  .kn_cpl_design_cache$k <- rbind(k, pk); .kn_cpl_design_cache$S <- S
  .kn_cpl_design_cache$k
}
.kn_cpl_pilot_pop_seeds <- function() {      # the pilots' population seeds, recomputed from their formula (their tables carry split = calibration and are not read)
  g <- expand.grid(S = KT$pilot_seeds, gen = KL2DC$generators, rate = c("r1", "r4", "r16", paste0("lit", 1:4)), stringsAsFactors = FALSE)
  unique(kn_run2_seed(sprintf("pop|%d|%s|%s", g$S, g$gen, g$rate)))
}
# Count of the ids of the design tables that are built on one of the seeds, by half, from the guard's own lookup (the guard is installed first, rule 1).
# Only counts leave this function; no id is returned or printed (note 15.4 S1). by_seed = TRUE: one row per seed.
kn_l2d_cpl_design_count <- function(seeds, tables_dir = NULL, by_seed = FALSE) {
  kn_split_guard_install(tables_dir)
  lk <- .ksg_lookup(tables_dir)
  seeds <- as.integer(seeds)
  rx <- function(s) paste0("__s(", paste(s, collapse = "|"), ")(__|$)")
  if (by_seed) return(data.frame(base_seed = seeds,
    ids_development = vapply(seeds, function(s) sum(grepl(rx(s), lk$dev_ids, perl = TRUE)), 1L), ids_sealed = vapply(seeds, function(s) sum(grepl(rx(s), lk$sealed_ids, perl = TRUE)), 1L)))
  data.frame(n_seeds = length(seeds), ids_checked_development = length(lk$dev_ids), ids_checked_sealed = length(lk$sealed_ids),
             ids_on_these_seeds_development = sum(grepl(rx(seeds), lk$dev_ids, perl = TRUE)), ids_on_these_seeds_sealed = sum(grepl(rx(seeds), lk$sealed_ids, perl = TRUE)))
}
# The seed check of 12.1 on a vector of base seeds. Returns list(per_seed, summary, design). per_seed has one row per seed with the number of hits of each comparison and `hit`.
kn_l2d_cpl_seed_check <- function(seeds, tables_dir = NULL, verbose = FALSE) {
  seeds <- as.integer(seeds); n <- length(seeds)
  reg <- .kn_cpl_register()
  hits <- list()
  add <- function(name, per) hits[[name]] <<- as.integer(per)
  # (1) the register of design note 6.3 (kn_seed_check.R register_check): the integer seeds against the register's derivations, on two bases, and the later ranges
  nn <- .kn_cpl_derive(seeds)
  for (basis in c("hist", "used")) {
    h <- .kn_cpl_derive(if (basis == "hist") reg$hist_ls else reg$used_ls)
    add(paste0("register_", basis, "_landscape"), seeds %in% h$landscape)
    add(paste0("register_", basis, "_key"), nn$key %in% h$key)
    add(paste0("register_", basis, "_abm"), tabulate(nn$abm_owner[nn$abm %in% h$abm], n))
    add(paste0("register_", basis, "_dataset"), tabulate(nn$ds_owner[nn$ds %in% h$ds], n))
    add(paste0("register_", basis, "_cross"), tabulate(c(nn$abm_owner[nn$abm %in% h$ds], nn$ds_owner[nn$ds %in% h$abm]), n))
    rm(h); invisible(gc(FALSE))
  }
  add("register_later_ranges", .kn_cpl_in_ranges(seeds, reg$later))
  add("register_sealed_98000", seeds %/% 1000L == 98L)
  # (2) the keys of the 25 seeds, hashed (kn_seed_check.R derived(); kn_seed_check_v4.R collision check)
  k <- kn_l2d_cpl_keys(seeds)
  own <- match(k$S, seeds)
  per <- function(flag) tabulate(own[flag], n)
  bk <- k$kind %in% .KN_CPL_BUILD
  add("build_equals_old_landscape", per(bk & k$seed %in% reg$old_landscape))
  add("comp_plus1_equals_old_landscape", per(k$kind == "comp" & (k$seed + 1L) %in% reg$old_landscape))
  dec <- k$kind %in% .KN_CPL_DECIDING
  cand <- bk | dec                                   # as kn_seed_check.R (landscape-building seeds) and v4 (population keys): a duplicate between two other kinds is harmless and only reported
  dup <- unique(k$seed[cand][duplicated(k$seed[cand])])
  add("duplicate_among_building_and_deciding_keys", per(cand & k$seed %in% dup))
  dk <- .kn_cpl_design_keys()
  design_base <- c(165001:170999, 160001:160999)
  add("deciding_key_equals_design_base_or_calibration_seed", per(dec & k$seed %in% design_base))
  add("deciding_key_equals_design_r1_population_seed", per(dec & k$seed %in% dk$seed[dk$kind == "pop_r1"]))
  add("deciding_key_equals_pilot_population_seed", per(dec & k$seed %in% .kn_cpl_pilot_pop_seeds()))
  add("deciding_key_equals_design_building_seed", per(dec & k$seed %in% dk$seed[dk$kind %in% .KN_CPL_BUILD]))
  add("deciding_key_equals_old_landscape_seed", per(dec & k$seed %in% reg$old_landscape))
  # reported, not deciding (as v4: "reported"): the other keys against the design's other keys
  rep_per <- per(!dec & !bk & k$seed %in% dk$seed[!(dk$kind %in% c(.KN_CPL_BUILD, "pop_r1"))]) + per(duplicated(k$seed) | k$seed %in% k$seed[duplicated(k$seed)])
  # (3) the design tables, through the guard: the count of their ids built on these seeds (note 15.4 S1) and the arithmetic of the block
  dc <- kn_l2d_cpl_design_count(seeds, tables_dir)
  ds <- kn_l2d_cpl_design_count(seeds, tables_dir, by_seed = TRUE)
  per_seed <- data.frame(base_seed = seeds, do.call(cbind, hits), design_table_ids_on_seed = ds$ids_development + ds$ids_sealed,
                         in_design_blocks_1_to_28 = as.integer(seeds >= 165001L & seeds <= 167750L),
                         reported_other_keys_equal_design_other_keys_or_duplicate = rep_per, stringsAsFactors = FALSE)
  deciding_cols <- setdiff(names(per_seed), c("base_seed", "reported_other_keys_equal_design_other_keys_or_duplicate"))
  per_seed$hit <- rowSums(per_seed[, deciding_cols, drop = FALSE]) > 0
  cols <- setdiff(names(per_seed), c("base_seed", "hit"))
  summ <- data.frame(check = c(cols, "ids of design tables on these seeds, development half", "ids of design tables on these seeds, sealed half",
                               "ids of design tables checked, development half", "ids of design tables checked, sealed half", "keys hashed", "seeds checked"),
                    value = c(colSums(per_seed[, cols, drop = FALSE]), dc$ids_on_these_seeds_development, dc$ids_on_these_seeds_sealed,
                              dc$ids_checked_development, dc$ids_checked_sealed, nrow(k), n), stringsAsFactors = FALSE, row.names = NULL)
  if (verbose) print(summ, row.names = FALSE)
  list(per_seed = per_seed, summary = summ, design = dc, hit_seeds = seeds[per_seed$hit])
}
# The first block of the design range, from `start`, whose 50 seeds (replicates 1 to 50) are in no id of a design table (guard's count), and are not in the design's blocks 1 to 28.
kn_l2d_cpl_choose_block <- function(start = KL2DC$block, tables_dir = NULL, max_block = 41L + 20L) {
  b <- as.integer(start)
  repeat {
    s <- 165000L + 100L * (b - 1L) + 1:50
    if (b <= 28L || s[1L] <= 167750L) { b <- b + 1L; next }                  # blocks 1 to 28 are the design's
    dc <- kn_l2d_cpl_design_count(s, tables_dir)
    if (dc$ids_on_these_seeds_development + dc$ids_on_these_seeds_sealed == 0L && s[50L] <= 170999L) return(b)
    b <- b + 1L
    if (b > max_block) stop("no free block of the design range 165001 to 170999 above the block ", start, call. = FALSE)
  }
}
kn_l2d_cpl_block_seeds <- function(block) {
  base <- 165000L + 100L * (as.integer(block) - 1L)
  list(slots = base + 1:15, reserves = base + 31:40, base = base)
}

# ---- 3. the design: T0, record days, the nine designs (15.5) -------------------------------------------------------------------------------
# Reads the design's two plain tables (no `split` column: observation_designs.tsv, and the T0 files through the study's own readers) and checks the nine designs.
kn_l2d_cpl_read_design <- function(design_dir = kn_l2d_cpl_design_dir()) {
  des <- utils::read.delim(file.path(design_dir, "observation_designs.tsv"), stringsAsFactors = FALSE)
  need <- c("design_id", "n_tp", "interval_days", "depth", "offsets", "cutoff_offset", "targets_offsets")
  if (!all(need %in% names(des))) stop("observation_designs.tsv lacks: ", paste(setdiff(need, names(des)), collapse = ", "), call. = FALSE)
  d2 <- des[des$n_tp == 2L, , drop = FALSE]
  I <- sort(unique(d2$interval_days)); D <- sort(unique(d2$depth))
  if (nrow(d2) != KL2DC$n_designs || anyDuplicated(d2$design_id) || !identical(as.numeric(I), KL2DC$intervals) || !identical(as.numeric(D), KL2DC$depths))
    stop("observation_designs.tsv: the nine two-time-point designs are not intervals 11, 26, 70 by depths 65, 220, 640 (design note 7.6)", call. = FALSE)
  active <- kt_active_set_v4_read(design_dir)
  cand <- kt_t0_candidates(file.path(design_dir, "t0_candidates.tsv"))
  stopifnot(length(active) >= 1L, all(active %in% cand$all))
  list(des = d2, all_des = des, I = I, D = D, active = active, cand = cand, design_dir = design_dir)
}
kn_l2d_cpl_t0 <- function(S, design) kt_t0(as.integer(S), design$active, design$cand$all)
kn_l2d_cpl_make_record_days <- function(seeds, t0, design, landscape_ids) {
  rows <- lapply(seq_along(seeds), function(i) {
    end <- kn_l2d_cpl_end_day(t0[i]); d <- kt_record_days(t0[i], design$I); keep <- d[d <= end + 1e-9]
    if (!(end %in% keep)) stop("the end day is not a record day of base seed ", seeds[i], call. = FALSE)
    data.frame(days_id = kn_l2d_cpl_days_id(seeds[i]), base_seed = seeds[i], t0 = t0[i], end_day = end, n_days = length(keep),
               record_days = paste(format(keep, scientific = FALSE, trim = TRUE), collapse = ";"), split = "development", landscape_id = landscape_ids[i], stringsAsFactors = FALSE)
  })
  do.call(rbind, rows)
}

# ---- 4. the landscape rows (15.3) -----------------------------------------------------------------------------------------------------------
# records: a list with one element per base seed, named by the seed: list(rows = <data frame: one row of kn_cpl_record_row per level in c(levels, twin)>, event = <text of the event>).
# sel: list(final = the 15 seeds in slot order, alfak = the first five, block). Returns the landscape table (all conditions, event-free and with the event).
kn_l2d_cpl_make_landscapes <- function(records, sel, design, twin = TRUE) {
  cond <- kn_l2d_cpl_conditions(twin)
  block <- kn_l2d_cpl_block_seeds(sel$block)
  rows <- list()
  # 14.1: the level value of `str` is the median of the measured cpl of its landscapes over the bases in use
  str_axis <- vapply(sel$final, function(S) records[[as.character(S)]]$rows$cpl_axis[records[[as.character(S)]]$rows$cpl_level_id == "str"], 1)
  str_level <- stats::median(str_axis)
  t0 <- vapply(sel$final, kn_l2d_cpl_t0, 1L, design = design)
  for (ci in seq_len(nrow(cond))) for (slot in seq_along(sel$final)) {
    S <- sel$final[slot]; r <- records[[as.character(S)]]$rows
    x <- r[r$cpl_level_id == cond$level_id[ci], , drop = FALSE]
    if (nrow(x) != 1L) stop("no record for the level ", cond$level_id[ci], " of base seed ", S, call. = FALSE)
    if (cond$level_id[ci] == "str") x$cpl_level <- str_level
    lid <- kn_cpl_landscape_id(cond$condition_id[ci], S)
    x$landscape_id <- lid
    x$cpl_event <- if (cond$event[ci]) records[[as.character(S)]]$event else "none"
    rows[[length(rows) + 1L]] <- cbind(data.frame(
      landscape_id = lid, condition_id = cond$condition_id[ci], set = KL2DC$set, block_id = KL2DC$block_ids, slot = slot, replicate = S - block$base, split = "development",
      base_seed = S, t0 = t0[slot], alfak = slot %in% KN_CPL$alfak_slots, rate_id = KL2DC$rate_id,
      stage = if (slot == 1L) "timing" else "main", group = cond$group[ci], ord = length(rows) + 1L, stringsAsFactors = FALSE),
      x[, setdiff(names(x), "landscape_id"), drop = FALSE])
  }
  l <- do.call(rbind, rows)
  l <- l[order(kn_l2d_cpl_stage_rank(l$stage), l$ord), , drop = FALSE]
  l$ord <- NULL; l$task <- seq_len(nrow(l)); rownames(l) <- NULL
  l$purpose <- KL2DC$purposes[["qual"]]
  l[, c("task", setdiff(names(l), "task"))]
}

# The R object of one landscape from its stored row (hexadecimal phi, tau and c_B; no solve): the same object kn_cpl_landscape() makes (a test compares the two), then the study's
# driver layer for a condition with the event. The table's sha256 and the event text of the row must come out equal, else stop.
kn_l2d_cpl_landscape_from_row <- function(row) {
  S <- as.integer(row$base_seed); share <- kn_cpl_unhex(row$cpl_share); phi <- kn_cpl_unhex(row$cpl_phi); tau <- kn_cpl_unhex(row$cpl_tau); cb <- kn_cpl_unhex(row$cpl_cb)
  if (!identical(cb, sqrt(1 - share))) stop("the row's c_B is not sqrt(1 - share)", call. = FALSE)
  hinge <- identical(as.character(row$cpl_family), "fam-H")
  bg <- kn_cpl_background(S, share)
  if (!identical(as.integer(bg$attempt), as.integer(row$attempt))) stop("the background of base seed ", S, " needs another attempt than the row says", call. = FALSE)
  draw <- kn_cpl_layer_draw(S)
  u <- kn_cpl_layer_steps(draw$eps, draw$anchor, phi)
  if (hinge) u <- kn_cpl_hinge_steps(u)
  tab <- tau * kn_cpl_layer_table(u); tab[, 2L] <- 0
  if (!identical(kn_cpl_table_sha256(tab), as.character(row$table_sha256))) stop("the layer's table of ", row$landscape_id, " is not the stored one (table_sha256)", call. = FALSE)
  C <- KN_CPL$n_chr
  x <- rv_landscape_empty("C", C)
  x$min_cn <- bg$min_cn; x$max_cn <- bg$max_cn; x$background <- bg
  x$cpl_founder <- rep(KN_CPL$founder_cn, C); x$cpl_table <- tab
  x$cpl_kind <- if (hinge) "twin" else if (identical(as.character(row$cpl_level_id), "str")) "str" else "chain"
  x$cpl_family <- as.character(row$cpl_family); x$cpl_level_id <- as.character(row$cpl_level_id)
  x$cpl_level <- as.numeric(row$cpl_level); x$cpl_axis <- as.numeric(row$cpl_axis)
  x$cpl_share <- share; x$cpl_cb <- cb; x$cpl_phi <- phi; x$cpl_tau <- tau; x$cpl_u <- u
  x$cpl_phi_hex <- kn_cpl_hex(phi); x$cpl_tau_hex <- kn_cpl_hex(tau); x$cpl_cb_hex <- kn_cpl_hex(cb)
  x$cpl_eps <- draw$eps; x$cpl_anchor <- draw$anchor; x$cpl_event <- "none"
  x$base_seed <- S; x$attempt <- bg$attempt
  x$solve <- list(region_W = as.integer(row$cpl_region_W), n_solve = as.integer(row$cpl_n_solve), key = kn_cpl_key(S, "solve"), measured = as.numeric(row$cpl_measured),
                  cpl_slope = as.numeric(row$cpl_slope), cpl_cor = as.numeric(row$cpl_cor), var_ratio = as.numeric(row$cpl_var_ratio),
                  reach_lo = as.numeric(row$cpl_reach_lo), reach_hi = as.numeric(row$cpl_reach_hi), target = x$cpl_level)
  x$table_sha256 <- kn_cpl_table_sha256(tab)
  k0 <- matrix(KN_CPL$founder_cn, 1L, C)
  if (!identical(rv_fitness(x, k0, 0L), rv_fitness(bg, k0, 0L))) stop("C1 fails: f(k0) differs from the background's founder fitness", call. = FALSE)   # as the constructor
  x$cpl_founder_dead_share <- as.numeric(row$cpl_founder_dead_share)
  event <- as.character(row$cpl_event)
  if (identical(event, "none")) return(x)
  d <- kn_cpl_driver(x, S)
  if (!identical(d$cpl_event, event)) stop("the event of ", row$landscape_id, " is ", d$cpl_event, ", the row says ", event, call. = FALSE)
  d
}
kn_l2d_cpl_landscape_info <- function(x) {      # what kn_landscape_info() reports, for the families of stage C (a family-C landscape, bare or under a driver layer)
  b <- if (identical(x$family, "V")) x$background else x
  list(family = x$family, attempt = if (is.null(b$attempt)) NA_integer_ else b$attempt, founder_dead_share = if (is.null(b$cpl_founder_dead_share)) NA_real_ else b$cpl_founder_dead_share,
       rejected = 0L, cpl_level_id = b$cpl_level_id, cpl_event = if (is.null(x$cpl_event)) "none" else x$cpl_event)
}

# ---- 5. populations and data sets (15.5) ----------------------------------------------------------------------------------------------------
# One row per (landscape, generator): ABM-Karst on every landscape, ABM-alfak on the landscapes of slots 1 to 5 (the occupants; 12.1). Rate lit2, no rate rule.
kn_l2d_cpl_make_populations <- function(landscapes, design_pops = NULL) {
  beta <- kt_beta(KL2DC$rate_id)
  rows <- list()
  for (i in seq_len(nrow(landscapes))) {
    l <- landscapes[i, , drop = FALSE]
    for (g in c("abm_karst", if (isTRUE(as.logical(l$alfak))) "abm_alfak"))
      rows[[length(rows) + 1L]] <- data.frame(
        population_id = kn_l2d_cpl_population_id(g, l$landscape_id), generator = g, landscape_id = l$landscape_id, condition_id = l$condition_id, set = l$set, block_id = l$block_id,
        slot = l$slot, replicate = l$replicate, split = "development", base_seed = l$base_seed, rate_id = KL2DC$rate_id, beta = beta, pop_seed = kn_l2d_cpl_pop_seed(l$base_seed, g),
        t0 = l$t0, end_day = kn_l2d_cpl_end_day(l$t0), days_id = kn_l2d_cpl_days_id(l$base_seed), stage = l$stage, group = l$group,
        cpl_family = l$cpl_family, cpl_level_id = l$cpl_level_id, cpl_level = l$cpl_level, cpl_event = l$cpl_event, purpose = KL2DC$purposes[["pop"]],
        ord = length(rows) + 1L, stringsAsFactors = FALSE)
  }
  p <- do.call(rbind, rows)
  p <- p[order(kn_l2d_cpl_stage_rank(p$stage), p$ord), , drop = FALSE]
  p$ord <- NULL; p$task <- seq_len(nrow(p)); rownames(p) <- NULL
  p <- p[, c("task", setdiff(names(p), "task"))]
  # seeds (4.5): the population key holds no condition, so every level of a base seed shares its seed per generator; one seed per key, and none equal to a development seed of populations.tsv
  key <- paste(p$base_seed, p$generator)
  if (length(unique(p$pop_seed)) != length(unique(key)) || any(tapply(p$pop_seed, key, function(v) length(unique(v))) != 1L))
    stop("a population seed is not one-to-one with its key (pop|base seed|generator|lit2)", call. = FALSE)
  if (!is.null(design_pops)) for (g in unique(p$generator)) if (any(p$pop_seed[p$generator == g] %in% design_pops$pop_seed[design_pops$generator == g]))
    stop("a new population seed equals a development seed of populations.tsv", call. = FALSE)
  if (anyDuplicated(p$population_id)) stop("duplicate population ids", call. = FALSE)
  p
}
# The nine designs on every population: days from the study's rule (train = T0 + offsets, targets = T0 + targets_offsets, cutoff = T0 + cutoff_offset; kn_make_tables.R), new ids.
kn_l2d_cpl_make_datasets <- function(pops, rdays, design) {
  des <- design$des; depth_max <- max(design$D)
  rows <- lapply(seq_len(nrow(pops)), function(i) {
    p <- pops[i, , drop = FALSE]
    rd <- rdays[rdays$days_id == p$days_id, ]
    rec <- as.numeric(strsplit(rd$record_days, ";", fixed = TRUE)[[1L]])
    do.call(rbind, lapply(seq_len(nrow(des)), function(j) {
      off <- kt_num(des$offsets[j]); tgt <- kt_num(des$targets_offsets[j])
      train <- p$t0 + off; target <- p$t0 + tgt
      if (max(c(train, target)) > p$end_day + 1e-9) stop("a data-set day lies after the end day of the population", call. = FALSE)
      if (!all(c(train, target) %in% rec)) stop("a data-set day is not a record day", call. = FALSE)
      data.frame(dataset_id = kt_dataset_id(p$population_id, des$design_id[j]), population_id = p$population_id, population_task = p$task, design_id = des$design_id[j],
                 generator = p$generator, condition_id = p$condition_id, set = p$set, split = "development", base_seed = p$base_seed, rate_id = p$rate_id,
                 t0 = p$t0, n_tp = des$n_tp[j], interval_days = des$interval_days[j], depth = des$depth[j], depth_max = depth_max, cutoff_day = p$t0 + des$cutoff_offset[j],
                 train_days = paste(train, collapse = ";"), target_days = paste(target, collapse = ";"), landscape_id = p$landscape_id, stage = p$stage, days_id = p$days_id,
                 beta = p$beta, group = p$group, cpl_family = p$cpl_family, cpl_level_id = p$cpl_level_id, cpl_level = p$cpl_level, cpl_event = p$cpl_event,
                 purpose = KL2DC$purposes[["ds"]], stringsAsFactors = FALSE)
    }))
  })
  x <- do.call(rbind, rows)
  x$dataset_task <- seq_len(nrow(x)); rownames(x) <- NULL
  x <- x[, c("dataset_task", setdiff(names(x), "dataset_task"))]
  if (anyDuplicated(x$dataset_id)) stop("duplicate data-set ids", call. = FALSE)
  x
}

# ---- 6. the checks, the build, the writing ------------------------------------------------------------------------------------------------
# Stops on a failure. tabs: landscapes, populations, record_days, datasets.
kn_l2d_cpl_check <- function(tabs, upto = "main", path_check = TRUE, twin = TRUE, design_pops = NULL, check_counts = TRUE) {
  for (nm in c("landscapes", "populations", "record_days", "datasets")) {
    x <- tabs[[nm]]
    if (!all(c("split", "landscape_id") %in% names(x))) stop(nm, ": no split or landscape_id column (note 15.4 S2)", call. = FALSE)
    if (!all(x$split == "development")) stop(nm, ": a row is not development", call. = FALSE)
    if (!all(startsWith(x$landscape_id, "CPL-J3P4g-"))) stop(nm, ": a landscape id is not of stage C", call. = FALSE)
  }
  l <- tabs$landscapes; p <- tabs$populations; ds <- tabs$datasets
  if (!identical(l$group, kn_l2d_cpl_group(l$condition_id))) stop("a landscape row's group is not G1's (15.6)", call. = FALSE)
  if (!identical(p$group, kn_l2d_cpl_group(p$condition_id)) || !identical(ds$group, kn_l2d_cpl_group(ds$condition_id))) stop("a group is not G1's (15.6)", call. = FALSE)
  if (anyNA(l$group) || anyNA(p$group) || anyNA(ds$group)) stop("a group is NA", call. = FALSE)
  if (!identical(l$landscape_id, mapply(kn_cpl_landscape_id, l$condition_id, l$base_seed, USE.NAMES = FALSE))) stop("a landscape id is not <condition>__S<seed>", call. = FALSE)
  for (i in seq_len(nrow(p))) {
    if (!identical(p$population_id[i], kn_l2d_cpl_population_id(p$generator[i], p$landscape_id[i]))) stop("a population id is not <generator>__<landscape id>__lit2", call. = FALSE)
    if (!identical(as.integer(p$pop_seed[i]), kn_l2d_cpl_pop_seed(p$base_seed[i], p$generator[i]))) stop("a population seed is not the seed of its key", call. = FALSE)
    if (abs(p$beta[i] - kt_beta(KL2DC$rate_id)) > 1e-12 * p$beta[i]) stop("a population's beta is not lit2's", call. = FALSE)
  }
  if (!all(p$landscape_id %in% l$landscape_id) || !all(ds$population_id %in% p$population_id)) stop("a population or data set has no parent row", call. = FALSE)
  if (!all(ds$dataset_id == kt_dataset_id(ds$population_id, ds$design_id))) stop("a data-set id is not kt_dataset_id(population id, design id)", call. = FALSE)
  # pairing (4.5): every level of a base seed has the same T0, event text and background attempt; the event is the same at every level
  ev <- tapply(l$cpl_event[l$group == "cpl-chr"], l$base_seed[l$group == "cpl-chr"], function(v) length(unique(v)))
  if (any(ev != 1L)) stop("the event of a base seed differs between its levels", call. = FALSE)
  if (any(tapply(l$t0, l$base_seed, function(v) length(unique(v))) != 1L) || any(tapply(l$attempt, l$base_seed, function(v) length(unique(v))) != 1L)) stop("T0 or the attempt differs between the landscapes of a base seed", call. = FALSE)
  if (any(l$attempt > KN_CPL$max_attempt)) stop("a background needs an attempt above 9 (12.1 iii)", call. = FALSE)
  if (!isTRUE(all(l$cpl_founder_dead_share <= KN_CPL$reject_share))) stop("the founder rule of 4.7 fails for a landscape that is in the table (or its share is missing)", call. = FALSE)
  rd <- tabs$record_days
  if (!all(p$days_id %in% rd$days_id)) stop("a population has no record days", call. = FALSE)
  want <- KL2DC$counts[[upto]]; if (!twin || !check_counts) want <- NULL      # the counts of 12.2 are those of the whole design (15 base seeds, the twin); a test turns the check off
  if (!is.null(want)) {
    got <- c(landscapes = nrow(l), populations = nrow(p), datasets = nrow(ds))
    if (!identical(as.integer(got), as.integer(want))) stop(sprintf("the row counts (%s) differ from note 12.2 (%s)", paste(got, collapse = "/"), paste(want, collapse = "/")), call. = FALSE)
  }
  if (!is.null(design_pops)) for (g in unique(p$generator)) if (any(p$pop_seed[p$generator == g] %in% design_pops$pop_seed[design_pops$generator == g])) stop("a new population seed equals a development seed of populations.tsv", call. = FALSE)
  if (path_check) for (id in c(l$landscape_id, p$population_id, ds$dataset_id)) kn_assert_dev_path(paste0(id, c(".rds", ".rds.run.tsv", ".rds.run.tsv.started", "__truth.rds", "__nodes.tsv")))
  invisible(TRUE)
}
# Subsets a built table set to a stage (a table of an earlier stage is a prefix of a later one: task numbers are given in the order timing, main)
kn_l2d_cpl_stage_subset <- function(tabs, upto) {
  r <- match(upto, KL2DC$stages)
  out <- tabs
  out$landscapes <- tabs$landscapes[kn_l2d_cpl_stage_rank(tabs$landscapes$stage) <= r, , drop = FALSE]
  out$populations <- tabs$populations[kn_l2d_cpl_stage_rank(tabs$populations$stage) <= r, , drop = FALSE]
  out$datasets <- tabs$datasets[kn_l2d_cpl_stage_rank(tabs$datasets$stage) <= r, , drop = FALSE]
  out$record_days <- tabs$record_days[tabs$record_days$days_id %in% out$populations$days_id, , drop = FALSE]
  out
}
# tabs from a landscape table and the design: populations, record days, data sets, then the checks. `records`/`sel` are those of kn_l2d_cpl_make_landscapes().
kn_l2d_cpl_build_tables <- function(records, sel, design, twin = TRUE, upto = "main", design_pops = NULL, path_check = TRUE, check_counts = TRUE) {
  l <- kn_l2d_cpl_make_landscapes(records, sel, design, twin)
  p <- kn_l2d_cpl_make_populations(l, design_pops)
  seeds <- unique(l$base_seed)
  lid <- vapply(seeds, function(S) kn_cpl_landscape_id(kn_cpl_condition_id("m0p25", FALSE), S), "")
  rd <- kn_l2d_cpl_make_record_days(seeds, vapply(seeds, kn_l2d_cpl_t0, 1L, design = design), design, lid)
  ds <- kn_l2d_cpl_make_datasets(p, rd, design)
  tabs <- list(landscapes = l, populations = p, record_days = rd, datasets = ds)
  tabs <- kn_l2d_cpl_stage_subset(tabs, upto)
  kn_l2d_cpl_check(tabs, upto, path_check = path_check, twin = twin, design_pops = design_pops, check_counts = check_counts)
  tabs
}
# Writes the tables and the manifest into out_dir; copies the nine designs' table beside them (the data-set task reads it from the folder of its table). Returns the manifest.
kn_l2d_cpl_write <- function(tabs, out_dir, upto = "main", extra = list(), design_dir = kn_l2d_cpl_design_dir()) {
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
  nm4 <- c("landscapes", "populations", "record_days", "datasets")
  for (nm in nm4) kt_write_tsv(tabs[[nm]], file.path(out_dir, KL2DC$files[[nm]]))
  for (nm in names(extra)) kt_write_tsv(extra[[nm]], file.path(out_dir, KL2DC$files[[nm]]))
  kn_assert_dev_path(file.path(design_dir, "observation_designs.tsv"))
  file.copy(file.path(design_dir, "observation_designs.tsv"), file.path(out_dir, KL2DC$files[["designs"]]), overwrite = FALSE)
  files <- KL2DC$files[c(nm4, names(extra), "designs")]
  self <- file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_cpl_tables_Ver2.R")   # L2D_C.6afix
  man <- data.frame(table = unname(files), rows = unname(vapply(files, function(f) length(readLines(file.path(out_dir, f), warn = FALSE)) - 1L, 1L)),
                    sha256 = unname(vapply(file.path(out_dir, files), kn_run2_sha256, "")), builder_sha256 = digest::digest(file = self, algo = "sha256"),
                    stage_upto = upto, note_sha256 = KL2DC$note_sha256, amendment_sha256 = KL2DC$amendment_sha256, stringsAsFactors = FALSE, row.names = NULL)   # no `split` column: the manifest holds no id
  kt_write_tsv(man, file.path(out_dir, KL2DC$files[["manifest"]]))
  man
}

# ---- 7. the whole build (compute node: the solves need the patched library) -------------------------------------------------------------------
# The compiled kernel of 2.2 (code A's R/kn_l2d_cpl_measure.cpp) is built ONCE by the build job (hpc/l2d_cpl_build_Ver3.sh) as the package cplmeasure in the folder lib_l2d_cpl_measure and only LOADED here   # L2D_C.6afix
# (no sourceCpp per task: hundreds of tasks compiling at once exhausted a node's open-file table on 2026-11-30, landscape/code/sim/build_rvsim.R). The folder's BUILD.tsv holds the sha256 of the source   # L2D_C.6afix
# it was built from; a library of another source is refused. KN_CPL_MEASURE_LIB (tests) names another folder.   # L2D_C.6afix
kn_l2d_cpl_load_kernel <- function(study = Sys.getenv("KN_STUDY"), lib = Sys.getenv("KN_CPL_MEASURE_LIB", file.path(study, "lib_l2d_cpl_measure"))) {   # L2D_C.6afix
  if (!exists("rv_cpl_parts_cpp", mode = "function")) stop("the loaded simulators are not the patched ones (no rv_cpl_parts_cpp)", call. = FALSE)
  if (exists("kn_cpl_sums_cpp", mode = "function")) return(invisible(TRUE))   # L2D_C.6afix  already there (the constructor's setup, or an earlier call)
  bt <- file.path(lib, "BUILD.tsv")   # L2D_C.6afix
  if (!file.exists(bt)) stop("the measure kernel is not built: ", lib, " has no BUILD.tsv (run hpc/l2d_cpl_build_Ver3.sh)", call. = FALSE)   # L2D_C.6afix
  b <- utils::read.delim(bt, stringsAsFactors = FALSE)   # L2D_C.6afix
  have <- digest::digest(file = file.path(study, "R", "kn_l2d_cpl_measure.cpp"), algo = "sha256")   # L2D_C.6afix
  want <- b$sha256[b$item == "R/kn_l2d_cpl_measure.cpp"]   # L2D_C.6afix
  if (length(want) != 1L || !identical(want, have)) stop("the built measure kernel is not of the present R/kn_l2d_cpl_measure.cpp (sha256 differs): ", lib, call. = FALSE)   # L2D_C.6afix
  ns <- loadNamespace("cplmeasure", lib.loc = lib)   # L2D_C.6afix
  assign("kn_cpl_sums_cpp", get("kn_cpl_sums_cpp", envir = ns), envir = globalenv())   # L2D_C.6afix
  Sys.setenv(KN_CPL_MEASURE_SHA256 = have)   # L2D_C.6afix  for the run records
  invisible(TRUE)   # L2D_C.6afix
}   # L2D_C.6afix
# The landscapes of one base seed at every level, `str` and the twin (the solves of 4.4), as records for kn_l2d_cpl_make_landscapes()
kn_l2d_cpl_seed_records <- function(S, share = KN_CPL$share, region_W = KN_CPL$region_W, n_solve = KN_CPL$n_solve) {
  on.exit(kn_cpl_cache_clear(), add = TRUE)
  xs <- c(lapply(KN_CPL$levels, function(lv) kn_cpl_landscape(S, lv, share, "chain", region_W, n_solve)), list(kn_cpl_landscape(S, NULL, share, "str", region_W, n_solve)), list(kn_cpl_landscape(S, NULL, share, "twin", region_W, n_solve)))
  rows <- do.call(rbind, lapply(xs, function(x) kn_cpl_record_row(x)))
  d <- kn_cpl_driver(xs[[1L]], S)
  list(rows = rows[, setdiff(names(rows), "landscape_id")], event = d$cpl_event, objects = NULL)
}
kn_l2d_cpl_run <- function(out_dir, block = KL2DC$block, share = KN_CPL$share, n_solve = KN_CPL$n_solve, upto = "main", seeds_only = FALSE, design_dir = kn_l2d_cpl_design_dir(),
                           evaluate = kn_cpl_eval_seed, records_of = kn_l2d_cpl_seed_records, twin = TRUE, path_check = TRUE) {
  tdir <- if (identical(design_dir, file.path(Sys.getenv("KN_STUDY"), "design", "tables"))) NULL else design_dir
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
  if (!seeds_only) kn_l2d_cpl_load_kernel()                                 # loaded before the split guard starts (a load reads no table)   # L2D_C.6afix
  kn_split_guard_start(tables_dir = tdir)                                   # rule 1: the guard before any read of a design table
  block <- kn_l2d_cpl_choose_block(block, tdir)
  bs <- kn_l2d_cpl_block_seeds(block)
  message(sprintf("block %d: base seeds %d to %d, reserves %d to %d", block, bs$slots[1L], bs$slots[15L], bs$reserves[1L], bs$reserves[10L]))
  chk <- kn_l2d_cpl_seed_check(c(bs$slots, bs$reserves), tdir)
  sc <- chk$per_seed; sc$in_use <- c(rep("slot", 15L), rep("reserve", 10L))
  extra <- list(seed_check = sc)
  design <- kn_l2d_cpl_read_design(design_dir)
  dev_pops <- kn_split_guard_start(file.path(design_dir, "populations.tsv"), tables_dir = tdir)
  if (seeds_only) { kt_write_tsv(sc, file.path(out_dir, KL2DC$files[["seed_check"]])); return(invisible(list(check = chk))) }
  sel <- kn_cpl_select_bases(bs$slots, bs$reserves, seed_hit = function(S) S %in% chk$hit_seeds, evaluate = function(S) evaluate(S, share = share, n_solve = n_solve), verbose = TRUE)
  tr <- sel$trials; kt_write_tsv(tr, file.path(out_dir, KL2DC$files[["selection"]]))
  if (!identical(sel$status, "ok")) stop("STOP S-C2 (note 12.1): ", sel$message, " See ", KL2DC$files[["selection"]], ".", call. = FALSE)
  message(sprintf("selection: slots filled by %s; %d counted towards the cap of %d", paste(sel$final, collapse = " "), sel$counted, sel$cap))
  records <- stats::setNames(lapply(sel$final, records_of, share = share, n_solve = n_solve), as.character(sel$final))
  sel$block <- block
  tabs <- kn_l2d_cpl_build_tables(records, sel, design, twin = twin, upto = upto, design_pops = dev_pops, path_check = path_check)
  kn_l2d_cpl_write(tabs, out_dir, upto, extra = list(seed_check = sc, selection = tr), design_dir = design_dir)
}

# ---- 8. the script ------------------------------------------------------------------------------------------------------------------------
if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  opt <- function(name, default) { i <- match(paste0("--", name), args); if (is.na(i) || i == length(args)) default else args[i + 1L] }
  if (length(args) < 1L || startsWith(args[[1L]], "--")) stop("usage: kn_l2d_cpl_tables_Ver2.R OUT_DIR [--block 41] [--share 0.6] [--n-solve 4000] [--stage main|timing] [--seeds-only]", call. = FALSE)   # L2D_C.6afix
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_cpl_task_common_Ver2.R"))              # (1) the guard, the patched code and library, the simulators   # L2D_C.6afix
  source(file.path(KN_STUDY, "R", "kn_split_guard.R"))                                      # (2) sources
  source(file.path(KN_STUDY, "R", "kn_l2d_cpl_landscape.R"))
  source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
  man <- kn_l2d_cpl_run(args[[1L]], block = as.integer(opt("block", KL2DC$block)), share = as.numeric(opt("share", KN_CPL$share)), n_solve = as.integer(opt("n-solve", KN_CPL$n_solve)),
                        upto = opt("stage", "main"), seeds_only = "--seeds-only" %in% args)
  if (is.data.frame(man)) cat(sprintf("kn_l2d_cpl_tables: %s\n", paste(sprintf("%s %d", man$table, man$rows), collapse = ", ")))
}
