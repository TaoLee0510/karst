# L2D-A4n change (begin; new header; the original's header follows)
# kn_l2d_a4n_fc_plugins.R -- the forecast plug-ins of part b of step 3.1 (line L2d, Amendment 4).
# A MARKED COPY of R/kn_l2d_a4c_fc_plugins.R (sha256 25939665d515bef8473821b9da669d7fb66bc1fe74351b887715abe7f21123bf). Every changed line is marked `L2D-A4n change`; every other line is the original's.
# This is the file KN_RUN2_PLUGINS names for every forecast array of this step (run by R/kn_l2d_a4n_fc_task.R): karst (U0 to U4b), alfak-dev, alfak-main, ref_neutral and ref_true_landscape.
# L2D-A4n change (end)
# L2D-A4c change (begin; new header; the original's header follows)
# kn_l2d_a4c_fc_plugins.R -- the forecast plug-ins of stage 2 of amendment 4 (line L2d, PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 6.3).
# A MARKED COPY of R/kn_l2d_cpl_fc_plugins_Ver3.R (sha256 2627c605f17f5225c4234f52d1f36e8c78997425bb938776b61e0d53aaaec194). Every changed line or block is marked `L2D-A4c change`; every other line is the original's.
# This is the file KN_RUN2_PLUGINS names for every forecast array of stage 2 (run by R/kn_l2d_a4c_fc_task.R). It registers kind "forecast": karst (the six forms), alfak-dev and alfak-main (variant none,
# package E's plug-ins as R/kn_l2d_a4o_fc_plugins.R registers them), ref_neutral, and ref_true_landscape (the task script refuses it while the settings say make_T = FALSE).
# L2D-A4c change (end)
# L2D_C.F3 (begin; replaces lines 1-6 of the original; header)
# kn_l2d_cpl_fc_plugins.R -- the forecast plug-ins of stage C of line L2d (step C.F3; design/D2d_COUPLING_FC_r4.md (sha256 729bae6a1673bcb300721c178d30c513ff9a2138d58ac6e8a445994955907ac2) 3.1, 3.3, 7).
# A MARKED COPY of R/kn_l2d_s6_fc_plugins.R (stage 6's, sha256 ca5ccf88ef069fc6278c482483daca5c060d5c4203c01a4a7f0089ba1ef08baa, the version in code_set_s6_v6.txt). Every change is marked `L2D_C.F3`; every other line is the original's.
# This is the file KN_RUN2_PLUGINS names for the stage-C forecast arrays (run by R/kn_l2d_cpl_fc_task.R). It registers THREE plug-ins of kind "forecast", all package E's own with the `run` untouched: method "karst" (the forecast of a
# fit; only `variants` and `code_files` change), and the two references "ref_true_landscape" and "ref_neutral" (only `code_files` change: they name the PATCHED landscape code, so that the hashes name it).
# The loading order of note 3.1: for a reference task the PATCHED landscape code (the copy lib_l2d_cpl_code, patched for family 11) and ITS library (lib_l2d_cpl_rvsim) are loaded FIRST, then package E's files. kn_e2_load_sim() of package E
# returns at once when rv_landscape_parts and rv_landscape_parts_cpp already exist, so package E's own call, if it ever runs, loads nothing. A reference task is refused here when package E's code was loaded before this file
# (then the unpatched evaluator could already be in place), and rv_load_simulators() itself refuses a library built from other sources. A forecast of a FIT never has truth code in its session.
# L2D_C.F3 (end)
# L2D_C.F4_fix: kn_l2d_cpl_fc_plugins_Ver3.R is the fix round of kn_l2d_cpl_fc_plugins.R (the first version stays); the only changes are the Ver2 names of the library file it sources and names in its code files.   # L2D_C.F4_fix2
# p$run is package E's own function, untouched: the engine call is package E's code (alfakR::predict_evo, ABM, 5 replicates, seeds E1|forecast_abm|<data set id>|i).
# The plug-in reads nothing itself (the runner passes the fit records). It needs `karst` for nothing: the engine reads the map's k and mean and the parent only (N 8.2, "record read").
# Libraries: as package E's KARST forecast arrays (the image's alfakR f93b2d2 first; no stage library lib_l2d_form, lib_l2d_rate*, lib_l2d_engine*; --cleanenv).
.kl2f_r <- file.path(Sys.getenv("KN_STUDY"), "R")
# L2D_C.F3 (begin; inserted before line 11 of the original; the patched code and its library first)
# L2D_C.F3: the patched landscape code and its library, loaded before package E's files, for the two references only (note 3.1)
.kl2f_is_ref <- Sys.getenv("KN_RUN2_KIND") == "forecast" && Sys.getenv("KN_RUN2_METHOD") %in% c("ref_neutral", "ref_true_landscape")
if (.kl2f_is_ref || Sys.getenv("KN_E2_LOAD_SIM") == "1") {
  if (exists("rv_landscape_parts", mode = "function") || exists("rv_landscape_parts_cpp", mode = "function") || exists("kn_e2_load_sim", mode = "function"))
    stop("kn_l2d_a4n_fc_plugins.R: package E's code (or a landscape evaluator) was loaded before the patched code: the references of stage C load the patched code first (note 3.1)", call. = FALSE)   # L2D-A4c change   # L2D-A4n change
  .kl2f_code <- Sys.getenv("KN_CPL_CODE", file.path(Sys.getenv("KN_STUDY"), "lib_l2d_cpl_code"))
  if (!file.exists(file.path(.kl2f_code, "BUILD.tsv")) || basename(normalizePath(.kl2f_code)) != "lib_l2d_cpl_code")
    stop("kn_l2d_a4n_fc_plugins.R: the patched landscape code lib_l2d_cpl_code (with its BUILD.tsv) is missing: ", .kl2f_code, call. = FALSE)   # L2D-A4c change   # L2D-A4n change
  if (basename(Sys.getenv("RVSIM_LIB")) != "lib_l2d_cpl_rvsim")
    stop("kn_l2d_a4n_fc_plugins.R: a reference of stage C runs with the patched library lib_l2d_cpl_rvsim (RVSIM_LIB), not with ", Sys.getenv("RVSIM_LIB"), call. = FALSE)   # L2D-A4c change   # L2D-A4n change
  .kl2f_code <- normalizePath(.kl2f_code)
  Sys.setenv(ROUND_HOME = .kl2f_code)
  source(file.path(.kl2f_code, "sim", "sim_api.R"))
  source(file.path(.kl2f_code, "sim", "landscape", "kn_landscape.R"))
  rv_load_simulators()
  if (!exists("rv_cpl_parts_cpp", mode = "function")) stop("kn_l2d_a4n_fc_plugins.R: the loaded simulators are not the patched ones (no rv_cpl_parts_cpp)", call. = FALSE)   # L2D-A4c change   # L2D-A4n change
}   # L2D_C.F3
# L2D_C.F3 (end)
source(file.path(.kl2f_r, "kn_run2_truth_lib.R"))       # copied one-step neighbour and scoring-node helpers (definitions only)
source(file.path(.kl2f_r, "kn_e2_lib.R"))
source(file.path(.kl2f_r, "kn_e2_forecast.R"))
# L2D_C.F3 (begin; replaces lines 14-22 of the original; the plug-ins of stage C)
if (!exists("kn_a4n_fc_table", mode = "function")) source(file.path(.kl2f_r, "kn_l2d_a4n_fc_lib.R"))   # L2D-A4n change
# L2D_C.F3
kn_l2d_cpl_fc_forecast_plugin <- function() {   # L2D_C.F3
  p <- kn_e2_forecast_fit_plugin("karst")   # L2D_C.F3
  p$variants <- KL2F$fc_variants   # L2D_C.F3
  p$code_files <- unique(c(p$code_files, "R/kn_l2d_a4n_fc_lib.R", "R/kn_l2d_a4n_settings.R", "R/kn_l2d_a4n_fit_settings.R", "R/kn_l2d_a4c_fc_lib.R", "R/kn_l2d_a4c_settings.R", "R/kn_l2d_a4c_settings_Ver2.R", "R/kn_l2d_a4c_tasks.R", "R/kn_l2d_a4o_fc_lib.R", "R/kn_l1e_fc_lib.R"))   # L2D-A4c change   # L2D-A4n change
  p   # L2D_C.F3
}   # L2D_C.F3
kn_run2_register(kn_l2d_cpl_fc_forecast_plugin())   # L2D_C.F3
# L2D-A4c change (begin; the alfak members: as R/kn_l2d_a4o_fc_plugins.R)
kn_l2d_a4c_fc_alfak_plugin <- function(method) {
  p <- kn_e2_forecast_fit_plugin(method)
  p$variants <- "none"
  p$code_files <- unique(c(p$code_files, "R/kn_l2d_a4n_fc_lib.R", "R/kn_l2d_a4n_settings.R", "R/kn_l2d_a4n_fit_settings.R", "R/kn_l2d_a4c_fc_lib.R", "R/kn_l2d_a4c_settings.R", "R/kn_l2d_a4c_settings_Ver2.R", "R/kn_l2d_a4c_tasks.R", "R/kn_l2d_a4o_fc_lib.R", "R/kn_l1e_fc_lib.R"))   # L2D-A4n change
  p
}
for (.kl2f_m in KL2F$alfak_methods) kn_run2_register(kn_l2d_a4c_fc_alfak_plugin(.kl2f_m))
# L2D-A4c change (end)
# L2D_C.F3 (begin; the two references: package E's plug-ins, only their code_files name the patched files)
kn_l2d_cpl_fc_ref_plugin <- function(method) {
  p <- kn_e2_forecast_ref_plugin(method)
  p$code_files <- unique(c(setdiff(p$code_files, c("landscape/code/sim/sim_api.R", "landscape/code/sim/landscape/kn_landscape.R", "landscape/code/sim/landscape/landscape.R")),
                           "lib_l2d_cpl_code/sim/sim_api.R", "lib_l2d_cpl_code/sim/landscape/kn_landscape.R", "lib_l2d_cpl_code/sim/landscape/landscape.R", "lib_l2d_cpl_code/BUILD.tsv",
                           "R/kn_l2d_a4n_fc_lib.R", "R/kn_l2d_a4n_settings.R", "R/kn_l2d_a4n_fit_settings.R", "R/kn_l2d_a4c_fc_lib.R", "R/kn_l2d_a4c_settings.R", "R/kn_l2d_a4c_settings_Ver2.R", "R/kn_l2d_a4c_tasks.R", "R/kn_l2d_a4o_fc_lib.R", "R/kn_l1e_fc_lib.R"))   # L2D-A4c change   # L2D-A4n change
  p   # L2D_C.F3
}   # L2D_C.F3
for (.kl2f_m in c("ref_neutral", "ref_true_landscape")) kn_run2_register(kn_l2d_cpl_fc_ref_plugin(.kl2f_m))
# L2D_C.F3 (end)
# L2D_C.F3 (end)
