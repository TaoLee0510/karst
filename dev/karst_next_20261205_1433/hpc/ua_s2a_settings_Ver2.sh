# hpc/ua_s2a_settings_Ver2.sh -- the settings of line UA, step 2A.2, sourced by the other ua_s2a _Ver2 scripts (as hpc/ua_s1_settings_Ver2.sh). No work is done here.
# Ver2 (fix round 2A.2F): one code list for parts A and B and the second DET implementation, with its .sha256 beside it (the list holds this file, so its hash cannot be written here;
# the code gate log/gate_ua_s2a_code.txt holds it).
ua_s2a_label_re='^ua_s2a_[0-9]{8}$'
ua_s2a_logd=log/UA_s2a
ua_s2a_code_list=results_local/ua/code/code_set_ua_s2a_AB_Ver2.txt
ua_s2a_code_list_sha=results_local/ua/code/code_set_ua_s2a_AB_Ver2.sha256
ua_s2a_g1_gate=log/gate_ua_s2a_g1.txt
ua_s2a_lib_name=lib_alfak_dev_f93b2d2
ua_s2a_prefix=kn2_ua_s2a
ua_s2a_qos=xxlarge
ua_s2a_time_default=12:00:00
ua_s2a_tiers=(8G 32G 128G 256G 512G 1000G)
ua_s2a_sha1() { sha256sum "$1" | awk '{ print $1 }'; }
# the code list is the one its sidecar names and every file of it has the listed sha256 (run from the study folder)
ua_s2a_code_check() {
  [[ -s "${ua_s2a_code_list}" && -s "${ua_s2a_code_list_sha}" ]] || return 1
  [[ "$(awk '{ print $1 }' "${ua_s2a_code_list_sha}")" == "$(ua_s2a_sha1 "${ua_s2a_code_list}")" ]] || return 1
  sha256sum --status -c "${ua_s2a_code_list}"
}
# the gate of G1: its first line is PASS (the scorer also reads the line f1c=yes|no)
ua_s2a_g1_ok() { [[ -s "${ua_s2a_g1_gate}" && "$(sed -n 1p "${ua_s2a_g1_gate}")" == PASS ]]; }
# whether a written V1 summary says that every toy passed. $1 = v1_summary.tsv
ua_s2a_v1_passed() {
  awk -F'\t' 'NR == 1 { for (i = 1; i <= NF; i++) if ($i == "pass") c = i; next } { n++; if (!c || $c != "TRUE") bad = 1 } END { exit (bad || !n) ? 1 : 0 }' "$1"
}
ua_s2a_print_list() { echo "code list ${ua_s2a_code_list} sha256 $(awk '{ print $1 }' "${ua_s2a_code_list_sha}")"; }
# the task numbers of a list such as 1-5,9
ua_s2a_expand() { printf '%s\n' "$1" | tr ',' '\n' | awk -F'-' 'NF == 1 { print $1 } NF == 2 { for (i = $1; i <= $2; i++) print i }'; }
# the karst library of a bundle table (role lib), or of every other step (role det_lib), as the manifest of the tables names it. $1 = manifest, $2 = bundle table name or "".
ua_s2a_karst_lib() {
  if [[ -n "${2:-}" ]]; then awk -F'\t' -v b="$2" '$1 == "lib" && $2 == b { print $3 }' "$1"; else awk -F'\t' '$1 == "det_lib" { print $2 }' "$1"; fi
}
# the library must be one word without ':' and, when it lies in the study folder, hold karst (a library of the image is seen inside the container only)
ua_s2a_lib_ok() {
  [[ "$1" =~ ^/[A-Za-z0-9_./-]+$ ]] || return 1
  [[ "$1" != "${KN_DIR}/"* ]] || [[ -f "$1/karst/DESCRIPTION" ]]
}
# static check and split-guard check of the UA files of the code list (run from the study folder; needs hpc/env.sh and the image)
ua_s2a_checks() {
  local files=() r_files=() _ f
  while read -r _ f; do
    case "${f}" in R/kn_ua_s2a*|R/kn_ua_zsheet*.R|R/kn_ua_fit.R|R/kn_ua_f1c.R|R/kn_ua_det*.R|R/kn_ua_propagate*.R|src/kn_ua_det.cpp|R/tests/*ua_s2a*|R/tests/*ua_det*|hpc/ua_s2a_*)
      files+=("${f}"); [[ "${f}" != *.R ]] || r_files+=("${f}") ;;
    esac
  done < "${ua_s2a_code_list}"
  echo "## static check (${#files[@]} files)"; bash scripts/kn_static_check.sh "${files[@]}" || return 1
  echo "## split-guard check (${#r_files[@]} R files)"; kn_rscript R/kn_split_guard_check.R "${r_files[@]}" || return 1
}
