# kn_l2d_fc_plugins_Ver2.R -- the forecast plug-in of stage 4 of line L2d (step 4.4, code B; design/D2d_STAGE4_r2.md 8.2). This is the file KN_RUN2_PLUGINS names for the stage-4 forecast arrays
# (run by R/kn_l2d_fc_task_Ver2.R). As R/kn_l1e_fc_plugins.R it registers ONE plug-in, kind "forecast", method "karst":
#   p <- kn_e2_forecast_fit_plugin("karst"); p$variants <- c("F-L2d-U2", "F-L2d-U0"); p$code_files extended by R/kn_l2d_fc_lib_Ver2.R and R/kn_l1e_fc_lib.R.
# p$run is package E's own function, untouched: the engine call is package E's code (alfakR::predict_evo, ABM, 5 replicates, seeds E1|forecast_abm|<data set id>|i).
# The plug-in reads nothing itself (the runner passes the fit records). It needs `karst` for nothing: the engine reads the map's k and mean and the parent only (N 8.2, "record read").
# Libraries: as package E's KARST forecast arrays (the image's alfakR f93b2d2 first; no stage library lib_l2d_form, lib_l2d_rate*, lib_l2d_engine*; --cleanenv).
.kl2f_r <- file.path(Sys.getenv("KN_STUDY"), "R")
source(file.path(.kl2f_r, "kn_run2_truth_lib.R"))       # copied one-step neighbour and scoring-node helpers (definitions only)
source(file.path(.kl2f_r, "kn_e2_lib.R"))
source(file.path(.kl2f_r, "kn_e2_forecast.R"))
if (!exists("KL2F", inherits = FALSE)) source(file.path(.kl2f_r, "kn_l2d_fc_lib_Ver2.R"))

kn_l2d_fc_forecast_plugin <- function() {
  p <- kn_e2_forecast_fit_plugin("karst")
  p$variants <- c("F-L2d-U2", "F-L2d-U0")
  p$code_files <- unique(c(p$code_files, "R/kn_l2d_fc_lib_Ver2.R", "R/kn_l1e_fc_lib.R"))
  p
}
kn_run2_register(kn_l2d_fc_forecast_plugin())
