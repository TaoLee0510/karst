SIDE=/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_sideline
grep -o "O2 -ftree-vectorize[^-]*-march=[^ ]* -fno-math-errno  -c abm_alfak.cpp" $SIDE/B/logs/build_lib_24349805.out $SIDE/U/logs/build_lib_24349318.out
cat $SIDE/B/lib_rvsim_kn/rvsim/sources.tsv; md5sum $SIDE/B/lib_rvsim_kn/rvsim/sources.tsv; sha256sum $SIDE/B/lib_rvsim_kn/rvsim/libs/rvsim.so $SIDE/U/lib_rvsim_kn/rvsim/libs/rvsim.so
cat $SIDE/B/log/builds.tsv | cut -c1-300
source $SIDE/B/hpc/env.sh
common="--qos=xxlarge --cpus-per-task=1 --exclude=${KN_EXCLUDE} --deadline=2026-12-08T11:00:00 --chdir=$SIDE/sl"
sbatch --parsable --job-name=sl_identity_B --time=06:00:00 --mem=16G $common --export=ALL,TAG=B --output=$SIDE/sl/logs/identity_B_%j.out --error=$SIDE/sl/logs/identity_B_%j.err $SIDE/sl/sl_run_identity.sh
sbatch --parsable --job-name=sl_full --time=04:00:00 --mem=16G $common --array=1-36 --output=$SIDE/sl/logs/full_%A_%a.out --error=$SIDE/sl/logs/full_%A_%a.err $SIDE/sl/sl_run_full.sh
