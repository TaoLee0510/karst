# kn_l1e_fc_plugins.R -- the forecast plug-in of stage F (step F.3; design/D1e_FORECAST.md 5). This is the file KN_RUN2_PLUGINS names for the stage F
# forecast arrays (run by R/kn_l1e_fc_task.R). It registers ONE plug-in, kind "forecast", method "karst":
#   p <- kn_e2_forecast_fit_plugin("karst"); p$variants <- KL1F$fc_variants; p$code_files extended by the stage F library.
# p$run is E2's own function, untouched: the engine call is E2's code (alfakR::predict_evo, ABM, 5 replicates, seeds E1|forecast_abm|<data set id>|i).
# Package E's files are sourced, never edited. The plug-in reads nothing itself (the runner passes the fits).
# Libraries: as package E's KARST forecast arrays (the image's alfakR f93b2d2 first; no alfak-main library; --cleanenv).
.kl1f_r <- file.path(Sys.getenv("KN_STUDY"), "R")
source(file.path(.kl1f_r, "kn_run2_truth_lib.R"))       # copied one-step neighbour and scoring-node helpers (definitions only)
source(file.path(.kl1f_r, "kn_e2_lib.R"))
source(file.path(.kl1f_r, "kn_e2_forecast.R"))
if (!exists("KL1F", inherits = FALSE)) source(file.path(.kl1f_r, "kn_l1e_fc_lib.R"))

kn_l1e_fc_forecast_plugin <- function() {
  p <- kn_e2_forecast_fit_plugin("karst")
  p$variants <- KL1F$fc_variants
  p$code_files <- unique(c(p$code_files, "R/kn_l1e_fc_lib.R"))
  p
}
kn_run2_register(kn_l1e_fc_forecast_plugin())
