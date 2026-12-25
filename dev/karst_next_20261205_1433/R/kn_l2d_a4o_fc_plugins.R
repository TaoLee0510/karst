# L2D-A4o change (begin; replaces lines 1-7 of the original)
# kn_l2d_a4o_fc_plugins.R -- the forecast plug-ins of stage 1 of amendment 4 (line L2d, PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 6.3).
# A MARKED COPY of R/kn_l2d_s6_fc_plugins.R (sha256 ca5ccf88ef069fc6278c482483daca5c060d5c4203c01a4a7f0089ba1ef08baa). Every change is marked `L2D-A4o change`; every other line is the original's.
# This is the file KN_RUN2_PLUGINS names for every forecast array of stage 1 (run by R/kn_l2d_a4o_fc_task.R). It registers three plug-ins, kind "forecast":
#   karst       the four forms F-L2d-U1, F-L2d-U3, F-L2d-U4a, F-L2d-U4b;  alfak-dev and alfak-main   variant "none" (package E's), for the rows of step 1.1 that need a forecast.
# p$run is package E's own function, untouched: the engine call is package E's code (alfakR::predict_evo, ABM, 5 replicates, seeds E1|forecast_abm|<data set id>|i), under the pinned engine library.
# L2D-A4o change (end)
# The plug-in reads nothing itself (the runner passes the fit records). It needs `karst` for nothing: the engine reads the map's k and mean and the parent only (N 8.2, "record read").
# Libraries: as package E's KARST forecast arrays (the image's alfakR f93b2d2 first; no stage library lib_l2d_form, lib_l2d_rate*, lib_l2d_engine*; --cleanenv).
.kl2f_r <- file.path(Sys.getenv("KN_STUDY"), "R")
source(file.path(.kl2f_r, "kn_run2_truth_lib.R"))       # copied one-step neighbour and scoring-node helpers (definitions only)
source(file.path(.kl2f_r, "kn_e2_lib.R"))
source(file.path(.kl2f_r, "kn_e2_forecast.R"))
if (!exists("KL2F", inherits = FALSE)) source(file.path(.kl2f_r, "kn_l2d_a4o_fc_lib.R"))   # L2D-A4o change

# L2D-A4o change (begin; replaces lines 16-22 of the original)
kn_l2d_a4o_fc_forecast_plugin <- function(method) {
  p <- kn_e2_forecast_fit_plugin(method)
  p$variants <- if (method == "karst") KL2F$fc_variants else "none"
  p$code_files <- unique(c(p$code_files, "R/kn_l2d_a4o_fc_lib.R", "R/kn_l1e_fc_lib.R"))
  p
}
for (.m in c("karst", KL2F$alfak_methods)) kn_run2_register(kn_l2d_a4o_fc_forecast_plugin(.m))
# L2D-A4o change (end)
