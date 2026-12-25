# fc part 1: cells (vs default) and direct differences
source("R/kn_l2d_s6_recompute_fc_lib.R")
u <- fc_read("l2d_s6_fc_units.tsv.gz"); cells <- fc_read("l2d_s6_fc_cells.tsv"); diffs <- fc_read("l2d_s6_fc_diff.tsv")
cat("tables with a column 'split':", sapply(c("l2d_s6_fc_units.tsv.gz", "l2d_s6_fc_pairs.tsv.gz", "l2d_s6_fc_facts.tsv.gz", "l2d_s6_fc_cells.tsv"), function(f) "split" %in% names(fc_read(f))), "\n")
w <- fc_wide(u)
run <- function(st, nm) {
  out <- vector("list", nrow(st))
  for (i in seq_len(nrow(st))) {
    r <- st[i]
    mem <- r$member; bas <- if (r$kind == "vs_default") "default" else r$baseline
    o <- fc_cell(w, mem, bas, r$set, r$arm, r$rate_set, r$split_by, r$level, r$measure, r$pair)
    out[[i]] <- as.data.table(o)
  }
  my <- rbindlist(out, fill = TRUE)
  my[, `:=`(record_ = (sub("xb$", "", sub("-.*$", "", st$pair)) %in% c("U3", "U4a", "U4b")) & !grepl("xb", st$pair) & st$kind == "vs_default", pair = st$pair, member = st$member, set = st$set, arm = st$arm, rate_set = st$rate_set, split_by = st$split_by, level = st$level, measure = st$measure)]
  saveRDS(my, file.path(RC_OUT, "parts", paste0("fc_my_", nm, ".rds")))
  my[, main_ := record_ & set == "avg" & arm == "oracle" & rate_set == "lit1-3" & split_by == "none" & measure == "log_score"]
  cat("record flag differs:", sum(my$record_ != st$record), " main flag differs:", sum(my$main_ != st$main), "\n")
  cols <- c("n_ds_planned", "n_units_planned", "n_units", "n_units_ab", "n_lost_first", "n_lost_baseline", "n_lost_T", "n_lost_several", "n_base", "status", "D", "D_low", "D_high", "D_wide", "D_wide_low", "D_wide_high",
            "gamma", "gamma_low", "gamma_high", "ratio", "ratio_low", "ratio_high", "n_boot_gamma_nonpos", "key", "seed")
  res <- list()
  for (cn in cols) { a <- my[[cn]]; b <- st[[cn]]
    if (is.character(a) || is.character(b)) bad <- !((is.na(a) & is.na(b)) | (!is.na(a) & !is.na(b) & a == b))
    else { a <- as.numeric(a); b <- as.numeric(b); bad <- (is.na(a) != is.na(b)) | (!is.na(a) & !is.na(b) & abs(a - b) > 1e-9 * pmax(1, abs(b))) }
    res[[cn]] <- data.table(col = cn, n = length(a), differ = sum(bad)) }
  r <- rbindlist(res); cat("==", nm, nrow(st), "rows\n"); print(r); fwrite(r, file.path(RC_OUT, "parts", paste0("fc_cmp_", nm, ".tsv")), sep = "\t")
}
run(cells, "cells"); run(diffs, "diff")
