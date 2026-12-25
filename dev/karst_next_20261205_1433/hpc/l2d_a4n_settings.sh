# hpc/l2d_a4n_settings.sh -- the ONE settings block (shell side) of stage 3, part a, of Amendment 4, line L2d (step L2D_A4_3.1a): ten new base seeds.
# A new file (no original). Sourced only. R side: R/kn_l2d_a4n_settings.R. Part b sources both and adds its own settings in files of its own.
l2d_a4n_label_re='^l2d_a4new_[0-9]{8}$'
l2d_a4n_label_word='l2d_a4new_<yyyymmdd>'
l2d_a4n_job_prefix='kn2_l2d_a4n'
l2d_a4n_logd='log/L2d_a4'
l2d_a4n_gate_file='log/gate_l2d_a4_new_data.txt'
l2d_a4n_code_list='results_local/l2d_a4_dev/code_set_a4n_data_v1.txt'
l2d_a4n_protocol_name='protocol_sha256_data.txt'
# stage C's landscape table (read only): the old-landscape check of the tables job
l2d_a4n_stagec_landscapes='results_hpc/l2d/l2d_cpl_20261220/tables/l2d_cpl_landscapes.tsv'
# the design tables the build reads (in the protocol file)
l2d_a4n_design_tables=(design/tables/observation_designs.tsv design/tables/t0_active_set_v4.tsv design/tables/t0_candidates.tsv
                       design/tables/populations.tsv design/tables/datasets.tsv design/tables/datasets_bias.tsv design/tables/landscapes.tsv isolation/SEALED.tsv)
l2d_a4n_libs=(lib_l2d_cpl_code lib_l2d_cpl_rvsim lib_l2d_cpl_measure)
l2d_a4n_tables=(l2d_a4n_landscapes.tsv l2d_a4n_populations.tsv l2d_a4n_record_days.tsv l2d_a4n_datasets.tsv l2d_a4n_seed_check.tsv l2d_a4n_selection.tsv l2d_a4n_manifest.tsv observation_designs.tsv)
# queue, time limit and add-hours monitor (log/ruling_l2d_qos_xxlarge_20261223.txt, sha256 07370547be6a15948d34c2fc0a00ee2afde6ee567455b318bd204587f90d2fa1): they stand here and nowhere else.
# qos xxlarge through the real sbatch; 12:00:00 at most (43200 s); one monitor per job and array (qos small, 3 days, threshold 3 h, +3 h).
l2d_a4n_qos='xxlarge'
l2d_a4n_time_default='12:00:00'
l2d_a4n_time_max_secs=43200
l2d_a4n_monitor_qos='small'
l2d_a4n_monitor_time='3-00:00:00'
l2d_a4n_monitor_export='ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE'
l2d_a4n_monitor_add=3
# estimates of amendment 7.1 (CPU-hours), written before a submission; no stop on CPU-hours (log/ruling_l2d_no_cpu_stop_20261224.txt, sha256 386ae66acb2a59ca8aad14f931737b59151fd5a45e3b4bf5231aefc7b858eb02): 0.014 for one population, data set and truth object together (900 of them), about 17 in all for seeds and data
l2d_a4n_cpuh_per_dataset=0.014
l2d_a4n_cpuh_seeds_and_data=17
