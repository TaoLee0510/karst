#!/usr/bin/env bash
# T14a.sh --run DIR : dispatcher, receipts, idempotent resume, ambiguous attempts, memory tiers, content drift and the submit script (dry). Makes and uses a run of its own; nothing is submitted.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../scripts/study.sh"
src="$2"; id="acc131_q$(date +%H%M%S)$$"; RUN="${RESULTS}/${id}"; n=0
ok() { n=$((n+1)); if eval "$2"; then echo "pass $1"; else echo "FAIL $1"; tail -5 "${RUN}/logs/out.txt"; exit 1; fi; }
mkdir -p "${RUN}"/{manifest,logs,tmp,build}; sed "s/$(basename "${src}")/${id}/" "${src}/manifest/RUN_MARKER.tsv" > "${RUN}/manifest/RUN_MARKER.tsv"; ln -s "${src}/build/baseline" "${RUN}/build/baseline"
export RUN; source "${CODE}/scripts/acc_env.sh"; export ACC_EXTRA_READ="$(cd "${src}" && pwd -P)"
r() { set +e; Rscript --vanilla "${CODE}/scripts/run.R" --run "${RUN}" "$@" > "${RUN}/logs/out.txt" 2>&1; e=$?; set -e; out="$(cat "${RUN}/logs/out.txt")"; }
sub() { set +e; out="$(ACC_FAKE=1 bash "${CODE}/hpc/submit.sh" --run "${RUN}" --stage toy "$@" 2>&1)"; e=$?; set -e; printf '%s\n' "${out}" > "${RUN}/logs/out.txt"; }
r frobnicate; ok unknown_command '[[ $e -eq 1 ]]'; r plan --stage P9 --dry-run; ok unbuilt_stage '[[ $e -eq 3 ]]'; r plan --stage toy; ok plan_needs_dry_run '[[ $e -eq 1 ]]'; r pending --stage toy; ok no_list_yet '[[ $e -eq 3 ]]'
r plan --stage toy --dry-run; ok plan_writes_version_1 '[[ $e -eq 0 && "$out" == *"version 1, 6 tasks"* ]]'; r plan --stage toy --dry-run; ok same_content_no_new_version '[[ "$out" == *"version 1,"* && $(ls "${RUN}/manifest/stages/toy" | wc -l) -eq 2 ]]'
sub --timing-only; ok timing_subset_only '[[ $e -eq 0 && "$out" == *"--array=1 "* && "$out" == *"--mem=4G"* ]]'; sub --pending-only; ok all_pending '[[ "$out" == *"--array=1-6 "* ]]'
ACC_FAKE_MAX=5 sub --pending-only; ok array_limit_is_refused '[[ $e -eq 4 ]]'
pids=(); for i in 1 3 4; do Rscript --vanilla "${CODE}/scripts/run.R" --run "${RUN}" task --stage toy --index "$i" > "${RUN}/logs/t$i.txt" 2>&1 & pids+=($!); done
c=(); for p in "${pids[@]}"; do if wait "$p"; then c+=(0); else c+=($?); fi; done; ok exits_of_ok_scientific_defect '[[ "${c[*]}" == "0 0 1" ]]'
r task --stage toy --index 5; ok memory_exit '[[ $e -eq 4 ]]'; r task --stage toy --index 6; ok no_result_is_a_defect '[[ $e -eq 1 ]]'
h="$(acc_sha "${RUN}/fits/toy/1.rds")"; r task --stage toy --index 1; ok resume_does_nothing '[[ $e -eq 0 && "$out" == *"already done"* && "$(acc_sha "${RUN}/fits/toy/1.rds")" == "$h" ]]'
sub --pending-only; ok memory_goes_up_a_tier_others_wait '[[ "$out" == *"--mem=4G"*"--array=2 "* ]] && [[ $(grep -c "would run" "${RUN}/logs/out.txt") -eq 1 ]]'
d="$(awk -F'\t' '$1=="toy5"{print $NF}' "${RUN}/manifest/stages/toy/tasks.v01.tsv")"; sed -i.bak 's/^mem_gb	NA$/mem_gb	4/' "${RUN}/attempts/toy/${d}.a01.tsv"; sub --pending-only; ok next_tier_is_8 '[[ "$out" == *"--mem=8G"*"--array=5 "* ]]'
r gate --stage toy; ok incomplete_stage_has_no_gate '[[ $e -eq 1 && ! -e "${RUN}/manifest/gates/toy.tsv" ]]'; ok counts_add_up '[[ "$out" == *"planned=6 successes=1 scientific_failures=1 technical_failures=3 unexecuted=1"* ]]'
# an attempt without an end: refused, then closed by the scheduler's word
d2="$(awk -F'\t' '$1=="toy2"{print $NF}' "${RUN}/manifest/stages/toy/tasks.v01.tsv")"; printf 'item\tvalue\ntask\ttoy2\njob\t777\narray_job\t700\narray_task\t2\nmem_gb\t4\nhost\tx\nstarted_utc\t2026-01-01T00:00:00Z\n' > "${RUN}/attempts/toy/${d2}.a01.start.tsv"
r task --stage toy --index 2; ok ambiguous_attempt_is_refused '[[ $e -eq 1 && "$out" == *"has no end"* ]]'; sub --pending-only; ok and_not_submitted '[[ "$out" != *"--array=2 "* ]]'
printf 'JobID|JobIDRaw|State|ExitCode|Elapsed|TotalCPU|AllocCPUS|MaxRSS\n700_2|777|RUNNING|0:0|00:01:00|00:01:00|1|\n' > "${RUN}/logs/s.txt"; r reconcile --stage toy --sacct "${RUN}/logs/s.txt"; ok a_running_job_stays_open '[[ "$out" == *"open_attempts=1"* ]]'
printf 'JobID|JobIDRaw|State|ExitCode|Elapsed|TotalCPU|AllocCPUS|MaxRSS\n700_2|777|OUT_OF_MEMORY|0:125|00:01:00|00:01:00|1|\n700_2.batch|777.batch|OUT_OF_MEMORY|0:125|00:01:00|00:01:00|1|4194304K\n' > "${RUN}/logs/s.txt"; r reconcile --stage toy --sacct "${RUN}/logs/s.txt"; ok a_dead_job_is_closed '[[ "$out" == *"open_attempts=0"* ]]'
sub --pending-only; ok it_goes_to_the_next_tier '[[ "$out" == *"--mem=8G"*"--array=2,5 "* ]]'; r task --stage toy --index 2; ok second_attempt_succeeds '[[ $e -eq 0 && -e "${RUN}/attempts/toy/${d2}.a02.tsv" && -e "${RUN}/attempts/toy/${d2}.a01.tsv" ]]'
r cost --stage toy; ok cost_by_class '[[ $e -eq 0 && "$out" == *short* ]]'; r verify --stage toy; ok verify_names_the_gap '[[ $e -eq 1 ]]'
printf 'x\n' >> "${RUN}/manifest/RUN_MARKER.tsv"; r validate --stage toy; ok content_drift_is_found '[[ $e -eq 1 && "$out" == *"no longer match"* ]]'; r plan --stage toy --dry-run; ok drift_makes_version_2 '[[ "$out" == *"version 2,"* ]]'
printf 'x' >> "${RUN}/fits/toy/1.rds"; r verify --stage toy --version 1; ok a_changed_output_stops '[[ $e -eq 1 && "$out" == *"another hash"* ]]'
echo "T14a passed: ${n} checks"
