#!/usr/bin/env bash
set -euo pipefail
umask 077

round=${1:?}
freeze=${2:?}
run_dir=${3:?}
flavour=${ALFAK:?}
case ${flavour} in dev|main) ;; *) exit 2 ;; esac
runtime=${round}/Data/software/runtime_efadf216
reference=${round}/Data/reference/rebuild_grf_l001
core=${run_dir}/core_22755396
root=${run_dir}/seed_${flavour}_${SLURM_JOB_ID:?}
mkdir "${root}"
mkdir "${root}/Code"
(cd "${round}/Code" && cp --parents config/isolated_rebuild.R \
  steps/00_provenance/{run_seeded_fit,compare_rebuild_fits}.R "${root}/Code/")
(cd "${root}/Code" && find . -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum) > "${root}/code.sha256"

env -u APPTAINER_BIND -u APPTAINER_BINDPATH -u SINGULARITY_BIND -u SINGULARITY_BINDPATH \
  apptainer exec --cleanenv --containall --no-mount cwd,hostfs,bind-paths --pwd / \
    --bind "${runtime}:/pinned:ro" --bind "${core}:/rebuild:ro" \
    --bind "${reference}:/rebuild/Data/reference:ro" --bind "${root}:/diagnostic" \
    --env "HISTORICAL_ROUND=${round}" --env "HISTORICAL_FREEZE=${freeze}" \
    --env OMP_NUM_THREADS=1 --env OPENBLAS_NUM_THREADS=1 --env "ALFAK=${flavour}" \
    --env REBUILD_DIAGNOSTIC_SEED=20261202 "${runtime}/runtime.sif" /bin/bash -c '
      set -eo pipefail
      test ! -e "$HISTORICAL_ROUND"
      test ! -e "$HISTORICAL_FREEZE"
      source /usr/local/lib/pancankfls-runtime-env.sh
      export R_LIBS_USER=/pinned/lib/karst_50e5889:/pinned/lib/extra_r:${R_LIBS_USER:-}
      if [[ $ALFAK == main ]]; then export R_LIBS_USER=/pinned/lib/alfak_main_4ad82b0:"$R_LIBS_USER"; fi
      export ROUND_HOME=/rebuild/compat
      code=/diagnostic/Code/steps/00_provenance
      r=/app/eb/software/R/4.4.2-gfbf-2024a/bin/Rscript
      id=abm_alfak__U1__G-w0p8__L001__r1__D-s0060-N2
      method=alfak_$ALFAK
      dataset=/rebuild/Results/04_observation/abm_alfak/datasets/U1/${id}.rds
      fingerprint=/rebuild/Code/steps/00_provenance/fingerprint_rebuild.R
      "$r" --vanilla "$fingerprint" observation "$dataset" > /diagnostic/input.sha256
      cmp /diagnostic/input.sha256 "/rebuild/Data/reference/${id}.sha256"
      echo "Verified the original exploratory observation digest"
      for repeat in 1 2; do
        dest=/diagnostic/repeat_${repeat}
        test ! -e "$dest"
        "$r" --vanilla "$code/run_seeded_fit.R" "$dataset" "$method" 5e-5 10 "$dest"
        fit=${dest}/U1/${method}__b5e-05/${id}/run.Rds
        "$r" --vanilla -e '\''
          x <- readRDS(commandArgs(TRUE)[[1L]])
          stopifnot(identical(x$status, "ok"), x$settings$pm == 5e-5,
                    identical(x$build$alfak_flavour, Sys.getenv("ALFAK")))
        '\'' "$fit"
      done
      "$r" --vanilla "$code/compare_rebuild_fits.R" /diagnostic/Code/config/isolated_rebuild.R \
        /diagnostic/repeat_1 /diagnostic/repeat_2 "$id" /diagnostic/repeat_comparison.tsv "$method"
    '
