# After the dry run: write the timing pilots the resource script reads, from the dry run's result files.
#   results/step1/dryrun/pilot_tbo.tsv  dataset_id, mac_seconds         (family TBO_A0: the 3 TB-O data sets)
#   results/step1/dryrun/pilot_g1.tsv   dataset_id, base_mac_seconds, g1_mac_seconds   (families G1_A0 and G1_base)
# `seconds` is the fit's own wall time in the result (without the start of R). The Mac was not otherwise idle if W1.1
# ran at the same time; the table records the host load average at the time of writing.
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
dry <- file.path(study, "results", "step1", "dryrun")
rows <- utils::read.delim(file.path(dry, "rows.tsv"), stringsAsFactors = FALSE)
tab <- function(a) utils::read.delim(file.path(study, "results", "step1", sprintf("tasks_%s_b1.tsv", a)), stringsAsFactors = FALSE)
secs_of <- function(array, row) {
  t <- tab(array); out <- t$output[t$row == row]
  f <- file.path(dry, "out", out)
  if (file.exists(f)) readRDS(f)$seconds else NA_real_
}
load1 <- tryCatch(as.numeric(strsplit(system2("sysctl", c("-n", "vm.loadavg"), stdout = TRUE), " ")[[1L]][2L]), error = function(e) NA_real_)
w <- function(x, name) { f <- file.path(dry, name); if (file.exists(f)) stop(f, " exists"); utils::write.table(x, f, sep = "\t", quote = FALSE, row.names = FALSE) }
r <- rows[rows$family == "TBO_A0", ]
if (nrow(r)) { p <- data.frame(dataset_id = r$dataset_id, mac_seconds = mapply(secs_of, r$array, r$row), load_average_1min = load1); print(p); if (all(is.finite(p$mac_seconds))) w(p, "pilot_tbo.tsv") }
g <- rows[rows$family == "G1_A0", ]; b <- rows[rows$family == "G1_base", ]
if (nrow(g) && nrow(b)) {
  p <- data.frame(dataset_id = g$dataset_id, base_mac_seconds = mapply(secs_of, b$array, b$row), g1_mac_seconds = mapply(secs_of, g$array, g$row), load_average_1min = load1)
  print(p); if (all(is.finite(p$base_mac_seconds), is.finite(p$g1_mac_seconds))) w(p, "pilot_g1.tsv")
}
