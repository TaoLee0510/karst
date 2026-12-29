# hpc/l2d_gap_settings_Ver2.sh -- Ver2 of hpc/l2d_gap_settings.sh (which stays). Differs: the code list is v3, and its sha256 is pinned in a .sha256 file that every wrapper checks beside the list (audit S5).
# The settings of plan L2d-GAP, sourced by the other l2d_gap Ver2 scripts. No work is done here.
l2d_gap_label=l2d_gap_20261224
l2d_gap_label_re='^l2d_gap_[0-9]{8}$'
l2d_gap_logd=log/L2d_gap
l2d_gap_code_list=results_local/l2d_gap/code_set_gap_v3.txt
l2d_gap_code_list_sha=results_local/l2d_gap/code_set_gap_v3.sha256
l2d_gap_lib_name=lib_alfak_dev_f93b2d2
l2d_gap_prefix=kn2_l2d_gap
l2d_gap_qos=xxlarge
l2d_gap_time_default=12:00:00
l2d_gap_sha1() { sha256sum "$1" | awk '{ print $1 }'; }
# the list is the pinned one and every file of it has the listed sha256 (run from the study folder)
l2d_gap_code_check() {
  [[ -s "${l2d_gap_code_list}" && -s "${l2d_gap_code_list_sha}" ]] || return 1
  [[ "$(awk '{ print $1 }' "${l2d_gap_code_list_sha}")" == "$(l2d_gap_sha1 "${l2d_gap_code_list}")" ]] || return 1
  sha256sum --status -c "${l2d_gap_code_list}"
}
l2d_gap_print_list() { echo "code list ${l2d_gap_code_list} sha256 $(awk '{ print $1 }' "${l2d_gap_code_list_sha}")"; }
# the task numbers of a list such as 1-5,9
l2d_gap_expand() { printf '%s\n' "$1" | tr ',' '\n' | awk -F'-' 'NF == 1 { print $1 } NF == 2 { for (i = $1; i <= $2; i++) print i }'; }
