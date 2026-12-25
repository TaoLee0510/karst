# kn_l2d_a4n_units_settings.R -- the settings block (R side) of the units table, the unit step and the state count of the ten new base seeds (line L2d, Amendment 4, step 3.1, part b).
# A new file. It takes the place of R/kn_l2d_a4c_units_settings_Ver2.R (stage 2's: "Step 3.1 copies the files and changes this block"), with the same field names: seeds "new", every record under the one new label.
# PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 2.10, 3.13. Definitions only.
if (!exists("L2DA4N", inherits = FALSE)) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4n_settings.R"))

KL2A4CU <- list(
  version = "L2d a4 new seeds units (PLAN_L2d_AMENDMENT_4_r4 e94b7026)",
  label_re = L2DA4N$label_re, label_word = L2DA4N$label_word,           # the unit step takes the new label only
  own_label_re = L2DA4N$label_re, own_label_word = L2DA4N$label_word,   # the state count too
  data_label = "none",                                                  # no other stage's folder is read
  seeds = "new", seeds_allowed = "new",
  source_table = "tasks_l2d_a4n_units_source.tsv",                      # written by R/kn_l2d_a4n_fit_tables.R with its manifest
  source_manifest = "tasks_l2d_a4n_fc_manifest.tsv",
  stored_dir = "none", stored_suffix = "__none.rds",                    # no stored score (seeds new)
  purpose = "L2d-a4n-units", suffix = "__l2d_a4n_units",
  units_table = "tasks_l2d_a4n_units.tsv", units_manifest = "tasks_l2d_a4n_units_manifest.tsv",
  default_fit_variant = "L2d-U0",
  stored_forms = c("U0", "U2", "U3", "U4a", "U4b"),                      # not used with seeds "new" (no record lies elsewhere)
  rate_id = "lit2", arms = c("default", "oracle"),
  generators = "abm_karst",
  condition_re = "^CPL-J3P4g-(str|m0p50|m0p25|p0p00|p0p25)(-chr-x2)?$",
  levels = c("str", "m0p50", "m0p25", "p0p00", "p0p25"), twin = "none", events = c("no", "yes"),
  # 10 cells (5 levels x 2 event conditions) of 90 data sets and 10 bases each; no twin
  n_datasets = 900L, n_twin = 0L, n_bases = 10L, n_rows = 1800L, n_per_cell = 90L, n_bases_per_cell = 10L
)
