# kn_l2d_a4c_units_settings.R -- the ONE settings block (R side) of part b of step 2.1: units table, unit step, rows files (line L2d, amendment 4; L2D_A4_2.1b).
# A new file (no original). Specification: PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 2.10, 3.13, 3.15, 3.18.
# Step 3.1 (ten new base seeds) copies the files and changes this block: seeds "new", seeds_allowed, the source table, levels, events, the twin and the counts. Definitions only.
# L2D-A4c fix1: Ver2 (audit S4). The label pattern of the units, rows and states jobs stands HERE and nowhere else on the R side (shell side: hpc/l2d_a4c_units_gate_Ver2.sh). Step 3.1 changes the two places.   # L2D-A4c fix1

KL2A4CU <- list(
  version = "L2d a4 cpl units Ver2 (PLAN_L2d_AMENDMENT_4_r4 e94b7026)",   # L2D-A4c fix1
  label_re = "^l2d_a4cpl_[0-9]{8}$",                      # units, rows and states jobs of the coupling study   # L2D-A4c fix1
  label_word = "l2d_a4cpl_<date>",                        # L2D-A4c fix1: the same label, for messages
  own_label_re = "^l2d_a4own_[0-9]{8}$",                  # L2D-A4c fix1: stage 1's label, which only the states job takes besides
  own_label_word = "l2d_a4own_<date>",                    # L2D-A4c fix1
  data_label = "l2d_cpl_20261220",                       # stage C: data sets, T records, target records, stored fits, forecasts and unit records (read only)
  # "old": the stored bases; members from stage C and from the new label (brief's table), stored scores from stage C's unit records.
  # "new": every member, the data sets, T and the targets from the one new label; no stored score. Refused by this stage's settings.
  seeds = "old", seeds_allowed = "old",
  source_table = "tasks_l2d_cpl_fc_units.tsv",            # the data sets: stage C's units table ("new": a table of the new label)
  source_manifest = "tasks_l2d_cpl_fc_manifest.tsv",
  stored_dir = "fc_units_u1", stored_suffix = "__l2d_cpl_fc_units.rds",
  purpose = "L2d-a4c-units", suffix = "__l2d_a4c_units",
  units_table = "tasks_l2d_a4c_units.tsv", units_manifest = "tasks_l2d_a4c_units_manifest.tsv",
  default_fit_variant = "L2d-U0",                         # the default of the coupling study is F-L2d-U0 (there is no K0)
  stored_forms = c("U0", "U2", "U3", "U4a", "U4b"),       # fitted and forecast (oracle arm) by stage C
  rate_id = "lit2", arms = c("default", "oracle"),
  generators = c("abm_karst", "abm_alfak"),
  condition_re = "^CPL-J3P4g-(str|m0p50|m0p25|p0p00|p0p25|hng)(-chr-x2)?$",
  levels = c("str", "m0p50", "m0p25", "p0p00", "p0p25"), twin = "hng", events = c("no", "yes"),
  # the frame of this stage: 11 cells (5 levels x 2 event conditions, and the twin without an event) of 180 data sets and 15 bases each
  n_datasets = 1980L, n_twin = 180L, n_bases = 15L, n_rows = 3960L, n_per_cell = 180L, n_bases_per_cell = 15L,
  # the rows job: the fit and forecast tables of stage C whose classification files may be given
  stagec_fit_stems = c("tasks_l2d_cpl_first", "tasks_l2d_cpl_modes", "tasks_l2d_cpl_main"),
  stagec_fc_stems = paste0("tasks_l2d_cpl_fc_", c("ref_first", "ref_main", "fc_first", "fc_first_u4", "fc_main", "fc_main_u4"))
)
