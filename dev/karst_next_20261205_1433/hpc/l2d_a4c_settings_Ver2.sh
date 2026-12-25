# hpc/l2d_a4c_settings_Ver2.sh -- the shell settings block of stage 2 of amendment 4 (line L2d), second version (fix round L2D_A4_2.1a_fix). Sourced only.
# L2D-A4c fix1: the first block, hpc/l2d_a4c_settings.sh, is sourced UNCHANGED and stays in force (part b sources it too). This file only ADDS values; it changes none.
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/l2d_a4c_settings.sh"
# the code list of the run code after the fix round (the gate files name ITS sha256). l2d_a4c_code_list of the first block names the first list and is not used by the _Ver2 scripts.
l2d_a4c_code_list_run='results_local/l2d_a4_dev/code_set_a4c_run_v2.txt'
# S9: the tables the label's tables are made from (stage C's five and stage 3's check table), and their count
l2d_a4c_stagec_tables=(
  "results_hpc/l2d/${l2d_a4c_data_label}/tables/l2d_cpl_manifest.tsv"
  "results_hpc/l2d/${l2d_a4c_data_label}/tables/l2d_cpl_datasets.tsv"
  "results_hpc/l2d/${l2d_a4c_data_label}/tables/l2d_cpl_populations.tsv"
  "results_hpc/l2d/${l2d_a4c_data_label}/tables/tasks_l2d_cpl_fc_manifest.tsv"
  "results_hpc/l2d/${l2d_a4c_data_label}/tables/tasks_l2d_cpl_fc_check.tsv"
  "results_hpc/l2d/${l2d_a4c_s3_label}/tables/tasks_l2d_check.tsv"
)
l2d_a4c_stagec_count=6
