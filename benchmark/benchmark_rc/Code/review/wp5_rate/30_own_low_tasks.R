# L2: take the frozen held-out rate-grid roster unchanged and give each
# method two fixed rates below 5e-5. One table per method and multiple.
home <- Sys.getenv("ROUND_HOME")
rc <- Sys.getenv("RC_HOME")
out <- file.path(home, "tasks", "own_rate_low")
dir.create(out, recursive = TRUE, showWarnings = FALSE)
methods <- c(karst = "karst_sparse_joint_balance", alfak_dev = "alfak_minobs10")
sizes <- c(karst = 7000L, alfak_dev = 4000L)
for (method in names(methods)) {
  table <- file.path(rc, "Code", "rc", "tasks", paste0("own_", methods[[method]], "_x2.tsv"))
  rows <- utils::read.delim(table, stringsAsFactors = FALSE)
  stopifnot(nrow(rows) == sizes[[method]], all(rows$method == methods[[method]]), all(rows$multiple == 2),
            !anyDuplicated(rows$dataset_id))
  for (denominator in c(2L, 4L)) {
    rows$multiple <- 1 / denominator
    name <- sprintf("%s_x1_%d.tsv", method, denominator)
    utils::write.table(rows, file.path(out, name), sep = "\t", quote = FALSE, row.names = FALSE)
    cat(name, nrow(rows), "tasks\n")
  }
}
