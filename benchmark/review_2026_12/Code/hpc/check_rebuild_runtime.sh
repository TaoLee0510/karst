#!/usr/bin/env bash
set -euo pipefail

round=${1:?}
freeze=${2:?}
run_dir=${3:?}
runtime=${round}/Data/software/runtime_efadf216
test -s "${runtime}/SHA256SUMS"
test ! -e "${run_dir}/runtime_check.tsv"

for flavour in dev main; do
  env -u APPTAINER_BIND -u APPTAINER_BINDPATH -u SINGULARITY_BIND -u SINGULARITY_BINDPATH \
    apptainer exec --cleanenv --containall --no-mount cwd,hostfs,bind-paths --pwd / \
      --bind "${runtime}:/pinned:ro" \
      --env "ROUND_FORBIDDEN=${round}" --env "FREEZE_FORBIDDEN=${freeze}" \
      --env "ALFAK=${flavour}" "${runtime}/runtime.sif" /bin/bash -c '
        set -eo pipefail
        test ! -e "${ROUND_FORBIDDEN}"
        test ! -e "${FREEZE_FORBIDDEN}"
        source /usr/local/lib/pancankfls-runtime-env.sh
        libraries=/pinned/lib/karst_50e5889:/pinned/lib/extra_r
        if [[ "$ALFAK" == main ]]; then libraries=/pinned/lib/alfak_main_4ad82b0:"$libraries"; fi
        export R_LIBS_USER="$libraries:${R_LIBS_USER:-}"
        exec /app/eb/software/R/4.4.2-gfbf-2024a/bin/Rscript --vanilla -e "
          for (p in c(\"karst\", \"alfakR\")) {
            path <- find.package(p)
            prefix <- if (p == \"karst\") \"/pinned/lib/karst_50e5889/\" else \"/pinned/lib/alfak_main_4ad82b0/\"
            stopifnot(startsWith(path, prefix) == (p == \"karst\" || Sys.getenv(\"ALFAK\") == \"main\"))
            loadNamespace(p)
            cat(Sys.getenv(\"ALFAK\"), p, as.character(utils::packageVersion(p)), path, sep = \"\\t\", fill = TRUE)
          }
          invisible(loadNamespace(\"rvsim\", lib.loc = \"/pinned/lib/rvsim\"))
        "
      '
done | tee "${run_dir}/runtime_check.tsv"
test "$(wc -l < "${run_dir}/runtime_check.tsv")" -eq 4
printf 'Pinned runtime and both historical path visibility checks passed.\n'
