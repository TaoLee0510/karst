# task_blind.R LIST BLIND_ID -- the blind record of one data set of a frozen list (E or stress). Reads the data set file only. Library: the baseline build (its domain rule).
source(file.path(Sys.getenv("CODE"), "R", "boot.R"))
ua_acc_main({ source(file.path(Sys.getenv("CODE"), "R", "generate.R")); ua_acc_boot(packages = c("digest", "karst"), old = UA_ACC_GEN_OLD, own = c("generate.R", "designs.R"), writes = "tmp"); a <- commandArgs(TRUE)
  e <- ua_acc_read_tsv(file.path(Sys.getenv("RUN"), "manifest", "freeze", paste0(a[1L], ".tsv"))); r <- e[ua_acc_blind_id(e$dataset_id) == a[2L], ][1L, ]; if (is.na(r$dataset_id)) ua_acc_stop("no such data set in the list", "missing_input")
  b <- UA_ACC_RATES[[r$rate_id]]; if (is.null(b)) ua_acc_stop("an unknown rate"); ua_acc_task_result(ua_acc_blind_record(ua_acc_read_dataset(r), b)) })
