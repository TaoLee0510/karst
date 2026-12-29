# kn_ua_m2_names.R -- line UA, module M2: a count by file name, made by the main session before the freeze (remark R-a of log/UA_M2.6_recheck.md). Not part of the code list.
# For every data set of the map frame: do the U3 fit records exist at both rates? No U3 record is opened. Where one is missing, the default fits and the truth object say whether both forms were tried
# (own: valid truth and both default fits ok; coupled: all). Prints counts and data set names only.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
source(file.path(KN_STUDY, "R", "kn_ua_m2_lib_Ver2.R"))
kum_load(KN_STUDY)
for (f in c("R/kn_ua_m2_run_Ver2.R", "R/kn_ua_m2_tables_Ver2.R")) sys.source(file.path(KN_STUDY, f), globalenv())
kub22_guard_on(KN_STUDY)
kn_split_guard_start(tables_dir = file.path(KN_STUDY, "design", "tables"))
M <- kum_map_frame(KN_STUDY)
for (p in c("own", "cpl")) {
  x <- M[[p]]
  f <- lapply(c("true", "default"), function(fit) vapply(seq_len(nrow(x)), function(i) kum_g3_file(KN_STUDY, p == "cpl", x$rate_id[i], x$dataset_id[i], fit), ""))
  there <- do.call(cbind, lapply(f, file.exists))
  cat("##", p, ":", nrow(x), "data sets of the map frame\n")
  print(table(set = x$set, `U3 records` = rowSums(there)))
  miss <- which(rowSums(there) < 2L)
  if (!length(miss)) next
  cells <- if (p == "own") kl2g_read_plain(file.path(KN_STUDY, KAX$cells)) else NULL
  st <- do.call(rbind, lapply(miss, function(i) {
    s <- vapply(c("oracle", "default"), function(a) kum_map_fit(kn_run2_out_file(kl2g_abs(x$fit_root[i], KN_STUDY), list(kind = "fit", method = "karst", rate_id = x$rate_id[i], row_id = x[[paste0("fit_", a)]][i])),
                                                               x$dataset_id[i], a, if (p == "cpl") KAX$cpl_variant else "default")$status, "")
    tr <- kus_read_completed(file.path(kl2g_abs(x$truth_root[i], KN_STUDY), "truths", "truth", x$rate_id[i], paste0(x$dataset_id[i], "__truth.rds")))
    ok <- !is.null(tr) && identical(as.character(tr$rec$status), "ok") && !is.null(tr$rec$truth)
    v <- ok && isTRUE(tr$rec$truth$truth_valid)
    if (v && p == "own") v <- isTRUE(kd4_join_truth_cells(data.frame(condition_id = x$condition_id[i], design_id = x$design_id[i], generator = x$generator[i], rate_level = x$rate_id[i], truth_valid = TRUE,
                                                                     stringsAsFactors = FALSE), cells)$truth_valid)
    data.frame(set = x$set[i], u0_true = s[[1L]], u0_default = s[[2L]], truth_valid = v, tried = p == "cpl" || (v && all(s == "ok")), stringsAsFactors = FALSE)
  }))
  cat("rows without both U3 records, by the state of the default fits and the truth\n")
  print(as.data.frame(table(st), stringsAsFactors = FALSE)[table(st) > 0, ])
  cat("of these tried with both forms (a stop):", sum(st$tried), "\n")
}
