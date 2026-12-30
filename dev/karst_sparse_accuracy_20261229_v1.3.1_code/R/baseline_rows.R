# baseline_rows.R -- the rows of the baseline stages (P0): the 96 sets of list E, at the supplied default rate (D) and at the true rate (O). At rate r1 the two are the same number: one record (D) serves both.
ua_acc_e_rows <- function(run) {
  e <- ua_acc_read_tsv(file.path(run, "manifest", "freeze", "E.tsv")); e$blind <- ua_acc_blind_id(e$dataset_id); x <- rbind(cbind(e, arm = "D", stringsAsFactors = FALSE), cbind(e, arm = "O", stringsAsFactors = FALSE)); x <- x[x$arm == "D" | x$rate_id != "r1", ]
  # for the timing: the largest and the middle domain of the two-point sets, and the largest set with four time points, all at the default rate
  t2 <- grepl("^T2", x$design_id) & x$arm == "D"; o <- which(t2)[order(-x$domain[t2], x$blind[t2])]; s4 <- which(!grepl("^T2", x$design_id) & x$arm == "D"); x$timing <- seq_len(nrow(x)) %in% c(o[1L], o[ceiling(length(o) / 2)], s4[order(-x$domain[s4])][1L]); x
}

# Where the informed references of a row are filed: at the rate 5e-5 the supplied and the true rate are the same number, and the record with both references is that of the true rate (stage P0-fcr1).
ua_acc_ref_arm <- function(x) ifelse(x$rate_id == "r1", "O", x$arm)
