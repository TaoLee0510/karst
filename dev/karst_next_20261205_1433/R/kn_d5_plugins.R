# kn_d5_plugins.R -- registers the L2 fit plug-in (step D6 of karst_next, PLAN_Ver6 11.4 step 2.3b; design/D5_L2.md 10.1).
# This is the file KN_RUN2_PLUGINS names for every L2 array (calibration, pilot, D8 null, gain, crossed and modes):
#   fit: karst   the variants of kn_d5_variants() (R/kn_d5_lib.R): L2-S-cal, L2-S-pilot, L2-S, L2-T-nu5/7/10, their crossings
#                with B7b and O-L2, and the modes variants MM-default, MM-L2-S, MM-L2-T-nu5/7/10
# It sources R/kn_d2_plugins.R as it is (the stage-2 setup: kn_measures, the truth library, E2's functions, the D2 files
# with stage 2's oracle frames and fit call, the simulator library; that file registers D2's plug-in), then the L2 files and
# the copied modes engine, and registers the L2 plug-in under the same key "fit|karst", in place of D2's. The stage-2
# variants are not run by this file: the D8 references (B7b and O-L2 alone in the default arm) run under
# R/kn_d2_plugins.R with lib_d2_oracle, unchanged (hpc/d5_submit.sh ref).
# Library: lib_d5_l2 first in R_LIBS (hpc/d5_submit.sh fixes it); the plug-in stops on any other karst, and unless
# log/gate_d5_identity.txt reads PASS for the loaded build and the current L2 code files (R/kn_d5_lib.R, kn_d5_identity;
# only the identity job and the tests set KN_D5_IDENTITY_JOB=1).
# Rules (PLAN_Ver6 section 5): sources only code files of this study; reads no data set, population or fit itself (the
# runner hands them over through ctx). The simulator code and library are loaded while this file is sourced (by
# R/kn_d2_plugins.R), before the runner's second guard installation.
.kn_d5_r <- file.path(Sys.getenv("KN_STUDY"), "R")
source(file.path(.kn_d5_r, "kn_d2_plugins.R"))
source(file.path(.kn_d5_r, "copied", "multimode", "mm_engine.R"))   # mm_setup, mm_starts, mm_search, ... (unchanged copy; functions only)
source(file.path(.kn_d5_r, "kn_d5_lib.R"))
source(file.path(.kn_d5_r, "kn_d5_modes.R"))
source(file.path(.kn_d5_r, "kn_d5_fit.R"))

kn_run2_register(kn_d5_fit_plugin())
