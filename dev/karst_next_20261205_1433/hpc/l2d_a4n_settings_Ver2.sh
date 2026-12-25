# hpc/l2d_a4n_settings_Ver2.sh -- L2D-A4n fix1: what the fix round of step L2D_A4_3.1a adds to hpc/l2d_a4n_settings.sh, which is unchanged and in force (sourced here). No value of the first file is changed.
# L2D-A4n fix1: sourced only. R side: R/kn_l2d_a4n_settings_Ver2.R.
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/l2d_a4n_settings.sh"
# the code list of the fix round: the gate, the scripts and the data protocol name this one (l2d_a4n_code_list of the first file names version 1 and is not read by the _Ver2 scripts)
l2d_a4n_code_list_v2='results_local/l2d_a4_dev/code_set_a4n_data_v2.txt'
# exit code of a single job whose gate is missed (a verdict that is not PASS, or a stop S-A4-1); a crash or a refusal is exit 1
l2d_a4n_exit_gate=20
