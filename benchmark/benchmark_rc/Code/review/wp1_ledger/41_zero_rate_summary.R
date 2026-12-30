# Summarise true deficits of one-step neighbours by observed counts, rate
# mismatch and population turnover. One equal-weighted unit is a landscape.
# Rscript wp1_ledger/41_zero_rate_summary.R OUTPUT_TSV INPUT_TSV [INPUT_TSV...]
suppressPackageStartupMessages(library(data.table))
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) >= 2L, all(file.exists(args[-1L])))
d <- rbindlist(lapply(args[-1L], fread), fill = TRUE)
d <- d[fit_status == "ok" & domain == TRUE & is.finite(events)]
stopifnot(nrow(d) > 0L, !anyDuplicated(d[, .(dataset_id, fit_beta, observed)]))
d[, `:=`(fit_to_true = fit_beta / true_beta,
          turnover = cut(turnover_per_30d, c(-Inf, .05, .2, Inf), labels = c("≤0.05", "0.05–0.2", ">0.2")))]
group <- c("simulator", "family", "rate_condition", "fit_to_true", "turnover", "observed")
u <- d[, .(pairs = sum(events), true_deficits = sum(deficits), windows = uniqueN(dataset_id)),
       by = c(group, "landscape_id")]
u[, share := true_deficits / pairs]
out <- u[, .(landscapes = .N, windows = sum(windows), pairs = sum(pairs), true_deficits = sum(true_deficits),
             mean_share_true_deficit = mean(share)), by = group]
setorder(out, simulator, family, rate_condition, fit_to_true, turnover, observed)
fwrite(out, args[[1L]], sep = "\t", na = "NA")
