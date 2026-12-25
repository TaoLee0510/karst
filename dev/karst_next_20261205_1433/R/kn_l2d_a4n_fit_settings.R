# kn_l2d_a4n_fit_settings.R -- the R settings of part b of step 3.1 (line L2d, Amendment 4; L2D_A4_3.1b): fits, start check, forecasts, checks of the ten new base seeds.
# A new file (no original). Sourced after part a's R/kn_l2d_a4n_settings.R (label, slots, first and main). Definitions only: it reads nothing and runs nothing.
# Specification: PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 2.6, 2.9, 2.10, 3.13, stage 3.

KL2A4N <- list(
  version = "L2d a4 new seeds, fits and forecasts Ver1 (PLAN_L2d_AMENDMENT_4_r4 e94b7026)",
  job_prefix = "kn2_l2d_a4n",
  rate_id = "lit2", generators = "abm_karst", groups = c("cpl", "cpl-chr"),
  condition_re = "^CPL-J3P4g-(str|m0p50|m0p25|p0p00|p0p25)(-chr-x2)?$",
  forms = c("U0", "U1", "U2", "U3", "U4a", "U4b"),
  n_datasets = 900L, n_base_seeds = 10L, n_first = 180L, n_main = 720L, n_first_free = 90L,
  plugin_u1 = c(plugins = "R/kn_l2d_a4o_plugins_Ver2.R", purpose = "L2d-a4o-first"),
  plugin_forms = c(plugins = "R/kn_l2d_s6_plugins_Ver2.R", purpose = "L2d-cpl-fit"),
  plugin_modes = c(plugins = "R/kn_l2d_s6_plugins_Ver2.R", purpose = "L2d-cpl-modes"),
  plugin_alfak = "R/kn_e2_plugins.R",
  fit_alfak_purpose = "L2d-a4n-alfak", fc_purpose = "L2d-a4n-fc",
  # fit tables: kind_member. first = slots 1 and 2; main = slots 3 to 10; mainu4 = U4a and U4b of the main data sets (behind the U4 gate); modes = the extra starts (count: 720 less the refused starts)
  fit_counts = c(first_forms = 1800L, first_u1 = 360L, first_alfak_dev = 360L, first_alfak_main = 360L, modes_forms = NA_integer_,
                 main_forms = 4320L, main_u1 = 1440L, main_alfak_dev = 1440L, main_alfak_main = 1440L, mainu4_forms = 2880L),
  fit_variants = list(first_forms = paste0("L2d-", c("U0", "U2", "U3", "U4a", "U4b")), first_u1 = "L2d-U1", main_forms = paste0("L2d-", c("U0", "U2", "U3")),
                      main_u1 = "L2d-U1", mainu4_forms = paste0("L2d-", c("U4a", "U4b"))),
  n_mode_starts = 720L, form_fits = 10800L, alfak_fits = 3600L,
  # forecast tables
  fc_counts = c(T = 900L, N = 1800L, forms = 7200L, formsu4 = 3600L, alfak_dev = 1800L, alfak_main = 1800L),
  fc_variants = list(forms = paste0("F-L2d-", c("U0", "U1", "U2", "U3")), formsu4 = paste0("F-L2d-", c("U4a", "U4b"))),
  # per member and arm: what each check expects
  n_per_member_arm = 900L,
  fit_manifest = "tasks_l2d_a4n_manifest.tsv", fc_manifest = "tasks_l2d_a4n_fc_manifest.tsv",
  units_source = "tasks_l2d_a4n_units_source.tsv",
  refused_table = "l2d_a4n_modes_refused.tsv",
  # gates (written by the main session only)
  gate_fits = "log/gate_l2d_a4_new_fits.txt", gate_u4 = "log/gate_l2d_a4_new_u4.txt"
)
