scancel 24349319
SIDE=/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_sideline
( cd $SIDE/B && source hpc/env.sh && sbatch --parsable --job-name=sl_build_B --qos=xxlarge --time=01:00:00 --mem=8G --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --deadline=2026-12-08T11:00:00 hpc/build_lib.sh )
