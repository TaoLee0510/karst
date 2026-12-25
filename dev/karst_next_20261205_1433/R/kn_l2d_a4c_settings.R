# kn_l2d_a4c_settings.R -- the ONE settings block (R side) of stage 2 of amendment 4, line L2d (step L2D_A4_2.1a).
# A new file (no original). Specification: PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 3.19, 6.1 to 6.3, stage 2 step table.
# Everything that belongs to this stage stands here and in hpc/l2d_a4c_settings.sh, nowhere else: label pattern, job prefix, gate names, members per arm, counts, where data and fits lie, the first batch.
# Step 3.1 (ten new base seeds) copies the files and changes these two blocks. Definitions only: this file reads nothing and runs nothing.

KL2A4C <- list(
  version = "L2d a4 cpl stage 2 Ver1 (PLAN_L2d_AMENDMENT_4_r4 e94b7026)",
  label_re = "^l2d_a4cpl_[0-9]{8}$",
  job_prefix = "kn2_l2d_a4c",
  # where data and stored fits lie (read only)
  data_label = "l2d_cpl_20261220",                 # stage C: data sets, populations, node files, T records, fits and oracle forecasts of the stored forms
  s3_label = "l2d_s3_20261218",                    # stage 3: the check table and its L2d-U1 fits
  s3_check_table = "tasks_l2d_check.tsv",
  stagec_check_table = "tasks_l2d_cpl_fc_check.tsv",
  stagec_fc_manifest = "tasks_l2d_cpl_fc_manifest.tsv",
  stagec_manifest = "l2d_cpl_manifest.tsv",
  # (the names of stage C's two design tables stand in R/kn_l2d_a4c_tasks.R, the only reader, which starts the split guard)
  rate_id = "lit2", beta_default = 5e-5,
  generators = c("abm_karst", "abm_alfak"),
  condition_re = "^CPL-J3P4g-(str|m0p50|m0p25|p0p00|p0p25|hng)(-chr-x2)?$",
  groups = c("cpl", "cpl-chr", "cpl-hng"),
  # members
  forms = c("U0", "U1", "U2", "U3", "U4a", "U4b"),
  stored_forms = c("U0", "U2", "U3", "U4a", "U4b"),  # fits of these exist in the data label (both arms) and are read there; their oracle forecasts too
  new_fit_forms = "U1",                              # fitted under the new label
  alfak_methods = c("alfak-dev", "alfak-main"),
  # the forms a fit table may hold in THIS stage; the plug-in and purpose of each kind of variant (both plug-ins are audited files, used unchanged)
  fit_variants_allowed = "L2d-U1",
  plugin_u1 = c(plugins = "R/kn_l2d_a4o_plugins_Ver2.R", purpose = "L2d-a4o-first"),     # ungated purpose of stage 1's plug-in; the gates of this stage are the shell scripts'
  plugin_forms = c(plugins = "R/kn_l2d_s6_plugins_Ver2.R", purpose = "L2d-cpl-fit"),     # step 3.1: stage C's plug-in for U0, U2, U3, U4a, U4b
  plugin_modes = c(plugins = "R/kn_l2d_s6_plugins_Ver2.R", purpose = "L2d-cpl-modes"),   # step 3.1: the start check of U4a, U4b
  plugin_alfak = "R/kn_e2_plugins.R",
  make_T = FALSE,                                   # the true-landscape forecast is not made in this stage (T is not run again)
  fc_purpose = "L2d-a4c-fc",
  fit_alfak_purpose = "L2d-a4c-alfak",
  # the first batch (3.19): the timing data sets
  timing_prefix = "L2A|timing|", timing_n_bases = 2L, timing_generator = "abm_karst", timing_intervals = c(11, 70), timing_depth = 220,
  first_stage = "timing",                           # the value of column `stage` of stage C's data table that marks slot 1
  # the probe (FC 6): data sets per event-free level, with the event, of the twin; the key is FC 6's
  probe_prefix = "karst_next|l2d|cpl_fc|probe|", probe_per_level = 2L, probe_event = 1L, probe_twin = 1L,
  levels = c("str", "m0p50", "m0p25", "p0p00", "p0p25"), twin = "hng",
  # counts of this stage
  n_datasets = 1980L, n_base_seeds = 15L, n_timing = 40L, n_check_sets = 8L, n_check_u1 = 30L,
  fit_counts = list(
    check = c(alfak_dev = 16L, alfak_main = 16L, u1 = 30L),
    timing = c(u1 = 80L, alfak_dev = 80L, alfak_main = 80L),
    main = c(u1 = 3880L, alfak_dev = 3880L, alfak_main = 3880L)),
  fc_counts = list(
    check = c(alfak_dev = 16L, alfak_main = 16L, neutral = 16L),
    timing = c(u1 = 80L, alfak_dev = 80L, alfak_main = 80L, neutral = 80L),
    main = c(forms = 13780L, alfak_dev = 3880L, alfak_main = 3880L, neutral = 3880L),
    probe = c(probe = 82L)),
  totals = c(u1_fits = 3960L, alfak_fits = 7920L, form_fc = 13860L, alfak_fc = 7920L, neutral_fc = 3960L),
  # section 7 of the amendment, expected CPU-hours of stage 2, per kind of array (printed beside the timing estimate)
  section7 = c(u1_fits = 97, alfak_fits = 52, form_fc = 503, alfak_fc = 982, neutral_fc = 1204), section7_stage = 2890,
  fail_share = 0.05,
  # gates (written by the main session only); stage C's U4 gate in its own form
  gate_code = "log/gate_l2d_a4_cpl_code.txt", gate_checks = "log/gate_l2d_a4_cpl_checks.txt", gate_main = "log/gate_l2d_a4_cpl_main.txt",
  gate_u4 = "log/gate_l2d_cpl_u4modes.txt"
)
