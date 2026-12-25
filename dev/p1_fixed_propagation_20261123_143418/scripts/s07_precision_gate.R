# Step 04 / 08.2 (local, before any score value is looked at): the precision gate. Reports ONLY
# whether 2 MC SE <= 0.025 is reached for the key contrasts (delta, T, B, R, U, I and the
# equal-count time shifts) with seeds 1..SEED_MAX, by the delete-one-seed jackknife over the
# main row set. No point value is printed or written.
#   Rscript scripts/s07_precision_gate.R [SEED_MAX]     -> attribution/precision_gate_<SEED_MAX>.tsv
args <- commandArgs(TRUE); SMAX <- if (length(args)) as.integer(args[[1]]) else 20L
src <- readLines("scripts/s07_analysis.R")
# reuse the definitions of s07_analysis.R up to the main row set (functions and MAIN), nothing after it
stop_at <- grep("^st <- stat_all\\(MAIN\\)", src)
code <- src[seq_len(stop_at - 1L)]
code <- code[!grepl("write.table", code)]
ex <- new.env(); assign("commandArgs", function(...) as.character(SMAX), envir = ex)
eval(parse(text = code), envir = ex)
keys <- c("delta", "T", "B", "R", "U", "I", "shift_DF_early", "shift_DF_late", "shift_FB_early", "shift_FB_late")
with(ex, {
  JK <- lapply(S_all, function(j) { D <- row_scores("main", setdiff(S_all, j)); D <- D[match(MAIN$key, D$key), ]
    D$source <- MAIN$source; D$target_uid <- MAIN$target_uid; stat_all(D) })
  JK <- do.call(rbind, JK); n <- nrow(JK); se <- sqrt((n - 1) / n * colSums(sweep(JK, 2, colMeans(JK))^2))
  ok <- 2 * se[keys] <= cfg$judgement$mc_target_2se
  out <- data.frame(statistic = keys, seeds = SMAX, precision_reached = as.logical(ok))
  utils::write.table(out, sprintf("attribution/precision_gate_%d.tsv", SMAX), sep = "\t", quote = FALSE, row.names = FALSE)
  print(out, row.names = FALSE); cat("all reached:", all(ok), "\n")
})
