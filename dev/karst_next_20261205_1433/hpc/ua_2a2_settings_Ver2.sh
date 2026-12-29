# hpc/ua_2a2_settings_Ver2.sh -- from hpc/ua_2a2_settings.sh (sha256 e0c3ebebc4c6c48fbbf9adb2a7314e71f402ab0292b05b996b9b881ea8f88c6e), by step 2A.9f. Changed: the code list is code_set_ua_2a2_AB_Ver2.
# The settings of line UA, stage 2A-2 (step 2A.9 part B), sourced by the other ua_2a2 scripts (from hpc/ua_s2a_settings_Ver2.sh). No work is done here.
# One code list for parts A and B, with its .sha256 beside it (the list holds this file, so its hash cannot be written here; the code gate log/gate_ua_s2a2_code.txt holds it).
ua_2a2_label_re='^ua_s2a2_[0-9]{8}$'
ua_2a2_logd=log/UA_s2a2
ua_2a2_read_label=ua_s2a_20261225
ua_2a2_code_list=results_local/ua/code/code_set_ua_2a2_AB_Ver2.txt
ua_2a2_code_list_sha=results_local/ua/code/code_set_ua_2a2_AB_Ver2.sha256
ua_2a2_runs20_gate=log/gate_ua_s2a2_runs20.txt
ua_2a2_lib_name=lib_alfak_dev_f93b2d2
ua_2a2_prefix=kn2_ua_2a2
ua_2a2_qos=xxlarge
ua_2a2_time_default=12:00:00
ua_2a2_tiers=(8G 32G 128G 256G 512G 1000G)
ua_2a2_sha1() { sha256sum "$1" | awk '{ print $1 }'; }
# the code list is the one its sidecar names and every file of it has the listed sha256 (run from the study folder)
ua_2a2_code_check() {
  [[ -s "${ua_2a2_code_list}" && -s "${ua_2a2_code_list_sha}" ]] || return 1
  [[ "$(awk '{ print $1 }' "${ua_2a2_code_list_sha}")" == "$(ua_2a2_sha1 "${ua_2a2_code_list}")" ]] || return 1
  sha256sum --status -c "${ua_2a2_code_list}"
}
ua_2a2_print_list() { echo "code list ${ua_2a2_code_list} sha256 $(awk '{ print $1 }' "${ua_2a2_code_list_sha}")"; }
# the 20-run part and the 50 runs are released only by a gate file whose first line starts with PASS
ua_2a2_runs20_ok() { [[ -s "${ua_2a2_runs20_gate}" ]] && [[ "$(sed -n 1p "${ua_2a2_runs20_gate}")" == PASS* ]]; }
# the task numbers of a list such as 1-5,9
ua_2a2_expand() { printf '%s\n' "$1" | tr ',' '\n' | awk -F'-' 'NF == 1 { print $1 } NF == 2 { for (i = $1; i <= $2; i++) print i }'; }
# the kind (bundle|fc|units), the mode of the manifest (main|default|draws50|runs20) and the engine ('-' where none) of a task table, from its name; returns 1 for any other name
ua_2a2_table_info() {
  local t="$1" arm='[A-Za-z0-9.-]+' eng='(abm5|abm20|abm50|det)'
  if   [[ "$t" =~ ^tasks_ua_s2a2_(timing_)?bundle_(default|balance_free|initial_free)_lib[0-9]+\.tsv$ ]]; then echo "bundle main -"
  elif [[ "$t" =~ ^tasks_ua_s2a2_(timing_)?fc_${arm}_${eng}\.tsv$ ]]; then echo "fc main ${BASH_REMATCH[2]}"
  elif [[ "$t" =~ ^tasks_ua_s2a2_dfc_(default|balance_free)_${arm}_${eng}\.tsv$ ]]; then echo "fc default ${BASH_REMATCH[2]}"
  elif [[ "$t" =~ ^tasks_ua_s2a2_fc50_${arm}_det\.tsv$ ]]; then echo "fc draws50 det"
  elif [[ "$t" =~ ^tasks_ua_s2a2_r20_${arm}_(abm20|abm50)\.tsv$ ]]; then echo "fc runs20 ${BASH_REMATCH[1]}"
  elif [[ "$t" == tasks_ua_s2a2_units.tsv ]]; then echo "units main -"
  elif [[ "$t" =~ ^tasks_ua_s2a2_units_(default|draws50|runs20)\.tsv$ ]]; then echo "units ${BASH_REMATCH[1]} -"
  else return 1
  fi
}
# whether the table needs the release of the 20-run part: its mode is runs20 or its engine is a 20-run or 50-run one. $1 = mode, $2 = engine
ua_2a2_needs_release() { [[ "$1" == runs20 || "$2" == abm20 || "$2" == abm50 ]]; }
# the manifest of a mode's tables. $1 = the tables folder, $2 = the mode
ua_2a2_manifest() { echo "$1/ua_s2a2_manifest_$2.tsv"; }
# the karst library of a bundle table (role lib), or of every other step (role det_lib), as a manifest names it. $1 = manifest, $2 = bundle table name or "".
ua_2a2_karst_lib() {
  if [[ -n "${2:-}" ]]; then awk -F'\t' -v b="$2" '$1 == "lib" && $2 == b { print $3 }' "$1"; else awk -F'\t' '$1 == "det_lib" { print $2 }' "$1"; fi
}
# the library must be one word without ':' and, when it lies in the study folder, hold karst (a library of the image is seen inside the container only)
ua_2a2_lib_ok() {
  [[ "$1" =~ ^/[A-Za-z0-9_./-]+$ ]] || return 1
  [[ "$1" != "${KN_DIR}/"* ]] || [[ -f "$1/karst/DESCRIPTION" ]]
}
# static check and split-guard check of the files of this stage in the code list (run from the study folder; needs hpc/env.sh and the image)
ua_2a2_checks() {
  local files=() r_files=() _ f
  while read -r _ f; do
    case "${f}" in R/kn_ua_2a2*|R/kn_ua_shrink.R|R/tests/*ua_2a2*|hpc/ua_2a2_*)
      files+=("${f}"); [[ "${f}" != *.R ]] || r_files+=("${f}") ;;
    esac
  done < "${ua_2a2_code_list}"
  echo "## static check (${#files[@]} files)"; bash scripts/kn_static_check.sh "${files[@]}" || return 1
  echo "## split-guard check (${#r_files[@]} R files)"; kn_rscript R/kn_split_guard_check.R "${r_files[@]}" || return 1
}
