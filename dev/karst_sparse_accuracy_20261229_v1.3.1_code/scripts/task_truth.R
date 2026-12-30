# task_truth.R LIST BLIND_ID -- the truth record of one data set: true rates on the benchmark, the reference set, the future populations. Reads the data set and its population; loads the simulator that made them.
source(file.path(Sys.getenv("CODE"), "R", "boot.R"))
ua_acc_main({ source(file.path(Sys.getenv("CODE"), "R", "generate.R")); a <- commandArgs(TRUE)
  e <- ua_acc_read_tsv(file.path(Sys.getenv("RUN"), "manifest", "freeze", paste0(a[1L], ".tsv"))); r <- e[ua_acc_blind_id(e$dataset_id) == a[2L], ][1L, ]; if (is.na(r$dataset_id)) ua_acc_stop("no such data set in the list", "missing_input")
  ua_acc_boot(packages = "digest", old = UA_ACC_GEN_OLD, own = c("generate.R", "designs.R"), writes = "tmp", sim = ua_acc_sim_kind(r$root))
  f <- ua_acc_data_file(r, "populations"); ua_acc_assert_read(f); if (!file.exists(f)) ua_acc_stop("a population file is missing", "missing_input"); d <- ua_acc_read_dataset(r); p <- readRDS(f); x <- ua_acc_truth_record(d, p, r)
  if (!isTRUE(all.equal(x$beta_own, UA_ACC_RATES[[r$rate_id]], tolerance = 1e-12))) ua_acc_stop("the population's rate is not that of the list"); x$population_sha256 <- ua_acc_sha256(f); ua_acc_task_result(x) })
