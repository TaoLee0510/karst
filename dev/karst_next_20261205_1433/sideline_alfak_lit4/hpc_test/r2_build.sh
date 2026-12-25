SIDE=/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_sideline
for T in U B; do
  cd $SIDE/$T
  source hpc/env.sh
  sbatch --parsable --job-name=sl_build_$T --qos=xxlarge --time=01:00:00 --mem=8G --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --deadline=2026-12-08T11:00:00 hpc/build_lib.sh
done
