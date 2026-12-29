# hpc/ua_s1_axis1_settings.sh -- the settings of line UA, step 1.2s part B (the six items of the landscape error), sourced by the other ua_s1_axis1 scripts. No work is done here. The helpers and the Slurm
# settings are part A's (hpc/ua_s1_settings.sh); the code list, the log folder, the job names and the karst libraries are part B's.
source "$(dirname "${BASH_SOURCE[0]}")/ua_s1_settings.sh"
ua_s1_code_list=results_local/ua/code/code_set_ua_s1_B.txt
ua_s1_code_list_sha=results_local/ua/code/code_set_ua_s1_B.sha256
ua_s1_prefix=kn2_ua_s1_axis1
# the karst library of the stored default fits (the profile step checks its build id against every fit record)
ua_s1_axis1_lib_own=lib_d2_base
ua_s1_axis1_lib_cpl=lib_l2d_form3
