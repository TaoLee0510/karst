# Ver4 of hpc/ua_m2_settings_Ver3.sh (sha256 f98d13b18c75c107ed3015100705fe512786ddea1f61c2972ac384a9e1e45a7a): repair after the technical stop of check C3 (spec r4, part 6), by the main session of line UA.
# hpc/ua_m2_settings_Ver4.sh -- made from hpc/ua_s2b_settings_Ver2.sh by UA_M2.3D. The settings of line UA, module M2 (design/D_UA_M2_RUN_r4.md), sourced by the other ua_m2 scripts. No work is done here.
# The code list holds this file, so its hash cannot be written here; the opening gate log/gate_ua_m2_open_Ver2.txt holds it.
ua_m2_label_re='^ua_s3m2_[0-9]{8}$'
ua_m2_test_label=ua_s3m2_20260102
ua_m2_logd=log/UA_m2
ua_m2_gate=log/gate_ua_m2_open_Ver2.txt
ua_m2_spec_gate=log/gate_ua_m2_spec.txt
ua_m2_spec=design/D_UA_M2_RUN_r4.md
ua_m2_code_list=results_local/ua/code/code_set_ua_m2_Ver4.txt
ua_m2_code_list_sha=results_local/ua/code/code_set_ua_m2_Ver4.sha256
ua_m2_lib_name=lib_alfak_dev_f93b2d2
ua_m2_prefix=kn2_ua_m2
ua_m2_qos=xxlarge
ua_m2_time_default=12:00:00
ua_m2_tiers=(8G 32G 128G 256G 512G 1000G)
ua_m2_sha1() { sha256sum "$1" | awk '{ print $1 }'; }
ua_m2_code_check() {
  [[ -s "${ua_m2_code_list}" && -s "${ua_m2_code_list_sha}" ]] || return 1
  [[ "$(awk '{ print $1 }' "${ua_m2_code_list_sha}")" == "$(ua_m2_sha1 "${ua_m2_code_list}")" ]] || return 1
  sha256sum --status -c "${ua_m2_code_list}"
}
ua_m2_print_list() { echo "code list ${ua_m2_code_list} sha256 $(awk '{ print $1 }' "${ua_m2_code_list_sha}")"; }
# the test label needs no gate; any other label needs the spec gate (PASS, the spec) and the opening gate: PASS, the spec, the code list, this label and no other (the R programs ask the same). $1 = label
ua_m2_gate_ok() {
  [[ "$1" == "${ua_m2_test_label}" ]] && return 0
  [[ -s "${ua_m2_spec_gate}" ]] && grep -qw PASS "${ua_m2_spec_gate}" && grep -qF "$(ua_m2_sha1 "${ua_m2_spec}")" "${ua_m2_spec_gate}" || return 1
  [[ -s "${ua_m2_gate}" ]] && [[ "$(sed -n 1p "${ua_m2_gate}")" == PASS* ]] || return 1
  grep -qF "$(ua_m2_sha1 "${ua_m2_spec}")" "${ua_m2_gate}" && grep -qF "$(ua_m2_sha1 "${ua_m2_code_list}")" "${ua_m2_gate}" || return 1
  [[ "$(grep -oE 'ua_s3m2_[0-9]{8}' "${ua_m2_gate}" | sort -u)" == "$1" ]]
}
ua_m2_expand() { printf '%s\n' "$1" | tr ',' '\n' | awk -F'-' 'NF == 1 { print $1 } NF == 2 { for (i = $1; i <= $2; i++) print i }'; }
# the kind (bundle|fc|units|map) of a task table, from its name; returns 1 for any other name
ua_m2_table_kind() {
  if   [[ "$1" =~ ^tasks_ua_m2_bundle_(true|default)_(G3|U0)_lib[0-9]+\.tsv$ ]]; then echo bundle
  elif [[ "$1" =~ ^tasks_ua_m2_fc_(true|default)_G3\.tsv$ ]]; then echo fc
  elif [[ "$1" =~ ^tasks_ua_s2a2_units(_default)?\.tsv$ ]]; then echo units
  elif [[ "$1" =~ ^tasks_ua_m2_map_(own|cpl)\.tsv$ ]]; then echo map
  else return 1
  fi
}
ua_m2_manifest() { echo "$1/ua_s2a2_manifest_main.tsv"; }
# the karst library of a bundle or map table (role lib) or of the forecasts (role det_lib). $1 = manifest, $2 = bundle or map table name, or "".
ua_m2_karst_lib() {
  if [[ -n "${2:-}" ]]; then awk -F'\t' -v b="$2" '$1 == "lib" && $2 == b { print $3 }' "$1"; else awk -F'\t' '$1 == "det_lib" { print $2 }' "$1"; fi
}
ua_m2_lib_ok() {
  [[ "$1" =~ ^/[A-Za-z0-9_./-]+$ ]] || return 1
  [[ "$1" != "${KN_DIR}/"* ]] || [[ -f "$1/karst/DESCRIPTION" ]]
}
ua_m2_checks() {
  local files=() r_files=() _ f
  while read -r _ f; do
    case "${f}" in R/kn_ua_m2_*|R/tests/*ua_m2*|hpc/ua_m2_*)
      files+=("${f}"); [[ "${f}" != *.R ]] || r_files+=("${f}") ;;
    esac
  done < "${ua_m2_code_list}"
  echo "## static check (${#files[@]} files)"; bash scripts/kn_static_check.sh "${files[@]}" || return 1
  echo "## split-guard check (${#r_files[@]} R files)"; kn_rscript R/kn_split_guard_check.R "${r_files[@]}" || return 1
}
