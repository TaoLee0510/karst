# Ver3 (Ver2 stopped at the printing of its last table). Ver2 of R/kn_ua_m2_names.R: the number of bg-G landscapes in the stage-1 table is 11, not 9 (rows with an invalid truth are in that table); the names of the tried data sets' landscapes are counted.
# kn_ua_m2_names_Ver3.R -- line UA, module M2: counts by file name and a dry run of the main table step, made by the main session before the freeze (remark R-a of log/UA_M2.6_recheck.md).
# Not part of the code list. Writes nothing. No U3 record is opened (existence and the sha256 line of its completed file only). Prints counts only.
#   Rscript R/kn_ua_m2_names_Ver3.R map | tables
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
source(file.path(KN_STUDY, "R", "kn_ua_m2_lib_Ver2.R"))
kum_load(KN_STUDY)
for (f in c("R/kn_ua_m2_run_Ver2.R", "R/kn_ua_m2_tables_Ver2.R")) sys.source(file.path(KN_STUDY, f), globalenv())
what <- commandArgs(trailingOnly = TRUE)[1L]
libs <- kub22_libs(KN_STUDY)
kub22_guard_on(KN_STUDY)
kn_split_guard_start(tables_dir = file.path(KN_STUDY, "design", "tables"))
table_bases <- c(own_pool3 = 23L, cpl_old15 = 15L, `bg-G` = 11L, `bg-MG` = 12L)
if (identical(what, "tables")) {
  # the main table step as it is, but: no gate, nothing written, the landscapes of the stage-1 table as counted above
  kum_start <- function(study, root) "main"
  kub22_write_tables <- function(study, root, which, tables, rows, lines) {
    cat("## tables that would be written (rows; tasks)\n")
    for (n in names(tables)) cat(sprintf("%-40s %6d %s\n", n, nrow(tables[[n]]), if (n %in% names(rows)) rows[[n]] else "-"))
    cat("## lines\n"); print(lines)
    invisible(TRUE)
  }
  e <- kum_expected(); e$map_bases <- table_bases
  kum_make_tables(KN_STUDY, file.path(KN_STUDY, "results_hpc", "ua", "ua_s3m2_29990101"), "main", libs, expected = e)
} else {
  M <- kum_map_frame(KN_STUDY, table_bases)
  cells <- kl2g_read_plain(file.path(KN_STUDY, KAX$cells))
  for (p in c("own", "cpl")) {
    x <- M[[p]]
    f <- lapply(c("true", "default"), function(fit) vapply(seq_len(nrow(x)), function(i) kum_g3_file(KN_STUDY, p == "cpl", x$rate_id[i], x$dataset_id[i], fit), ""))
    there <- rowSums(do.call(cbind, lapply(f, file.exists)))
    cat("##", p, ":", nrow(x), "data sets of the map frame, at how many rates a U3 record exists\n")
    print(table(set = x$set, `U3 records` = there))
    st <- do.call(rbind, lapply(seq_len(nrow(x)), function(i) {
      if (p == "cpl" && there[i] == 2L) return(data.frame(set = x$set[i], u0_true = "not read", u0_default = "not read", truth_valid = NA, tried = TRUE))
      s <- vapply(c("oracle", "default"), function(a) kum_map_fit(kn_run2_out_file(kl2g_abs(x$fit_root[i], KN_STUDY), list(kind = "fit", method = "karst", rate_id = x$rate_id[i], row_id = x[[paste0("fit_", a)]][i])),
                                                                 x$dataset_id[i], a, if (p == "cpl") KAX$cpl_variant else "default")$status, "")
      tr <- kus_read_completed(file.path(kl2g_abs(x$truth_root[i], KN_STUDY), "truths", "truth", x$rate_id[i], paste0(x$dataset_id[i], "__truth.rds")))
      v <- !is.null(tr) && identical(as.character(tr$rec$status), "ok") && !is.null(tr$rec$truth) && isTRUE(tr$rec$truth$truth_valid)
      if (v && p == "own") v <- isTRUE(kd4_join_truth_cells(data.frame(condition_id = x$condition_id[i], design_id = x$design_id[i], generator = x$generator[i], rate_level = x$rate_id[i], truth_valid = TRUE,
                                                                       stringsAsFactors = FALSE), cells)$truth_valid)
      data.frame(set = x$set[i], u0_true = s[[1L]], u0_default = s[[2L]], truth_valid = v, tried = p == "cpl" || (v && all(s == "ok")))
    }))
    cat("state of the default fits and the truth, and whether both forms were tried\n")
    st$u3_records <- there; k <- table(do.call(paste, c(lapply(names(st), function(n) paste0(n, "=", st[[n]])), sep = "; "))); for (n in names(k)) cat(sprintf("%5d  %s\n", k[[n]], n))
    cat("tried, but a U3 record is missing (a stop):", sum(st$tried & there < 2L), "\n")
    for (s in unique(x$set)) cat("landscapes of", s, ": in the table", length(unique(x$base_seed[x$set == s])), ", with a tried data set", length(unique(x$base_seed[x$set == s & st$tried])), "\n")
  }
}
