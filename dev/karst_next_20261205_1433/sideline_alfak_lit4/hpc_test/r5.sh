SIDE=/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_sideline; OLD=/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433
source $SIDE/B/hpc/env.sh
cd $SIDE/sl; mkdir -p $SIDE/sl/logs
common="--qos=xxlarge --cpus-per-task=1 --exclude=${KN_EXCLUDE} --deadline=2026-12-08T11:00:00 --chdir=$SIDE/sl"
sbatch --parsable --job-name=sl_info --time=00:20:00 --mem=2G $common --output=$SIDE/sl/logs/info_%j.out --error=$SIDE/sl/logs/info_%j.err sl_info.sh
sbatch --parsable --job-name=sl_identity_U --time=06:00:00 --mem=16G $common --export=ALL,TAG=U --output=$SIDE/sl/logs/identity_U_%j.out --error=$SIDE/sl/logs/identity_U_%j.err sl_run_identity.sh
sha256sum $OLD/lib_rvsim_kn/rvsim/libs/rvsim.so $SIDE/U/lib_rvsim_kn/rvsim/libs/rvsim.so
md5sum $OLD/lib_rvsim_kn/rvsim/sources.tsv $SIDE/U/lib_rvsim_kn/rvsim/sources.tsv
cat $SIDE/U/lib_rvsim_kn/rvsim/sources.tsv
