# HPC settings of step 3 (W3.4m). Sourced by the s3_* scripts. It sources step 1's env.sh (image, nodes, tiers, maintenance, bp_rscript, bp_verify_sif)
# and overrides what differs: the library lib_s3, the build record, the arrays, the memory and time per array, where results go.
#   Results (fits, logs, leftovers, actual use): S3_DIR = ${BP_DIR}/step3   (/share/lab_crd/taoli/Project/karst_dev/beyond_prior_20261205_0433/step3)
#   Task tables, estimates (code, synced):        ${BP_DIR}/results/step3/dev
#   BP_OUT (where fits/ is written) defaults to S3_DIR; bp_rscript binds BP_DIR read-write, so S3_DIR is inside the bind.
_s3_here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${_s3_here}/env.sh"
S3_DIR="${S3_DIR:-${BP_DIR}/step3}"
S3_TABLES="results/step3/dev"                        # relative to BP_DIR
BP_OUT="${BP_OUT:-${S3_DIR}}"
BP_LIB="${BP_DIR}/lib_s3"
# The SHA-256 of the exported source tree build/src_s3 (scripts/s3_src_hash.sh on the Mac tree, W3.2's build; prefix f1b2836a168b1107). hpc/s3_build_libs.sh stops
# when the tree it builds has another hash; hpc/s3_submit.sh refuses when step3/log/lib_s3.src_sha256 is missing or differs. One place to change if the source changes.
S3_SRC_SHA256_EXPECTED="f1b2836a168b1107443d498ac265f38c7b98e04a00e919227729f685b3a87098"
BP_BUILD_BASE="db9893c1+driver_known+bp_variants+step3"   # karst db9893c + driver_known.patch + the step-1 variant patches + the step-3 patches
bp_build_record() {
  local f="${S3_DIR}/log/lib_s3.src_sha256"
  # STABLE identifier of the build only: SHA-256 of the exported source tree build/src_s3 (hpc/s3_build_libs.sh; the same recipe as scripts/s3_src_hash.sh).
  if [[ -s "${f}" ]]; then echo "${BP_BUILD_BASE}:$(sed -n 1p "${f}")"; else echo "${BP_BUILD_BASE}:unrecorded"; fi
}
# The arguments the build must have in fit_sparse_joint() (R/s3_variants.R s3_required_arguments(); W3.2's final names). hpc/s3_build_libs.sh stops if one is missing.
BP_REQUIRED_ARGUMENTS="${BP_REQUIRED_ARGUMENTS_S3:-driver_chromosomes initial_centring initial_prior_override history_combine driver_step chromosome_effect domain_observed major_residual_scale coefficient_prior coefficient_df coefficient_scales control driver_screen scale_search initial_pool unseen_range}"
# s3_C1 (section 8.4, W3.6m): the combination K0c + K1a_wide @A0; its table tasks_s3_C1_b1.tsv, estimates task_estimates_84.tsv.
BP_ARRAYS="s3_comp s3_cal s3_K0a s3_K0b s3_K0c s3_A0s s3_K1a s3_K1a_wide s3_C1"
# First memory tier and time per array (R/s3_variants.R s3_array_resources(); step 1's peaks were <= 1.4 GB, first tiers >= 7 x; K0c keeps four fits: 16G).
bp_memory_of() { case "$1" in s3_cal|s3_K0c|s3_C1) echo 16G ;; s3_comp|s3_K0a|s3_K0b|s3_A0s|s3_K1a|s3_K1a_wide) echo 8G ;; *) return 1 ;; esac; }
bp_time_of()   { case "$1" in s3_cal|s3_K0b|s3_K0c|s3_C1) echo 12:00:00 ;; s3_comp|s3_K0a|s3_A0s|s3_K1a|s3_K1a_wide) echo 08:00:00 ;; *) return 1 ;; esac; }
