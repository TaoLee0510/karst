# Runs on the HPC login node (sent by hpc/sync_to_hpc.sh as `bash -s -- DEST USER < queue_check_remote.sh`): counts the user's kn_* jobs that run from DEST.
# Further arguments: the old study folder and 1 to allow it as destination. Prints one line: "COUNT n" or "ERR reason". A job counts when its working folder (squeue %Z), resolved with pwd -P, is DEST or below it. The queue cannot be
# read, or the folder of a kn_* job is not shown or does not resolve: ERR (the caller refuses). Only jobs named kn_* are looked at (the add-hours monitors are not).
dest="${1%/}"; user="$2"; old="${3%/}"; allow_old="${4:-0}"
source /etc/profile >/dev/null 2>&1 || true
command -v squeue >/dev/null 2>&1 || { echo "ERR squeue is not available"; exit 0; }
# the destination must not be the old study folder (the parent of the old results) unless the caller says so explicitly
if [[ -n "${old}" && "${allow_old}" != 1 ]]; then
  a="$(cd "${dest}" 2>/dev/null && pwd -P)" || a="${dest}"; b="$(cd "${old}" 2>/dev/null && pwd -P)" || b="${old}"
  [[ "${a}" != "${b}" ]] || { echo "ERR the destination is the old study folder (${old}); set KN_ALLOW_SYNC_TO_OLD=1 only on purpose"; exit 0; }
fi
q="$(squeue -u "${user}" -h -o '%j|%Z' 2>/dev/null)" || { echo "ERR squeue failed"; exit 0; }
want="$(cd "${dest}" 2>/dev/null && pwd -P)" || want="${dest}"
n=0
while IFS='|' read -r name wd; do
  case "${name}" in
    kn_*) ;;
    *) continue ;;
  esac
  [[ -n "${wd}" && "${wd}" != "(null)" ]] || { echo "ERR the working folder of the kn_* job ${name} cannot be read"; exit 0; }
  real="$(cd "${wd}" 2>/dev/null && pwd -P)" || { echo "ERR the working folder of the kn_* job ${name} cannot be resolved (${wd})"; exit 0; }
  case "${real}/" in
    "${want}"/*) n=$((n + 1)) ;;
  esac
done <<< "${q}"
echo "COUNT ${n}"
