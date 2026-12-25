# s5a_fix_overflow.R -- copies the method output of S5a and replaces the lower ends that the library returns as NA because of a numerical overflow.
#
#   Rscript start/s5a/s5a_fix_overflow.R      (reads results/s5a/method, writes results/s5a/method_fixed and results/s5a/method_fixed/overflow_rows.tsv)
#
# Why (log/S5a.md section 3): in ks_lower_core() form 1 is x exp(-e Lam) - c m (1 - exp(-e Lam)) / e. With Lam_hi above about 709 (an interval above
# about 789 days under "divisions unknown": TB-O long_1080d, Lam_hi = 971.2) and e < 0, exp(-e Lam) is Inf and the form is Inf - Inf = NaN; the NaN
# then wins min() and L, L*, the flag and the class become NA. The library is frozen (never edited). The value is fixed here from the note's own
# ceiling (note 3.4): 0 <= L <= exp(-(c - 1) Lam_hi) x_low, so where that ceiling is below 1e-30 expected cells L = 0 to that precision. Then
# cells0 = D = ratio = 0, L* = 0 (L* <= L), no flag, and the class is "0" (ceiling below one cell) by note 4.4. A NA row whose ceiling is not
# below 1e-30 cells stops the script. Every other row and file is copied unchanged.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(this), "..", ".."))
src <- file.path(study, "results", "s5a", "method"); dst <- file.path(study, "results", "s5a", "method_fixed")
dir.create(dst, showWarnings = FALSE)
fixed <- list()
for (f in list.files(src, pattern = "[.]tsv$")) {
  if (grepl("[.]empty[.]tsv$", f) || !grepl("^(dev|drv)_", f)) { file.copy(file.path(src, f), file.path(dst, f), overwrite = TRUE); next }
  o <- utils::read.delim(file.path(src, f), stringsAsFactors = FALSE, colClasses = c(label = "character", class = "character"))
  bad <- is.na(o$L) | is.na(o$class)
  if (!any(bad)) { file.copy(file.path(src, f), file.path(dst, f), overwrite = TRUE); next }
  if (any(!(o$ceiling_cells[bad] < 1e-30))) stop("NA lower end with a ceiling of at least 1e-30 cells in ", f)
  o$L[bad] <- 0; o$cells0[bad] <- 0; o$D[bad] <- 0; o$ratio[bad] <- 0
  o$L_star[bad] <- ifelse(is.na(o$l_star[bad]), NA_real_, 0); o$flag[bad] <- FALSE; o$class[bad] <- ks_cls <- ifelse(o$ceiling_cells[bad] < 1, "0", "1")
  fixed[[f]] <- o[bad, c("dataset_id", "label", "y1", "cap", "scenario", "beta_hi", "lambda_hi", "ceiling_cells")]
  utils::write.table(o, file.path(dst, f), sep = "\t", quote = FALSE, row.names = FALSE)
}
fx <- do.call(rbind, fixed)
utils::write.table(fx, file.path(dst, "overflow_rows.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
cat(sprintf("rows fixed %d in %d data sets; largest ceiling among them %.3g cells; Lambda_hi %s\n", nrow(fx), length(fixed), max(fx$ceiling_cells),
            paste(unique(signif(fx$lambda_hi, 6)), collapse = ", ")))
