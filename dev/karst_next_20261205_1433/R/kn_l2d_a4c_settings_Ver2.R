# kn_l2d_a4c_settings_Ver2.R -- the R settings block of stage 2 of amendment 4 (line L2d), second version (fix round L2D_A4_2.1a_fix).
# L2D-A4c fix1: the first block, R/kn_l2d_a4c_settings.R, is sourced UNCHANGED and stays in force (part b sources it too). This file only ADDS values; it changes none.
# Definitions only: it runs nothing and reads no data. Sourcing it twice is harmless.

if (!exists("KL2A4C", inherits = FALSE)) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4c_settings.R"))

# M2: the exit codes (128 + signal number) of a failed_crash that may stay in the 5 percent share: the process was killed by one of these signals. Every other failed_crash, a
# missing or unreadable code included, is a stop. SIGTERM (143) is not in the list.
KL2A4C$crash_signal_codes <- c(SIGILL = 132L, SIGABRT = 134L, SIGBUS = 135L, SIGFPE = 136L, SIGKILL = 137L, SIGSEGV = 139L)
# S3: the named causes of a recorded error of alfak (regular expressions on the message of the run record); any other message is listed by itself under `other`.
KL2A4C$error_causes <- c("no usable map" = "fit has no map|map empty or not finite|no frequent karyotype", "no start cell" = "no start cell on the map")
# S3: the forecast messages that mean the forecast failed because of its fit
KL2A4C$fit_failure_re <- "^(fit failed|fit has no map|map empty or not finite|no start cell on the map)"
# S5: the recorded outcomes of a data set that cannot carry any forecast (an N without a forecast is an outcome only with the same outcome in the data set's stored T record)
KL2A4C$n_unusable <- "data set unusable: a training day has no cells"
KL2A4C$n_start_fitness <- "start mean fitness not positive"
