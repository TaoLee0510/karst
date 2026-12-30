# task_forecast.R SOURCE BLIND_ID ARM -- the forecasts of the maps of one fit (SOURCE U0, UAC, AD, AM), of the constant map (N0, with no change NC), or of the informed references (REF; reads the truth record). Library: alfak-dev, the one engine for all.
source(file.path(Sys.getenv("CODE"), "R", "boot.R"))
ua_acc_main({ source(file.path(Sys.getenv("CODE"), "R", "methods.R")); a <- commandArgs(TRUE); if (length(a) != 3L || !a[1L] %in% c(names(UA_ACC_FITS), "N0", "REF") || !a[3L] %in% c("D", "O")) ua_acc_stop("usage: SOURCE BLIND_ID ARM")
  ua_acc_boot(packages = c("digest", "alfakR"), old = UA_ACC_FC_OLD, own = "methods.R", writes = "tmp"); b <- ua_acc_read_blind(a[2L]); run <- Sys.getenv("RUN")
  get <- function(f) { if (!file.exists(f)) ua_acc_stop("an input record is missing", "missing_input"); readRDS(f)$value }
  o <- if (a[1L] == "REF") ua_acc_references(get(file.path(run, "truth", paste0(a[2L], ".rds"))), b, a[3L]) else ua_acc_forecasts(a[1L], b, a[3L], if (a[1L] == "N0") NULL else get(file.path(run, "fits", a[1L], a[3L], paste0(a[2L], ".rds"))))
  s <- unique(unlist(lapply(o, `[[`, "status"))); ua_acc_task_result(list(format = "acc131_forecast_1", source = a[1L], blind_id = a[2L], arm = a[3L], forecasts = o), if (all(s == "ok")) "ok" else "scientific_failure", paste(setdiff(s, "ok"), collapse = "; ")) })
