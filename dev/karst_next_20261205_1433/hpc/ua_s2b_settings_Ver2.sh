# ua_s2b_settings_Ver2.sh -- made from hpc/ua_s2b_settings.sh (sha256 05d8bd453fc795f910040ba6d4c4cf1b43861f9c7073251bfc95ec1ac91e844f) by UA_2B.1f (briefs/UA_2B.1f_fix.md). Changed: the _Ver2 scripts, settings and code list.
# hpc/ua_s2b_settings_Ver2.sh -- from hpc/ua_2a2_settings_Ver2.sh. The settings of line UA, stage 2B (design/D_UA_STAGE2B_r3.md), sourced by the other ua_s2b scripts. No work is done here.
# The code list holds this file, so its hash cannot be written here; the opening gate log/gate_ua_s2b_open.txt holds it.
ua_s2b_label_re='^ua_s2b_[0-9]{8}$'
ua_s2b_test_label=ua_s2b_20260101
ua_s2b_logd=log/UA_s2b
ua_s2b_gate=log/gate_ua_s2b_open.txt
ua_s2b_spec=design/D_UA_STAGE2B_r3.md
ua_s2b_code_list=results_local/ua/code/code_set_ua_s2b_Ver2.txt
ua_s2b_code_list_sha=results_local/ua/code/code_set_ua_s2b_Ver2.sha256
ua_s2b_lib_name=lib_alfak_dev_f93b2d2
ua_s2b_prefix=kn2_ua_2b
ua_s2b_qos=xxlarge
ua_s2b_time_default=12:00:00
ua_s2b_tiers=(8G 32G 128G 256G 512G 1000G)
ua_s2b_sha1() { sha256sum "$1" | awk '{ print $1 }'; }
ua_s2b_code_check() {
  [[ -s "${ua_s2b_code_list}" && -s "${ua_s2b_code_list_sha}" ]] || return 1
  [[ "$(awk '{ print $1 }' "${ua_s2b_code_list_sha}")" == "$(ua_s2b_sha1 "${ua_s2b_code_list}")" ]] || return 1
  sha256sum --status -c "${ua_s2b_code_list}"
}
ua_s2b_print_list() { echo "code list ${ua_s2b_code_list} sha256 $(awk '{ print $1 }' "${ua_s2b_code_list_sha}")"; }
# the test label needs no gate; any other label needs PASS, the spec, the code list and this label and no other (the R programs ask the same again). $1 = label
ua_s2b_gate_ok() {
  [[ "$1" == "${ua_s2b_test_label}" ]] && return 0
  [[ -s "${ua_s2b_gate}" ]] && [[ "$(sed -n 1p "${ua_s2b_gate}")" == PASS* ]] || return 1
  grep -qF "$(ua_s2b_sha1 "${ua_s2b_spec}")" "${ua_s2b_gate}" && grep -qF "$(ua_s2b_sha1 "${ua_s2b_code_list}")" "${ua_s2b_gate}" || return 1
  [[ "$(grep -oE 'ua_s2b_[0-9]{8}' "${ua_s2b_gate}" | sort -u)" == "$1" ]]
}
ua_s2b_expand() { printf '%s\n' "$1" | tr ',' '\n' | awk -F'-' 'NF == 1 { print $1 } NF == 2 { for (i = $1; i <= $2; i++) print i }'; }
# the kind (bundle|fc|units) of a task table, from its name; returns 1 for any other name
ua_s2b_table_kind() {
  if   [[ "$1" =~ ^tasks_ua_s2b_bundle_(true|default)_lib[0-9]+\.tsv$ ]]; then echo bundle
  elif [[ "$1" =~ ^tasks_ua_s2b_fc_(true|default)_(K0m|F1b-m)\.tsv$ ]]; then echo fc
  elif [[ "$1" =~ ^tasks_ua_s2a2_units(_default)?\.tsv$ ]]; then echo units
  else return 1
  fi
}
ua_s2b_manifest() { echo "$1/ua_s2a2_manifest_main.tsv"; }
# the karst library of a bundle table (role lib) or of the forecasts (role det_lib). $1 = manifest, $2 = bundle table name or "".
ua_s2b_karst_lib() {
  if [[ -n "${2:-}" ]]; then awk -F'\t' -v b="$2" '$1 == "lib" && $2 == b { print $3 }' "$1"; else awk -F'\t' '$1 == "det_lib" { print $2 }' "$1"; fi
}
ua_s2b_lib_ok() {
  [[ "$1" =~ ^/[A-Za-z0-9_./-]+$ ]] || return 1
  [[ "$1" != "${KN_DIR}/"* ]] || [[ -f "$1/karst/DESCRIPTION" ]]
}
ua_s2b_checks() {
  local files=() r_files=() _ f
  while read -r _ f; do
    case "${f}" in R/kn_ua_s2b*|R/tests/*ua_s2b*|hpc/ua_s2b_*)
      [[ "${f}" != *.tsv ]] || continue
      files+=("${f}"); [[ "${f}" != *.R ]] || r_files+=("${f}") ;;
    esac
  done < "${ua_s2b_code_list}"
  echo "## static check (${#files[@]} files)"; bash scripts/kn_static_check.sh "${files[@]}" || return 1
  echo "## split-guard check (${#r_files[@]} R files)"; kn_rscript R/kn_split_guard_check.R "${r_files[@]}" || return 1
}
