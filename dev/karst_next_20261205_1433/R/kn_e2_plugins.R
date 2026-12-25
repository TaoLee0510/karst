# kn_e2_plugins.R -- registers the real method plug-ins of stage 2 (step E2). This is the file KN_RUN2_PLUGINS names.
#   fit:      karst, alfak-dev, alfak-main                              (variant default)
#   forecast: karst, alfak-dev, alfak-main                              (variants none, R_fit, R_forecast, B7b)
#             ref_neutral, ref_true_landscape                           (variant none; need the truth)
# Oracle variants of the fits (O-*, B7b fits) are D2's plug-ins, not here: this file's fit plug-ins list `default` only.
# Environment: KN_STUDY (set by the runner). Libraries come from R_LIBS (hpc/run2_array_task.sh: KN_RUN2_LIBS):
#   fit karst        the karst 1.1.4 rc library (karst_db9893c: as_alfak(seed =)); karst_50e5889 also runs (seed by set.seed)
#   fit alfak-dev    the image's alfakR (f93b2d2)
#   fit alfak-main   the alfak-main library (4ad82b0) FIRST, then the image's; the plug-in stops if the signature is not 4ad82b0's
#   forecast         the image's alfakR (f93b2d2): the engine of the expansion, for every method
# Rules (PLAN_Ver5 5): the plug-in sources only code files of this study and reads no data set, population or fit itself; the
# simulator code and library are loaded here, while the file is sourced (before the runner's second guard installation), and only
# for the true-landscape references.
.kn_e2_r <- file.path(Sys.getenv("KN_STUDY"), "R")
source(file.path(.kn_e2_r, "kn_run2_truth_lib.R"))     # copied one-step neighbour and scoring-node helpers; kn_run2_viable
source(file.path(.kn_e2_r, "kn_e2_lib.R"))
source(file.path(.kn_e2_r, "kn_e2_fit.R"))
source(file.path(.kn_e2_r, "kn_e2_forecast.R"))
if (Sys.getenv("KN_RUN2_KIND") == "forecast" && Sys.getenv("KN_RUN2_METHOD") %in% c("ref_neutral", "ref_true_landscape") || Sys.getenv("KN_E2_LOAD_SIM") == "1") kn_e2_load_sim()

for (m in KR2$fit_methods) kn_run2_register(kn_e2_fit_plugin(m))
for (m in KR2$fit_methods) kn_run2_register(kn_e2_forecast_fit_plugin(m))
for (m in KR2$references) kn_run2_register(kn_e2_forecast_ref_plugin(m))
