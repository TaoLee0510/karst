# task_fit.R METHOD BLIND_ID ARM -- one fit of one method on one blind record. Library: the one of the method (config/stages/P0-fit.R). Sees no id, truth, target, split or landscape type.
source(file.path(Sys.getenv("CODE"), "R", "boot.R"))
ua_acc_main({ source(file.path(Sys.getenv("CODE"), "R", "methods.R")); a <- commandArgs(TRUE); if (length(a) != 3L || !a[1L] %in% names(UA_ACC_FITS) || !a[3L] %in% c("D", "O")) ua_acc_stop("usage: METHOD BLIND_ID ARM")
  ua_acc_boot(packages = c("digest", if (a[1L] %in% c("U0", "UAC")) "karst" else c("alfakR", "fields")), old = UA_ACC_FIT_OLD, own = "methods.R", writes = "tmp"); d <- file.path(tempdir(), "alfak_task"); dir.create(d)
  t0 <- proc.time(); r <- ua_acc_fit(a[1L], ua_acc_read_blind(a[2L]), a[3L], d); r$seconds <- (proc.time() - t0)[["elapsed"]]; r$blind_id <- a[2L]; ua_acc_task_result(r, if (nzchar(r$reason)) "scientific_failure" else "ok", r$reason) })
