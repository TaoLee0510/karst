# L2D-S6 change (begin; replaces lines 1-3 of the original)
# kn_l2d_s6_fc_plugins.R -- the forecast plug-in of stage 6 of line L2d (step 6.4, code B; design/D2d_U3U4_r2.md (sha256 083f41fe2e9c026d210a9c741d7444028872b622a2863ffdbf9e3ca7a4fdcb27) 15.2, 15.3). A MARKED COPY of
# R/kn_l2d_fc_plugins_Ver2.R (stage 4's, sha256 134b65154afbbe558e7ee626d118f83303dcf5ce2d46ccca9564c07eadcfb804, the version in force). Every change is marked `L2D-S6 change`; every other line is the original's. This is the file
# KN_RUN2_PLUGINS names for the stage-6 forecast arrays (run by R/kn_l2d_s6_fc_task.R). As R/kn_l1e_fc_plugins.R it registers ONE plug-in, kind "forecast", method "karst":
#   p <- kn_e2_forecast_fit_plugin("karst"); p$variants <- KL2F$fc_variants (F-L2d-U3, F-L2d-U4a, F-L2d-U4b, F-L2d-U3-xb, F-L2d-U4a-xb, F-L2d-U4b-xb, F-L2d-U0); p$code_files extended by R/kn_l2d_s6_fc_lib.R and R/kn_l1e_fc_lib.R.
# L2D-S6 change (end)
# p$run is package E's own function, untouched: the engine call is package E's code (alfakR::predict_evo, ABM, 5 replicates, seeds E1|forecast_abm|<data set id>|i).
# The plug-in reads nothing itself (the runner passes the fit records). It needs `karst` for nothing: the engine reads the map's k and mean and the parent only (N 8.2, "record read").
# Libraries: as package E's KARST forecast arrays (the image's alfakR f93b2d2 first; no stage library lib_l2d_form, lib_l2d_rate*, lib_l2d_engine*; --cleanenv).
.kl2f_r <- file.path(Sys.getenv("KN_STUDY"), "R")
source(file.path(.kl2f_r, "kn_run2_truth_lib.R"))       # copied one-step neighbour and scoring-node helpers (definitions only)
source(file.path(.kl2f_r, "kn_e2_lib.R"))
source(file.path(.kl2f_r, "kn_e2_forecast.R"))
if (!exists("KL2F", inherits = FALSE)) source(file.path(.kl2f_r, "kn_l2d_s6_fc_lib.R"))   # L2D-S6 change

kn_l2d_s6_fc_forecast_plugin <- function() {   # L2D-S6 change
  p <- kn_e2_forecast_fit_plugin("karst")
  p$variants <- KL2F$fc_variants   # L2D-S6 change
  p$code_files <- unique(c(p$code_files, "R/kn_l2d_s6_fc_lib.R", "R/kn_l1e_fc_lib.R"))   # L2D-S6 change
  p
}
kn_run2_register(kn_l2d_s6_fc_forecast_plugin())   # L2D-S6 change
