# The one place that names the study folder on the HPC (sourced by env.sh, sync_to_hpc.sh, pull_freeze.sh and rate_report.sh).
#   KN_HPC_HOST         login of the HPC (key login)
#   KN_HPC_STUDY_DIR    the folder this copy of the study runs in on the HPC: sync target, pull source, KN_DIR. Main line (2026-12-06): the _main folder.
#   KN_HPC_RESULTS_IN   results of the OLD folder (karst_next_20261205_1433, the rate pilot's arrays run there), read only: the rate-pilot reports read them
#                       through --in-root and never write there. Nothing in the old folder is copied, moved or edited.
#   KN_HPC_SIDE_RESULTS_IN  the side line's folder (karst_next_20261205_1433_sideline): the fast ABM-alfak lit4 results live in <this>/<results folder>, read only, merged mode only
# Each can be overridden from the environment (the harness does); a path is never typed anywhere else.
KN_HPC_HOST="${KN_HPC_HOST:-4482173@red.moffitt.org}"
KN_HPC_STUDY_DIR="${KN_HPC_STUDY_DIR:-/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_sideline/U}"
KN_HPC_RESULTS_IN="${KN_HPC_RESULTS_IN:-/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433/results}"
KN_HPC_SIDE_RESULTS_IN="${KN_HPC_SIDE_RESULTS_IN:-/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_sideline}"
