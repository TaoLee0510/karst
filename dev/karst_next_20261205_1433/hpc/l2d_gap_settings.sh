# hpc/l2d_gap_settings.sh -- the settings of plan L2d-GAP, sourced by the other l2d_gap scripts. A new file. No work is done here.
l2d_gap_label=l2d_gap_20261224
l2d_gap_label_re='^l2d_gap_[0-9]{8}$'
l2d_gap_logd=log/L2d_gap
l2d_gap_code_list=results_local/l2d_gap/code_set_gap_v1.txt
l2d_gap_lib_name=lib_alfak_dev_f93b2d2
l2d_gap_prefix=kn2_l2d_gap
l2d_gap_qos=xxlarge
l2d_gap_time_default=12:00:00
l2d_gap_sha1() { sha256sum "$1" | awk '{ print $1 }'; }
# every file of the code list has the listed sha256 (run from the study folder)
l2d_gap_code_check() { [[ -s "${l2d_gap_code_list}" ]] && sha256sum --status -c "${l2d_gap_code_list}"; }
# the task numbers of a list such as 1-5,9
l2d_gap_expand() { printf '%s\n' "$1" | tr ',' '\n' | awk -F'-' 'NF == 1 { print $1 } NF == 2 { for (i = $1; i <= $2; i++) print i }'; }
