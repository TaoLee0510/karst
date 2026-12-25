#!/usr/bin/env bash
# hpc/l2d_a4n_fit_settings_Ver2.sh -- fix round 1 of part b of step 3.1 (line L2d, Amendment 4): a new file. Sourced only. It sources hpc/l2d_a4n_fit_settings.sh and sets what the fix round names:
# the new run code list and the optional file by which the main session accepts a classification that stops (audit S2). No other value is changed.
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/l2d_a4n_fit_settings.sh"
l2d_a4nr_code_list='results_local/l2d_a4_dev/code_set_a4n_run_v2.txt'                                                                     # L2D-A4n fix1
# written by the main session only, for a STOP that Tao lets stand: line 1 PASS, line 2 label=<L>, line 3 code_list_sha256=<run code list>, then one line each: accept=<table stem>__<stamp> <sha256 of its end file>
l2d_a4nr_accept_file='log/gate_l2d_a4_new_accept.txt'                                                                                     # L2D-A4n fix1
