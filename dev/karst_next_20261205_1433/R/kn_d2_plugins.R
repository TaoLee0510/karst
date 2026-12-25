# kn_d2_plugins.R -- registers the oracle fit plug-in of package D (step D2). This is the file KN_RUN2_PLUGINS names
# for the oracle fit arrays (D4-fit, and E4's B7b fits):
#   fit: karst   variants O-L1, O-L2, O-L3, O-L4, O-all, each with and without B7b, and B7b
# The default fits are E2's (R/kn_e2_plugins.R); this file registers no "default" variant and no other method or kind.
# Environment: KN_STUDY (set by the runner), RVSIM_LIB (the simulator library: the landscape evaluator gives the truth).
# Library: R_LIBS (hpc/run2_submit.sh --lib; hpc/run2_array_task.sh: KN_RUN2_LIBS) must put the D2 oracle build of karst
# first (lib_d2_oracle, made by hpc/d2_build.sh); the plug-in stops with a defect on any other karst, and unless the
# identity check passed for exactly that library with a reference library (log/gate_d2_identity.txt, written by
# hpc/d2_identity.sh; R/kn_d2_lib.R, kn_d2_identity). The same checks run when the code hash of an array is taken, so
# an array without a passed identity check is refused at its submission (version 2, D3 F3).
# Rules (PLAN_Ver5 5): the plug-in sources only code files of this study and reads no data set, population or fit
# itself; the simulator code and library are loaded here, while the file is sourced (before the runner's second guard
# installation). The files sourced from E2 define functions only (the E2 plug-ins are registered by kn_e2_plugins.R).
.kn_d2_r <- file.path(Sys.getenv("KN_STUDY"), "R")
source(file.path(.kn_d2_r, "kn_measures.R"))            # km_* (the truth object's checks, edges and theta)
source(file.path(.kn_d2_r, "kn_run2_truth_lib.R"))      # kn_run2_truth_object, the copied node helpers, viability, true rate
source(file.path(.kn_d2_r, "kn_e2_lib.R"))              # KE2, kn_e2_defect, kn_e2_subseed, kn_e2_Rd, kn_e2_load_sim
source(file.path(.kn_d2_r, "kn_e2_fit.R"))              # kn_e2_run_karst (the fit itself, extended in kn_d2_fit.R), kn_e2_counts_times, kn_e2_predict_karst
source(file.path(.kn_d2_r, "kn_d2_lib.R"))
source(file.path(.kn_d2_r, "kn_d2_oracle.R"))
source(file.path(.kn_d2_r, "kn_d2_fit.R"))
kn_e2_load_sim()

kn_run2_register(kn_d2_fit_plugin())
