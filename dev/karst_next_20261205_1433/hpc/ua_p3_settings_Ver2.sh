# hpc/ua_p3_settings_Ver2.sh -- Ver2 (fix round UA_P3F): the settings of line UA, pre-diagnostic P3 (design/D_UA_P3_r2.md), sourced by the other ua_p3 scripts. No work is done here.
ua_p3_label_re='^ua_p3_[0-9]{8}$'
ua_p3_logd=log/UA_p3
ua_p3_code_list=results_local/ua/code/code_set_ua_p3_Ver2.txt
ua_p3_code_list_sha=results_local/ua/code/code_set_ua_p3_Ver2.sha256
ua_p3_a_list=results_local/ua/code/code_set_ua_s2a_AB_Ver2.txt
ua_p3_a_list_sha=33717793d6b85366e7f956872f4ce1e1bea2d2110ecb6907f384fafbdc3ec273
ua_p3_s1_list=results_local/ua/code/code_set_ua_s1_AB_Ver2.txt
ua_p3_s1_list_sha=38345599d816727a3012337a4e16eaa997d06ab6084c3741bcf99311917014b5
ua_p3_lib_name=lib_alfak_dev_f93b2d2
ua_p3_count_lib=lib_d2_base                      # the karst library of the stored default fits of the own landscapes (domain of the count step)
ua_p3_prefix=kn2_ua_p3
ua_p3_qos=xxlarge
ua_p3_time_default=12:00:00
ua_p3_tiers=(8G 32G 128G 256G 512G 1000G)
ua_p3_sha1() { sha256sum "$1" | awk '{ print $1 }'; }
# the code list is the one its sidecar names, the two earlier lists are the pinned ones, and every file of the P3 list has the listed sha256 (run from the study folder)
ua_p3_code_check() {
  [[ -s "${ua_p3_code_list}" && -s "${ua_p3_code_list_sha}" && -s "${ua_p3_a_list}" && -s "${ua_p3_s1_list}" ]] || return 1
  [[ "$(awk '{ print $1 }' "${ua_p3_code_list_sha}")" == "$(ua_p3_sha1 "${ua_p3_code_list}")" ]] || return 1
  [[ "$(ua_p3_sha1 "${ua_p3_a_list}")" == "${ua_p3_a_list_sha}" && "$(ua_p3_sha1 "${ua_p3_s1_list}")" == "${ua_p3_s1_list_sha}" ]] || return 1
  sha256sum --status -c "${ua_p3_code_list}"
}
ua_p3_print_list() { echo "code list ${ua_p3_code_list} sha256 $(awk '{ print $1 }' "${ua_p3_code_list_sha}")"; }
# the task numbers of a list such as 1-5,9
ua_p3_expand() { printf '%s\n' "$1" | tr ',' '\n' | awk -F'-' 'NF == 1 { print $1 } NF == 2 { for (i = $1; i <= $2; i++) print i }'; }
# the karst library of a values table, as the manifest of the tables names it. $1 = manifest, $2 = table name.
ua_p3_karst_lib() { awk -F'\t' -v b="$2" '$1 == "lib" && $2 == b { print $3 }' "$1"; }
ua_p3_lib_ok() {
  [[ "$1" =~ ^/[A-Za-z0-9_./-]+$ ]] || return 1
  [[ "$1" != "${KN_DIR}/"* ]] || [[ -f "$1/karst/DESCRIPTION" ]]
}
# static check and split-guard check of the P3 files (run from the study folder; needs hpc/env.sh and the image)
ua_p3_checks() {
  local files=() r_files=() _ f
  while read -r _ f; do
    case "${f}" in R/kn_ua_p3*|R/tests/*ua_p3*|hpc/ua_p3_*) files+=("${f}"); [[ "${f}" != *.R ]] || r_files+=("${f}") ;; esac
  done < "${ua_p3_code_list}"
  echo "## static check (${#files[@]} files)"; bash scripts/kn_static_check.sh "${files[@]}" || return 1
  echo "## split-guard check (${#r_files[@]} R files)"; kn_rscript R/kn_split_guard_check.R "${r_files[@]}" || return 1
}
