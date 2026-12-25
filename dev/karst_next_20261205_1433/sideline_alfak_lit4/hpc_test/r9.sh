SIDE=/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_sideline
source $SIDE/B/hpc/env.sh
common="--qos=xxlarge --cpus-per-task=1 --exclude=${KN_EXCLUDE} --deadline=2026-12-08T11:00:00 --chdir=$SIDE/sl"
sbatch --parsable --job-name=sl_full --time=04:00:00 --mem=16G $common --array=37-42 --output=$SIDE/sl/logs/full_%A_%a.out --error=$SIDE/sl/logs/full_%A_%a.err $SIDE/sl/sl_run_full.sh
ls -la $SIDE/identity/full | head -50 | awk '{print $5, $9}' | sort -n | head -5
squeue -u 4482173 -h -o "%i %j %T %M" | grep sl_
