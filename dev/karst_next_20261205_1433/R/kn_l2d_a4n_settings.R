# R/kn_l2d_a4n_settings.R -- the ONE settings block (R side) of stage 3, part a, of Amendment 4, line L2d: ten new base seeds (step L2D_A4_3.1a).
# A new file (no original). Sourced only. Shell side: hpc/l2d_a4n_settings.sh. Part b sources both and adds its own settings in files of its own.
# PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5): 2.8, stage 3's order, 6.1, 6.2, 6.4.

L2DA4N <- list(
  step = "L2D_A4_3.1a",
  label_re = "^l2d_a4new_[0-9]{8}$", label_word = "l2d_a4new_<yyyymmdd>",
  # 2.8: block 42 = 165000 + 100 * 41 + replicate: slots 169101 to 169110, reserves 169131 to 169140
  block = 42L, block_ids = "CPL42", block_origin = 165000L, block_size = 100L,
  slot_reps = 1:10, reserve_reps = 31:40, block_check_reps = 1:50,   # block_check_reps: the replicates that must be in no design table (the block is "in use" otherwise)
  cap = 2L,                                   # 6.4 change 6
  first_slots = 1:2, stages = c("first", "main"),   # 6.4 change 5
  levels = c("str", "m0p50", "m0p25", "p0p00", "p0p25"),
  twin = FALSE,                               # 6.4 change 3: no hinge twin
  generators = "abm_karst",                   # 6.4 change 3: no ABM-alfak population
  seed_check_generators = c("abm_karst", "abm_alfak"),   # the seed check still compares the keys of both generators: it must not check less than stage C's
  counts = list(first = c(landscapes = 20L, populations = 20L, datasets = 180L), main = c(landscapes = 100L, populations = 100L, datasets = 900L)),
  # the names of the stage's tables stand in R/kn_l2d_a4n_tables.R (KL2DC$files), as stage C's do: a script that names a population or data-set table calls the split guard, and this file reads nothing
  # step 3.1 "an old landscape again": stage C's landscape table and the rows that are rebuilt and compared (the occupant of slot 1 without the event, of slot 2 with it, two levels each)
  stagec_landscapes = "results_hpc/l2d/l2d_cpl_20261220/tables/l2d_cpl_landscapes.tsv",
  stagec_check = data.frame(slot = c(1L, 1L, 2L, 2L), level_id = c("m0p50", "p0p25", "m0p25", "p0p00"), event = c(FALSE, FALSE, TRUE, TRUE), stringsAsFactors = FALSE),
  # 2.8 (iii): the base seeds of stage M1 are read from the constants of its table builder
  m1_builder = "R/kn_l2d_m1_tables_Ver2.R", m1_builder_sha256 = "1ae34d16a55b6c46e3b8544b7782140f241b48593537fbe11050e04cd4d25667",
  # count gate (order, part 2): per level at least min_bases of the new bases with at least min_usable usable data sets
  min_usable = 3L, min_bases = 6L
)

# A path under results_hpc/l2d/ must be under a label of this stage. Paths outside results_hpc/l2d/ (tests, the Mac) pass.
kn_l2d_a4n_assert_out <- function(path) {
  p <- normalizePath(path, mustWork = FALSE)
  if (grepl("(^|/)results_hpc/l2d(/|$)", p)) {
    lab <- sub("^.*results_hpc/l2d/?", "", p); lab <- sub("/.*$", "", lab)
    if (!grepl(L2DA4N$label_re, lab) || grepl("(^|/)\\.\\.(/|$)", path)) stop("refused: ", path, " is not under a label ", L2DA4N$label_word, call. = FALSE)
  }
  invisible(path)
}
