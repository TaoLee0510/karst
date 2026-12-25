# kn_d2b_plugins.R -- registers the oracle fit plug-in with the O-L1b variants (step 1.3 of PLAN_Ver6 11.4;
# design/D1b_OL1B.md 5.1). This is the file KN_RUN2_PLUGINS names for the O-L1b fit array (step 1.9) and for the
# identity check of step 1.7 (hpc/d2b_identity.sh):
#   fit: karst   variants O-L1b, O-L1b+B7b (R/kn_d2b_fit.R), and D2's eleven unchanged (R/kn_d2_fit.R)
# It sources R/kn_d2_plugins.R as it is (the stage-2 setup: kn_measures, the truth library, E2's functions, the D2 files,
# the simulator library; that file registers D2's plug-in), then the two O-L1b files, and registers the plug-in of
# R/kn_d2b_fit.R under the same key "fit|karst" (it holds D2's plug-in and adds the two variants).
# Library and gate as for D2's plug-in: lib_d2_oracle first in R_LIBS, and log/gate_d2_identity.txt PASS for exactly it.
# Fix round 1 (log/D2b_A.md, ruling 1): every task of this plug-in also needs log/gate_d2b_identity.txt PASS for the loaded
# build and the current O-L1b files (R/kn_d2b_fit.R, kn_d2b_gate_require; before a submission: hpc/d2b_gate_check.sh); only
# the identity job (hpc/d2b_identity.sh, KN_D2B_IDENTITY_JOB=1) runs without it.
# Rules (PLAN_Ver5/Ver6 section 5): sources only code files of this study; reads no data set, population or fit itself.
.kn_d2b_r <- file.path(Sys.getenv("KN_STUDY"), "R")
source(file.path(.kn_d2b_r, "kn_d2_plugins.R"))
source(file.path(.kn_d2b_r, "kn_d2b_oracle.R"))
source(file.path(.kn_d2b_r, "kn_d2b_fit.R"))

kn_run2_register(kn_d2b_fit_plugin())
