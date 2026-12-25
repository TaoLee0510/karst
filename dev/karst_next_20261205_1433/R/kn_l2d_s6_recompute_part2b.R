source("R/kn_l2d_s6_recompute_lib.R")
mc <- readRDS(file.path(RC_OUT, "parts", "mycell.rds")); sc <- rc_read("l2d_s6_cell.tsv")
FK <- c("stratum_set", "arm", "rate_set", "unit_set", "split_by", "level", "form", "measure")
m <- merge(mc, sc, by = FK, suffixes = c(".m", ".s"), all = TRUE)
cat("rows mine/stored/merged:", nrow(mc), nrow(sc), nrow(m), "\n")
numc <- c("median", "lo", "hi", "pooled"); intc <- c("n_base", "n_units", "n_datasets", "seed")
out <- list()
for (cn in numc) { a <- m[[paste0(cn, ".m")]]; b <- m[[paste0(cn, ".s")]]
  bad <- (is.na(a) != is.na(b)) | (!is.na(a) & !is.na(b) & abs(a - b) > 1e-10)
  out[[cn]] <- data.table(col = cn, n = length(a), differ = sum(bad), maxdiff = suppressWarnings(max(abs(a - b), na.rm = TRUE)))
  if (sum(bad)) m[, paste0("bad_", cn) := bad] }
for (cn in intc) { a <- m[[paste0(cn, ".m")]]; b <- m[[paste0(cn, ".s")]]
  bad <- (is.na(a) != is.na(b)) | (!is.na(a) & !is.na(b) & a != b)
  out[[cn]] <- data.table(col = cn, n = length(a), differ = sum(bad), maxdiff = NA_real_) }
for (cn in c("n_base_lt10", "status", "key")) { a <- as.character(m[[paste0(cn, ".m")]]); b <- as.character(m[[paste0(cn, ".s")]])
  bad <- !((is.na(a) & is.na(b)) | (!is.na(a) & !is.na(b) & a == b)); out[[cn]] <- data.table(col = cn, n = length(a), differ = sum(bad), maxdiff = NA_real_) }
sm <- rbindlist(out); print(sm); fwrite(sm, file.path(RC_OUT, "parts", "cell_compare_summary.tsv"), sep = "\t")
bd <- m[(is.na(median.m) != is.na(median.s)) | (!is.na(median.m) & !is.na(median.s) & (abs(median.m - median.s) > 1e-10 | abs(lo.m - lo.s) > 1e-10 | abs(hi.m - hi.s) > 1e-10))]
cat("cells with a median/interval difference:", nrow(bd), "\n")
fwrite(bd[1:min(.N, 2000), c(FK, "median.m", "median.s", "lo.m", "lo.s", "hi.m", "hi.s", "n_base.m"), with = FALSE], file.path(RC_OUT, "parts", "cell_disagreements.tsv"), sep = "\t")
print(bd[, .N, by = measure][order(-N)][1:10])
