# hpc/l2d_a4n_settings_Ver3.sh -- L2D-A4n fix2: what the second fix round of step L2D_A4_3.1a adds to hpc/l2d_a4n_settings_Ver2.sh (sourced here) and hpc/l2d_a4n_settings.sh; both are unchanged and in force.   # L2D-A4n fix2
# L2D-A4n fix2: sourced only; no value of the earlier files is changed. Brief briefs/L2D_A4_3.1a_fix2.md (sha256 096adb6ed88c0f49286190d5c32a00db664881b6656bcb7ff9b210c3046bfa9f).   # L2D-A4n fix2
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/l2d_a4n_settings_Ver2.sh"   # L2D-A4n fix2
# the code list of this round: the gate, the scripts and the data protocol name this one   # L2D-A4n fix2
l2d_a4n_code_list_v3='results_local/l2d_a4_dev/code_set_a4n_data_v3.txt'   # L2D-A4n fix2
# the design tables that the protocol file holds and counts: every one exists in the study. (l2d_a4n_design_tables of the first file also names t0_candidates.tsv, which does not exist; the _Ver3 scripts do not read it.)   # L2D-A4n fix2
l2d_a4n_design_tables_v3=(design/tables/observation_designs.tsv design/tables/t0_active_set_v4.tsv   # L2D-A4n fix2
                          design/tables/populations.tsv design/tables/datasets.tsv design/tables/datasets_bias.tsv design/tables/landscapes.tsv isolation/SEALED.tsv)   # L2D-A4n fix2
# the file that must be ABSENT: it is optional for the design reader, which then takes the built-in candidates of t0 (stage C's tables were made so)   # L2D-A4n fix2
l2d_a4n_absent_file='design/tables/t0_candidates.tsv'   # L2D-A4n fix2
