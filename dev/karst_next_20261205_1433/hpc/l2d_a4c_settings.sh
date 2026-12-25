# hpc/l2d_a4c_settings.sh -- the ONE settings block (shell side) of stage 2 of amendment 4, line L2d (step L2D_A4_2.1a).
# A new file (no original). Sourced only. R side: R/kn_l2d_a4c_settings.R. Step 3.1 copies the files and changes these two blocks.
l2d_a4c_label_re='^l2d_a4cpl_[0-9]{8}$'
l2d_a4c_label_word='l2d_a4cpl_<date>'
l2d_a4c_job_prefix='kn2_l2d_a4c'
l2d_a4c_data_label='l2d_cpl_20261220'
l2d_a4c_s3_label='l2d_s3_20261218'
l2d_a4c_code_list='results_local/l2d_a4_dev/code_set_a4c_run_v1.txt'
l2d_a4c_gate_code='log/gate_l2d_a4_cpl_code.txt'
l2d_a4c_gate_checks='log/gate_l2d_a4_cpl_checks.txt'
l2d_a4c_gate_main='log/gate_l2d_a4_cpl_main.txt'
l2d_a4c_gate_u4='log/gate_l2d_cpl_u4modes.txt'
l2d_a4c_build_const='c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938'
# library hashes of package E's two alfak fit builds (the "library" line of the runner's code hash)
l2d_a4c_libhash_alfak_dev='ed866bf49fa1c7b1788fdb64e02ef77032db19dc3ec64ffc4c856c6c931caf1b'
l2d_a4c_libhash_alfak_main='c17c6175eecfd6066cef84d4dcd4477a7bb2ec72bf0903aa82302b932ba21fc8'
# assumed seconds per forecast task for the estimate line before the timing batch (amendment 7.1: 0.0363, 0.138, 0.110, 0.304 CPU-h)
l2d_a4c_sec_forms=131; l2d_a4c_sec_alfak_dev=497; l2d_a4c_sec_alfak_main=396; l2d_a4c_sec_neutral=1095
# rows of the probe table (the R block's fc_counts$probe)
l2d_a4c_probe_rows=82
# queue, time limit and add-hours monitor (log/ruling_l2d_qos_xxlarge_20261223.txt, sha256 07370547be6a15948d34c2fc0a00ee2afde6ee567455b318bd204587f90d2fa1): they stand here and nowhere else.
# qos xxlarge through the real sbatch; 12:00:00 by default and at most (43200 s); one monitor per job and array, in the form of stage C's fit submitter.
l2d_a4c_qos='xxlarge'
l2d_a4c_time_default='12:00:00'
l2d_a4c_time_max_secs=43200
l2d_a4c_prep_time='00:30:00'
# the HPC rule: nothing runs above 15 minutes on a login node, a waiting loop included. hpc/l2d_a4c_fc_submit.sh waits this many seconds for its preparation job, then stops and prints the command that goes on.
l2d_a4c_prep_wait_s=600
l2d_a4c_monitor_qos='small'
l2d_a4c_monitor_time='3-00:00:00'
l2d_a4c_monitor_export='ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE'
l2d_a4c_monitor_add=3
