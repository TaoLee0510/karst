#!/usr/bin/env bash
# L2D-A4s fix2: the gate of the SCORE job alone, third version of the scorer. It sources hpc/l2d_a4_score_gate_Ver2.sh (unchanged; all its functions are used as they are) and changes four things: the code list (v3), the name
# of the gate file, the score step's R files, and the shell files the list must name. The units array stays with hpc/l2d_a4_score_gate_Ver2.sh, code list v2 and log/gate_l2d_a4_score_code.txt.
# hpc/l2d_a4_score_gate_Ver3.sh -- sourced by hpc/l2d_a4_score_job_submit_Ver3.sh and hpc/l2d_a4_score_job_Ver3.sh only.
#
# Gate, written by the main session only: log/gate_l2d_a4_score_code_Ver3.txt, three lines `PASS`, `label=<LABEL>`, `code_list_sha256=<sha256 of code list v3>`.

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/l2d_a4_score_gate_Ver2.sh"
l2d_a4s_code_list="results_local/l2d_a4_dev/code_set_a4_score_v3.txt"                                                              # L2D-A4s fix2
l2d_a4s_gate_name="log/gate_l2d_a4_score_code_Ver3.txt"                                                                            # L2D-A4s fix2
l2d_a4s_score_files=(R/kn_l2d_a4_score_Ver3.R R/kn_l2d_a4_score_lib_Ver3.R "${l2d_a4s_units_files[@]}")                              # L2D-A4s fix2
l2d_a4s_shell_files+=(hpc/l2d_a4_score_gate_Ver3.sh hpc/l2d_a4_score_job_submit_Ver3.sh hpc/l2d_a4_score_job_Ver3.sh)                # L2D-A4s fix2
