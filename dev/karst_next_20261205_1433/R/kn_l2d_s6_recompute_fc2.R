# fc part 2: row F of every form and reading
source("R/kn_l2d_s6_recompute_fc_lib.R")
u <- fc_read("l2d_s6_fc_units.tsv.gz"); sr <- fc_read("l2d_s6_fc_rowF.tsv"); my_cells <- readRDS(file.path(RC_OUT, "parts", "fc_my_cells.rds"))
w <- fc_wide(u)
READ <- list(main = c("avg", "oracle", "lit1-3", "none", "all"), lit1 = c("avg", "oracle", "lit1", "none", "all"), lit2 = c("avg", "oracle", "lit2", "none", "all"), lit3 = c("avg", "oracle", "lit3", "none", "all"),
  core_oracle = c("avg_core", "oracle", "lit1-3", "none", "all"), default_arm = c("avg_core", "default", "lit1-3", "none", "all"), evt = c("evt", "oracle", "lit1-3", "none", "all"),
  bkg = c("bkg", "oracle", "lit1-3", "none", "all"), hng = c("hng", "oracle", "lit1-3", "none", "all"), iso = c("avg", "oracle", "lit1-3", "group", "iso"), chr = c("avg", "oracle", "lit1-3", "group", "chr"),
  ctx = c("avg", "oracle", "lit1-3", "group", "ctx"), h11 = c("avg", "oracle", "lit1-3", "horizon", "11"), h26 = c("avg", "oracle", "lit1-3", "horizon", "26"), h70 = c("avg", "oracle", "lit1-3", "horizon", "70"))
FORM <- c(U3 = "F-L2d-U3", U4a = "F-L2d-U4a", U4b = "F-L2d-U4b", U2 = "F-L2d-U2", U3xb = "F-L2d-U3-xb", U4axb = "F-L2d-U4a-xb", U4bxb = "F-L2d-U4b-xb")
fmt <- function(x) format(signif(x, 3), trim = TRUE)  # sentences with numbers do not occur in the stored table; the form is my guess
rows <- list()
for (i in seq_len(nrow(sr))) {
  r <- sr[i]; f <- r$form; rd <- READ[[r$reading]]; mem <- FORM[[f]]
  cl <- my_cells[pair == paste0(f, "-U0") & set == rd[1] & arm == rd[2] & rate_set == rd[3] & split_by == rd[4] & level == rd[5] & measure == "log_score"]
  k <- fc_set_keep(w, rd[1]) & w$arm == rd[2] & (if (rd[3] == "lit1-3") w$rate_id %in% c("lit1", "lit2", "lit3") else w$rate_id == rd[3])
  if (rd[4] == "group") k <- k & w$group == rd[5]; if (rd[4] == "horizon") k <- k & w$horizon == as.integer(rd[5])
  x <- w[k]; den <- (x$truth_valid %in% TRUE) & ok_val(x, "default", "log_score"); num <- den & !ok_val(x, mem, "log_score")
  nden <- sum(den); nnum <- sum(num); share <- if (nden > 0) nnum / nden else NA_real_
  nb <- cl$n_base; D <- cl$D; Dl <- cl$D_low; Dh <- cl$D_high; G <- cl$gamma; Gl <- cl$gamma_low
  hasM <- is.finite(Gl) && Gl > 0; m <- if (hasM) 0.1 * G else NA_real_
  word <- if (nb < 6) "no word" else if (!hasM) "open" else if (D < -m && Dh < 0) "cost" else if (D > m && Dl > 0) "help" else if (Dl >= -m && Dh <= m) "none" else "open"
  row <- if (!is.na(share) && share > 0.05) "fail" else if (nb < 6) "open (counts)" else word
  lab <- if (nb < 6) "not evaluable" else if (!hasM) "no headroom" else if (Dh < 0) "worse" else if (Dl > 0) "better" else if (Dl >= -m && Dh <= m) "no change" else "unclear"
  sent <- switch(row, `open (counts)` = "Too little to tell.", none = "No material difference in forecasts: the change is within one tenth of the headroom.",
    cost = paste0(f, " costs in forecasts: the log score falls by ", fmt(-D), " [", fmt(Dl), ", ", fmt(Dh), "] nat per cell, which is ", fmt(100 * -D / G), "% of the headroom."),
    help = paste0(f, " helps in forecasts on these simulations: ", fmt(D), " [", fmt(Dl), ", ", fmt(Dh), "], ", fmt(100 * D / G), "% of the headroom. The simulator holds no general direction, so this is a property of its landscapes."),
    open = paste0("Too little to tell within the margin: D ", fmt(D), " [", fmt(Dl), ", ", fmt(Dh), "] nat per cell; its interval lies ", if (Dh < 0) "below 0" else if (Dl > 0) "above 0" else "across 0", "; headroom ", if (hasM) fmt(G) else "none measured", "."),
    fail = paste0(f, " gives no forecast in ", fmt(100 * share), "% of the cases where U0 does. The forecast row is not read."))
  if (r$reading == "default_arm") sent <- paste(sent, "In the default arm the true-landscape forecast runs at the population's own rate and the two members at 5e-5. The headroom here therefore holds the gap of the rate as well as of the landscape, the margin is wider than in the main cell, and `none` is easier to reach.")
  rows[[i]] <- data.table(n_fail_den = nden, n_fail_num = nnum, share_no_forecast = share, n_base = nb, D = D, D_low = Dl, D_high = Dh, gamma = G, gamma_low = Gl, gamma_high = cl$gamma_high, margin = m,
    ratio = cl$ratio, ratio_low = cl$ratio_low, ratio_high = cl$ratio_high, word = word, row = row, sentence = sent, label_F = lab,
    within_margin = if (hasM && nb >= 6) (Dl >= -m && Dh <= m) else if (nb >= 6) FALSE else FALSE, headroom = hasM && nb >= 6, main = (r$reading == "main"), record = f %in% c("U3", "U4a", "U4b"))
}
my <- rbindlist(rows); saveRDS(cbind(sr[, .(form, member, reading)], my), file.path(RC_OUT, "parts", "fc_my_rowF.rds"))
res <- list()
for (cn in setdiff(names(my), "record")) { a <- my[[cn]]; b <- sr[[cn]]
  bad <- if (is.character(a) || is.character(b) || is.logical(a)) !((is.na(a) & is.na(b)) | (!is.na(a) & !is.na(b) & as.character(a) == as.character(b))) else { a <- as.numeric(a); b <- as.numeric(b); (is.na(a) != is.na(b)) | (!is.na(a) & !is.na(b) & abs(a - b) > 1e-9 * pmax(1, abs(b))) }
  res[[cn]] <- data.table(col = cn, n = nrow(sr), differ = sum(bad)) }
res[["record"]] <- data.table(col = "record", n = nrow(sr), differ = sum(my$record != sr$record))
r <- rbindlist(res); print(r); fwrite(r, file.path(RC_OUT, "parts", "fc_cmp_rowF.tsv"), sep = "\t")
bad <- which(!((is.na(my$sentence) & is.na(sr$sentence)) | (!is.na(my$sentence) & !is.na(sr$sentence) & trimws(my$sentence) == trimws(sr$sentence)))); cat("sentence differences:", length(bad), "\n")
for (j in bad[1:min(3, length(bad))]) cat(" mine: ", my$sentence[j], "\n stored:", sr$sentence[j], "\n")
print(table(my$label_F, sr$label_F, useNA = "a"))
