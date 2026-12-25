# Runs on the HPC login node (sent by hpc/run2_sync.sh as `bash -s -- DEST USER OLD ALLOW < run2_queue_check_remote.sh`): counts the user's jobs named
# kn_*, kn2_* or run2_* (builds and identity, stage-2 arrays, the table job) that run from DEST. Prints one line: "COUNT n" or "ERR reason".
# Same rules as hpc/queue_check_remote.sh (which counts kn_* only and is not changed): a job counts when its working folder (squeue %Z), resolved with
# pwd -P, is DEST or below it; the queue unreadable, or the folder of such a job not shown or not resolvable: ERR (the caller refuses).
# The add-hours monitors (another name) are not looked at.
dest="${1%/}"; user="$2"; old="${3%/}"; allow_old="${4:-0}"
source /etc/profile >/dev/null 2>&1 || true
command -v squeue >/dev/null 2>&1 || { echo "ERR squeue is not available"; exit 0; }
if [[ -n "${old}" && "${allow_old}" != 1 ]]; then
  a="$(cd "${dest}" 2>/dev/null && pwd -P)" || a="${dest}"; b="$(cd "${old}" 2>/dev/null && pwd -P)" || b="${old}"
  [[ "${a}" != "${b}" ]] || { echo "ERR the destination is the old study folder (${old}); set KN_ALLOW_SYNC_TO_OLD=1 only on purpose"; exit 0; }
fi
q="$(squeue -u "${user}" -h -o '%j|%Z' 2>/dev/null)" || { echo "ERR squeue failed"; exit 0; }
want="$(cd "${dest}" 2>/dev/null && pwd -P)" || want="${dest}"
n=0
while IFS='|' read -r name wd; do
  case "${name}" in
    kn_*|kn2_*|run2_*) ;;
    *) continue ;;
  esac
  [[ -n "${wd}" && "${wd}" != "(null)" ]] || { echo "ERR the working folder of the job ${name} cannot be read"; exit 0; }
  real="$(cd "${wd}" 2>/dev/null && pwd -P)" || { echo "ERR the working folder of the job ${name} cannot be resolved (${wd})"; exit 0; }
  case "${real}/" in
    "${want}"/*) n=$((n + 1)) ;;
  esac
done <<< "${q}"
echo "COUNT ${n}"
