# kn_l2d_a4n_states.R -- the state count (job 4 of the rows work) on the new label (line L2d, Amendment 4, step 3.1, part b). A new file: it sets up as R/kn_l2d_a4_unit_states_Ver2.R does, with
# R/kn_l2d_a4n_units_settings.R in the place of stage 2's settings, and calls that file's kl2as_main() UNCHANGED. It prints counts and named causes only, never a score.
#   Rscript R/kn_l2d_a4n_states.R --l2d-root DIR --units-tag uN --table TABLE --states-tag sN
local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_a4n_states.R")) {
    options(warn = -1)                                                        # a warning's text may hold a value
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_a4_units_lib_Ver2.R", "kn_l2d_a4_units_own_Ver2.R",
                "kn_l2d_a4_score_lib_Ver3.R", "kn_l2d_a4n_units_settings.R", "kn_l2d_a4_unit_states_Ver2.R"))
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    st <- tryCatch(kl2as_main(), error = function(e) e)                                # (3) the split guard starts inside, as the last setup step
    if (inherits(st, "error")) {
      code <- if (inherits(st, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else if (!is.null(st$exit)) st$exit else 1L
      message("kn_l2d_a4n_states: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(st))
      quit(status = code)
    }
    quit(status = st)
  }
})
