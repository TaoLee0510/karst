source(file.path(Sys.getenv("CODE"), "R", "boot.R"))
ua_acc_main({ ua_acc_boot(writes = "tmp"); a <- commandArgs(TRUE)
  switch(a[1L], ok = ua_acc_task_result(list(seed = ua_acc_seed(paste0("toy|", a[2L])), lib = find.package("karst"))), none = ua_acc_task_result(NULL, "no map", "toy"), stop = ua_acc_stop("a defect"), memory = ua_acc_stop("cannot allocate", "resource"), forgets = NULL) })
