# Stage "toy": the fixture of tests/T14a.sh. It reads no data. Modes: ok, none (a scientific failure), stop (a defect), memory (exit 4), once (fails the first time).
plan_stage <- function(run) {
  m <- c("ok", "ok", "none", "stop", "memory", "forgets"); n <- length(m)
  data.frame(task = paste0("toy", seq_len(n)), class = ifelse(m == "ok", "short", "other"), script = "tests/task_toy.R", args = paste(m, seq_len(n)), libs = "RUN/build/baseline/lib", inputs = "RUN/manifest/RUN_MARKER.tsv", sources = "CODE/R/manifest.R",
             output = sprintf("fits/toy/%d.rds", seq_len(n)), mem = 4, timing = seq_len(n) <= 1L, stringsAsFactors = FALSE)
}
