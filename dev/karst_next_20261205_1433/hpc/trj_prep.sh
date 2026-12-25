#!/usr/bin/env bash
# trj_prep.sh -- the one compute-node preparation job of a line TRJ submission (step 2.3; design/DT_TRJ.md rev. 1, 11; PLAN_Ver5 5 rule 8). Built on
# hpc/l1e_fc_prep.sh (not edited). Submitted by hpc/trj_submit.sh and hpc/trj_job_submit.sh with `sbatch --wait`; every R helper of a submission runs here,
# none on the login node (HPC rule of 2026-12-13). It writes plain text files into KN_PREP_DIR and nothing else; the submitter reads them and decides.
#   hash.out/hash.err/hash.exit       the array's code hash: truth   -> trj_truth_hash.R (below: the truth script's own two statements `truth_files <-` and
#                                                                        `code_hash <-`, evaluated as R/kn_trj_truth.R evaluates them; review of 2.2, deviation 3)
#                                                                  fit      -> R/kn_trj_task.R --code-hash fit METHOD R/kn_trj_plugins.R
#                                                                  forecast -> R/kn_trj_task.R --code-hash forecast METHOD R/kn_trj_fc_plugins.R
#                                                                  units    -> R/kn_trj_units.R --code-hash (step 2.4's script; one line)
#   static.out/static.exit            scripts/kn_static_check.sh on the job's files, the code files the hash names and the two helpers below
#   guard.out/guard.exit/guard.expected  R/kn_split_guard_check.R on the R files among them; the number that must be scanned (the checker's skip list subtracted)
#   list.out/list.err/list.exit       the task numbers through the split guard (trj_select.R, below: rows of the step's kind and method, and the selection),
#                                     or the list the submitter gave
#   pieces.out/pieces.err/pieces.exit the array pieces below 100,000 indices and 4,000 characters (R/kn_run2_arrays.R LIST TABLE KIND METHOD: also checks the list
#                                     against the table)
#   helpers.sha256                    sha256 of the two helper files this job wrote (their text is part of this file)
# KN_PREP_STEP job: only the two static checks (for hpc/trj_job_submit.sh).
# Environment (--export=ALL): KN_PREP_STEP (truth|fit|forecast|units|job), KN_PREP_TABLE, KN_PREP_METHOD, KN_PREP_LIST (may be empty), KN_PREP_SELECT (may be empty),
# KN_PREP_PLUGINS, KN_PREP_DIR, KN_PREP_OWN (space-separated), KN_PREP_CHECK (space-separated, may be empty), and the library settings of the submitter
# (APPTAINERENV_R_LIBS, KN_BIND_RO, KN_EXTRA_ALLOWED).
source /etc/profile >/dev/null 2>&1 || true
set -uo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_PREP_STEP:?}" "${KN_PREP_DIR:?}" "${KN_PREP_OWN:?}"
case "${KN_PREP_STEP}" in truth|fit|forecast|units|job) ;; *) echo "refused: KN_PREP_STEP ${KN_PREP_STEP}" >&2; exit 1 ;; esac
[[ "${KN_PREP_DIR}" == "${KN_DIR}/log/trj_submissions/"* ]] || { echo "refused: KN_PREP_DIR is not under log/trj_submissions" >&2; exit 1; }
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
out="${KN_PREP_DIR}"; mkdir -p "${out}"
step="${KN_PREP_STEP}"; method="${KN_PREP_METHOD:-}"; plugins="${KN_PREP_PLUGINS:-}"
case "${step}" in truth) kind=truth; method=truth ;; units) kind=units; method=units ;; fit|forecast) kind="${step}"; : "${method:?}" "${plugins:?}" ;; job) kind=job ;; esac

