# fc part 8: row-F words with an interval end within 0.005 of a margin or a bound, again with 200,000 resamples
source("R/kn_l2d_s6_recompute_fc_lib.R")
u <- fc_read("l2d_s6_fc_units.tsv.gz"); w <- fc_wide(u); rf <- readRDS(file.path(RC_OUT, "parts", "fc_my_rowF.rds"))
READ <- list(main = c("avg", "oracle", "lit1-3", "none", "all"), lit1 = c("avg", "oracle", "lit1", "none", "all"), lit2 = c("avg", "oracle", "lit2", "none", "all"), lit3 = c("avg", "oracle", "lit3", "none", "all"),
  core_oracle = c("avg_core", "oracle", "lit1-3", "none", "all"), default_arm = c("avg_core", "default", "lit1-3", "none", "all"), evt = c("evt", "oracle", "lit1-3", "none", "all"),
  bkg = c("bkg", "oracle", "lit1-3", "none", "all"), hng = c("hng", "oracle", "lit1-3", "none", "all"), iso = c("avg", "oracle", "lit1-3", "group", "iso"), chr = c("avg", "oracle", "lit1-3", "group", "chr"),
  ctx = c("avg", "oracle", "lit1-3", "group", "ctx"), h11 = c("avg", "oracle", "lit1-3", "horizon", "11"), h26 = c("avg", "oracle", "lit1-3", "horizon", "26"), h70 = c("avg", "oracle", "lit1-3", "horizon", "70"))
near1 <- function(x, pts) is.finite(x) && any(abs(x - pts) < 0.005)
rf[, near := mapply(function(Dl, Dh, m, Gl) near1(Dl, c(0, -m, m)) || near1(Dh, c(0, -m, m)) || near1(Gl, 0), D_low, D_high, margin, gamma_low)]
nr <- rf[near == TRUE]; cat("row-F words near a margin or bound:", nrow(nr), "of", nrow(rf), "\n")
word_of <- function(nb, D, Dl, Dh, G, Gl) { hasM <- is.finite(Gl) && Gl > 0; m <- if (hasM) 0.1 * G else NA
  if (nb < 6) "no word" else if (!hasM) "open" else if (D < -m && Dh < 0) "cost" else if (D > m && Dl > 0) "help" else if (Dl >= -m && Dh <= m) "none" else "open" }
out <- list()
for (i in seq_len(nrow(nr))) {
  r <- nr[i]; rd <- READ[[r$reading]]
  o <- fc_cell(w, MEMBER_OF[[r$form]], "default", rd[1], rd[2], rd[3], rd[4], rd[5], "log_score", paste0(r$form, "-U0"), B = 200000L)
  out[[i]] <- data.table(form = r$form, reading = r$reading, word_10k = r$word, word_200k = word_of(o$n_base, o$D, o$D_low, o$D_high, o$gamma, o$gamma_low), D_low_10k = r$D_low, D_high_10k = r$D_high, D_low_200k = o$D_low, D_high_200k = o$D_high, gamma_low_10k = r$gamma_low, gamma_low_200k = o$gamma_low)
}
R <- rbindlist(out); fwrite(R, file.path(RC_OUT, "parts", "fc8_nearbound.tsv"), sep = "\t")
cat("words changed by 200,000 resamples:", sum(R$word_10k != R$word_200k), "\n"); print(R[word_10k != word_200k])
