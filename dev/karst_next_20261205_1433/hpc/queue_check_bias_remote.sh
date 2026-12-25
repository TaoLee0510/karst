# Runs on the HPC login node (sent by hpc/sync_bias_to_hpc.sh as `bash -s -- DEST USER < queue_check_bias_remote.sh`): counts the user's dataset_bias jobs (job names kn_dataset_bias*:
# the array, its replay and its C14 check; running or pending) that run from DEST. Prints one line: "COUNT n" or "ERR reason". A job counts when its working folder (squeue %Z),
# resolved with pwd -P, is DEST or below it. The queue cannot be read, or the folder of such a job is not shown or does not resolve: ERR (the caller refuses).
# Fair kn_* jobs (the fair data-set array) do NOT count: the bias sync adds files that no code hash of a fair task lists and changes none (BIAS_ARM.md 6.4).
dest="${1%/}"; user="$2"
source /etc/profile >/dev/null 2>&1 || true
command -v squeue >/dev/null 2>&1 || { echo "ERR squeue is not available"; exit 0; }
q="$(squeue -u "${user}" -h -o '%j|%Z' 2>/dev/null)" || { echo "ERR squeue failed"; exit 0; }
want="$(cd "${dest}" 2>/dev/null && pwd -P)" || want="${dest}"
n=0
while IFS='|' read -r name wd; do
  case "${name}" in
    kn_dataset_bias*) ;;
    *) continue ;;
  esac
  [[ -n "${wd}" && "${wd}" != "(null)" ]] || { echo "ERR the working folder of the job ${name} cannot be read"; exit 0; }
  real="$(cd "${wd}" 2>/dev/null && pwd -P)" || { echo "ERR the working folder of the job ${name} cannot be resolved (${wd})"; exit 0; }
  case "${real}/" in
    "${want}"/*) n=$((n + 1)) ;;
  esac
done <<< "${q}"
echo "COUNT ${n}"
