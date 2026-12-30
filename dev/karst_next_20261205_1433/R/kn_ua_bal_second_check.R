# kn_ua_bal_second_check.R -- agent UA_B.2: two counts quoted by report/REP_UA_BAL_Ver1.md, from the raw records. Run from the study folder; prints counts only.
#  (a) predict() of the stored default fit objects of stage 2A-2 (and of the record's own object) against the stored values of D, bit for bit
#  (b) rows of D, N, T of second/bal_counts.tsv against module M2's map records (rule four, study nodes, cell onesided)
#  Rscript R/kn_ua_bal_second_check.R read --pop own|cpl   (R_LIBS = library of the population)  |  ... counts
args <- commandArgs(trailingOnly = TRUE)
study <- normalizePath(getwd())
source(file.path(study, "R", "kn_ua_bal_second_Ver3.R")); source(file.path(study, "R", "kn_ua_m2_second_Ver4.R"))
if (args[1L] == "read") um_pkg_load()
um_setup(study); kn_split_guard_start()
tab <- um_map_table(um_root(study, UB$m2)); frame <- ub_frame(study); tab <- tab[tab$dataset_id %in% frame$dataset_id, ]
if (args[1L] == "read") {
  tab <- tab[tab$pop == args[3L], ]
  r <- um_bind(lapply(seq_len(nrow(tab)), function(i) {
    row <- tab[i, , drop = FALSE]; id <- row$dataset_id
    rec <- um_completed(um_fit_files(study, row)[["U0_default"]])$rec
    ky <- as.character(rec$prediction$karyotype)
    same <- function(obj) { q <- stats::predict(obj, ky); identical(as.character(q$karyotype), ky) && identical(as.numeric(q$relative_fitness), as.numeric(rec$prediction$fitness)) }
    f <- file.path(study, "results_hpc", "ua", UB$s2a2, "fits_default", "default", row$rate_id, paste0(id, "__ua__fit.rds"))
    own <- l2d_get(l2d_get(rec, "state"), "fit")
    um_row(file = if (file.exists(f)) same(readRDS(f)) else NA, own = if (!is.null(own)) same(own) else NA)
  }))
  any_ <- ifelse(is.na(r$file), r$own, r$file)
  cat(sprintf("%s: %d data sets; default fit file: compared %d, differ %d; record's own object: compared %d, differ %d; either: compared %d\n", args[3L], nrow(r),
              sum(!is.na(r$file)), sum(r$file %in% FALSE), sum(!is.na(r$own)), sum(r$own %in% FALSE), sum(!is.na(any_))))
} else {
  cat("rate_id and beta_own of the frame:\n"); print(unique(frame[order(frame$rate_id), c("rate_id", "beta_own")]), row.names = FALSE)
  co <- um_tsv(file.path(ub_out(study), "bal_counts.tsv"))
  R <- um_map_records(um_root(study, UB$m2))$counts
  R <- R[R$rule == "four" & R$nodes == "study" & R$cell == "onesided", ]
  arm <- c(D = "U0 default", N = "U3 default", T = "U0 oracle")
  co <- co[co$fit %in% names(arm), ]
  k <- match(paste(co$dataset_id, arm[co$fit]), paste(R$dataset_id, R$form, R$arm))
  cols <- c(n_den = "n_low_den", n_low = "n_low", n_high = "n_high", n_sign_den = "n_sign_den", n_sign = "n_sign")
  bad <- rep(FALSE, nrow(co)); for (cn in names(cols)) bad <- bad | as.numeric(co[[cn]]) != as.numeric(R[[cols[[cn]]]][k])
  cat(sprintf("rows of D, N, T: %d; with a map record row %d; equal %d; different %d\n", nrow(co), sum(!is.na(k)), sum(!is.na(k) & !bad), sum(bad %in% TRUE)))
}
