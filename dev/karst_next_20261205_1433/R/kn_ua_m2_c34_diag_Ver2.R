# kn_ua_m2_c34_diag_Ver2.R LABEL -- line UA, module M2, by the main session: why checks C3 and C4 of the label ua_s3m2_20261228 failed. Prints states, counts and names of data sets; no value of a score. Writes nothing.
# C3: the program refused because the scoring manifest of stage 1 has no column `role`. Here the stored table is read against that manifest as it is, and the frozen comparison is called.
# C4: which stored data sets are outside the map's frame, and which data sets of stage 6 have no row.
Sys.setenv(KN_STUDY = normalizePath(getwd()))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
source(file.path(KN_STUDY, "R", "kn_ua_m2_lib_Ver4.R"))
kum_load(KN_STUDY)
for (f in c("R/kn_ua_m2_run_Ver4.R", "R/kn_ua_m2_score_Ver4.R", "R/kn_ua_m2_check_Ver4.R")) sys.source(file.path(KN_STUDY, f), globalenv())
kub22_guard_on(KN_STUDY); kn_split_guard_start(tables_dir = file.path(KN_STUDY, "design", "tables"))
root <- file.path(KN_STUDY, "results_hpc", "ua", commandArgs(trailingOnly = TRUE)[1L])
item3 <- function(study) {
  dir <- file.path(study, "results_hpc", "ua", KUM$s1, "score", "axis1")
  m <- kl2g_read_plain(file.path(dir, "ua_manifest.tsv")); f <- file.path(dir, "ua_item3.tsv"); k <- which(basename(m$file) == basename(f))
  stopifnot(length(k) == 1L, identical(kn_run2_sha256(f), m$sha256[k]))
  kl2g_read_plain(f)
}
kum_check_write <- function(study, root, id, rows) { x <- do.call(rbind, rows); print(x[, c("item", "set", "rate", "n", "n_bad", "state")], right = FALSE, row.names = FALSE); invisible(x) }
cat("## C3 with the manifest read as it is\n"); r <- tryCatch(kum_check_c3(KN_STUDY, root, "u1", old = item3(KN_STUDY)), error = function(e) cat("STOPPED:", conditionMessage(e), "\n"))
M <- kum_map_gather(KN_STUDY, root, "u1")
o <- item3(KN_STUDY); z <- kum_compare_item3(kum_stage1_rows(M$counts), o)
if (any(z$bad)) { cat("rows that differ:\n"); print(z$new[z$bad, c("set", "cell", "nodes", "arm", "rates", "quantity")], row.names = FALSE) }
cat("## C4\n")
for (k in names(KUM_L2D_DSCORES)) {
  S <- kl2g_read_plain(file.path(KN_STUDY, KUM_L2D_DSCORES[[k]]))
  out <- S[!(S$dataset_id %in% M$meta$dataset_id), ]
  cat("table", k, ": data sets", length(unique(S$dataset_id)), "; outside the map frame", length(unique(out$dataset_id)), "\n")
  if (nrow(out)) { u <- out[!duplicated(out$dataset_id), ]; cat("columns:", paste(head(names(S), 14), collapse = " "), "\n"); print(table(condition = sub("__S.*", "", sub("^abm_[a-z]+__", "", u$dataset_id)), base = sub(".*__S([0-9]+)__.*", "\\1", u$dataset_id))) }
  inm <- S[S$dataset_id %in% M$meta$dataset_id & !(S$dataset_id %in% M$dscores$dataset_id), ]; cat("in the frame but without a score row here:", length(unique(inm$dataset_id)), "\n")
  print(table(form = S$form, arm = S$arm, status = S$status))
}