# ---- the two helpers (fixed text; written into the prep folder, run from there, scanned by both static checks below) ----
sel_r="${out}/trj_select.R"; hash_r="${out}/trj_truth_hash.R"
cat > "${sel_r}" <<'TRJ_SELECT_R'
# trj_select.R -- written by hpc/trj_prep.sh (its text is part of that file): the task numbers of a TRJ task table, counted through the split guard (rule 3).
#   Rscript trj_select.R TABLE KIND METHOD [SELECT]    (working folder: the study folder)
#   SELECT  col=value or col!=value, joined by ","; a value may list alternatives with "|". Columns: variant arm rate_id item trj_case pilot r_sample.
# Prints "n_rows <n>" and "all <task list>" of the development rows of the given kind and method that match every term. Reads the table only.
Sys.setenv(KN_STUDY = dirname(normalizePath("R")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
suppressPackageStartupMessages(library(digest))                                    # (2) packages and sources
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
a <- commandArgs(trailingOnly = TRUE)
if (!(length(a) %in% 3:4)) stop("usage: trj_select.R TABLE KIND METHOD [SELECT]", call. = FALSE)
table_file <- if (grepl("^/", a[[1L]])) a[[1L]] else file.path(KN_STUDY, a[[1L]])
tab <- kn_split_guard_start(table_file); kn_run2_assert_guard()                   # (3) LAST setup step
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
keep <- tab$kind == a[[2L]] & tab$method == a[[3L]]
terms <- if (length(a) == 4L && nzchar(a[[4L]])) strsplit(a[[4L]], ",", fixed = TRUE)[[1L]] else character(0)
for (s in terms) {
  m <- regmatches(s, regexec("^(variant|arm|rate_id|item|trj_case|pilot|r_sample)(!?=)([A-Za-z0-9_.|-]+)$", s))[[1L]]
  if (length(m) != 4L || !(m[2L] %in% names(tab))) stop("bad selection term: ", s, call. = FALSE)
  hit <- as.character(tab[[m[2L]]]) %in% strsplit(m[4L], "|", fixed = TRUE)[[1L]]
  keep <- keep & (if (m[3L] == "=") hit else !hit)
}
keep <- keep %in% TRUE
if (!any(keep)) { message("no development row of kind ", a[[2L]], " and method ", a[[3L]], " matches: ", if (length(terms)) paste(terms, collapse = ",") else "(no selection)"); quit(status = 1L) }
if (anyNA(tab$task[keep]) || anyDuplicated(tab$task[keep])) { message("the task numbers are missing or repeated"); quit(status = 1L) }
cat("n_rows ", sum(keep), "\nall ", kn_run2_compress(sort(as.integer(tab$task[keep]))), "\n", sep = "")
TRJ_SELECT_R
cat > "${hash_r}" <<'TRJ_TRUTH_HASH_R'
# trj_truth_hash.R -- written by hpc/trj_prep.sh (its text is part of that file): the code hash the truth array must carry (KN_CODE_HASH). R/kn_trj_truth.R has no
# --code-hash mode; its hash is its own statements `truth_files <- ...` and `code_hash <- ...`, found in the parsed script and evaluated here after the same
# setup (R/kn_task_common.R: kn_code_hash; R/kn_run2_lib.R: kn_run2_sha_text). Reads code files only. Prints the hash (one line).
Sys.setenv(KN_STUDY = dirname(normalizePath("R")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_task_common.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
found <- list()
walk <- function(e) {
  if (!is.call(e)) return(invisible())
  if (identical(e[[1L]], as.name("<-")) && is.name(e[[2L]]) && as.character(e[[2L]]) %in% c("truth_files", "code_hash"))
    found[[as.character(e[[2L]])]] <<- c(found[[as.character(e[[2L]])]], list(e))
  for (k in seq_along(e)[-1L]) if (!identical(e[[k]], quote(expr = ))) walk(e[[k]])
}
for (e in parse(file.path(KN_STUDY, "R", "kn_trj_truth.R"), keep.source = FALSE)) walk(e)
if (length(found$truth_files) != 1L || length(found$code_hash) != 1L) stop("R/kn_trj_truth.R does not hold exactly one `truth_files <-` and one `code_hash <-`", call. = FALSE)
eval(found$truth_files[[1L]], globalenv()); eval(found$code_hash[[1L]], globalenv())
if (!grepl("^[0-9a-f]{64}$", code_hash)) stop("the truth hash is not a sha256", call. = FALSE)
cat(code_hash, "\n", sep = "")
TRJ_TRUTH_HASH_R
sha256sum "${sel_r}" "${hash_r}" | sed "s#${KN_DIR}/##" > "${out}/helpers.sha256"

# ---- the code hash ----
code_files=()
if [[ "${step}" != job ]]; then
  st=0
  case "${step}" in
    truth) kn_rscript "${hash_r}" > "${out}/hash.out" 2> "${out}/hash.err" || st=$?
           code_files=(R/kn_trj_truth.R R/kn_task_common.R R/kn_trj_lib.R R/kn_run2_truth_lib.R R/kn_run2_lib.R R/kn_measures.R R/kn_forecast_measures.R R/kn_split_guard.R) ;;
    units) kn_rscript R/kn_trj_units.R --code-hash > "${out}/hash.out" 2> "${out}/hash.err" || st=$?
           code_files=(R/kn_trj_units.R R/kn_boot_guard.R R/kn_guard.R R/kn_split_guard.R R/kn_run2_lib.R R/kn_measures.R R/kn_forecast_measures.R R/kn_e2_lib.R
                       R/kn_trj_lib.R R/kn_trj_score_lib.R landscape/code/sim/sim_api.R landscape/code/sim/landscape/landscape.R landscape/code/sim/landscape/kn_landscape.R) ;;
           # (above) the unit script and every file it sources, directly or through another file (audit 2.6, finding 5)
    *)     kn_rscript R/kn_trj_task.R --code-hash "${kind}" "${method}" "${plugins}" > "${out}/hash.out" 2> "${out}/hash.err" || st=$? ;;
  esac
  echo "${st}" > "${out}/hash.exit"
  if [[ "${step}" == fit || "${step}" == forecast ]] && [[ ${st} -eq 0 ]]; then while read -r tag f; do [[ "${tag}" == code_file ]] && code_files+=("${f}"); done < "${out}/hash.out"; fi
fi

# ---- rule 8: both static checks ----
IFS=' ' read -r -a own <<< "${KN_PREP_OWN}"
paths=("${own[@]}"); [[ -n "${plugins}" ]] && paths+=("${plugins}"); paths+=(${code_files[@]+"${code_files[@]}"})
if [[ -n "${KN_PREP_CHECK:-}" ]]; then IFS=' ' read -r -a more <<< "${KN_PREP_CHECK}"; paths+=("${more[@]}"); fi
paths+=("${sel_r#${KN_DIR}/}" "${hash_r#${KN_DIR}/}")
mapfile -t paths < <(printf '%s\n' "${paths[@]}" | awk '!seen[$0]++')
r_paths=(); for p in "${paths[@]}"; do if [[ -d "${p}" || "${p}" == *.R || "${p}" == *.r ]]; then r_paths+=("${p}"); fi; done
st=0; bash scripts/kn_static_check.sh "${paths[@]}" > "${out}/static.out" 2>&1 || st=$?; echo "${st}" > "${out}/static.exit"
st=0; kn_rscript R/kn_split_guard_check.R "${r_paths[@]}" > "${out}/guard.out" 2>&1 || st=$?; echo "${st}" > "${out}/guard.exit"
skip_list="$(sed -n 's/^\.KSG_CHECK_SKIP <- c(\(.*\))$/\1/p' R/kn_split_guard_check.R | grep -o '"[^"]*"' | tr -d '"')" || true
n_skip=0; n_files=0
for p in "${r_paths[@]}"; do if [[ -f "${p}" ]]; then n_files=$((n_files + 1)); if grep -qxF -- "$(basename "${p}")" <<< "${skip_list}"; then n_skip=$((n_skip + 1)); fi; fi; done
echo $(( n_files - n_skip )) > "${out}/guard.expected"
printf '%s\n' "${paths[@]}" > "${out}/checked_paths.txt"
if [[ "${step}" == job ]]; then echo "done" > "${out}/prep.done"; exit 0; fi

# ---- the list (through the split guard) and the pieces ----
: "${KN_PREP_TABLE:?}"
list="${KN_PREP_LIST:-}"
if [[ -z "${list}" ]]; then
  st=0; kn_rscript "${sel_r}" "${KN_PREP_TABLE}" "${kind}" "${method}" "${KN_PREP_SELECT:-}" > "${out}/list.out" 2> "${out}/list.err" || st=$?; echo "${st}" > "${out}/list.exit"
  list="$(sed -n 's/^all //p' "${out}/list.out")"
else echo "all ${list}" > "${out}/list.out"; : > "${out}/list.err"; echo 0 > "${out}/list.exit"; fi
st=0
if [[ -z "${list}" ]]; then echo "no list" > "${out}/pieces.err"; : > "${out}/pieces.out"; st=1
else kn_rscript R/kn_run2_arrays.R "${list}" "${KN_PREP_TABLE}" "${kind}" "${method}" > "${out}/pieces.out" 2> "${out}/pieces.err" || st=$?; fi
echo "${st}" > "${out}/pieces.exit"
echo "done" > "${out}/prep.done"
exit 0
