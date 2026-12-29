# hpc/ua_s1_settings.sh -- the settings of line UA, step 1.2s part A, sourced by the other ua_s1 scripts (as hpc/l2d_gap_settings_Ver2.sh). No work is done here.
ua_s1_label_re='^ua_s1_[0-9]{8}$'
ua_s1_logd=log/UA_s1
ua_s1_code_list=results_local/ua/code/code_set_ua_s1_A.txt
ua_s1_code_list_sha=results_local/ua/code/code_set_ua_s1_A.sha256
ua_s1_lib_name=lib_alfak_dev_f93b2d2
ua_s1_prefix=kn2_ua_s1
ua_s1_qos=xxlarge
ua_s1_time_default=12:00:00
ua_s1_tiers=(8G 32G 128G 256G 512G 1000G)
ua_s1_sha1() { sha256sum "$1" | awk '{ print $1 }'; }
# the code list is the pinned one and every file of it (UA's own and every sourced file) has the listed sha256 (run from the study folder)
ua_s1_code_check() {
  [[ -s "${ua_s1_code_list}" && -s "${ua_s1_code_list_sha}" ]] || return 1
  [[ "$(awk '{ print $1 }' "${ua_s1_code_list_sha}")" == "$(ua_s1_sha1 "${ua_s1_code_list}")" ]] || return 1
  sha256sum --status -c "${ua_s1_code_list}"
}
ua_s1_print_list() { echo "code list ${ua_s1_code_list} sha256 $(awk '{ print $1 }' "${ua_s1_code_list_sha}")"; }
# the task numbers of a list such as 1-5,9
ua_s1_expand() { printf '%s\n' "$1" | tr ',' '\n' | awk -F'-' 'NF == 1 { print $1 } NF == 2 { for (i = $1; i <= $2; i++) print i }'; }
# static check and split-guard check of the UA files of the code list (run from the study folder; needs hpc/env.sh and the image)
ua_s1_checks() {
  local files=() r_files=() _ f
  while read -r _ f; do
    case "${f}" in R/kn_ua_*|R/tests/*ua_s1*|hpc/ua_s1_*) files+=("${f}"); [[ "${f}" != *.R ]] || r_files+=("${f}") ;; esac
  done < "${ua_s1_code_list}"
  echo "## static check (${#files[@]} files)"; bash scripts/kn_static_check.sh "${files[@]}" || return 1
  echo "## split-guard check (${#r_files[@]} R files)"; kn_rscript R/kn_split_guard_check.R "${r_files[@]}" || return 1
}
