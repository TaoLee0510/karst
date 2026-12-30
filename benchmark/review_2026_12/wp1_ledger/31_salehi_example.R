# Select the largest observed within-window karyotype expansion in Salehi
# among fits with at least one anchored-dropped time point. Use the number of
# drops, window length and input ID to break ties.
suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(patchwork)
})
home <- Sys.getenv("ROUND_HOME", getwd())
Sys.setenv(ROUND_HOME = home)
source(file.path(home, "wp2_realdata", "wp2_lib.R"))
d <- fread(file.path(home, "ledger", "inclusion_salehi.tsv"))
key <- unique(d[method == "karst" & design == "all" & minobs == 10 & status == "ok" & n_dropped > 0,
                .(input, n_tp, n_dropped)])
stopifnot(nrow(key) > 0L)
traits <- rbindlist(lapply(key$input, function(i) {
  dropped <- d[input == i & method == "karst" & design == "all" & minobs == 10 & dropped == TRUE, tp_label]
  a <- as.matrix(wp2_input(i)$x)
  p <- sweep(a, 2L, colSums(a), "/")
  prior <- p[, 1L]
  gain <- 0
  for (j in seq.int(2L, ncol(p))) {
    gain <- max(gain, p[, j] - prior)
    prior <- pmin(prior, p[, j])
  }
  data.table(input = i, gain = gain, peak_dropped = max(p[, match(dropped, colnames(p)), drop = FALSE]))
}))
key <- traits[key, on = "input"]
stopifnot(!anyDuplicated(key$input), all(is.finite(key$gain)), all(is.finite(key$peak_dropped)))
setorder(key, -gain, -n_dropped, -n_tp, input)
id <- key$input[1L]
q <- d[input == id & minobs == 10 & design == "all" & status == "ok"]
q[, method := wp2_label(method)]
x <- wp2_input(id)
counts <- as.matrix(x$x)
time <- as.numeric(colnames(counts)) * x$dt
stopifnot(all(is.finite(time)), length(time) == key$n_tp[1L],
          sum(q[method == "KARST", dropped]) == key$n_dropped[1L])
p <- sweep(counts, 2, colSums(counts), "/")
largest <- unique(vapply(seq_len(ncol(p)), function(i) rownames(p)[which.max(p[, i])], ""))
stopifnot(length(largest) >= 2L)
observed <- setNames(paste("Karyotype", seq_along(largest)), largest)
raw <- as.data.table(as.table(p[largest, , drop = FALSE]), keep.rownames = FALSE)
setnames(raw, c("karyotype", "passage", "share"))
raw[, `:=`(time = time[match(passage, colnames(counts))], label = as.character(observed[karyotype]))]
other <- data.table(karyotype = "", passage = colnames(counts), share = pmax(0, 1 - colSums(p[largest, , drop = FALSE])),
                    time = time, label = "All others")
raw <- rbind(raw, other)
q[, role := ifelse(dropped, "Dropped time point", ifelse(uses == 2L, "Two adjacent pairs",
                  ifelse(method == "KARST" & position == "between", "Anchored majors", "Likelihood")))]
fig <- file.path(home, "figures", "wp1")
tab <- file.path(home, "tables", "wp1")
dir.create(fig, recursive = TRUE, showWarnings = FALSE)
dir.create(tab, recursive = TRUE, showWarnings = FALSE)
fwrite(q[, .(input, method, time, position, cells, cells_used, share_used, weight, uses, role)],
       file.path(tab, "salehi_worked_example.tsv"), sep = "\t", na = "NA")
fwrite(raw[, .(label, karyotype, time, share)], file.path(tab, "salehi_worked_example_composition.tsv"), sep = "\t")
fwrite(key, file.path(tab, "salehi_expansion_candidates_summary.tsv"), sep = "\t")
theme_example <- theme_minimal(base_size = 11) + theme(legend.position = "bottom", panel.grid.minor = element_blank())
a <- ggplot(raw, aes(time, share, fill = label)) + geom_col(width = 9) +
  scale_fill_manual(values = c("All others" = "#DCE1E5",
                               stats::setNames(grDevices::hcl.colors(length(observed), "Dark 3"), unname(observed)))) +
  scale_x_continuous(breaks = time) + labs(title = paste("Changing leading karyotypes in the Salehi trajectory", id),
                                          x = NULL, y = "Observed frequency", fill = NULL) + theme_example
b <- ggplot(q, aes(time, method)) +
  geom_tile(aes(fill = role), width = 12, height = 0.8, colour = "white") +
  geom_text(aes(label = sprintf("%.0f%%", 100 * share_used)), colour = "#162830", na.rm = TRUE, size = 3.5) +
  scale_fill_manual(values = c("Dropped time point" = "#F4BCB4", "Two adjacent pairs" = "#D4CBEA",
                               "Anchored majors" = "#F7DFAC", "Likelihood" = "#BDE0E7")) +
  scale_x_continuous(breaks = time) +
  labs(x = "Days", y = NULL, fill = NULL,
       caption = "Percentages give the share of observed cells used at each time point. An anchored intermediate contribution uses its fitted weight.") +
  theme_example + theme(plot.caption = element_text(hjust = 0))
g <- a / b
ggsave(file.path(fig, "salehi_worked_example.pdf"), g, width = 11, height = 7.5)
ggsave(file.path(fig, "salehi_worked_example.png"), g, width = 11, height = 7.5, dpi = 180)
cat(id, key$n_tp[1L], "time points;", key$n_dropped[1L], "left out by KARST anchored;",
    round(100 * key$gain[1L], 2), "percentage-point maximum increase;",
    round(100 * key$peak_dropped[1L], 2), "% peak dominant share among its dropped time points\n")
