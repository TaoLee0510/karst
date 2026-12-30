# L4: extend forecast-rate Study B to the two fixed rates below 5e-5.
# Keep the frozen task IDs, windows and odd/even splits. The task table has
# one new KARST fit per row, and the paired forecast-only arm uses the
# frozen default-rate fit. The frozen alfak-dev reference is used as recorded.
home <- Sys.getenv("ROUND_HOME")
rc <- Sys.getenv("RC_HOME")
paper <- file.path(rc, "Code", "paper", "R")
frozen <- file.path(rc, "Code", "patch", "forecast_rate", "tasks")
source(file.path(paper, "abm.R"))

sim <- utils::read.delim(file.path(frozen, "sims.tsv"), stringsAsFactors = FALSE)
sim$true_beta <- vapply(sim$sim_id, function(id) abm_sim_info(id)$pmis, numeric(1))
sim <- sim[sim$true_beta %in% c(5e-5, 8e-4), c("source", "sim_id", "design", "half", "true_beta")]
names(sim)[names(sim) == "sim_id"] <- "input"
salehi <- utils::read.delim(file.path(frozen, "salehi.tsv"), stringsAsFactors = FALSE)
obs <- data.frame(source = "salehi", input = salehi$window, design = basename(salehi$map), half = "observed",
                  true_beta = NA_real_, stringsAsFactors = FALSE)
stopifnot(!anyDuplicated(sim[c("source", "input", "design")]), !anyDuplicated(obs$input))
dir <- file.path(home, "tasks", "forecast_rate_low")
dir.create(dir, recursive = TRUE, showWarnings = FALSE)
for (group in c("simulation", "salehi")) {
  d <- if (group == "simulation") sim else obs
  tasks <- do.call(rbind, lapply(c(0.5, 0.25), function(m) transform(d, multiple = m)))
  utils::write.table(tasks, file.path(dir, paste0(group, ".tsv")), sep = "\t", quote = FALSE, row.names = FALSE)
  print(with(tasks, table(source, multiple)))
}
