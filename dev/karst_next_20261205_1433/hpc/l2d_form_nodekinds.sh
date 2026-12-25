#!/usr/bin/env bash
# The kind of each node a set of stored fits ran on (design/D2d_PLUGIN_r2.md 4.1 item 7, open question O8). Run on the HPC login node through a login shell; it only asks Slurm
# (scontrol show node, a few seconds); no computation:
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_form_nodekinds.sh results_hpc/l2d/<label>/tables/l2d_s3_chk_source_records.tsv > results_hpc/l2d/<label>/tables/l2d_s3_node_kinds.tsv"'
#   The one argument is a tab-separated file with a column `node` (the check job `source` writes l2d_s3_chk_source_records.tsv) or a text file with one node name per line.
# Output (stdout): node <TAB> kind <TAB> features, one line per distinct node. `kind` = the node's AvailableFeatures as Slurm shows them (the cluster's own name of the kind), or `unknown`
# when the node is no longer known to Slurm (then the identity cannot be run as fixed: stop, note 12). The identity tasks of one kind are submitted together with `--constraint <feature>`.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
f="${1:?usage: l2d_form_nodekinds.sh FILE}"
[[ -f "${f}" ]] || { echo "refused: ${f} is not a file" >&2; exit 1; }
if head -1 "${f}" | grep -q $'\t'; then
  col="$(head -1 "${f}" | tr '\t' '\n' | grep -nx 'node' | head -1 | cut -d: -f1)" || true
  [[ -n "${col}" ]] || { echo "refused: ${f} has no column named node" >&2; exit 1; }
  nodes="$(tail -n +2 "${f}" | cut -f"${col}" | sort -u)"
else nodes="$(sort -u "${f}")"; fi
printf 'node\tkind\tfeatures\n'
while read -r n; do
  [[ -n "${n}" ]] || continue
  [[ "${n}" =~ ^[A-Za-z0-9._-]+$ ]] || { echo "refused: a node name holds a character outside [A-Za-z0-9._-]: ${n}" >&2; exit 1; }
  feat="$(scontrol show node "${n}" 2>/dev/null | tr ' ' '\n' | sed -n 's/^AvailableFeatures=//p' | head -1)" || true
  printf '%s\t%s\t%s\n' "${n}" "${feat:-unknown}" "${feat:-unknown}"
done <<< "${nodes}"
