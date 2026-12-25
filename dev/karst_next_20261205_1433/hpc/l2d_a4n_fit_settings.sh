# hpc/l2d_a4n_fit_settings.sh -- the settings block (shell side) of part b of step 3.1 (line L2d, Amendment 4): fits, forecasts, checks, unit records of the ten new base seeds.
# A new file (no original). Sourced only. It sources part a's block hpc/l2d_a4n_settings.sh (label, job prefix, log folder, queue, time limit, add-hours monitor: they stand there and nowhere else).
# R side: R/kn_l2d_a4n_fit_settings.R and R/kn_l2d_a4n_units_settings.R.
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/l2d_a4n_settings.sh"
l2d_a4nr_code_list='results_local/l2d_a4_dev/code_set_a4n_run_v1.txt'
l2d_a4nr_protocol_name='protocol_sha256_run.txt'
# gates, written by the main session only
l2d_a4nr_gate_fits='log/gate_l2d_a4_new_fits.txt'      # audit passed, 900 data sets complete, count gate read: needed by everything here
l2d_a4nr_gate_u4='log/gate_l2d_a4_new_u4.txt'          # start check read; fifth line marks=<none or form:level,...>: main fits and every forecast of U4a and U4b
l2d_a4nr_marks_re='^marks=(none|(U4a|U4b):(str|m0p50|m0p25|p0p00|p0p25)(,(U4a|U4b):(str|m0p50|m0p25|p0p00|p0p25))*)$'
# reused unchanged (amendment 4 2.10): the build of lib_l2d_form3 (the constant of G1), package E's alfak libraries, stage 6's checks gate that the fit plug-in of the forms reads
l2d_a4nr_build_const='c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938'
l2d_a4nr_libhash_alfak_dev='ed866bf49fa1c7b1788fdb64e02ef77032db19dc3ec64ffc4c856c6c931caf1b'
l2d_a4nr_libhash_alfak_main='c17c6175eecfd6066cef84d4dcd4477a7bb2ec72bf0903aa82302b932ba21fc8'
l2d_a4nr_s6_gate='log/gate_l2d_s6_checks.txt'
# the preparation job of a forecast array and the longest wait of the login node for it
l2d_a4nr_prep_time='00:30:00'
l2d_a4nr_prep_wait_s=600
# seconds per forecast (amendment 4 7.1), for the estimate line
l2d_a4nr_sec_forms=131; l2d_a4nr_sec_alfak_dev=497; l2d_a4nr_sec_alfak_main=396; l2d_a4nr_sec_neutral=1094; l2d_a4nr_sec_T=1192
