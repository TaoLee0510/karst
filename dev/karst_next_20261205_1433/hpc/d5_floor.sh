# d5_floor.sh -- the memory floors of note 8.5 of design/D5_L2.md (fix round 1 of step D6, log/D7.md F1), sourced by
# hpc/d5_submit.sh and tested by R/tests/test_kn_d5.R section 13. Functions only; reads only the report file it is given.
#   KARST fits start at r1 4G, lit1 and lit2 8G, lit3 16G, lit4 32G (PLAN 12, Tao 2026-12-13: lit3 at 16G); a modes task one
#   tier up: r1 8G, lit1 and lit2 16G, lit3 32G, lit4 64G. A higher tier stays possible; nothing starts below its floor.
d5_tiers=(4G 8G 16G 32G 64G 128G 256G 512G 1000G)
d5_tier_idx() { local i; for i in "${!d5_tiers[@]}"; do [[ "${d5_tiers[$i]}" == "$1" ]] && { echo "$i"; return; }; done; echo -1; }
# d5_floor_of RATE MODES: the floor of a rate (MODES 1 for the modes tables); empty for an unknown rate
d5_floor_of() {
  local f
  case "$1" in r1) f=0 ;; lit1|lit2) f=1 ;; lit3) f=2 ;; lit4) f=3 ;; *) echo ""; return ;; esac
  echo "${d5_tiers[$(( f + $2 ))]}"
}
# d5_floor_report REPORT MODES OUT: checks a group report of R/kn_run2_resources.R against the floor of its rate. The group
# (KN_GROUP, the group key joined by "|") must name exactly one rate, else exit 1. When KN_MEM is below the floor, writes OUT, a
# copy of REPORT with KN_MEM at the floor and a note in KN_BASIS, and prints "OUT"; otherwise prints "REPORT". Line 2 of the
# output: what was found, for the submission log.
d5_floor_report() {
  local report="$1" modes="$2" out="$3" grp rmem rates floor
  [[ -f "${report}" ]] || { echo "refused: no report ${report}" >&2; return 1; }
  grp="$(grep '^KN_GROUP=' "${report}" | head -1 | cut -d= -f2-)"
  rmem="$(grep '^KN_MEM=' "${report}" | head -1 | cut -d= -f2-)"
  rates="$(tr '|' '\n' <<< "${grp}" | grep -xE 'r1|lit[1-4]' || true)"
  [[ -n "${rates}" && "$(wc -l <<< "${rates}" | tr -d ' ')" == 1 ]] || { echo "refused: the report's group (${grp:-none}) does not name exactly one rate (r1, lit1 to lit4): the floors of note 8.5 are per rate" >&2; return 1; }
  floor="$(d5_floor_of "${rates}" "${modes}")"
  [[ "$(d5_tier_idx "${rmem}")" -ge 0 ]] || { echo "refused: the report's KN_MEM ${rmem:-none} is not a tier" >&2; return 1; }
  if [[ "$(d5_tier_idx "${rmem}")" -lt "$(d5_tier_idx "${floor}")" ]]; then
    sed -e "s/^KN_MEM=.*/KN_MEM=${floor}/" -e "s/^KN_BASIS=\(.*\)$/KN_BASIS=\1; memory raised from ${rmem} to the floor ${floor} of note 8.5 by hpc\/d5_submit.sh/" "${report}" > "${out}"
    echo "${out}"; echo "group ${grp}, rate ${rates}, modes table ${modes}: the report's ${rmem} is below the floor ${floor}; raised in ${out}"
  else
    echo "${report}"; echo "group ${grp}, rate ${rates}, modes table ${modes}: the report's ${rmem} is at or above the floor ${floor}"
  fi
}
