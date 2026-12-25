SIDE=/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_sideline
scancel 24352487; sleep 2
rm -f $SIDE/identity/identity_U.rds
sha256sum $SIDE/sl/sl_identity.R | cut -c1-16
source $SIDE/B/hpc/env.sh
common="--qos=xxlarge --cpus-per-task=1 --exclude=${KN_EXCLUDE} --deadline=2026-12-08T11:00:00 --chdir=$SIDE/sl"
sbatch --parsable --job-name=sl_identity_U --time=06:00:00 --mem=16G $common --export=ALL,TAG=U --output=$SIDE/sl/logs/identity_U_%j.out --error=$SIDE/sl/logs/identity_U_%j.err $SIDE/sl/sl_run_identity.sh
